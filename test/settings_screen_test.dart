import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/l10n/strings.dart';
import 'package:niko_desktop/platform/config_backup.dart';
import 'package:niko_desktop/platform/desktop_integration.dart';
import 'package:niko_desktop/platform/link_handler.dart';
import 'package:niko_desktop/settings/lan_password.dart';
import 'package:niko_desktop/settings/setting_values.dart';
import 'package:niko_desktop/settings/settings_screen.dart';
import 'package:niko_desktop/state/window_settings.dart';
import 'package:niko_desktop/theme/niko_theme.dart';
import 'package:niko_desktop/ui/controls.dart';
import 'package:niko_desktop/ui/dialog.dart';
import 'package:niko_desktop/ui/fields.dart';

import 'fonts.dart';
import 'main_screen_test.dart' show MemoryDaemon;

/// Настройки (SettingsScreen, B-Settings), made by hand on the settings components: its picture in both themes with a
/// computer's defaults, and what its rows and dialogs do with the values; the daemon behind them is
/// main_screen_test's.
void main() {
  setUpAll(loadFonts);

  MemorySettingValues defaults() => MemorySettingValues(flags: _defaultFlags, texts: _defaultTexts);

  Widget frame(Brightness brightness, Widget child) => MediaQuery(
        data: const MediaQueryData(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: NikoTheme(colors: NikoTheme.forBrightness(brightness), child: child),
        ),
      );

  Future<void> show(
    WidgetTester tester,
    SettingValues values, {
    WindowSettings? window,
    ValueChanged<String>? onLanguage,
    String coreVersion = '',
    String nikoVersion = '',
    (String, String)? notice,
    Brightness brightness = Brightness.light,
    Size size = const Size(1040, 2240),
    String locale = 'ru',
    String Function()? newPassword,
    ConfigBackup? backup,
    DesktopIntegration? pickers,
    LinkHandler? links,
    bool mesh = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      frame(
        brightness,
        SettingsScreen(
          values: values,
          window: window,
          onLanguage: onLanguage,
          coreVersion: coreVersion,
          nikoVersion: nikoVersion,
          notice: notice,
          strings: NikoStrings.of(Locale(locale)),
          newPassword: newPassword ?? newLanPassword,
          backup: backup,
          pickers: pickers,
          links: links,
          hasMesh: mesh,
        ),
      ),
    );
  }

  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name}: the picture', (tester) async {
      await show(tester, defaults(), brightness: brightness);
      expect(tester.takeException(), isNull);
      // compared on Linux, where they were made: text is drawn a little differently elsewhere
      if (Platform.isLinux) {
        await expectLater(find.byType(SettingsScreen), matchesGoldenFile('goldens/settings_${brightness.name}.png'));
      }
    });
  }

  testWidgets('the rows: the values shown, a switch and a choice changed', (tester) async {
    final values = defaults();
    await show(tester, values);
    expect(find.text('2080'), findsOneWidget);
    expect(find.text('cloudflare-dns.com +1'), findsOneWidget, reason: 'the first server\'s host, and one after it');
    expect(find.text('не заданы'), findsOneWidget);
    expect(find.text('Авто'), findsOneWidget, reason: 'every domain strategy the core\'s own');
    // what the window has not yet is not shown
    for (final missing in ['Узлы raycontrol', 'naive', 'Yggdrasil', 'Резервная копия', 'Clash API']) {
      expect(find.text(missing), findsNothing, reason: missing);
    }

    await tester.tap(find.text('Пускать из локальной сети'));
    await tester.pump();
    expect(values.flag('allowAccess'), isTrue);
    // a port open to the network always asks for a login: the password made with the switch (D-SET-27)
    expect(values.text('mixedPassword'), hasLength(lanPasswordLength));
    await tester.tap(find.text('Сниффинг'));
    await tester.pump();
    expect(values.flag('trafficSniffing'), isFalse);
    await tester.tap(find.text('Сначала'));
    await tester.pump();
    expect(values.text('ipv6Mode'), '2');
    await tester.tap(find.text('VPN'));
    await tester.pump();
    expect(values.text('serviceMode'), 'vpn');
    await tester.ensureVisible(find.text('debug'));
    await tester.pump();
    await tester.tap(find.text('debug'));
    await tester.pump();
    expect(values.text('logLevel'), '3');
  });

  testWidgets('a value row\'s dialog: typed, saved, closed; Отмена and Escape keep the value', (tester) async {
    final values = defaults();
    await show(tester, values);
    await tester.tap(find.text('Порт'));
    await tester.pump();
    expect(find.text('Сохранить'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '2a081');
    await tester.tap(find.text('Сохранить'));
    await tester.pump();
    expect(values.text('mixedPort'), '2081', reason: 'digits only');
    expect(find.text('Сохранить'), findsNothing);
    expect(find.text('2081'), findsOneWidget);

    // the field is ready to type in, and Enter there saves
    await tester.tap(find.text('Порт'));
    await tester.pump();
    await tester.pump();
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasPrimaryFocus, isTrue);
    await tester.enterText(find.byType(EditableText), '2082');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(values.text('mixedPort'), '2082');
    expect(find.text('Сохранить'), findsNothing);

    await tester.tap(find.text('MTU'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '1500');
    await tester.tap(find.text('Отмена'));
    await tester.pump();
    expect(values.text('mtu'), '9000');
    await tester.tap(find.text('MTU'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '1500');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text('Сохранить'), findsNothing);
    expect(values.text('mtu'), '9000');

    // the login: both fields at once, the password in dots; the row says the user
    await tester.tap(find.text('Пользователь и пароль'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText).at(0), 'niko');
    await tester.enterText(find.byType(EditableText).at(1), 'aaaa1111');
    expect(tester.widget<EditableText>(find.byType(EditableText).at(1)).obscureText, isTrue);
    await tester.tap(find.text('Сохранить'));
    await tester.pump();
    expect((values.text('mixedUsername'), values.text('mixedPassword')), ('niko', 'aaaa1111'));
    expect(find.text('niko'), findsOneWidget);

    // the domain strategies: three choices in one dialog
    await tester.tap(find.text('Стратегия доменов'));
    await tester.pump();
    await tester.tap(find.text('Только IPv4').first);
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await tester.pump();
    expect(values.text('domainStrategyForRemote'), 'ipv4_only');
    expect(values.text('domainStrategyForDirect'), 'auto');
    expect(find.text('разные'), findsOneWidget);
  });

  // «Пускать из локальной сети» (D-SET-27): the port open beyond 127.0.0.1 always asks for a login; with no password
  // the only user is the daemon's own, which no other device knows, so the window makes a password as the phone does
  group('the LAN\'s access and its login (D-SET-27, arngory/niko#247)', () {
    // a password the test knows, which no log line or error may hold
    const made = 'test-password-16';

    Future<void> turnOn(WidgetTester tester) async {
      await tester.tap(find.text('Пускать из локальной сети'));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('on with no password: one write carries the switch and a password; the login is shown', (tester) async {
      final values = _Recording(flags: _defaultFlags, texts: _defaultTexts);
      await show(tester, values, newPassword: () => made);
      expect(find.text('Только с пользователем и паролем'), findsNothing, reason: 'off: nothing under the switch');
      expect(find.text('Пароль'), findsNothing);

      await turnOn(tester);
      // ONE UpdateSettings: no moment with the access on and no user's login
      expect(values.saves, [
        {'flags': {'allowAccess': true}, 'texts': {'mixedPassword': made}},
      ]);
      expect(values.flagSets, isEmpty, reason: 'the switch alone is never written');
      expect(values.flag('allowAccess'), isTrue);
      expect(values.text('mixedPassword'), made);
      expect(find.text('Только с пользователем и паролем'), findsOneWidget);
      // the user (the daemon's default where none is set) and the password, which the user can copy
      expect(find.text('Пользователь'), findsOneWidget);
      expect(find.text('user'), findsOneWidget);
      expect(find.text('Пароль'), findsOneWidget);
      expect(find.text(made), findsOneWidget, reason: 'made here: shown, to give to the other devices');
      expect(tester.takeException(), isNull);

      // a press copies it, and says so for a moment (fake time)
      String? clipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await tester.tap(find.text(made));
      await tester.pump();
      expect(clipboard, made);
      expect(find.text('Скопировано'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Скопировано'), findsNothing);
      await tester.tap(find.text('user'));
      await tester.pump();
      expect(clipboard, 'user');
      await tester.pump(const Duration(seconds: 4));

      // off again: the login goes from under the switch, the password stays (as on the phone)
      await tester.tap(find.text('Пускать из локальной сети'));
      await tester.pump();
      expect(values.flag('allowAccess'), isFalse);
      expect(find.text('Пароль'), findsNothing);
      expect(values.text('mixedPassword'), made);
      expect(values.saves, hasLength(1));
    });

    testWidgets('on with a password of the user\'s: only the switch is written, the password kept and in dots', (tester) async {
      final values = _Recording(flags: _defaultFlags, texts: {..._defaultTexts, 'mixedPassword': 'aaaa1111', 'mixedUsername': 'niko'});
      await show(tester, values, newPassword: () => made);
      await turnOn(tester);
      expect(values.saves, isEmpty);
      expect(values.flagSets, [('allowAccess', true)]);
      expect(values.text('mixedPassword'), 'aaaa1111');
      // the user as set; the password not in the clear unless it was made here
      expect(find.text('niko'), findsWidgets);
      expect(find.textContaining('aaaa1111'), findsNothing);
      expect(find.text('••••••••'), findsOneWidget);
    });

    testWidgets('already on with no password (restored, or from before): made as the screen is shown, once', (tester) async {
      final values = _Recording(flags: {..._defaultFlags, 'allowAccess': true}, texts: _defaultTexts);
      var asked = 0;
      await show(tester, values, newPassword: () => '$made${++asked}');
      await tester.pump();
      await tester.pump();
      expect(values.saves, [
        {'flags': <String, Object>{}, 'texts': {'mixedPassword': '${made}1'}},
      ]);
      expect(asked, 1);
      expect(find.text('${made}1'), findsOneWidget);
      // rebuilt again and again: nothing more is made
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(values.saves, hasLength(1));
    });

    testWidgets('already on with a password: nothing is made', (tester) async {
      final values = _Recording(flags: {..._defaultFlags, 'allowAccess': true}, texts: {..._defaultTexts, 'mixedPassword': 'bbbb2222'});
      await show(tester, values, newPassword: () => made);
      await tester.pump();
      await tester.pump();
      expect(values.saves, isEmpty);
      expect(find.text('Пароль'), findsOneWidget);
      expect(find.textContaining('bbbb2222'), findsNothing, reason: 'in dots, until asked to copy');
    });

    testWidgets('a password cleared with the access on is made again; a refusal is said and not tried at every frame', (
      tester,
    ) async {
      final values = _Recording(flags: _defaultFlags, texts: _defaultTexts)..refuse = 'invalid: mixedPassword: $made is not kept';
      final log = <String>[];
      final previous = debugPrint;
      debugPrint = (message, {wrapWidth}) => log.add(message ?? '');
      addTearDown(() => debugPrint = previous);
      await show(tester, values, newPassword: () => made);
      await turnOn(tester);
      expect(values.saves, hasLength(1));
      expect(values.flag('allowAccess'), isFalse, reason: 'refused: nothing changed');
      expect(find.text('Не сохранено'), findsOneWidget);
      // the daemon's words, never with the password
      expect(find.textContaining('invalid: mixedPassword: … is not kept'), findsOneWidget);
      expect(find.textContaining(made), findsNothing);
      expect(log.where((line) => line.contains(made)), isEmpty);

      // the access on from the daemon, no password, and the daemon refuses the one made: once, not at every frame
      values.external('allowAccess', true);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(values.saves, hasLength(2));
      // the access turned off from elsewhere: tried afresh when it is on again
      values.external('allowAccess', false);
      await tester.pump();
      await tester.pump();
      values.external('allowAccess', true);
      await tester.pump();
      await tester.pump();
      expect(values.saves, hasLength(3));
      expect(find.textContaining(made), findsNothing);
    });

    testWidgets('the password stays in dots in its dialog; no log line holds it', (tester) async {
      final log = <String>[];
      final previous = debugPrint;
      debugPrint = (message, {wrapWidth}) => log.add(message ?? '');
      addTearDown(() => debugPrint = previous);
      final values = _Recording(flags: _defaultFlags, texts: _defaultTexts);
      await runZoned(
        () async {
          await show(tester, values, newPassword: () => made);
          await turnOn(tester);
          await tester.tap(find.text('Пользователь и пароль'));
          await tester.pump();
          final fields = find.byType(EditableText);
          expect(tester.widget<EditableText>(fields.at(1)).obscureText, isTrue);
          expect(tester.widget<EditableText>(fields.at(1)).controller.text, made);
        },
        zoneSpecification: ZoneSpecification(print: (self, parent, zone, line) => log.add(line)),
      );
      expect(log.where((line) => line.contains(made)), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('English', (tester) async {
      final values = _Recording(flags: _defaultFlags, texts: _defaultTexts);
      await show(tester, values, newPassword: () => made, locale: 'en');
      await tester.tap(find.text('Let the LAN in'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Only with the user and the password'), findsOneWidget);
      expect(find.text('User'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
    });

    test('the generated password: 16 characters of the phone\'s alphabet, from the secure generator', () {
      // the phone's: a to z but l, A to Z but I and O, 2 to 9, in that order
      expect(lanPasswordAlphabet.substring(0, 11), 'abcdefghijk');
      expect(lanPasswordAlphabet.substring(11, 25), 'mnopqrstuvwxyz');
      expect(lanPasswordAlphabet.substring(25, 33), 'ABCDEFGH');
      expect(lanPasswordAlphabet.substring(33, 38), 'JKLMN');
      expect(lanPasswordAlphabet.substring(38, 49), 'PQRSTUVWXYZ');
      expect(lanPasswordAlphabet.substring(49), '23456789');
      expect(lanPasswordAlphabet.length, 57);
      for (final alike in ['l', 'I', 'O', '0', '1']) {
        expect(lanPasswordAlphabet.contains(alike), isFalse, reason: alike);
      }
      final seen = <String>{};
      for (var i = 0; i < 200; i++) {
        final password = newLanPassword();
        expect(password, hasLength(16));
        expect(password.split('').every(lanPasswordAlphabet.contains), isTrue, reason: password);
        seen.add(password);
      }
      expect(seen.length, 200, reason: 'a new one each time');
      // every character is a draw of the generator over the whole alphabet
      final random = _CountingRandom();
      expect(newLanPassword(random), hasLength(16));
      expect(random.asked, List.filled(16, 57));
      expect(newLanPassword(_CountingRandom(first: 0)), startsWith('a'));
      expect(newLanPassword(_CountingRandom(first: 56)), startsWith('9'));
    });
  });

  testWidgets('the programs through Niko (D-RULES-06): the choice, and the list a line each', (tester) async {
    final values = defaults();
    await show(tester, values);
    expect(find.text('не выбраны'), findsOneWidget);
    await tester.tap(find.text('Кроме выбранных'));
    await tester.pump();
    expect(values.text('programsMode'), '2');
    await tester.tap(find.text('Выбранные программы'));
    await tester.pump();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect((field.maxLines, field.keyboardType), (6, TextInputType.multiline));
    await tester.enterText(find.byType(EditableText), 'firefox.exe\nC:\\Tools\\curl.exe\n\n firefox.exe \nTelegram.exe');
    await tester.tap(find.text('Сохранить'));
    await tester.pump();
    expect(values.text('programs'), 'firefox.exe\nC:\\Tools\\curl.exe\n\n firefox.exe \nTelegram.exe');
    // each program once, an empty line none
    expect(find.text('3 программы'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('the programs counted in words', () {
    final ru = NikoStrings.of(const Locale('ru')), en = NikoStrings.of(const Locale('en'));
    expect([for (final n in [1, 2, 5, 11, 12, 21, 22, 25, 111]) ru.programsCount(n)], [
      '1 программа', '2 программы', '5 программ', '11 программ', '12 программ', '21 программа', '22 программы',
      '25 программ', '111 программ',
    ]);
    expect((en.programsCount(1), en.programsCount(3)), ('1 program', '3 programs'));
  });

  testWidgets('a value the store refuses: said in the dialog, which stays open', (tester) async {
    final values = _Refusing();
    await show(tester, values);
    await tester.tap(find.text('Удалённый DNS'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), 'ftp://dns.example');
    await tester.tap(find.text('Сохранить'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Не сохранено'), findsOneWidget);
    expect(find.text('invalid: remoteDns: Unsupported DNS transport: ftp'), findsOneWidget);
    expect(find.text('Сохранить'), findsOneWidget);
    expect(values.text('remoteDns'), _defaultTexts['remoteDns']);
    if (Platform.isLinux) {
      await expectLater(find.byType(SettingsScreen), matchesGoldenFile('goldens/settings_refused_light.png'));
    }
  });

  testWidgets('the menu: a section pressed comes into view, and is the one marked', (tester) async {
    await show(tester, defaults(), size: const Size(1040, 640));
    expect(find.text('Уровень журнала').hitTestable(), findsNothing);
    await tester.tap(find.text('Журнал'));
    await tester.pumpAndSettle();
    expect(find.text('Уровень журнала').hitTestable(), findsOneWidget);
    FontWeight? weight(String item) => tester.widget<Text>(find.text(item)).style?.fontWeight;
    expect((weight('Журнал'), weight('Общие')), (FontWeight.w600, FontWeight.w400));
  });

  testWidgets('the phone\'s settings the window lacked: DNS routing, rule sets, ping through the node, DPI, forwards',
      (tester) async {
    final values = defaults();
    values.setText('ruleSetUpdateHours', '24');
    values.setText('forwards', 'tcp:8080=10.0.0.5:80\n\nudp:5353=1.1.1.1:53');
    await show(tester, values);
    expect(find.text('раз в 24 ч'), findsOneWidget);
    expect(find.text('строк: 2'), findsOneWidget, reason: 'the empty line not counted');
    for (final (title, key) in [('DNS-маршрутизация', 'enableDnsRouting'), ('ping через узел', 'icmpThroughNode')]) {
      await tester.ensureVisible(find.text(title));
      await tester.pump();
      await tester.tap(find.text(title));
      await tester.pump();
      expect(values.flag(key), isTrue, reason: key);
    }
    // the strategy and the string show only with their mode
    expect(find.text('Стратегия'), findsNothing);
    expect(find.text('Строка ByeDPI'), findsNothing);
    await tester.ensureVisible(find.text('Готовая'));
    await tester.pump();
    await tester.tap(find.text('Готовая'));
    await tester.pump();
    expect(values.text('dpiDirect'), '1');
    expect(find.text('Стратегия'), findsOneWidget);
    await tester.ensureVisible(find.text('Разрез у SNI'));
    await tester.pump();
    await tester.tap(find.text('Разрез у SNI'));
    await tester.pump();
    expect(values.text('dpiDirectPreset'), 'split_sni');
    await tester.tap(find.text('Своя'));
    await tester.pump();
    expect(find.text('Стратегия'), findsNothing);
    expect(find.text('Строка ByeDPI'), findsOneWidget);
    expect(find.text('не задана'), findsOneWidget);
  });

  testWidgets("the user's own mesh node: its rows with it on, its address copied", (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final values = defaults();
    await show(tester, values);
    expect(find.text('Свой узел Yggdrasil'), findsNothing, reason: 'a daemon before API 27');
    await show(tester, values, mesh: true);
    expect(find.text('Порты, открытые всей сети'), findsNothing);
    await tester.ensureVisible(find.text('Свой узел Yggdrasil'));
    await tester.pump();
    await tester.tap(find.text('Свой узел Yggdrasil'));
    await tester.pump();
    expect(values.flag('yggdrasilEnabled'), isTrue);
    expect(find.text('нет'), findsNWidgets(3), reason: 'no forwards, no peers and no port');
    values
      ..setText('yggdrasilPeers', 'tls://192.0.2.1:443\n# off\n\nquic://peer.example:443')
      ..setText('yggdrasilInboundPorts', '22')
      ..setText('yggdrasilAddress', '201:4444::4');
    await tester.pump();
    expect(find.text('строк: 2'), findsOneWidget);
    expect(find.text('нет'), findsOneWidget);
    await tester.ensureVisible(find.text('Адрес в сети'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('201:4444::4'));
    await tester.pump();
    expect(copied, '201:4444::4');
    if (Platform.isLinux) {
      await expectLater(find.byType(SettingsScreen), matchesGoldenFile('goldens/settings_mesh_light.png'));
    }
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('narrow: no menu, nothing overflows; English', (tester) async {
    await show(tester, defaults(), size: const Size(560, 900), locale: 'en');
    expect(tester.takeException(), isNull);
    expect(find.text('Inbound for other programs'.toUpperCase()), findsOneWidget);
    expect(find.text('Experiments'), findsNothing, reason: 'the menu is for a wide window');
    // theme, mode, TUN, IPv6, programs, DPI bypass, log level
    expect(find.byType(NikoChoiceRow<String>), findsNWidgets(7));
  });

  testWidgets('theme and language rows stay available without daemon; language dialog notifies callback', (tester) async {
    final window = WindowSettings.memory();
    String? notified;
    await show(
      tester,
      defaults(),
      window: window,
      onLanguage: (lang) => notified = lang,
      notice: ('Нет связи со службой', ''),
      size: const Size(1040, 720),
    );
    expect(find.text('Тема'), findsOneWidget);
    expect(find.text('Язык'), findsOneWidget);
    expect(find.text('Нет связи со службой'), findsOneWidget);
    expect(find.text('Порт'), findsNothing);
    // sidebar menu stays visible
    expect(find.bySemanticsLabel('Разделы настроек'), findsOneWidget);

    await tester.tap(find.text('Тёмная'));
    await tester.pump();
    expect(window.theme, 'dark');

    await tester.tap(find.text('Язык'));
    await tester.pump();
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Русский'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await tester.pump();
    expect(window.language, 'en');
    expect(notified, 'en');
  });

  testWidgets('Enter in a dialog of several fields goes to the next one, and saves from the last', (tester) async {
    final values = defaults();
    await show(tester, values);
    await tester.tap(find.text('Пользователь и пароль'));
    await tester.pump();
    await tester.pump();
    final fields = find.byType(EditableText);
    expect(fields, findsNWidgets(2));
    expect(tester.widget<EditableText>(fields.first).focusNode.hasPrimaryFocus, isTrue);
    await tester.enterText(fields.first, 'me');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(tester.widget<EditableText>(fields.last).focusNode.hasPrimaryFocus, isTrue);
    expect(find.text('Сохранить'), findsOneWidget, reason: 'not saved with no password');
    await tester.enterText(fields.last, 'secret');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text('Сохранить'), findsNothing);
    expect(values.text('mixedUsername'), 'me');
  });

  testWidgets('Enter in a dialog\'s search sends nothing, nor where no button is shown', (tester) async {
    var saved = 0;
    Future<void> put(Widget body, {String? label = 'OK'}) => tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: NikoTheme(
              colors: NikoColors.light,
              child: Overlay(initialEntries: [
                OverlayEntry(
                  builder: (_) => NikoDialog(
                      key: UniqueKey(), title: 't', body: body, cancelLabel: 'no', saveLabel: label, onClose: () {}, onSave: () => saved++),
                ),
              ], key: UniqueKey()),
            ),
          ),
        ));
    Future<void> enter() async {
      await tester.pump();
      await tester.tap(find.byType(EditableText));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
    }

    await put(NikoSearchField(label: 'find', onChanged: (_) {}));
    await enter();
    expect(saved, 0);
    await put(NikoField(label: 'f', value: '', onChanged: (_) {}), label: null);
    await enter();
    expect(saved, 0);
    await put(NikoField(label: 'f', value: '', onChanged: (_) {}));
    await enter();
    expect(saved, 1);
  });

  testWidgets('dialog traps Tab focus inside itself and restores focus on close', (tester) async {
    await show(tester, defaults());
    // focus the Port link row before opening it with Enter
    final portRow = find.ancestor(of: find.text('Порт'), matching: find.byType(Focus)).first;
    final portNode = tester.widget<Focus>(portRow).focusNode ?? Focus.of(tester.element(find.text('Порт')));
    portNode.requestFocus();
    await tester.pump();
    expect(portNode.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.byType(NikoDialog), findsOneWidget);

    // the dialog's own scope, as what is inside it sees it: from the dialog's element it would be the window's
    final dialogScope = FocusScope.of(
      tester.element(find.descendant(of: find.byType(NikoDialog), matching: find.text('Отмена'))),
    );
    for (var i = 0; i < 12; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final current = FocusManager.instance.primaryFocus;
      expect(current, isNotNull);
      expect(current!.enclosingScope, dialogScope, reason: 'Tab #$i escaped the dialog');
    }

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump();
    expect(find.byType(NikoDialog), findsNothing);
    expect(portNode.hasFocus, isTrue, reason: 'focus returns to the row that opened the dialog');
  });

  testWidgets('about section shows window version, signing key, and connected daemon versions (D-SET-12)', (
    tester,
  ) async {
    await show(
      tester,
      defaults(),
      coreVersion: '1.14.4-niko',
      nikoVersion: '1.58.0',
      notice: ('Нет связи со службой', ''),
      size: const Size(1040, 720),
    );
    expect(find.text('Niko 0.2.1'), findsOneWidget);
    expect(find.text('sing-box 1.14.4-niko'), findsOneWidget);
    expect(find.text('nikod 1.58.0'), findsOneWidget);
    expect(find.text('minisign 0DCF3D8664BAC261'), findsOneWidget);
    if (Platform.isLinux) {
      await expectLater(find.byType(SettingsScreen), matchesGoldenFile('goldens/settings_about_light.png'));
    }

    // without daemon versions, sing-box/nikod lines are omitted while window version and signing key remain
    await show(tester, defaults(), notice: ('Нет связи со службой', ''), size: const Size(1040, 720));
    expect(find.text('Niko 0.2.1'), findsOneWidget);
    expect(find.textContaining('sing-box'), findsNothing);
    expect(find.textContaining('nikod'), findsNothing);
    expect(find.text('minisign 0DCF3D8664BAC261'), findsOneWidget);
  });

  testWidgets('«Открывать ссылки Niko в этом окне»: only with a handler; on and off by the switch', (tester) async {
    await show(tester, defaults());
    expect(find.text('Открывать ссылки Niko в этом окне'), findsNothing);

    final backend = _MemoryLinks();
    await show(tester, defaults(), links: LinkHandler(backend: backend, executable: '/opt/niko/niko'));
    NikoSwitchRow row() => tester.widget<NikoSwitchRow>(
        find.byWidgetPredicate((w) => w is NikoSwitchRow && w.title == 'Открывать ссылки Niko в этом окне'));
    expect(row().on, isFalse);
    expect(backend.enabled, isNull, reason: 'nothing written until the user turns it on');
    await tester.tap(find.text('Открывать ссылки Niko в этом окне'));
    await tester.pump();
    await tester.pump();
    expect(backend.enabled, '/opt/niko/niko');
    expect(row().on, isTrue);
    await tester.tap(find.text('Открывать ссылки Niko в этом окне'));
    await tester.pump();
    await tester.pump();
    expect(backend.enabled, isNull);
    expect(row().on, isFalse);

    backend.refuse = true;
    await tester.tap(find.text('Открывать ссылки Niko в этом окне'));
    await tester.pump();
    await tester.pump();
    expect(row().on, isFalse);
    expect(find.text('Обработчик ссылок не изменён'), findsOneWidget);

    // schemes another program handles: left to it, said in one line under the switch
    backend
      ..refuse = false
      ..taken = ['sn'];
    await tester.tap(find.text('Открывать ссылки Niko в этом окне'));
    await tester.pump();
    await tester.pump();
    expect(row().on, isTrue);
    expect(find.text('Заняты другой программой, оставлены ей: sn'), findsOneWidget);
    await tester.tap(find.text('Открывать ссылки Niko в этом окне'));
    await tester.pump();
    await tester.pump();
    backend.taken = ['sn', 'rcinv1', 'rcinv2', 'rcinv3'];
    await tester.tap(find.text('Открывать ссылки Niko в этом окне'));
    await tester.pump();
    await tester.pump();
    expect(row().on, isFalse);
    expect(find.text('Заняты другой программой, оставлены ей: sn, rcinv1, rcinv2, rcinv3'), findsOneWidget);
  });

  group('Резервная копия', () {
    late Directory folder;
    late MemoryDaemon daemon;

    // the dialog's own text: the screen under it has rows of the same names
    Finder inDialog(String text) => find.descendant(of: find.byType(NikoDialog), matching: find.text(text));

    // real file work in the test's fake time: real time let pass until [done]
    Future<void> real(WidgetTester tester, bool Function() done) async {
      for (var i = 0; i < 150 && !done(); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
    }

    Future<void> prepare(WidgetTester tester) async {
      await tester.runAsync(() async => folder = await Directory.systemTemp.createTemp('niko-backup-'));
      addTearDown(() => folder.deleteSync(recursive: true));
      daemon = MemoryDaemon();
    }

    Future<void> write(WidgetTester tester, File file, Map<String, Object?> content) =>
        tester.runAsync(() => file.writeAsString(jsonEncode({'format': backupFormat, 'version': 1, ...content})));

    testWidgets('no section without a backup to make; the menu names it with one', (tester) async {
      await show(tester, defaults());
      expect(find.text('Резервная копия'), findsNothing);
      await prepare(tester);
      await show(tester, defaults(), backup: ConfigBackup(() => daemon, saveTo: () => folder));
      expect(find.text('Резервная копия'), findsOneWidget, reason: 'in the menu');
      expect(find.text('РЕЗЕРВНАЯ КОПИЯ'), findsOneWidget);
      expect(find.text('Сохранить в файл…'), findsOneWidget);
      expect(find.text('Загрузить из файла…'), findsOneWidget);
    });

    testWidgets('saved: the file\'s path and what it holds said under the section', (tester) async {
      await prepare(tester);
      daemon.profileRows = [
        const ProfileRow(id: 10, groupId: 1, order: 1, type: 'socks', name: 'SOCKS', address: '192.0.2.10:1080'),
      ];
      daemon.profileBeans[10] = '{"serverAddress":"192.0.2.10","password":"test-password"}';
      final backup = ConfigBackup(() => daemon, saveTo: () => folder, now: () => DateTime(2026, 12, 10, 9, 5, 7));
      await show(tester, defaults(), backup: backup);
      await tester.ensureVisible(find.text('Сохранить в файл…'));
      await tester.pump();
      await tester.runAsync(() async => tester.tap(find.text('Сохранить в файл…')));
      await real(tester, () => find.text('Резервная копия сохранена').evaluate().isNotEmpty);
      expect(find.text('Резервная копия сохранена'), findsOneWidget);
      expect(find.textContaining('niko-backup-20261210-090507.json'), findsOneWidget);
      expect(find.textContaining('Профили: 1'), findsOneWidget);
      expect(find.textContaining('test-password'), findsNothing);
    });

    testWidgets('loaded: the path checked, the preview with each setting and its value, applied once agreed',
        (tester) async {
      await prepare(tester);
      final file = File('${folder.path}/niko-backup.json');
      await write(tester, file, {
        'groups': [
          {'name': '', 'ungrouped': true},
          {'name': 'Работа'},
        ],
        'profiles': [
          {'groupIndex': 1, 'type': 'socks', 'beanJson': '{"password":"test-password"}'},
        ],
        'rules': [
          {'name': 'Прямо', 'domains': 'domain:ru', 'outbound': 'direct'},
        ],
        'settings': {
          'mtu': 1400,
          'remoteDns': 'https://dns.example.com/dns-query\nhttps://dns2.example.com/dns-query',
          'dpiDirectCustom': '--split 1 ' * 10,
          'dnsOptimisticCache': true,
          'allowAccess': true,
          'mixedPassword': '',
        },
      });
      await show(tester, defaults(), backup: ConfigBackup(() => daemon, saveTo: () => folder));
      await tester.ensureVisible(find.text('Загрузить из файла…'));
      await tester.pump();
      await tester.tap(find.text('Загрузить из файла…'));
      await tester.pump();
      expect(find.text('Путь к файлу'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '${folder.path}/none.json');
      await tester.tap(find.text('Проверить'));
      await real(tester, () => find.text('Такого файла нет').evaluate().isNotEmpty);
      expect(find.text('Такого файла нет'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), file.path);
      await tester.tap(find.text('Проверить'));
      await real(tester, () => find.text('Будет добавлено').evaluate().isNotEmpty);
      expect(find.text('Будет добавлено'), findsOneWidget);
      // each setting applied, by the screen's label, with its value from the file
      expect(inDialog('MTU'), findsOneWidget);
      expect(inDialog('1400'), findsOneWidget);
      expect(inDialog('Удалённый DNS'), findsOneWidget);
      expect(inDialog('https://dns.example.com/dns-query, https://dns2.example.com/dns-query'), findsOneWidget,
          reason: 'a list joined');
      expect(inDialog('dpiDirectCustom'), findsOneWidget, reason: 'no label of the screen\'s: its key');
      expect(inDialog('${'--split 1 ' * 7}--split 1…'), findsOneWidget, reason: 'cut at 80 characters');
      expect(inDialog('Оптимистичный кэш'), findsOneWidget);
      expect(inDialog('вкл.'), findsOneWidget);
      expect(find.text('Пропущено настроек не из списка переносимых: 2'), findsOneWidget);
      expect(find.text('В файле ключи и пароли профилей'), findsOneWidget);
      expect(find.textContaining('test-password'), findsNothing);
      expect(daemon.groupRows, hasLength(1), reason: 'nothing written before Добавить');
      expect(daemon.settingsChanged, isEmpty);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Добавить'));
      await real(tester, () => find.text('Резервная копия загружена').evaluate().isNotEmpty);
      expect(find.text('Будет добавлено'), findsNothing, reason: 'the dialog closed');
      expect(find.text('Резервная копия загружена'), findsOneWidget);
      expect(find.textContaining('Профили: 1'), findsOneWidget);
      expect(daemon.groupRows.map((g) => g.name), ['', 'Работа']);
      expect(daemon.ruleRows.single.outbound, RuleOutbound.direct);
      expect(daemon.settingsChanged, [
        {
          'mtu': 1400,
          'remoteDns': 'https://dns.example.com/dns-query\nhttps://dns2.example.com/dns-query',
          'dpiDirectCustom': '--split 1 ' * 10,
          'dnsOptimisticCache': true,
        },
      ]);
      expect(daemon.settingValues['allowAccess'], isFalse);
    });

    group('with the system\'s dialogs', () {
      const channel = MethodChannel('niko/window');
      late List<MethodCall> calls;
      // what the dialog chose; null: cancelled
      String? chosen;

      DesktopIntegration runner() {
        calls = [];
        chosen = null;
        final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return chosen;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final desktop = DesktopIntegration();
        addTearDown(desktop.dispose);
        return desktop;
      }

      testWidgets('Загрузить: the file chosen is checked at once; a cancel opens nothing', (tester) async {
        await prepare(tester);
        final file = File('${folder.path}/b.json');
        await write(tester, file, {
          'settings': {'mtu': 1400},
        });
        final pickers = runner();
        await show(tester, defaults(), backup: ConfigBackup(() => daemon, saveTo: () => folder), pickers: pickers);

        await tester.ensureVisible(find.text('Загрузить из файла…'));
        await tester.pump();
        await tester.tap(find.text('Загрузить из файла…'));
        await tester.pump();
        await tester.pump();
        expect(calls.single.method, 'pickFile');
        expect(calls.single.arguments, {
          'title': 'Файл резервной копии',
          'filter': 'Резервная копия Niko',
          'all': 'Все файлы',
          'extensions': ['json'],
        });
        expect(find.byType(NikoDialog), findsNothing, reason: 'cancelled');

        chosen = file.path;
        await tester.ensureVisible(find.text('Загрузить из файла…'));
        await tester.pump();
        await tester.tap(find.text('Загрузить из файла…'));
        await tester.pump();
        await real(tester, () => find.text('Будет добавлено').evaluate().isNotEmpty);
        expect(find.text('Будет добавлено'), findsOneWidget);
        expect(inDialog('MTU'), findsOneWidget);
        expect(daemon.settingsChanged, isEmpty, reason: 'nothing applied before Добавить');
      });

      testWidgets('Сохранить: into the folder chosen, the dialog opened at Downloads; a cancel saves nothing',
          (tester) async {
        await prepare(tester);
        late Directory chosenFolder;
        await tester.runAsync(() async => chosenFolder = await Directory.systemTemp.createTemp('niko-backup-chosen-'));
        addTearDown(() => chosenFolder.deleteSync(recursive: true));
        final pickers = runner();
        final backup = ConfigBackup(() => daemon, saveTo: () => folder, now: () => DateTime(2026, 12, 10, 9, 5, 7));
        await show(tester, defaults(), backup: backup, pickers: pickers);
        expect(find.textContaining('в папку, которую выберете'), findsOneWidget);

        await tester.ensureVisible(find.text('Сохранить в файл…'));
        await tester.pump();
        await tester.tap(find.text('Сохранить в файл…'));
        await tester.pump();
        await tester.pump();
        expect(calls.single.method, 'pickFolder');
        expect(calls.single.arguments, {'title': 'Папка для резервной копии', 'initial': folder.path});
        expect(find.text('Резервная копия сохранена'), findsNothing);
        expect(folder.listSync(), isEmpty);

        chosen = chosenFolder.path;
        await tester.ensureVisible(find.text('Сохранить в файл…'));
        await tester.pump();
        await tester.runAsync(() async => tester.tap(find.text('Сохранить в файл…')));
        await real(tester, () => find.text('Резервная копия сохранена').evaluate().isNotEmpty);
        expect(find.textContaining('${chosenFolder.path}${Platform.pathSeparator}niko-backup-20261210-090507.json'),
            findsOneWidget);
        expect(folder.listSync(), isEmpty);
      });

      testWidgets('a runner without the dialogs: the path asked for, the backup into Downloads', (tester) async {
        await prepare(tester);
        final none = DesktopIntegration(channel: const MethodChannel('niko/none'));
        addTearDown(none.dispose);
        await show(tester, defaults(), backup: ConfigBackup(() => daemon, saveTo: () => folder), pickers: none);
        await tester.ensureVisible(find.text('Загрузить из файла…'));
        await tester.pump();
        await tester.tap(find.text('Загрузить из файла…'));
        // the channel's "no such method" comes back in real time
        await real(tester, () => find.text('Путь к файлу').evaluate().isNotEmpty);
        expect(find.text('Путь к файлу'), findsOneWidget);
        expect(none.hasPickers, isFalse);
        await tester.tap(find.text('Отмена'));
        await tester.pump();
        expect(find.textContaining('в «Загрузки»'), findsOneWidget);
        await tester.ensureVisible(find.text('Сохранить в файл…'));
        await tester.pump();
        await tester.runAsync(() async => tester.tap(find.text('Сохранить в файл…')));
        await real(tester, () => find.text('Резервная копия сохранена').evaluate().isNotEmpty);
        expect(folder.listSync(), hasLength(1));
      });
    });

    testWidgets('Отмена after the preview applies nothing', (tester) async {
      await prepare(tester);
      final file = File('${folder.path}/b.json');
      await write(tester, file, {
        'settings': {'mtu': 1400},
      });
      await show(tester, defaults(), backup: ConfigBackup(() => daemon, saveTo: () => folder));
      await tester.ensureVisible(find.text('Загрузить из файла…'));
      await tester.pump();
      await tester.tap(find.text('Загрузить из файла…'));
      await tester.pump();
      await tester.enterText(find.byType(EditableText), file.path);
      await tester.tap(find.text('Проверить'));
      await real(tester, () => find.text('Будет добавлено').evaluate().isNotEmpty);
      expect(inDialog('MTU'), findsOneWidget);
      expect(inDialog('1400'), findsOneWidget);
      await tester.tap(find.text('Отмена'));
      await tester.pump();
      expect(find.text('Будет добавлено'), findsNothing);
      expect(daemon.settingsChanged, isEmpty);
    });
  });
}

// a computer's defaults (nikoconf.DesktopSettings), as SettingsFeed gives them
const _defaultFlags = {'enableFakeDns': true, 'trafficSniffing': true};
const _defaultTexts = {
  'serviceMode': 'proxy',
  'tunImplementation': '0',
  'mtu': '9000',
  'ipv6Mode': '0',
  'remoteDns': 'https://cloudflare-dns.com/dns-query\nhttps://dns.quad9.net/dns-query',
  'directDns': 'local',
  'mixedPort': '2080',
  'logLevel': '0',
  'programsMode': '0',
  // the daemon's own defaults (nikoconf)
  'ruleSetUpdateHours': '24',
  'dpiDirect': '0',
};

/// Values whose store refuses a DNS server it does not know, in the daemon's words.
class _Refusing extends MemorySettingValues {
  _Refusing() : super(flags: _defaultFlags, texts: _defaultTexts);

  @override
  Future<String?> save({Map<String, bool> flags = const {}, Map<String, String> texts = const {}}) async {
    final dns = texts['remoteDns'];
    if (dns != null && dns.startsWith('ftp:')) return 'invalid: remoteDns: Unsupported DNS transport: ftp';
    return super.save(flags: flags, texts: texts);
  }
}

/// Values that keep what was written one by one, so a test sees whether a switch was written alone or with a password.
class _Recording extends MemorySettingValues {
  _Recording({super.flags, super.texts});

  final saves = <Map<String, Map<String, Object>>>[];
  final flagSets = <(String, bool)>[];

  /// Set: a save is refused with these words.
  String? refuse;

  /// A change that comes from elsewhere (the daemon's Watch), not written by the screen.
  void external(String key, bool value) => super.setFlag(key, value);

  @override
  void setFlag(String key, bool value) {
    flagSets.add((key, value));
    super.setFlag(key, value);
  }

  @override
  Future<String?> save({Map<String, bool> flags = const {}, Map<String, String> texts = const {}}) async {
    saves.add({'flags': {...flags}, 'texts': {...texts}});
    if (refuse case final reason?) return reason;
    return super.save(flags: flags, texts: texts);
  }
}

/// A generator that says what it was asked, and gives a fixed run of numbers from [first].
class _CountingRandom implements Random {
  _CountingRandom({this.first = 3});

  final int first;
  final asked = <int>[];

  @override
  int nextInt(int max) {
    asked.add(max);
    return asked.length == 1 ? first : asked.length % max;
  }

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}

/// The links' handler in memory: what on and off did.
class _MemoryLinks implements LinkHandlerBackend {
  String? enabled;
  bool refuse = false;

  /// The schemes another program handles; all of them: nothing is turned on.
  List<String> taken = const [];

  @override
  Future<bool> isEnabled() async => enabled != null;

  @override
  Future<List<String>> enable(String executable) async {
    if (refuse) throw const FileSystemException('refused');
    if (taken.length < 4) enabled = executable;
    return taken;
  }

  @override
  Future<void> disable() async {
    if (refuse) throw const FileSystemException('refused');
    enabled = null;
  }
}
