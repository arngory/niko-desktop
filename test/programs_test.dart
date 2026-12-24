import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niko_desktop/l10n/strings.dart';
import 'package:niko_desktop/platform/programs.dart';
import 'package:niko_desktop/screens/programs_picker.dart';
import 'package:niko_desktop/theme/niko_theme.dart';
import 'package:niko_desktop/ui/fields.dart';

void main() {
  test('a name is the path\'s last part', () {
    expect(programName('/usr/bin/firefox'), 'firefox');
    expect(programName(r'C:\Program Files\Mozilla Firefox\firefox.exe'), 'firefox.exe');
    expect(programName('curl'), 'curl');
  });

  test('a program that runs is listed by its file, this one is not', () async {
    // the test's own child: a copy of a system program that waits (the shell, for its input), under a name of its own
    final folder = await Directory.systemTemp.createTemp('niko-programs-');
    final file = Platform.isWindows ? 'niko-waits.exe' : 'niko-waits';
    final source = Platform.isWindows ? '${Platform.environment['SystemRoot']}\\System32\\PING.EXE' : '/bin/sh';
    final copy = File('${folder.path}${Platform.pathSeparator}$file');
    await copy.writeAsBytes(await File(source).readAsBytes());
    if (!Platform.isWindows) await Process.run('chmod', ['700', copy.path]);
    final child = await Process.start(copy.path, Platform.isWindows ? ['-n', '60', '127.0.0.1'] : const []);
    try {
      final programs = await runningPrograms();
      expect(programs.map(programName), contains(file));
      expect(programs, isNot(contains(Platform.resolvedExecutable)));
      expect(programs.toSet(), hasLength(programs.length));
    } finally {
      child.kill();
      await child.exitCode;
      await folder.delete(recursive: true).catchError((Object _) => folder);
    }
  }, skip: !Platform.isLinux && !Platform.isWindows);

  testWidgets('picked and put back by name; a path typed counts as its program', (tester) async {
    final before = ProgramsPicker.list;
    addTearDown(() => ProgramsPicker.list = before);
    ProgramsPicker.list = () async => ['/opt/a/firefox', '/opt/b/firefox', '/usr/bin/curl'];
    var text = '/usr/bin/curl\nmine';
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(size: Size(800, 600)),
        child: NikoTheme(
          colors: NikoColors.light,
          child: Overlay(initialEntries: [
            OverlayEntry(
              builder: (context) => StatefulBuilder(
                builder: (context, setState) => ProgramsPicker(
                  text: text,
                  strings: NikoStrings.of(const Locale('ru')),
                  onChanged: (next) => setState(() => text = next),
                ),
              ),
            ),
          ]),
        ),
      ),
    ));
    await tester.tap(find.text('Выбрать из запущенных'));
    await tester.pump();
    await tester.pump();
    bool on(String name) => tester.widgetList<NikoSwitchRow>(find.byType(NikoSwitchRow)).singleWhere((r) => r.title == name).on;
    expect([on('firefox'), on('curl')], [false, true]);
    await tester.tap(find.text('firefox'));
    await tester.pump();
    expect(text, '/usr/bin/curl\nmine\nfirefox');
    await tester.tap(find.text('curl'));
    await tester.pump();
    expect(text, 'mine\nfirefox');
    await tester.enterText(find.byType(EditableText), 'CUR');
    await tester.pump();
    expect(find.text('firefox'), findsNothing);
    expect(on('curl'), isFalse);
  });
}
