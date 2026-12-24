import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:niko_desktop/daemon/release.dart';

void main() {
  test('the portable archive is told by the file beside the window', () {
    final folder = Directory.systemTemp.createTempSync('niko-portable');
    addTearDown(() => folder.deleteSync(recursive: true));
    final window = '${folder.path}${Platform.pathSeparator}niko.exe';
    expect(portable(window), isFalse);
    File('${folder.path}${Platform.pathSeparator}portable').createSync();
    expect(portable(window), isTrue);
  });
}
