import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:zxing2/qrcode.dart';

import 'links.dart';

/// The pictures the Add screen reads a QR code from: a screenshot, a photo.
const pictureExtensions = ['png', 'jpg', 'jpeg', 'webp', 'bmp', 'gif'];

/// The largest picture file read: a phone's photo.
const maxPictureBytes = 32 * 1024 * 1024;

/// The most pixels a picture may have, by its header: a small file can say it is of any size, and is not unpacked then.
const maxPicturePixels = 100 * 1000 * 1000;

/// The longest side a picture is read at; a larger one is made smaller first.
const _side = 2400;

/// Whether the file at [path] is a picture, by its name.
bool isPicture(String path) {
  final name = fileName(path).toLowerCase();
  final dot = name.lastIndexOf('.');
  return dot >= 0 && pictureExtensions.contains(name.substring(dot + 1));
}

/// The text of the QR code in a picture; null where none is found or the bytes are no picture.
Future<String?> readQrPicture(Uint8List bytes) async {
  // a photo's noise is less in a smaller picture, a small code is lost there: each in turn
  for (final side in const [_side, _side ~/ 2, _side ~/ 4]) {
    final (Int32List, int, int)? picture;
    try {
      picture = await _pixels(bytes, side);
    } catch (_) {
      return null;
    }
    if (picture == null) return null;
    // apart from the window's isolate: a large picture without a code takes a while
    final (pixels, width, height) = picture;
    final text = await Isolate.run(() => _decode(pixels, width, height));
    if (text != null) return text;
  }
  return null;
}

/// The picture's pixels (ARGB, on white where it is transparent), at most [side] long.
Future<(Int32List, int, int)?> _pixels(Uint8List bytes, int side) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final ui.ImageDescriptor descriptor;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
  } catch (_) {
    buffer.dispose();
    rethrow;
  }
  if (descriptor.width * descriptor.height > maxPicturePixels) {
    descriptor.dispose();
    buffer.dispose();
    return null;
  }
  final scale = math.min(1.0, side / math.max(descriptor.width, descriptor.height));
  final codec = await descriptor.instantiateCodec(
    targetWidth: math.max(1, (descriptor.width * scale).round()),
    targetHeight: math.max(1, (descriptor.height * scale).round()),
  );
  final image = (await codec.getNextFrame()).image;
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    if (data == null) return null;
    final pixels = Int32List(image.width * image.height);
    for (var i = 0; i < pixels.length; i++) {
      final alpha = data.getUint8(4 * i + 3);
      int on(int channel) => (data.getUint8(4 * i + channel) * alpha + 255 * (255 - alpha)) ~/ 255;
      pixels[i] = 0xff << 24 | on(0) << 16 | on(1) << 8 | on(2);
    }
    return (pixels, image.width, image.height);
  } finally {
    image.dispose();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
  }
}

String? _decode(Int32List pixels, int width, int height) {
  final LuminanceSource source = RGBLuminanceSource(width, height, pixels);
  // light on dark is a dark theme's code
  for (final from in [source, InvertedLuminanceSource(source)]) {
    try {
      final hints = DecodeHints()..put(DecodeHintType.tryHarder);
      final text = _text(QRCodeReader().decode(BinaryBitmap(HybridBinarizer(from)), hints: hints));
      if (text.isNotEmpty) return text;
    } catch (_) {
      // not found this way: the reader says so by an exception, a damaged code by others
    }
  }
  return null;
}

/// The code's text. The package reads its bytes as signed ones, so that all but ASCII is lost: they are read again here,
/// where the whole text is of them.
String _text(Result result) {
  if (!result.text.contains('\uFFFD')) return result.text;
  final parts = result.resultMetadata[ResultMetadataType.byteSegments];
  if (parts is! List<Int8List>) return result.text;
  final bytes = [for (final part in parts) ...part.buffer.asUint8List(part.offsetInBytes, part.length)];
  if (bytes.length != result.text.length) return result.text;
  return utf8.decode(bytes, allowMalformed: true);
}
