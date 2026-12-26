import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niko_desktop/app.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/platform/autostart.dart';
import 'package:niko_desktop/platform/desktop_integration.dart';
import 'package:niko_desktop/platform/link_handler.dart';
import 'package:niko_desktop/platform/links.dart';
import 'package:niko_desktop/state/connection_controller.dart';
import 'package:niko_desktop/ui/controls.dart';

import 'main_screen_test.dart' show MemoryDaemon;

const _channel = MethodChannel('niko/window');

/// Readable links of the tests: a share link of the protocol, Niko's own, an invite.
const _vless = 'vless://00000000-0000-0000-0000-000000000001@example.com:443#test';
const _sn = 'sn://test';

/// The runner's side of `niko/window` for the pickers: what it was asked, and what its dialog "chose".
// as the runners check a dialog's extensions, by their own limit: both have the same
bool _taken(MethodCall call) {
  final extensions = (call.arguments as Map)['extensions'] as List?;
  return extensions == null || extensions.length <= _maxExtensions;
}

final int _maxExtensions = () {
  final limits = {
    for (final source in ['windows/runner/flutter_window.cpp', 'linux/runner/my_application.cc'])
      int.parse(RegExp(r'kMaxExtensions = (\d+);').firstMatch(File(source).readAsStringSync())![1]!),
  };
  return limits.single;
}();

