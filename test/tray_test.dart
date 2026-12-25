import 'dart:convert' show utf8;
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:niko_desktop/app.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/l10n/strings.dart';
import 'package:niko_desktop/platform/autostart.dart';
import 'package:niko_desktop/platform/desktop_integration.dart';
import 'package:niko_desktop/settings/setting_values.dart';
import 'package:niko_desktop/settings/settings_screen.dart';
import 'package:niko_desktop/state/connection_controller.dart';
import 'package:niko_desktop/state/tray_controller.dart';
import 'package:niko_desktop/state/tray_profiles.dart';
import 'package:niko_desktop/state/window_settings.dart';
import 'package:niko_desktop/theme/niko_theme.dart';
import 'package:niko_desktop/ui/fields.dart';

import 'main_screen_test.dart' show MemoryDaemon;

const _channel = MethodChannel('niko/window');

/// The runner's side of `niko/window` in memory: what the window asked of it, and whether it says a tray is there.
class FakeRunner {
  FakeRunner() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, _onCall);
  }

  final calls = <MethodCall>[];
  bool trayHost = true;

  Future<Object?> _onCall(MethodCall call) async {
    calls.add(call);
    return call.method == 'updateTray' ? trayHost : null;
  }

  List<Map<Object?, Object?>> get trays => [
    for (final call in calls)
      if (call.method == 'updateTray') call.arguments as Map<Object?, Object?>,
  ];

  Map<Object?, Object?> get tray => trays.last;

  List<String> get notices => [
    for (final call in calls)
      if (call.method == 'notify') '${(call.arguments as Map)['title']}: ${(call.arguments as Map)['body']}',
  ];

  List<bool> get closeToTray => [
    for (final call in calls)
      if (call.method == 'setCloseToTray') call.arguments as bool,
  ];

  /// The runner calls the window, as the menu's Connect or a tray host that came or went does.
  Future<void> send(String method, Object? arguments) async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      _channel.name,
      _channel.codec.encodeMethodCall(MethodCall(method, arguments)),
      (_) {},
    );
  }

  void close() =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the tray', () {
    late MemoryDaemon daemon;
    late ConnectionController controller;
    late WindowSettings settings;
    late DesktopIntegration desktop;
    late FakeRunner runner;
    late TrayController tray;
    ConnectMode? mode;

    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    Future<void> core(ServicePhase phase, [String error = '']) async {
      daemon.status.add(ServiceState(phase, error));
      await settle();
    }

    setUp(() async {
      runner = FakeRunner();
      daemon = MemoryDaemon()..api = ConnectionController.connectApi;
      controller = ConnectionController(daemon: daemon, loadConfig: null, retry: const Duration(hours: 1))..attach();
      settings = WindowSettings.memory();
      desktop = DesktopIntegration();
      mode = ConnectMode.proxy;
      tray = TrayController(
        controller: controller,
        settings: settings,
        platform: desktop,
        strings: () => NikoStrings.of(const Locale('en')),
        mode: () => mode,
        nameWait: const Duration(milliseconds: 50),
      );
      await settle();
      await core(ServicePhase.idle);
      tray.start();
      await settle();
    });

    tearDown(() {
      tray.dispose();
      desktop.dispose();
      controller.dispose();
      runner.close();
    });

    test('its state follows the controller: off, connecting, on with the profile, error', () async {
      expect(runner.tray, {
        'state': 'off',
        'tooltip': 'Niko · Disconnected',
        'header': 'Disconnected',
        'mode': 'Mode: Proxy',
        'toggle': 'Connect',
        'toggleEnabled': true,
        'show': 'Show window',
        'quit': 'Quit',
        'profiles': '',
        'items': <Object?>[],
      });

      await core(ServicePhase.starting);
      expect((runner.tray['state'], runner.tray['toggle']), ('connecting', 'Disconnect'));

      daemon.connection = const Connected(running: true, profileId: 3, name: 'Home', mode: 'vpn');
      await core(ServicePhase.started);
      expect(runner.tray['state'], 'on');
      expect(runner.tray['header'], 'Connected · Home');
      expect(runner.tray['tooltip'], 'Niko · Connected · Home');
      // the mode the core runs in, as the daemon says it
      expect(runner.tray['mode'], 'Mode: VPN');

      daemon.connection = const Connected(running: false);
      await core(ServicePhase.fatal, 'the core stopped');
      expect((runner.tray['state'], runner.tray['toggle']), ('error', 'Retry'));
      expect(runner.tray['header'], 'Error');

      // a settings' mode not known: no line of it
      mode = null;
      tray.refresh();
      await settle();
      expect(runner.tray['mode'], '');
    });

    test("its menu offers the profiles of the selected one's group, and follows the store", () async {
      ProfileRow row(int id, String name, {int group = 1}) =>
          ProfileRow(id: id, groupId: group, order: id, type: 'socks', name: name, address: '192.0.2.$id:1080');
      List<(Object?, Object?)> shown() => [
            for (final item in runner.tray['items'] as List) ((item as Map)['name'], item['checked']),
          ];
      Future<void> reset() async {
        daemon.storeEvents.add(const StoreChange(revision: 90, reset: true));
        await settle();
      }

      daemon.profileRows = [row(5, 'Old'), row(9, 'New\nline'), row(11, ''), row(12, 'another group', group: 2)];
      daemon.selectedId = 5;
      await reset();
      expect(runner.tray['profiles'], 'Profile');
      expect(shown(), [('Old', true), ('New line', false), ('192.0.2.11:1080', false)]);

      // while off: selected, nothing connected
      await runner.send('trayProfile', 9);
      await settle();
      expect(daemon.selectedId, 9);
      expect(daemon.connected, isEmpty);
      expect(shown()[1], ('New line', true));

      // while on: the connection goes over to it
      daemon.connection = const Connected(running: true, profileId: 9, name: 'New', mode: 'proxy');
      await core(ServicePhase.started);
      await runner.send('trayProfile', 5);
      await settle();
      expect(daemon.selectedId, 5);
      expect(daemon.connected, hasLength(1));

      // selected in another window, and the menu has not read it yet: the choice holds all the same
      daemon.selectedId = 9;
      await runner.send('trayProfile', 5);
      await settle();
      expect(daemon.selectedId, 5);

      // one the menu does not have, or no id at all
      await runner.send('trayProfile', 12);
      await runner.send('trayProfile', 'x');
      await settle();
      expect(daemon.selectedId, 5);

      // a long list: a menu's worth, the selected one in it
      daemon.profileRows = [for (var i = 1; i <= 30; i++) row(i, 'p$i')];
      daemon.selectedId = 28;
      await reset();
      expect(shown(), hasLength(TrayProfiles.limit));
      expect(shown().last, ('p28', true));

      daemon.selectedId = 0;
      await reset();
      expect(runner.tray["profiles"], isEmpty);
      expect(shown(), isEmpty);
    });

    test('a name of any length or make fits what the runners take', () async {
      expect(trayName('Home'), 'Home');
      expect(trayName('я' * 60), 'я' * 60);
      expect(trayName('я' * 61), '${'я' * 60}…');
      for (final name in ['e${'\u0301' * 5000}', 'ab${'\u0301' * 5000}', '👩‍👩‍👧' * 500, '\ud800' * 500]) {
        expect(utf8.encode(trayName(name)).length, lessThan(410));
      }
      expect(trayName('ab${'\u0301' * 5000}'), 'a…');

      // the profile that is on has such a name: its state is shown all the same
      daemon.connection = Connected(running: true, profileId: 3, name: 'e${'\u0301' * 5000}', mode: 'proxy');
      await core(ServicePhase.started);
      expect(runner.tray['state'], 'on');
      expect(utf8.encode(runner.tray['tooltip']! as String).length, lessThan(1024));
      expect(utf8.encode(runner.tray['header']! as String).length, lessThan(1024));
    });

    test('the same view is not sent twice', () async {
      final before = runner.trays.length;
      tray.refresh();
      tray.refresh();
      await settle();
      expect(runner.trays.length, before);
    });

    test('Connect and Disconnect of the menu go through the controller as the button does', () async {
      await runner.send('trayAction', 'toggle');
      await settle();
      expect(daemon.connected, [0]);
      expect(daemon.connectModes, [ConnectMode.proxy]);

      await core(ServicePhase.started);
      await runner.send('trayAction', 'toggle');
      await settle();
      expect(daemon.stopped, 1);

      // what the runner does itself, or does not know, is not the controller's
      await runner.send('trayAction', 'quit');
      await runner.send('trayAction', 42);
      await settle();
      expect((daemon.connected.length, daemon.stopped), (1, 1));
    });

    test('a press the button could not make is not made: the link is down', () async {
      controller.link = LinkPhase.lost;
      await runner.send('trayAction', 'toggle');
      await settle();
      expect(daemon.connected, isEmpty);
    });

    test('notifications: connected with the profile\'s name, disconnected, a failure in the window\'s words', () async {
      daemon.connection = const Connected(running: true, profileId: 3, name: 'Home', mode: 'proxy');
      await core(ServicePhase.started);
      await core(ServicePhase.stopping);
      daemon.connection = const Connected(running: false);
      await core(ServicePhase.idle);
      // the core's own error names a server and a password: neither reaches the notification
      await core(ServicePhase.fatal, 'dial tcp 203.0.113.7:443: password=example-password');
      expect(runner.notices, ['Niko: Connected · Home', 'Niko: Disconnected', 'Niko: Connection error']);
    });

    test('a failed Connect says the window\'s short words of its code, never the daemon\'s sentence', () async {
      daemon.onConnect = () async =>
          throw GrpcError.unknown('outbound vless 203.0.113.7: uuid 00000000-0000-0000-0000-000000000000 refused');
      await runner.send('trayAction', 'toggle');
      await settle();
      expect(runner.notices, ['Niko: The core refused the config or did not start']);
      for (final notice in runner.notices) {
        expect(notice, isNot(contains('203.0.113')));
        expect(notice, isNot(contains('uuid')));
      }
    });

    test('Connected waits for the daemon to name the profile, a while at most', () async {
      // the core came up and the daemon names nothing (a daemon before Info.connection)
      daemon.connection = null;
      await core(ServicePhase.started);
      expect(runner.notices, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(runner.notices, ['Niko: Connected']);
    });

    test('notifications off: none', () async {
      settings.notifications = false;
      await core(ServicePhase.started);
      await core(ServicePhase.fatal, 'failed');
      expect(runner.notices, isEmpty);
    });

    test('what the core did before the window started is not notified', () async {
      expect(runner.notices, isEmpty);
    });

    test('close to the tray only while a tray host is there; without one the close button closes', () async {
      // a fresh window: the setting off
      expect(runner.closeToTray, [false]);
      settings.closeToTray = true;
      await settle();
      expect(runner.closeToTray.last, isTrue);

      // the host went (no StatusNotifierWatcher, Explorer gone): the window behaves as without a tray
      await runner.send('trayAvailable', false);
      await settle();
      expect(desktop.trayAvailable.value, isFalse);
      expect(runner.closeToTray.last, isFalse);

      // a host again
      await runner.send('trayAvailable', true);
      await settle();
      expect(runner.closeToTray.last, isTrue);

      // a value of another type is not taken
      await runner.send('trayAvailable', 'yes');
      await settle();
      expect(desktop.trayAvailable.value, isTrue);
    });

    test('a runner that never had a tray: close to the tray stays off', () async {
      tray.dispose();
      desktop.dispose();
      runner.close();
      runner = FakeRunner()..trayHost = false;
      desktop = DesktopIntegration();
      settings.closeToTray = true;
      tray = TrayController(
        controller: controller,
        settings: settings,
        platform: desktop,
        strings: () => NikoStrings.of(const Locale('ru')),
        mode: () => mode,
      )..start();
      await settle();
      expect(desktop.trayAvailable.value, isFalse);
      expect(runner.closeToTray, everyElement(isFalse));
      expect(runner.tray['header'], 'Отключено');
    });
  });

  testWidgets('the window puts its tray up with the main screen\'s mode, and Connect of the menu connects', (
    tester,
  ) async {
    final runner = FakeRunner();
    addTearDown(runner.close);
    final daemon = MemoryDaemon()..api = ConnectionController.connectApi;
    daemon.settingValues['serviceMode'] = 'vpn';
    final controller = ConnectionController(daemon: daemon, loadConfig: null)..attach();
    addTearDown(controller.dispose);
    final desktop = DesktopIntegration();
    addTearDown(desktop.dispose);
    await tester.pumpWidget(NikoApp(controller: controller, desktop: desktop, locale: const Locale('ru')));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    daemon.status.add(const ServiceState(ServicePhase.idle));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect(runner.tray['state'], 'off');
    expect(runner.tray['header'], 'Отключено');
    expect(runner.tray['mode'], 'Режим: VPN');
    expect(runner.tray['toggle'], 'Подключить');
    await runner.send('trayAction', 'toggle');
    await tester.pump();
    await tester.pump();
    expect(daemon.connectModes, [ConnectMode.vpn]);
  });

  test('a system without the runner\'s channel: no tray, nothing thrown', () async {
    final desktop = DesktopIntegration(channel: const MethodChannel('niko/none'));
    await desktop.updateTray(
      const TrayView(
        state: TrayState.off,
        tooltip: '',
        header: '',
        mode: '',
        toggle: '',
        toggleEnabled: false,
        show: '',
        quit: '',
      ),
    );
    await desktop.notify(title: 'Niko', body: 'Disconnected');
    await desktop.setCloseToTray(true);
    expect(desktop.trayAvailable.value, isFalse);
    desktop.dispose();
  });

  test('the window\'s settings keep the close button\'s choice and the notifications', () async {
    final folder = await Directory.systemTemp.createTemp('niko-tray-settings-');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/window.json');
    final fresh = await WindowSettings.load(file);
    expect((fresh.closeToTray, fresh.notifications), (false, true));
    fresh
      ..closeToTray = true
      ..notifications = false;
    await fresh.save();
    final again = await WindowSettings.load(file);
    expect((again.closeToTray, again.notifications), (true, false));
  });

  group('autostart on Linux', () {
    late Directory home;
    late List<List<String>> ran;

    Future<ProcessResult> run(String executable, List<String> arguments) async {
      ran.add([executable, ...arguments]);
      return Process.run(executable, arguments);
    }

    setUp(() async {
      home = await Directory.systemTemp.createTemp('niko-autostart-');
      ran = [];
    });
    tearDown(() => home.delete(recursive: true));

    test('writes the entry under XDG_CONFIG_HOME, 0644, and removes exactly it', () async {
      final config = '${home.path}/config';
      final backend = LinuxAutostart(environment: {'HOME': home.path, 'XDG_CONFIG_HOME': config}, run: run);
      final autostart = Autostart(backend: backend, executable: '/opt/niko/niko');
      final entry = File('$config/autostart/io.niko.niko_desktop.desktop');
      // another program's entry beside it stays
      final other = File('$config/autostart/other.desktop');
      await other.create(recursive: true);

      expect(await autostart.isEnabled(), isFalse);
      await autostart.setEnabled(true);
      expect(backend.entry!.path, entry.path);
      expect(
        await entry.readAsString(),
        [
          '[Desktop Entry]',
          'Type=Application',
          'Name=Niko',
          'Comment=Niko window',
          'Exec="/opt/niko/niko"',
          'Terminal=false',
          'X-GNOME-Autostart-enabled=true',
          '',
        ].join('\n'),
      );
      expect(entry.statSync().mode & 0x1ff, 0x1a4); // 0644
      expect(ran.single, [LinuxAutostart.chmodPath(), '0644', '--', '${entry.path}.new']);
      // the system's chmod by its path, never a name looked up
      expect(LinuxAutostart.chmodPath(), anyOf('/bin/chmod', '/usr/bin/chmod'));
      expect(File('${entry.path}.new').existsSync(), isFalse);
      expect(await autostart.isEnabled(), isTrue);

      await autostart.setEnabled(false);
      expect(entry.existsSync(), isFalse);
      expect(other.existsSync(), isTrue);
      expect(await autostart.isEnabled(), isFalse);
      // off twice: nothing to remove, nothing thrown
      await autostart.setEnabled(false);
    });

    test('~/.config where XDG_CONFIG_HOME is not an absolute path; none without a home', () {
      expect(
        LinuxAutostart(environment: {'HOME': '/home/user', 'XDG_CONFIG_HOME': 'relative'}).entry!.path,
        '/home/user/.config/autostart/io.niko.niko_desktop.desktop',
      );
      expect(LinuxAutostart(environment: const {}).entry, isNull);
    });

    test('an entry that is a link: off removes the link, not what it points to', () async {
      final config = '${home.path}/config';
      final target = File('${home.path}/elsewhere.desktop')..writeAsStringSync('[Desktop Entry]\nExec=x\n');
      await Directory('$config/autostart').create(recursive: true);
      final link = Link('$config/autostart/io.niko.niko_desktop.desktop')..createSync(target.path);
      final backend = LinuxAutostart(environment: {'XDG_CONFIG_HOME': config}, run: run);
      await backend.disable();
      expect(link.existsSync(), isFalse);
      expect(target.existsSync(), isTrue);

      // on over a link: the link is replaced by the entry, its target untouched
      link.createSync(target.path);
      await backend.enable('/opt/niko/niko');
      expect(FileSystemEntity.typeSync(link.path, followLinks: false), FileSystemEntityType.file);
      expect(target.readAsStringSync(), '[Desktop Entry]\nExec=x\n');
    });

    test('a path with spaces, quotes, \$, backquotes, backslashes and %: quoted as the specification says', () async {
      const path = r'/home/user/My Apps/ni"ko $HOME `id` back\slash 100%/niko';
      final exec = LinuxAutostart.desktopExec(path);
      expect(exec, r'"/home/user/My Apps/ni\\"ko \\$HOME \\`id\\` back\\\\slash 100%%/niko"');
      // read back as a desktop reads it, the path and nothing else
      expect(_desktopArgv(exec), [path]);

      final config = '${home.path}/config';
      final backend = LinuxAutostart(environment: {'XDG_CONFIG_HOME': config}, run: run);
      await backend.enable(path);
      final lines = (await backend.entry!.readAsString()).split('\n');
      expect(lines.where((line) => line.startsWith('Exec=')).single, 'Exec=$exec');
      expect(lines.length, 8);
    });

    test('a path that is not absolute or has a line break is refused, nothing written', () async {
      final config = '${home.path}/config';
      final backend = LinuxAutostart(environment: {'XDG_CONFIG_HOME': config}, run: run);
      for (final path in ['niko', './niko', '/opt/niko\nX-Evil=1/niko', '/opt/ni\x00ko', '/opt/ni\tko']) {
        await expectLater(backend.enable(path), throwsA(isA<AutostartPathError>()), reason: path);
      }
      expect(Directory('$config/autostart').existsSync(), isFalse);
      expect(ran, isEmpty);
    });
  }, skip: Platform.isLinux ? false : 'the XDG entry, its mode and chmod are of Linux alone');

  group('autostart on Windows', () {
    late List<List<String>> ran;
    late int queryExit;

    Future<ProcessResult> run(String executable, List<String> arguments) async {
      ran.add([executable, ...arguments]);
      final exit = arguments.first == 'query' ? queryExit : 0;
      return ProcessResult(0, exit, '', '');
    }

    setUp(() {
      ran = [];
      queryExit = 1;
    });

    test('the Run value of this user, the path in quotes; off deletes that value only', () async {
      final autostart = Autostart(
        backend: WindowsAutostart(environment: const {'SystemRoot': r'D:\WINDOWS'}, run: run),
        executable: r'C:\Program Files\Niko\niko.exe',
      );
      expect(await autostart.isEnabled(), isFalse);
      await autostart.setEnabled(true);
      expect(ran.last, [
        r'D:\WINDOWS\System32\reg.exe',
        'add',
        r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run',
        '/v',
        'Niko',
        '/t',
        'REG_SZ',
        '/d',
        r'"C:\Program Files\Niko\niko.exe"',
        '/f',
      ]);
      queryExit = 0;
      expect(await autostart.isEnabled(), isTrue);
      await autostart.setEnabled(false);
      expect(ran.last, [
        r'D:\WINDOWS\System32\reg.exe',
        'delete',
        r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run',
        '/v',
        'Niko',
        '/f',
      ]);
      // never the machine's key, and always System32's reg.exe, never one found by its name
      for (final call in ran) {
        expect(call.first, r'D:\WINDOWS\System32\reg.exe');
        expect(call.join(' '), isNot(contains('HKLM')));
        expect(call.join(' '), isNot(contains('HKEY_LOCAL_MACHINE')));
      }
    });

    test('reg.exe is System32\'s by its full path; a SystemRoot that is not a drive\'s path is not taken', () {
      String reg(Map<String, String> environment) => WindowsAutostart(environment: environment, run: run).reg;
      expect(reg({'SystemRoot': r'C:\Windows'}), r'C:\Windows\System32\reg.exe');
      expect(reg({'SystemRoot': r'E:\Win\'}), r'E:\Win\System32\reg.exe');
      for (final root in [
        '',
        r'Windows',
        r'.\evil',
        r'\\server\share',
        r'C:\Win"dows',
        r'C:\%TEMP%',
        'C:\\Windows\r\nX',
      ]) {
        expect(reg({'SystemRoot': root}), r'C:\Windows\System32\reg.exe', reason: root);
      }
      expect(reg(const {}), r'C:\Windows\System32\reg.exe');
    });

    test('off with no value: nothing deleted', () async {
      await WindowsAutostart(environment: const {'SystemRoot': r'D:\WINDOWS'}, run: run).disable();
      expect(ran.map((call) => call[1]), ['query']);
    });

    test('a path with a quote, a percent sign, a line break, or not absolute is refused', () async {
      final backend = WindowsAutostart(environment: const {'SystemRoot': r'D:\WINDOWS'}, run: run);
      for (final path in [
        r'C:\Niko\ni"ko.exe',
        r'C:\Users\%USERNAME%\niko.exe',
        'C:\\Niko\\niko.exe\r\nC:\\other.exe',
        r'niko.exe',
        r'Niko\niko.exe',
        r'C:\Niko\niko.bat',
      ]) {
        await expectLater(backend.enable(path), throwsA(isA<AutostartPathError>()), reason: path);
      }
      expect(ran, isEmpty);
      expect(WindowsAutostart.runValue(r'\\server\share\Niko\niko.exe'), r'"\\server\share\Niko\niko.exe"');
    });
  });

  group('the settings\' rows of the window', () {
    Future<void> show(WidgetTester tester, {required Autostart? autostart, bool? tray, WindowSettings? window}) async {
      tester.view.physicalSize = const Size(1040, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: NikoTheme(
              colors: NikoTheme.forBrightness(Brightness.light),
              child: SettingsScreen(
                values: MemorySettingValues(),
                window: window,
                strings: NikoStrings.of(const Locale('ru')),
                notice: (NikoStrings.of(const Locale('ru')).storeNoLink, ''),
                autostart: autostart,
                trayAvailable: tray,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    NikoSwitchRow row(WidgetTester tester, String title) =>
        tester.widget<NikoSwitchRow>(find.byWidgetPredicate((w) => w is NikoSwitchRow && w.title == title));

    testWidgets('none without the runner and a backend (tests, another system)', (tester) async {
      await show(tester, autostart: null);
      expect(find.text('Запускать вместе с системой'), findsNothing);
      expect(find.text('Закрывать в трей'), findsNothing);
    });

    testWidgets('«Запускать вместе с системой» turns the backend on and off', (tester) async {
      final backend = _MemoryAutostart();
      await show(
        tester,
        autostart: Autostart(backend: backend, executable: '/opt/niko/niko'),
        tray: true,
      );
      expect(row(tester, 'Запускать вместе с системой').on, isFalse);
      await tester.tap(find.text('Запускать вместе с системой'));
      await tester.pump();
      await tester.pump();
      expect(backend.enabled, '/opt/niko/niko');
      expect(row(tester, 'Запускать вместе с системой').on, isTrue);
      await tester.tap(find.text('Запускать вместе с системой'));
      await tester.pump();
      await tester.pump();
      expect(backend.enabled, isNull);

      // a change the system refused: said under the switch, which shows what the system has
      backend.refuse = true;
      await tester.tap(find.text('Запускать вместе с системой'));
      await tester.pump();
      await tester.pump();
      expect(row(tester, 'Запускать вместе с системой').on, isFalse);
      expect(find.text('Автозапуск не изменён'), findsOneWidget);
    });

    testWidgets('close to the tray: a switch where the tray is there, off and said why where not', (tester) async {
      final window = WindowSettings.memory(closeToTray: true);
      await show(tester, autostart: null, tray: false, window: window);
      final none = row(tester, 'Закрывать в трей');
      expect((none.on, none.enabled), (false, false));
      expect(find.text('Трея нет: крестик закрывает окно'), findsOneWidget);

      await show(tester, autostart: null, tray: true, window: window);
      expect(row(tester, 'Закрывать в трей').on, isTrue);
      await tester.tap(find.text('Закрывать в трей'));
      await tester.pump();
      expect(window.closeToTray, isFalse);
      await tester.tap(find.text('Уведомления о подключении'));
      await tester.pump();
      expect(window.notifications, isFalse);
    });
  });
}

/// An autostart backend in memory: what it was asked to start, and whether it refuses.
class _MemoryAutostart implements AutostartBackend {
  String? enabled;
  bool refuse = false;

  @override
  Future<bool> isEnabled() async => enabled != null;

  @override
  Future<void> enable(String executable) async {
    if (refuse) throw const FileSystemException('refused');
    enabled = executable;
  }

  @override
  Future<void> disable() async {
    if (refuse) throw const FileSystemException('refused');
    enabled = null;
  }
}

/// An `Exec` value split as the Desktop Entry Specification says: the string value's escapes first (`\\`, `\s`, `\n`,
/// `\t`, `\r`), then `%%`, then the arguments, quoted ones with `\"`, `` \` ``, `\$` and `\\` in them.
List<String> _desktopArgv(String value) {
  final unescaped = StringBuffer();
  for (var i = 0; i < value.length; i++) {
    final c = value[i];
    if (c == r'\' && i + 1 < value.length) {
      final next = value[++i];
      unescaped.write(switch (next) {
        's' => ' ',
        'n' => '\n',
        't' => '\t',
        'r' => '\r',
        r'\' => r'\',
        _ => throw FormatException('invalid escape \\$next'),
      });
    } else {
      unescaped.write(c);
    }
  }
  final line = unescaped.toString().replaceAll('%%', '%');
  final argv = <String>[];
  var i = 0;
  while (i < line.length) {
    if (line[i] == ' ') {
      i++;
      continue;
    }
    final arg = StringBuffer();
    if (line[i] == '"') {
      i++;
      while (line[i] != '"') {
        if (line[i] == r'\' && r'"`$\'.contains(line[i + 1])) i++;
        arg.write(line[i++]);
      }
      i++;
    } else {
      while (i < line.length && line[i] != ' ') {
        arg.write(line[i++]);
      }
    }
    argv.add(arg.toString());
  }
  return argv;
}
