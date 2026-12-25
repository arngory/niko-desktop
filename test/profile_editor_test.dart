import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show GrpcError;
import 'package:niko_desktop/app.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/ui/fields.dart';
import 'package:niko_desktop/screens/profile_editor.dart';
import 'package:niko_desktop/screens/profile_picker.dart';
import 'package:niko_desktop/state/connection_controller.dart';
import 'package:niko_desktop/ui/controls.dart';

import 'fonts.dart';
import 'main_screen_test.dart' show MemoryDaemon;
import 'profile_forms.dart';

/// The profile's editor (D-PROFILE-01…03) in the section Узлы, on a daemon in memory: a profile opened from its row,
/// edited and saved as its bean; a refusal said; the JSON of every type, which must read before it is saved; a new
/// profile of a type chosen first, in the group shown. The same calls over gRPC are feeds_test's.
void main() {
  setUpAll(loadFonts);

  late MemoryDaemon daemon;
  late ConnectionController controller;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump();
    }
  }

  Future<void> show(WidgetTester tester, {int api = 24}) async {
    tester.view.physicalSize = const Size(960, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    daemon = MemoryDaemon()..api = api;
    controller = ConnectionController(daemon: daemon, loadConfig: () async => '{}')..attach();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      NikoApp(
        controller: controller,
        saveTo: () => null,
        daemonAddress: '127.0.0.1:18080',
        configName: 'direct.json',
        locale: const Locale('ru'),
        brightness: Brightness.light,
      ),
    );
    await settle(tester);
    daemon.status.add(const ServiceState(ServicePhase.idle));
    await settle(tester);
  }

  Future<void> nodes(WidgetTester tester) async {
    await tester.tap(find.text('Узлы'));
    await settle(tester);
  }

  Finder editable(String key) =>
      find.descendant(of: find.byKey(ValueKey('field-$key')), matching: find.byType(EditableText));

  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.ensureVisible(find.byKey(ValueKey('field-$key')));
    await tester.enterText(editable(key), text);
    await tester.pump();
  }

  String shown(WidgetTester tester, String key) => tester.widget<EditableText>(editable(key)).controller.text;

  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  VoidCallback? save(WidgetTester tester) =>
      tester.widget<NikoPrimaryButton>(find.widgetWithText(NikoPrimaryButton, 'Сохранить')).onPressed;

  Map<String, Object?> bean(String json) => (jsonDecode(json) as Map).cast<String, Object?>();

  const vless = {
    'name': 'Хельсинки',
    'serverAddress': '192.0.2.7',
    'serverPort': 443,
    'alterId': -1,
    'uuid': '00000000-0000-0000-0000-000000000001',
    'encryption': 'xtls-rprx-vision',
    'type': 'tcp',
    'security': 'tls',
    'sni': 'example.com',
    'realityPubKey': 'test-public-key',
    'realityShortId': '0123',
    'packetEncoding': 2,
  };

  testWidgets('a profile opens from its row, its UUID in dots; the edit is saved as its bean, every other field kept', (
    tester,
  ) async {
    await show(tester);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 1)];
    daemon.profileRows = [
      const ProfileRow(id: 1, groupId: 1, order: 1, type: 'vmess', name: 'Хельсинки', address: '192.0.2.7:443'),
    ];
    daemon.profileBeans[1] = jsonEncode(vless);
    await nodes(tester);

    await press(tester, find.bySemanticsLabel('Изменить «Хельсинки»'));
    expect(find.text('ПРОФИЛЬ'), findsOneWidget);
    expect(find.text('VLESS'), findsOneWidget, reason: 'VMess\'s bean with alterId -1');
    expect(shown(tester, 'serverAddress'), '192.0.2.7');
    expect(shown(tester, 'sni'), 'example.com');
    expect(tester.widget<EditableText>(editable('uuid')).obscureText, isTrue, reason: 'a secret is dots');
    expect(shown(tester, 'uuid'), vless['uuid']);
    expect(tester.widget<EditableText>(editable('realityPubKey')).obscureText, isFalse);

    await type(tester, 'sni', 'www.example.com');
    await type(tester, 'serverPort', '8443');
    await press(tester, find.text('Сохранить'));
    expect(daemon.savedProfiles, hasLength(1));
    final saved = daemon.savedProfiles.single;
    expect((saved.id, saved.type), (1, 'vmess'));
    expect(bean(saved.beanJson), {...vless, 'sni': 'www.example.com', 'serverPort': 8443});
    expect(find.text('ПРОФИЛЬ'), findsNothing, reason: 'saved: the list again');
    expect(find.text('Хельсинки'), findsOneWidget);
  });

  testWidgets('every form filled field by field as a user would: the bean saved is the one the editor\'s setters make '
      'from formFills, and the form has no field formFills leaves out', (tester) async {
    await show(tester);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true)];
    await nodes(tester);
    // the form's fields, by the bean key each is under (field-<key>); the JSON's is not one
    String? fieldKey(Widget w) => switch (w.key) {
      ValueKey<String>(:final value) when value.startsWith('field-') && value != 'field-json' => value.substring(6),
      _ => null,
    };
    final fields = find.byWidgetPredicate((w) => fieldKey(w) != null);
    for (final kind in filledKinds) {
      await press(tester, find.text('Новый профиль'));
      await press(tester, find.text(kind.label));
      for (final fill in formFills[kind.label]!) {
        final field = find.byKey(ValueKey('field-${fill.key}'));
        switch (fill.input) {
          case FillInput.text || FillInput.number:
            await type(tester, fill.key, fill.value as String);
          case FillInput.flag:
            await press(tester, field);
          case FillInput.choice:
            await press(tester, find.descendant(of: field, matching: find.text(fill.label)));
        }
      }
      expect(
        tester.widgetList(fields).map(fieldKey).toSet(),
        formFills[kind.label]!.map((fill) => fill.key).toSet(),
        reason: '${kind.label}: the form\'s fields',
      );
      await press(tester, find.text('Сохранить'));
      final saved = daemon.savedProfiles.last;
      expect((saved.id, saved.type), (0, kind.type), reason: kind.label);
      expect(bean(saved.beanJson), filledBean(kind).fields, reason: kind.label);
    }
    expect(daemon.savedProfiles, hasLength(filledKinds.length));
  });

  testWidgets(
    'a refusal: the window\'s words and the daemon\'s sentence under them, the edit kept; Cancel writes nothing',
    (tester) async {
      await show(tester);
      daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 1)];
      daemon.profileRows = [
        const ProfileRow(id: 4, groupId: 1, order: 1, type: 'trojan', name: 'Офис', address: '192.0.2.10:443'),
      ];
      final stored = jsonEncode({
        'name': 'Офис',
        'serverAddress': '192.0.2.10',
        'serverPort': 443,
        'password': 'test-password',
      });
      daemon.profileBeans[4] = stored;
      daemon.saveRefusal = GrpcError.invalidArgument('the bean of type "trojan": json: unknown field "passwd"');
      await nodes(tester);

      await press(tester, find.bySemanticsLabel('Изменить «Офис»'));
      expect(tester.widget<EditableText>(editable('password')).obscureText, isTrue);
      await type(tester, 'password', 'test-password-2');
      await press(tester, find.text('Сохранить'));
      expect(find.text('Служба не приняла профиль: поле или значение не подходят его типу'), findsOneWidget);
      expect(find.text('the bean of type "trojan": json: unknown field "passwd"'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is Text && (w.data ?? '').contains('test-password')),
        findsNothing,
        reason: 'no secret in the words',
      );
      expect(shown(tester, 'password'), 'test-password-2', reason: 'the edit stays for another try');
      expect(save(tester), isNotNull);

      await press(tester, find.text('Отмена'));
      expect(find.text('ПРОФИЛЬ'), findsNothing);
      expect(daemon.savedProfiles, isEmpty);
      expect(daemon.profileBeans[4], stored);
    },
  );

  testWidgets('the JSON: the bean as the daemon keeps it; JSON that does not read blocks Save, with why; read back '
      'into the form; a type with no form opens in it', (tester) async {
    await show(tester);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 2)];
    daemon.profileRows = [
      const ProfileRow(id: 2, groupId: 1, order: 1, type: 'socks', name: 'Прокси', address: '192.0.2.30:1080'),
      const ProfileRow(id: 3, groupId: 1, order: 2, type: 'hysteria', name: 'Hysteria 1', address: '192.0.2.31:2999'),
    ];
    const socks = {
      'name': 'Прокси',
      'serverAddress': '192.0.2.30',
      'serverPort': 1080,
      'protocol': 2,
      'username': 'user',
      'password': 'test-password',
    };
    daemon.profileBeans[2] = jsonEncode(socks);
    daemon.profileBeans[3] = jsonEncode({'name': 'Hysteria 1', 'serverAddress': '192.0.2.31', 'serverPorts': '2999', 'protocolVersion': 1});
    await nodes(tester);

    await press(tester, find.bySemanticsLabel('Изменить «Прокси»'));
    await press(tester, find.text('JSON профиля').first);
    expect(bean(shown(tester, 'json')), socks);
    expect(shown(tester, 'json'), contains('\n  "serverPort": 1080'), reason: 'indented, a field a line');

    await type(tester, 'json', '{"name": "Прокси",');
    expect(find.text('JSON не читается: Unexpected end of input'), findsOneWidget);
    expect(save(tester), isNull);
    await type(tester, 'json', '[1]');
    expect(find.text('JSON профиля — объект { … }'), findsOneWidget);
    expect(save(tester), isNull);

    await type(tester, 'json', jsonEncode({...socks, 'serverPort': 1081, 'sUoT': true}));
    expect(find.textContaining('JSON не читается'), findsNothing);
    expect(save(tester), isNotNull);
    await press(tester, find.text('JSON профиля').first);
    expect(find.byKey(const ValueKey('field-json')), findsNothing, reason: 'the form again');
    expect(shown(tester, 'serverPort'), '1081');
    await press(tester, find.text('Сохранить'));
    expect(bean(daemon.savedProfiles.single.beanJson), {...socks, 'serverPort': 1081, 'sUoT': true});

    await press(tester, find.bySemanticsLabel('Изменить «Hysteria 1»'));
    expect(find.text('Для этого типа в окне нет формы: его поля — в JSON'), findsOneWidget);
    expect(find.byKey(const ValueKey('field-json')), findsOneWidget);
    await type(tester, 'json', jsonEncode({'name': 'Hysteria 1', 'serverAddress': '192.0.2.31', 'serverPorts': '3000', 'protocolVersion': 1}));
    await press(tester, find.text('Сохранить'));
    expect(daemon.savedProfiles.last.type, 'hysteria');
    expect(bean(daemon.savedProfiles.last.beanJson), {
      'name': 'Hysteria 1',
      'serverAddress': '192.0.2.31',
      'serverPorts': '3000',
      'protocolVersion': 1,
    });
  });

  testWidgets('the forms of Trojan-Go, Mieru and SSH read what a link or the phone wrote, and keep what they do not show', (
    tester,
  ) async {
    await show(tester);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 3)];
    daemon.profileRows = [
      const ProfileRow(id: 1, groupId: 1, order: 1, type: 'trojan-go', name: 'Go', address: '192.0.2.40:443'),
      const ProfileRow(id: 2, groupId: 1, order: 2, type: 'mieru', name: 'Mieru', address: '192.0.2.41:2999'),
      const ProfileRow(id: 3, groupId: 1, order: 3, type: 'ssh', name: 'SSH-сервер', address: '192.0.2.42:22'),
    ];
    final go = {'name': 'Go', 'serverAddress': '192.0.2.40', 'type': 'original', 'encryption': 'ss;AES-256-GCM:a:b'};
    final mieru = {
      'name': 'Mieru',
      'serverAddress': '192.0.2.41',
      'mtu': 1400,
      'multiplexing': 'MULTIPLEXING_HIGH',
      'handshakeMode': 'HANDSHAKE_NO_WAIT',
    };
    final ssh = {'name': 'SSH-сервер', 'serverAddress': '192.0.2.42', 'authType': 2, 'password': 'test-password'};
    daemon.profileBeans
      ..[1] = jsonEncode(go)
      ..[2] = jsonEncode(mieru)
      ..[3] = jsonEncode(ssh);
    await nodes(tester);

    await press(tester, find.bySemanticsLabel('Изменить «Go»'));
    expect(find.byKey(const ValueKey('field-path')), findsNothing, reason: 'original: no WebSocket');
    expect((shown(tester, ProfileBean.ssMethod), shown(tester, ProfileBean.ssPassword)), ('AES-256-GCM', 'a:b'));
    expect(tester.widget<EditableText>(editable(ProfileBean.ssPassword)).obscureText, isTrue);
    await press(tester, find.text('Сохранить'));
    expect(bean(daemon.savedProfiles.last.beanJson), go, reason: 'opened and saved: the bean as it was');
    await press(tester, find.bySemanticsLabel('Изменить «Go»'));
    await press(tester, find.text('Шифровать ещё и Shadowsocks'));
    expect(find.byKey(const ValueKey('field-${ProfileBean.ssPassword}')), findsNothing);
    await press(tester, find.text('Сохранить'));
    expect(bean(daemon.savedProfiles.last.beanJson), {...go, 'encryption': 'none'});

    await press(tester, find.bySemanticsLabel('Изменить «Mieru»'));
    String segment(String key) => tester.widget<NikoChoiceRow<String>>(find.byKey(ValueKey('field-$key'))).value;
    expect((segment('protocol'), segment('multiplexing'), segment('handshakeMode')), ('TCP', 'high', 'no_wait'));
    expect(find.byKey(const ValueKey('field-mtu')), findsNothing, reason: 'of UDP alone');
    await press(tester, find.text('Сохранить'));
    expect(bean(daemon.savedProfiles.last.beanJson), mieru);

    await press(tester, find.bySemanticsLabel('Изменить «SSH-сервер»'));
    expect(find.byKey(const ValueKey('field-password')), findsNothing, reason: 'a key is used');
    await type(tester, 'privateKeyPassphrase', 'test-password-2');
    await press(tester, find.text('Сохранить'));
    expect(bean(daemon.savedProfiles.last.beanJson), {...ssh, 'privateKeyPassphrase': 'test-password-2'});
  });

  testWidgets('a new profile: its type first, then its fields, into the group shown; none in a subscription\'s group', (
    tester,
  ) async {
    await show(tester);
    daemon.groupRows = [
      const GroupRow(id: 1, name: '', ungrouped: true),
      const GroupRow(id: 2, name: 'Работа'),
      const GroupRow(id: 3, name: 'Провайдер', subscription: true, profiles: 1),
    ];
    daemon.profileRows = [
      const ProfileRow(id: 5, groupId: 3, order: 1, type: 'socks', name: 'Из подписки', address: '192.0.2.80:1080'),
    ];
    await nodes(tester);

    await press(tester, find.text('Провайдер'));
    expect(find.text('Новый профиль'), findsNothing, reason: 'a subscription\'s profiles are its updates\'');
    expect(find.bySemanticsLabel('Изменить «Из подписки»'), findsOneWidget, reason: 'its profiles still open');
    await press(tester, find.text('Работа'));
    await press(tester, find.text('Новый профиль'));
    expect(find.text('Тип профиля'), findsOneWidget);
    expect(find.text('Сохранить'), findsNothing, reason: 'nothing to save before a type');

    await press(tester, find.text('Shadowsocks'));
    await type(tester, 'name', 'Дом');
    await type(tester, 'serverAddress', '192.0.2.20');
    await type(tester, 'serverPort', '8388');
    await type(tester, 'method', '2022-blake3-aes-128-gcm');
    await type(tester, 'password', 'test-password');
    expect(tester.widget<EditableText>(editable('password')).obscureText, isTrue);
    await press(tester, find.text('UDP через TCP'));
    await press(tester, find.text('Сохранить'));
    final ss = daemon.savedProfiles.single;
    expect((ss.id, ss.groupId, ss.type), (0, 2, 'ss'));
    expect(bean(ss.beanJson), {
      'name': 'Дом',
      'serverAddress': '192.0.2.20',
      'serverPort': 8388,
      'method': '2022-blake3-aes-128-gcm',
      'password': 'test-password',
      'sUoT': true,
    });
    expect(daemon.profileRows.where((p) => p.groupId == 2), hasLength(1));

    // VLESS is VMess's bean with alterId -1; what is left empty is left to the daemon's defaults
    await press(tester, find.text('Новый профиль'));
    await press(tester, find.text('VLESS'));
    await type(tester, 'serverAddress', '192.0.2.21');
    await type(tester, 'uuid', '00000000-0000-0000-0000-000000000002');
    await press(tester, find.text('Сохранить'));
    final created = daemon.savedProfiles.last;
    expect((created.id, created.groupId, created.type), (0, 2, 'vmess'));
    expect(bean(created.beanJson), {
      'alterId': -1,
      'serverAddress': '192.0.2.21',
      'uuid': '00000000-0000-0000-0000-000000000002',
    });

    // a type chosen, then cancelled: nothing written
    await press(tester, find.text('Новый профиль'));
    await press(tester, find.text('Hysteria2'));
    await type(tester, 'serverPorts', '443,5000-6000');
    await press(tester, find.text('Отмена'));
    expect(daemon.savedProfiles, hasLength(2));
  });

  testWidgets('a chain: its profiles picked one by one, moved and taken out, saved in their order; no chain and no '
      'profile twice among those offered; not with a daemon before API 24', (tester) async {
    await show(tester);
    daemon.groupRows = [
      const GroupRow(id: 1, name: '', ungrouped: true, profiles: 3),
      const GroupRow(id: 2, name: 'Работа', profiles: 1),
    ];
    daemon.profileRows = [
      const ProfileRow(id: 1, groupId: 1, order: 1, type: 'vmess', name: 'Хельсинки', address: '192.0.2.7:443'),
      const ProfileRow(id: 2, groupId: 1, order: 2, type: 'shadowtls', name: 'Маска', address: '192.0.2.8:443'),
      const ProfileRow(id: 3, groupId: 1, order: 3, type: 'chain', name: 'Старая', address: ''),
      const ProfileRow(id: 4, groupId: 2, order: 1, type: 'ss', name: 'Офис', address: '192.0.2.9:443'),
    ];
    await nodes(tester);
    expect(find.bySemanticsLabel('Изменить «Старая»'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Скопировать ссылку.*(Старая|Маска)')), findsNothing);

    await press(tester, find.text('Новый профиль'));
    await press(tester, find.text('Цепочка').last);
    expect(find.text('Нужно хотя бы два профиля'), findsOneWidget);
    await type(tester, 'name', 'Через маску');
    Finder offered(String name) => find.descendant(of: find.byType(ProfilePicker), matching: find.text(name));
    Future<void> add(String name) async {
      await press(tester, find.text('Добавить профиль'));
      expect(offered('Старая'), findsNothing, reason: 'a chain in a chain');
      await press(tester, offered(name));
      expect(find.byType(ProfilePicker), findsNothing);
    }

    await add('Офис');
    await press(tester, find.text('Сохранить'));
    expect(daemon.savedProfiles, isEmpty, reason: 'one profile is no chain');
    await add('Маска');
    await press(tester, find.text('Добавить профиль'));
    expect(offered('Маска'), findsNothing, reason: 'there already');
    await press(tester, offered('Хельсинки'));
    expect([find.text('1. Офис'), find.text('2. Маска'), find.text('3. Хельсинки')], everyElement(findsOneWidget));
    await press(tester, find.bySemanticsLabel('Поднять «Маска» выше'));
    expect(find.bySemanticsLabel('Поднять «Маска» выше'), findsNothing, reason: 'the first');
    await expectLater(find.byType(NikoApp), matchesGoldenFile('goldens/chain_editor.png'), skip: !Platform.isLinux);
    await press(tester, find.bySemanticsLabel('Убрать «Хельсинки» из цепочки'));
    await press(tester, find.text('Сохранить'));
    expect((daemon.savedProfiles.single.type, daemon.savedProfiles.single.groupId), ('chain', 1));
    expect(bean(daemon.savedProfiles.single.beanJson), {'name': 'Через маску', 'proxies': [2, 4]});

    // a stored one, a profile of which was deleted since
    daemon.profileBeans[3] = '{"name":"Старая","proxies":[1,99]}';
    await press(tester, find.bySemanticsLabel('Изменить «Старая»'));
    expect(find.text('1. Хельсинки'), findsOneWidget);
    expect(find.text('2. Профиль удалён'), findsOneWidget);
    await press(tester, find.text('Отмена'));
  });

  testWidgets('no chain and no ShadowTLS with a daemon before API 24', (tester) async {
    await show(tester, api: 23);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true)];
    await nodes(tester);
    await press(tester, find.text('Новый профиль'));
    expect(find.text('AnyTLS'), findsOneWidget);
    expect(find.text('ShadowTLS'), findsNothing);
    expect(find.text('Цепочка'), findsNothing);
  });

  test('Trojan-Go\'s layer turned off and on again is as it was; mieru\'s choices as a link has them', () {
    final bean = ProfileBean('trojan-go', {'encryption': 'ss;AES-256-GCM:se:cret'})
      ..setShadowsocks(false);
    expect(bean.fields['encryption'], 'none');
    bean.setShadowsocks(true);
    expect(bean.fields['encryption'], 'ss;AES-256-GCM:se:cret');
    final mieru = ProfileBean('mieru', {'multiplexing': 'MULTIPLEXING_DEFAULT', 'handshakeMode': 'no-wait'});
    expect((mieru.mieru('multiplexing'), mieru.mieru('handshakeMode')), ('', 'no_wait'));
  });
}
