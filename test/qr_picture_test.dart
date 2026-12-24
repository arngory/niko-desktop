import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niko_desktop/platform/qr_picture.dart';
import 'package:niko_desktop/ui/qr_code.dart';

/// A picture of a code as another program saves it: [cell] pixels a module, in the middle of [size].
Future<Uint8List> picture(
  String text, {
  double cell = 6,
  Size size = const Size(1080, 2000),
  Color ink = const Color(0xff000000),
  Color? paper = const Color(0xffffffff),
  double turn = 0,
}) async {
  final code = encodeQr(text)!;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (paper != null) canvas.drawRect(Offset.zero & size, Paint()..color = paper);
  canvas
    ..translate(size.width / 2, size.height / 2)
    ..rotate(turn)
    ..translate(-code.moduleCount * cell / 2, -code.moduleCount * cell / 2);
  for (var y = 0; y < code.moduleCount; y++) {
    for (var x = 0; x < code.moduleCount; x++) {
      if (code.isDark(y, x)) canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), Paint()..color = ink..isAntiAlias = false);
    }
  }
  final image = await recorder.endRecording().toImage(size.width.round(), size.height.round());
  return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

/// The checksum of a PNG's part.
int crc32(List<int> bytes) {
  var crc = 0xffffffff;
  for (final byte in bytes) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = crc.isOdd ? crc >> 1 ^ 0xedb88320 : crc >> 1;
    }
  }
  return crc ^ 0xffffffff;
}

void main() {
  const short = 'RCINV3:0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  final long = 'vless://00000000-0000-4000-8000-000000000001@node.example:443?encryption=${'a1B2-' * 180}#Дом';

  testWidgets('a QR code is read from a picture: a screenshot, a dark one, a transparent, a photo', (tester) async {
    await tester.runAsync(() async {
      expect(await readQrPicture(await picture(short)), short);
      expect(await readQrPicture(await picture(long)), long);
      expect(await readQrPicture(await picture(short, ink: const Color(0xffeeeeee), paper: const Color(0xff101010))), short);
      expect(await readQrPicture(await picture(short, paper: null)), short);
      expect(await readQrPicture(await picture(short, cell: 40, size: const Size(3000, 4000), turn: 0.1)), short);
    });
  });

  testWidgets('no code in the picture, and no picture', (tester) async {
    await tester.runAsync(() async {
      expect(await readQrPicture(await picture(short, ink: const Color(0xffffffff))), isNull);
      expect(await readQrPicture(Uint8List.fromList(utf8.encode('vless://'))), isNull);
      expect(await readQrPicture(Uint8List(0)), isNull);
      // a small file that says it is of 60000 x 60000: refused by its header, in no time
      final bomb = await picture(short);
      ByteData.sublistView(bomb)
        ..setUint32(16, 60000)
        ..setUint32(20, 60000)
        ..setUint32(29, crc32(bomb.sublist(12, 29)));
      final watch = Stopwatch()..start();
      expect(await readQrPicture(bomb), isNull);
      expect(watch.elapsedMilliseconds, lessThan(500));
    });
  });

  test('a picture by its name', () {
    expect(['a.PNG', r'C:\b\c.jpeg', '/x/photo.webp'].every(isPicture), isTrue);
    expect(['png', 'a.zip', 'links.txt', '/x.png/links'].any(isPicture), isFalse);
  });
}