class _PickerRunner {
  _PickerRunner() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, _onCall);
  }

  /// The path the dialog answers with; null: cancelled.
  String? chosen;
  final calls = <MethodCall>[];

  Future<Object?> _onCall(MethodCall call) async {
    calls.add(call);
    return switch (call.method) {
      'pickFile' || 'pickFolder' => _taken(call) ? chosen : throw PlatformException(code: 'invalid_args'),
      'updateTray' => false,
      _ => null,
    };
  }

  /// The runner forwards a link a second launch was given.
  Future<void> send(String method, Object? arguments) => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .handlePlatformMessage(_channel.name, _channel.codec.encodeMethodCall(MethodCall(method, arguments)), (_) {});

  void close() =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('a link from the system', () {
    test('only Niko\'s schemes, whatever their case, one line, no longer than 64 KiB', () {
      expect(linkSchemes, ['sn', 'rcinv1', 'rcinv2', 'rcinv3']);
      for (final link in [_sn, 'sn://subscription?url=https%3A%2F%2Fexample.com%2Fsub', 'rcinv1:AAAA', 'RCINV2:AAAA']) {
        expect(acceptLink(link), link, reason: link);
      }
      expect(acceptLink('  $_sn\n'), _sn, reason: 'trimmed');
      for (final refused in <Object?>[
        _vless,
        'https://example.com/sub',
        'clash://install-config?url=https://example.com/sub',
        'niko://import?url=sn%3A%2F%2Ftest',
        'file:///etc/passwd',
        'sn',
        '://sn',
        '',
        '$_sn\n$_vless',
        'sn://te\x00st',
        null,
        42,
        ['sn://test'],
      ]) {
        expect(acceptLink(refused), isNull, reason: '$refused');
      }
      final longest = 'sn://${'a' * (maxLinkLength - 5)}';
      expect(acceptLink(longest), longest);
      expect(acceptLink('${longest}a'), isNull, reason: 'over 64 KiB');
    });

    test('from the command line: the first argument that is a link of Niko\'s, options skipped', () {
      expect(linkFromArguments(const []), isNull);
      expect(linkFromArguments(const ['--check-daemon']), isNull);
      expect(linkFromArguments(const ['--url', _vless]), isNull);
      expect(linkFromArguments(const ['-sn://test', _sn]), _sn);
      expect(linkFromArguments(const ['--config', '/tmp/direct.json', 'rcinv3:AAAA']), 'rcinv3:AAAA');
      expect(linkFromArguments([_vless, _sn]), _sn);
    });
  });

  group('a file of links', () {
    late Directory folder;

    setUp(() async => folder = await Directory.systemTemp.createTemp('niko-links-'));
    tearDown(() => folder.delete(recursive: true));

    test('read as UTF-8, its BOM dropped', () async {
      final file = File('${folder.path}/links.txt')
        ..writeAsBytesSync([0xEF, 0xBB, 0xBF, ...utf8.encode('$_vless\n$_sn\n')]);
      expect(await readLinksFile(file.path), '$_vless\n$_sn\n');
    });

    test('1 MiB at most; not UTF-8, a folder or nothing at all refused', () async {
      final exact = File('${folder.path}/exact.txt')..writeAsBytesSync(List.filled(maxLinksFileBytes, 0x61));
      expect((await readLinksFile(exact.path)).length, maxLinksFileBytes);
      final over = File('${folder.path}/over.txt')..writeAsBytesSync(List.filled(maxLinksFileBytes + 1, 0x61));
      await expectLater(
        readLinksFile(over.path),
        throwsA(isA<LinksFileException>().having((e) => e.problem, 'problem', LinksFileProblem.tooLarge)),
      );
      final binary = File('${folder.path}/binary.txt')..writeAsBytesSync([0xFF, 0xFE, 0x00, 0x80]);
      await expectLater(
        readLinksFile(binary.path),
        throwsA(isA<LinksFileException>().having((e) => e.problem, 'problem', LinksFileProblem.notText)),
      );
      await expectLater(
        readLinksFile(folder.path),
        throwsA(isA<LinksFileException>().having((e) => e.problem, 'problem', LinksFileProblem.notAFile)),
      );
      await expectLater(
        readLinksFile('${folder.path}/none.txt'),
        throwsA(isA<LinksFileException>().having((e) => e.problem, 'problem', LinksFileProblem.notAFile)),
      );
    });
  });

  group('the pickers and the links over niko/window', () {
    late _PickerRunner runner;
    late DesktopIntegration desktop;

    setUp(() {
      runner = _PickerRunner();
      desktop = DesktopIntegration();
    });
    tearDown(() {
      desktop.dispose();
      runner.close();
    });

    test('a file: its words and extensions to the runner, the path chosen back; a cancel is null', () async {
      runner.chosen = '/home/user/links.txt';
      final path = await desktop.pickFile(title: 'A file', filter: 'Text files', all: 'All files', extensions: ['txt']);
      expect(path, '/home/user/links.txt');
      expect(runner.calls.single.method, 'pickFile');
      expect(runner.calls.single.arguments, {
        'title': 'A file',
        'filter': 'Text files',
        'all': 'All files',
        'extensions': ['txt'],
      });
      runner.chosen = null;
      expect(await desktop.pickFile(title: 'A file', filter: 'Text', all: 'All', extensions: const []), isNull);
    });

    test('a dialog the runner refuses: NoPicker, never a silent nothing', () async {
      await expectLater(
        desktop.pickFile(title: 'A file', filter: 'Text', all: 'All', extensions: [for (var i = 0; i < 99; i++) 'e$i']),
        throwsA(isA<NoPicker>()),
      );
    });

    test('a folder: opened at the one given, the one chosen back; a cancel is null', () async {
      runner.chosen = '/home/user/Backups';
      expect(await desktop.pickFolder(title: 'A folder', initial: '/home/user/Downloads'), '/home/user/Backups');
      expect(runner.calls.single.arguments, {'title': 'A folder', 'initial': '/home/user/Downloads'});
      runner.chosen = null;
      expect(await desktop.pickFolder(title: 'A folder'), isNull);
    });

    test('a runner without pickers: NoPicker, and none asked for again', () async {
      final none = DesktopIntegration(channel: const MethodChannel('niko/none'));
      addTearDown(none.dispose);
      expect(none.hasPickers, isTrue);
      await expectLater(none.pickFolder(title: 'A folder'), throwsA(isA<NoPicker>()));
      expect(none.hasPickers, isFalse);
      await expectLater(
        none.pickFile(title: 'A file', filter: 'Text', all: 'All', extensions: const []),
        throwsA(isA<NoPicker>()),
      );
    });

    test('openLink: Niko\'s link to the listener; another scheme, an over-long one or no string dropped', () async {
      final got = <String>[];
      // one that came before anybody listened waits for the listener
      await runner.send('openLink', _sn);
      desktop.onLink = got.add;
      await Future<void>.delayed(Duration.zero);
      expect(got, [_sn]);
      for (final refused in <Object?>[_vless, 'sn://${'a' * maxLinkLength}', 42, null, 'https://example.com']) {
        await runner.send('openLink', refused);
      }
      expect(got, [_sn]);
      await runner.send('openLink', 'RCINV2:AAAA');
      expect(got, [_sn, 'RCINV2:AAAA']);
    });
  });

  group('Добавление from a file and from a link', () {
    late MemoryDaemon daemon;
    late _PickerRunner runner;
    late DesktopIntegration desktop;
    late Directory folder;

    // real file work in the test's fake time: real time let pass until [done]; then the preview's pause
    Future<void> settle(WidgetTester tester, [bool Function()? done]) async {
      for (var i = 0; i < 100 && done != null && !done(); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      // built first, then the preview's pause of 250 ms
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    Future<void> show(WidgetTester tester, {String? initialLink}) async {
      tester.view.physicalSize = const Size(1040, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      runner = _PickerRunner();
      addTearDown(runner.close);
      desktop = DesktopIntegration();
      addTearDown(desktop.dispose);
      daemon = MemoryDaemon()..api = ConnectionController.connectApi;
      final controller = ConnectionController(daemon: daemon, loadConfig: null)..attach();
      addTearDown(controller.dispose);
      await tester.runAsync(() async => folder = await Directory.systemTemp.createTemp('niko-add-'));
      addTearDown(() => folder.deleteSync(recursive: true));
      await tester.pumpWidget(
        NikoApp(controller: controller, desktop: desktop, initialLink: initialLink, locale: const Locale('ru')),
      );
      await tester.pump();
      daemon.status.add(const ServiceState(ServicePhase.idle));
      await settle(tester);
    }

    String field(WidgetTester tester) => tester.widget<EditableText>(find.byType(EditableText).first).controller.text;

    NikoPrimaryButton addButton(WidgetTester tester) =>
        tester.widget<NikoPrimaryButton>(find.byType(NikoPrimaryButton));

    testWidgets('«Из файла…»: the file\'s links in the field and their preview; added only by the press', (
      tester,
    ) async {
      await show(tester);
      await tester.tap(find.text('Узлы'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Добавить'));
      await settle(tester);
      final file = File('${folder.path}/links.txt');
      await tester.runAsync(() => file.writeAsString('$_vless\n$_sn\n'));
      runner.chosen = file.path;
      final before = daemon.profileRows.length;

      await tester.tap(find.text('Из файла…'));
      await settle(tester, () => field(tester).isNotEmpty);
      expect(runner.calls.where((c) => c.method == 'pickFile').single.arguments, {
        'title': 'Файл со ссылками или конфигами',
        'filter': 'Ссылки, WireGuard (.conf, .zip), Clash, JSON, картинка с QR-кодом',
        'all': 'Все файлы',
        'extensions': ['txt', 'zip', 'conf', 'yaml', 'yml', 'json', 'png', 'jpg', 'jpeg', 'webp', 'bmp', 'gif'],
      });
      expect(field(tester), '$_vless\n$_sn');
      expect(find.text('ПРОФИЛЕЙ В ССЫЛКЕ: 2'), findsOneWidget);
      expect(daemon.profileRows.length, before, reason: 'nothing added before the press');

      await tester.tap(find.text('Добавить: 2'));
      await settle(tester);
      expect(daemon.profileRows.length, before + 2);
    });

    testWidgets('«Из файла…»: a .conf goes to the daemon whole, shown by its name; removed, the field is back', (
      tester,
    ) async {
      await show(tester);
      await tester.tap(find.text('Узлы'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Добавить'));
      await settle(tester);
      // the test daemon reads a file as its links; the real one reads a .conf as WireGuard's
      final file = File('${folder.path}/home.conf');
      await tester.runAsync(() => file.writeAsString('$_vless\n'));
      runner.chosen = file.path;
      final before = daemon.profileRows.length;

      await tester.tap(find.text('Из файла…'));
      await settle(tester, () => find.text('ПРОФИЛЕЙ В ССЫЛКЕ: 1').evaluate().isNotEmpty);
      expect(find.text('Файл home.conf'), findsOneWidget);
      expect(find.byType(EditableText), findsNothing, reason: 'the file in place of the field');
      expect(daemon.filesRecognized, ['home.conf']);
      expect(daemon.profileRows.length, before, reason: 'nothing added before the press');

      await tester.tap(find.text('Добавить: 1'));
      await settle(tester);
      expect(daemon.filesImported, ['home.conf']);
      expect(daemon.profileRows.length, before + 1);

      // again, and removed: the field, empty, with nothing to add
      await tester.tap(find.bySemanticsLabel('Добавить'));
      await settle(tester);
      await tester.tap(find.text('Из файла…'));
      await settle(tester, () => find.text('Убрать файл').evaluate().isNotEmpty);
      await tester.tap(find.text('Убрать файл'));
      await settle(tester);
      expect(find.text('Файл home.conf'), findsNothing);
      expect(field(tester), isEmpty);
      expect(addButton(tester).onPressed, isNull);
    });

    testWidgets('«Из файла…»: a file over 1 MiB is said so and nothing is put in the field', (tester) async {
      await show(tester);
      await tester.tap(find.text('Узлы'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Добавить'));
      await settle(tester);
      final file = File('${folder.path}/big.txt');
      await tester.runAsync(() => file.writeAsBytes(List.filled(maxLinksFileBytes + 1, 0x61)));
      runner.chosen = file.path;
      await tester.tap(find.text('Из файла…'));
      await settle(tester, () => find.text('Файл не прочитан').evaluate().isNotEmpty);
      expect(find.text('Файл не прочитан'), findsOneWidget);
      expect(find.text('Файл больше 1 МиБ'), findsOneWidget);
      expect(field(tester), isEmpty);

      // a cancel: nothing
      runner.chosen = null;
      await tester.tap(find.text('Из файла…'));
      await settle(tester);
      expect(field(tester), isEmpty);
    });

    testWidgets('started with a link: Добавление with it and its preview, said where it came from', (tester) async {
      await show(tester, initialLink: _sn);
      expect(find.text('Вставьте ссылку'), findsOneWidget);
      expect(field(tester), _sn);
      expect(find.text('Ссылка из другой программы'), findsOneWidget);
      expect(find.text('ПРОФИЛЕЙ В ССЫЛКЕ: 1'), findsOneWidget);
      expect(addButton(tester).onPressed, isNotNull);
      final before = daemon.profileRows.length;
      await tester.pump(const Duration(seconds: 2));
      expect(daemon.profileRows.length, before, reason: 'never added by itself');
    });

    testWidgets('a link a second launch forwarded: Добавление from any section; refused ones change nothing', (
      tester,
    ) async {
      await show(tester);
      expect(find.text('Вставьте ссылку'), findsNothing);
      final before = daemon.profileRows.length;

      for (final refused in [_vless, 'sn://${'a' * maxLinkLength}', 'sn://a\nb']) {
        await runner.send('openLink', refused);
        await settle(tester);
        expect(find.text('Вставьте ссылку'), findsNothing, reason: refused.substring(0, 8));
      }

      await runner.send('openLink', _sn);
      await settle(tester);
      expect(find.text('Вставьте ссылку'), findsOneWidget);
      expect(field(tester), _sn);
      expect(find.text('ПРОФИЛЕЙ В ССЫЛКЕ: 1'), findsOneWidget);

      // the next link replaces it, still waiting for the press
      await runner.send('openLink', 'sn://other');
      await settle(tester);
      expect(field(tester), 'sn://other');
      expect(daemon.profileRows.length, before);

      await tester.tap(find.text('Добавить: 1'));
      await settle(tester);
      expect(daemon.profileRows.length, before + 1);
      expect(find.text('Вставьте ссылку'), findsNothing);
    });
  });

  group('the links\' handler on Linux', () {
    late Directory home;
    late List<List<String>> ran;
    // the defaults xdg-mime answers with, by scheme
    late Map<String, String> defaults;

    // chmod is the system's; xdg-mime is never run here: the test's own machine keeps its defaults
    Future<ProcessResult> run(String executable, List<String> arguments) async {
      ran.add([executable, ...arguments]);
      if (executable.endsWith('xdg-mime')) {
        if (arguments.first == 'query') {
          final id = defaults[arguments.last.split('/').last];
          return ProcessResult(0, id == null ? 4 : 0, id == null ? '' : '$id\n', '');
        }
        return ProcessResult(0, 0, '', '');
      }
      return Process.run(executable, arguments);
    }

    setUp(() async {
      home = await Directory.systemTemp.createTemp('niko-links-');
      ran = [];
      defaults = {};
    });
    tearDown(() => home.delete(recursive: true));

    LinuxLinkHandler backend({String? xdgMime = '/usr/bin/xdg-mime'}) => LinuxLinkHandler(
      environment: {'HOME': home.path, 'XDG_DATA_HOME': '${home.path}/data', 'XDG_CONFIG_HOME': '${home.path}/config'},
      run: run,
      xdgMime: () => xdgMime,
    );

    test('the entry under XDG_DATA_HOME, 0644, its schemes; the default by xdg-mime; off removes exactly it', () async {
      final links = LinkHandler(backend: backend(), executable: '/opt/niko/niko');
      final entry = File('${home.path}/data/applications/io.niko.niko_desktop-links.desktop');
      final other = File('${home.path}/data/applications/other.desktop');
      await other.create(recursive: true);

      expect(await links.isEnabled(), isFalse);
      await links.setEnabled(true);
      expect(
        await entry.readAsString(),
        [
          '[Desktop Entry]',
          'Type=Application',
          'Name=Niko',
          'Comment=Niko links',
          'Exec="/opt/niko/niko" %u',
          'Terminal=false',
          'NoDisplay=true',
          'MimeType=x-scheme-handler/sn;x-scheme-handler/rcinv1;x-scheme-handler/rcinv2;x-scheme-handler/rcinv3;',
          '',
        ].join('\n'),
      );
      expect(entry.statSync().mode & 0x1ff, 0x1a4); // 0644
      expect(ran.take(4), [
        for (final scheme in linkSchemes) ['/usr/bin/xdg-mime', 'query', 'default', 'x-scheme-handler/$scheme'],
      ]);
      expect(ran.skip(4), [
        [LinuxAutostart.chmodPath(), '0644', '--', '${entry.path}.new'],
        [
          '/usr/bin/xdg-mime',
          'default',
          'io.niko.niko_desktop-links.desktop',
          'x-scheme-handler/sn',
          'x-scheme-handler/rcinv1',
          'x-scheme-handler/rcinv2',
          'x-scheme-handler/rcinv3',
        ],
      ]);
      expect(await links.isEnabled(), isTrue);

      // what xdg-mime wrote, beside another program's lines
      final mimeapps = File('${home.path}/config/mimeapps.list');
      await mimeapps.create(recursive: true);
      await mimeapps.writeAsString(
        [
          '[Default Applications]',
          'x-scheme-handler/sn=io.niko.niko_desktop-links.desktop',
          'x-scheme-handler/rcinv1=io.niko.niko_desktop-links.desktop',
          'x-scheme-handler/https=firefox.desktop',
          '',
          '[Added Associations]',
          'x-scheme-handler/sn=other.desktop;io.niko.niko_desktop-links.desktop;',
          'text/plain=io.niko.niko_desktop-links.desktop;',
          '',
        ].join('\n'),
      );

      await links.setEnabled(false);
      expect(entry.existsSync(), isFalse);
      expect(other.existsSync(), isTrue);
      expect(
        await mimeapps.readAsString(),
        [
          '[Default Applications]',
          'x-scheme-handler/https=firefox.desktop',
          '',
          '[Added Associations]',
          'x-scheme-handler/sn=other.desktop;',
          'text/plain=io.niko.niko_desktop-links.desktop;',
          '',
        ].join('\n'),
        reason: 'the entry\'s name out of its schemes\' lines only',
      );
      expect(await links.isEnabled(), isFalse);
      // off twice: nothing to remove, nothing thrown
      await links.setEnabled(false);
      expect(ran.where((call) => call.first.endsWith('xdg-mime')), hasLength(5), reason: 'only on runs it');
    });

    test('a scheme whose default is another program\'s is left to it and said; ours again is not another\'s', () async {
      defaults = {'sn': 'throne.desktop', 'rcinv1': 'io.niko.niko_desktop-links.desktop'};
      final links = LinkHandler(backend: backend(), executable: '/opt/niko/niko');
      final entry = File('${home.path}/data/applications/io.niko.niko_desktop-links.desktop');
      expect(await links.setEnabled(true), ['sn']);
      expect(
        (await entry.readAsString()).split('\n').where((line) => line.startsWith('MimeType=')).single,
        'MimeType=x-scheme-handler/rcinv1;x-scheme-handler/rcinv2;x-scheme-handler/rcinv3;',
      );
      expect(ran.last, [
        '/usr/bin/xdg-mime',
        'default',
        'io.niko.niko_desktop-links.desktop',
        'x-scheme-handler/rcinv1',
        'x-scheme-handler/rcinv2',
        'x-scheme-handler/rcinv3',
      ]);

      // every one another program's: nothing written at all
      await links.setEnabled(false);
      ran.clear();
      defaults = {for (final scheme in linkSchemes) scheme: 'other.desktop'};
      expect(await links.setEnabled(true), linkSchemes);
      expect(entry.existsSync(), isFalse);
      expect(ran.where((call) => call.length > 1 && call[1] != 'query'), isEmpty);
      expect(await links.isEnabled(), isFalse);
    });

    test('no xdg-mime: the entry alone; a path that is not absolute is refused, nothing written', () async {
      final none = backend(xdgMime: null);
      await none.enable('/opt/niko/niko');
      expect(await none.isEnabled(), isTrue);
      expect(ran.single.first, LinuxAutostart.chmodPath());
      await none.disable();
      ran.clear();
      for (final path in ['niko', '/opt/niko\nX-Evil=1/niko']) {
        await expectLater(none.enable(path), throwsA(isA<AutostartPathError>()), reason: path);
      }
      expect(ran, isEmpty);
      expect(await none.isEnabled(), isFalse);
    });

    test('~/.local/share where XDG_DATA_HOME is not an absolute path; none without a home', () {
      expect(
        LinuxLinkHandler(environment: {'HOME': '/home/user', 'XDG_DATA_HOME': 'relative'}).entry!.path,
        '/home/user/.local/share/applications/io.niko.niko_desktop-links.desktop',
      );
      expect(LinuxLinkHandler(environment: const {}).entry, isNull);
      expect(LinuxLinkHandler.xdgMimePath(), anyOf(isNull, '/usr/bin/xdg-mime', '/bin/xdg-mime'));
    });
  }, skip: Platform.isLinux ? false : 'the XDG entry, its mode and chmod are of Linux alone');

  group('the links\' handler on Windows', () {
    late List<List<String>> ran;
    late Set<String> marked;
    // this user's keys of other programs', never marked
    late Set<String> foreign;
    String? failOn;

    const reg = r'D:\WINDOWS\System32\reg.exe';

    // the registry as reg.exe would leave it: which scheme's key carries the mark
    Future<ProcessResult> run(String executable, List<String> arguments) async {
      ran.add([executable, ...arguments]);
      final key = arguments[1];
      final scheme = key.split(r'\')[3];
      switch (arguments.first) {
        case 'query':
          final there = marked.contains(key) || (!arguments.contains('/v') && foreign.contains(key));
          return ProcessResult(0, there ? 0 : 1, '', '');
        case 'add':
          if (failOn != null && key.endsWith(failOn!)) return ProcessResult(0, 1, '', 'ERROR: Access is denied.');
          if (arguments.contains(WindowsLinkHandler.markName)) marked.add(r'HKCU\Software\Classes\' + scheme);
        case 'delete':
          marked.remove(key);
          foreign.remove(key);
      }
      return ProcessResult(0, 0, '', '');
    }

    setUp(() {
      ran = [];
      marked = {};
      foreign = {};
      failOn = null;
    });

    test('HKCU\\Software\\Classes of each scheme by System32\'s reg.exe; off deletes the keys it marked', () async {
      final links = LinkHandler(
        backend: WindowsLinkHandler(environment: const {'SystemRoot': r'D:\WINDOWS'}, run: run),
        executable: r'C:\Program Files\Niko\niko.exe',
      );
      expect(await links.isEnabled(), isFalse);
      ran.clear();
      expect(await links.setEnabled(true), isEmpty);
      final adds = [
        for (final call in ran)
          if (call[1] == 'add') call,
      ];
      expect(ran.take(2), [
        [reg, 'query', r'HKCU\Software\Classes\sn', '/v', 'NikoLinks'],
        [reg, 'query', r'HKCU\Software\Classes\sn'],
      ]);
      expect(adds.sublist(0, 4), [
        [reg, 'add', r'HKCU\Software\Classes\sn', '/v', 'NikoLinks', '/t', 'REG_SZ', '/d', '1', '/f'],
        [reg, 'add', r'HKCU\Software\Classes\sn', '/ve', '/t', 'REG_SZ', '/d', 'URL:Niko', '/f'],
        [reg, 'add', r'HKCU\Software\Classes\sn', '/v', 'URL Protocol', '/t', 'REG_SZ', '/d', '', '/f'],
        [
          reg,
          'add',
          r'HKCU\Software\Classes\sn\shell\open\command',
          '/ve',
          '/t',
          'REG_SZ',
          '/d',
          r'"C:\Program Files\Niko\niko.exe" "%1"',
          '/f',
        ],
      ]);
      expect(adds, hasLength(16));
      expect(adds.map((call) => call[2].split(r'\')[3]).toSet(), {'sn', 'rcinv1', 'rcinv2', 'rcinv3'});
      expect(await links.isEnabled(), isTrue);

      // a key of another program's, never marked, stays
      ran.clear();
      await links.setEnabled(false);
      expect(ran.where((call) => call[1] == 'delete').toList(), [
        for (final scheme in linkSchemes) [reg, 'delete', 'HKCU\\Software\\Classes\\$scheme', '/f'],
      ]);
      expect(await links.isEnabled(), isFalse);
      ran.clear();
      await links.setEnabled(false);
      expect(ran.map((call) => call[1]).toSet(), {'query'}, reason: 'nothing marked: nothing deleted');
      for (final call in ran) {
        expect(call.first, reg);
        expect(call.join(' '), isNot(contains('HKLM')));
        expect(call.join(' '), isNot(contains('HKEY_LOCAL_MACHINE')));
      }
    });

    test('a key another program has is left untouched, its scheme said; off leaves it too', () async {
      foreign = {r'HKCU\Software\Classes\sn', r'HKCU\Software\Classes\rcinv3'};
      final links = LinkHandler(
        backend: WindowsLinkHandler(environment: const {'SystemRoot': r'D:\WINDOWS'}, run: run),
        executable: r'C:\Niko\niko.exe',
      );
      expect(await links.setEnabled(true), ['sn', 'rcinv3']);
      final written = {
        for (final call in ran)
          if (call[1] == 'add') call[2].split(r'\')[3],
      };
      expect(written, {'rcinv1', 'rcinv2'});
      expect(marked, {r'HKCU\Software\Classes\rcinv1', r'HKCU\Software\Classes\rcinv2'});
      expect(await links.isEnabled(), isTrue);
      // on again: the keys it marked are its own, the others still another program's
      expect(await links.setEnabled(true), ['sn', 'rcinv3']);

      ran.clear();
      await links.setEnabled(false);
      expect(
        [
          for (final call in ran)
            if (call[1] == 'delete') call[2],
        ],
        [r'HKCU\Software\Classes\rcinv1', r'HKCU\Software\Classes\rcinv2'],
      );
      expect(foreign, {r'HKCU\Software\Classes\sn', r'HKCU\Software\Classes\rcinv3'});
      expect(await links.isEnabled(), isFalse);

      // every one another program's: nothing written
      foreign = {for (final scheme in linkSchemes) WindowsLinkHandler.key(scheme)};
      ran.clear();
      expect(await links.setEnabled(true), linkSchemes);
      expect(ran.where((call) => call[1] != 'query'), isEmpty);
    });

    test('a write refused half way: what was written is deleted again', () async {
      failOn = r'rcinv2\shell\open\command';
      final backend = WindowsLinkHandler(environment: const {'SystemRoot': r'D:\WINDOWS'}, run: run);
      await expectLater(backend.enable(r'C:\Niko\niko.exe'), throwsA(isA<ProcessException>()));
      expect(marked, isEmpty);
      expect(ran.where((call) => call[1] == 'delete').map((call) => call[2]), [
        r'HKCU\Software\Classes\sn',
        r'HKCU\Software\Classes\rcinv1',
        r'HKCU\Software\Classes\rcinv2',
      ]);
    });

    test('the path checked as the autostart\'s: a quote, %, a line break, not absolute refused', () async {
      final backend = WindowsLinkHandler(environment: const {'SystemRoot': r'D:\WINDOWS'}, run: run);
      for (final path in [
        r'C:\Niko\ni"ko.exe',
        r'C:\Users\%USERNAME%\niko.exe',
        'C:\\Niko\\niko.exe\r\nX',
        'niko.exe',
      ]) {
        await expectLater(backend.enable(path), throwsA(isA<AutostartPathError>()), reason: path);
      }
      expect(ran.where((call) => call[1] == 'add'), isEmpty);
      expect(WindowsLinkHandler.command(r'\\server\share\niko.exe'), r'"\\server\share\niko.exe" "%1"');
    });
  });
}
