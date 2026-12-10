import 'package:flutter/widgets.dart';
import 'package:qr/qr.dart';

import '../theme/niko_theme.dart';

/// The matrix of [data] at medium error correction, or null where it is empty or does not fit the largest QR code.
QrImage? encodeQr(String data) {
  if (data.isEmpty) return null;
  try {
    return QrImage(QrCode(payload: QrPayload.fromString(data), errorCorrectLevel: QrErrorCorrectLevel.medium));
  } on InputTooLongException {
    return null;
  }
}

/// A QR code drawn as one painter: dark modules on a light card with its quiet zone, in the light theme's colours in
/// either theme, as a camera reads dark on light and many fail on the reverse.
class NikoQrCode extends StatelessWidget {
  const NikoQrCode({super.key, required this.image, this.size = 224, this.label = ''});

  final QrImage image;
  final double size;

  /// What a screen reader says of the picture.
  final String label;

  /// The quiet zone round the modules, in modules (the QR standard's four).
  static const quiet = 4;

  @override
  Widget build(BuildContext context) {
    final colors = NikoColors.light;
    return Semantics(
      image: true,
      label: label,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: QrPainter(image, dark: colors.ink, light: colors.surface0),
        ),
      ),
    );
  }
}

class QrPainter extends CustomPainter {
  const QrPainter(this.image, {required this.dark, required this.light});

  final QrImage image;
  final Color dark;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.drawRect(Rect.fromLTWH(0, 0, side, side), Paint()..color = light);
    final count = image.moduleCount;
    final cell = side / (count + 2 * NikoQrCode.quiet);
    final paint = Paint()
      ..color = dark
      ..isAntiAlias = false;
    for (var y = 0; y < count; y++) {
      for (var x = 0; x < count; x++) {
        if (!image.isDark(y, x)) continue;
        // a hair over the cell, so no seam shows between modules at a fractional scale
        canvas.drawRect(
          Rect.fromLTWH((x + NikoQrCode.quiet) * cell, (y + NikoQrCode.quiet) * cell, cell + 0.25, cell + 0.25),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(QrPainter old) => old.image != image || old.dark != dark || old.light != light;
}
