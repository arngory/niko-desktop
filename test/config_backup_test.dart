import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/daemon/endpoint.dart';
import 'package:niko_desktop/gen/niko/v1/niko_service.pb.dart' as nk;
import 'package:niko_desktop/l10n/strings.dart';
import 'package:niko_desktop/platform/config_backup.dart';
import 'package:niko_desktop/platform/secret_file.dart';

import 'fake_daemon_server.dart';
import 'main_screen_test.dart' show MemoryDaemon;

/// The memory daemon, keeping the bean of a profile it adds, as the daemon does: what an import finds there again.
class BackupDaemon extends MemoryDaemon {
  @override
  Future<int> addProfile({required int groupId, required String type, required String beanJson}) async {
    final id = await super.addProfile(groupId: groupId, type: type, beanJson: beanJson);
    profileBeans[id] = beanJson;
    return id;
  }
}

/// A daemon that takes no profile of 192.0.2.66.
class _Refusing extends BackupDaemon {
  @override
  Future<int> addProfile({required int groupId, required String type, required String beanJson}) async {
    if (beanJson.contains('192.0.2.66')) throw const GrpcError.invalidArgument('no');
    return super.addProfile(groupId: groupId, type: type, beanJson: beanJson);
  }
}

/// A daemon before API 24: what it does not know of a group it leaves out of its answer.
class _NoHops extends BackupDaemon {
  @override
  Future<GroupRow> saveGroup(GroupRow group) => super.saveGroup(GroupRow(
    id: group.id,
    name: group.name,
    ungrouped: group.ungrouped,
    subscription: group.subscription,
    info: group.info,
    autoSelect: group.autoSelect,
  ));
}

const _socksBean = '{"serverAddress":"192.0.2.10","serverPort":1080,"password":"test-password"}';
const _vlessBean = '{"serverAddress":"192.0.2.11","serverPort":443,"uuid":"00000000-0000-0000-0000-000000000001"}';
const _nodeBean = '{"serverAddress":"203.0.113.7","serverPort":443,"uuid":"00000000-0000-0000-0000-000000000002"}';
const _subscriptionLink = 'https://sub.example.com/list?token=test-token';

/// A computer's store: the ungrouped group and one of the user's with a profile each, a subscription, a raycontrol
/// node's group, a subscription whose address was sealed elsewhere; rules to each place; the settings with the ones
/// that are never carried set.
BackupDaemon source() {
  final daemon = BackupDaemon();
  daemon.groupRows = [
    const GroupRow(id: 1, name: '', ungrouped: true),
    const GroupRow(id: 2, name: 'Работа'),
    const GroupRow(
      id: 3,
      name: 'Провайдер',
      subscription: true,
      info: SubscriptionInfo(link: _subscriptionLink, autoUpdate: true, autoUpdateDelay: 720, deduplication: true),
    ),
    const GroupRow(id: 4, name: 'Домашний узел', nodeId: 'n1'),
    const GroupRow(id: 5, name: 'Чужая', subscription: true, info: SubscriptionInfo()),
  ];
  daemon.profileRows = [
    const ProfileRow(id: 10, groupId: 1, order: 1, type: 'socks', name: 'SOCKS', address: '192.0.2.10:1080'),
    const ProfileRow(id: 11, groupId: 2, order: 1, type: 'vmess', name: 'VLESS', address: '192.0.2.11:443'),
    const ProfileRow(id: 12, groupId: 3, order: 1, type: 'socks', name: 'Из подписки', address: '192.0.2.12:1080'),
    const ProfileRow(id: 13, groupId: 4, order: 1, type: 'vmess', name: 'REALITY', address: '203.0.113.7:443'),
  ];
  daemon.profileBeans.addAll({10: _socksBean, 11: _vlessBean, 12: '{"serverAddress":"192.0.2.12"}', 13: _nodeBean});
  daemon.ruleRows = [
    const RuleRow(id: 1, name: 'Прямо', domains: 'domain:ru', outbound: RuleOutbound.direct),
    const RuleRow(id: 2, name: 'Блок', domains: 'ads.example.com', outbound: RuleOutbound.block, enabled: false),
    const RuleRow(id: 3, name: 'Через VLESS', ip: '198.51.100.0/24', outbound: 11, programs: ['firefox']),
    const RuleRow(id: 4, name: 'Через узел', domains: 'node.example.com', outbound: 13),
  ];
  daemon.settingValues.addAll({
    'mtu': 1400,
    'remoteDns': 'https://dns.example.com/dns-query',
    'logLevel': 2,
    'globalAllowInsecure': true,
    'allowAccess': true,
    'mixedUsername': 'lan-user',
    'mixedPassword': 'lan-test-password',
    'mixedPort': 2081,
    'serviceMode': 'vpn',
    'systemProxy': true,
    'programsMode': 1,
    'programs': '/usr/bin/firefox',
    'forwards': 'tcp:8080=192.0.2.1:80',
    'icmpThroughNode': true,
  });
  return daemon;
}

String backupJson({
  Object? version = 1,
  Map<String, Object?> settings = const {},
  List<Object?>? groups,
  List<Object?>? profiles,
  List<Object?>? rules,
}) => jsonEncode({
  'format': backupFormat,
  'version': version,
  'groups': groups ?? const [],
  'profiles': profiles ?? const [],
  'rules': rules ?? const [],
  'settings': settings,
});

Matcher problem(BackupProblem p) => isA<BackupException>().having((e) => e.problem, 'problem', p);

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('niko-backup-test'));
  tearDown(() async => dir.delete(recursive: true));

  group('the settings carried', () {
    test('a whitelist of the Settings message\'s own fields, none of the never carried in it', () {
      final fields = {for (final f in nk.Settings().info_.fieldInfo.values) f.name};
      expect(fields, containsAll(carriedSettings.keys), reason: 'each carried setting is a field of Settings');
      expect(fields, containsAll(neverCarriedSettings));
      expect(carriedSettings.keys.toSet().intersection(neverCarriedSettings), isEmpty);
      for (final f in nk.Settings().info_.fieldInfo.values) {
        if (carriedSettings[f.name] case final kind?) {
          final value = nk.Settings().getField(f.tagNumber);
          expect(
            switch (kind) {
              SettingKind.flag => value is bool,
              SettingKind.number => value is int,
              SettingKind.text => value is String,
            },
            isTrue,
            reason: '${f.name} is of its kind',
          );
        }
      }
    });
  });

  group('export', () {
    test('the user\'s groups, profiles, rules and the carried settings; nodes and the rest left out', () async {
      final daemon = source();
      final (payload, written) = await buildBackup(daemon, now: DateTime.utc(2026, 12, 10));
      expect(payload['format'], backupFormat);
      expect(payload['version'], backupVersion);
      expect(written.groups, 1);
      expect(written.subscriptions, 1);
      expect(written.profiles, 2);
      expect(written.rules, 3);
      expect(written.nodes, 1, reason: 'the node\'s group');
      expect(written.other, 2, reason: 'the sealed subscription, and the rule to the node\'s profile');
      final text = jsonEncode(payload);
      for (final absent in [
        'Домашний узел',
        'n1',
        _nodeBean,
        '203.0.113.7',
        'node.example.com',
        'Чужая',
        'Из подписки',
      ]) {
        expect(text, isNot(contains(absent)), reason: absent);
      }
    });

    test('the choice of the best profile and the switch of ways: from a daemon that has them alone', () async {
      final daemon = source();
      daemon.settingValues['raycontrolAutoSwitch'] = false;
      Future<Map<String, Object?>> written() async => (await buildBackup(daemon)).$1;
      expect((await written())['settings'], isNot(contains('raycontrolAutoSwitch')));
      daemon.settingValues['profileTrafficStatistics'] = false;
      expect((await written())['settings'], isNot(contains('profileTrafficStatistics')));
      daemon.api = 22;
      expect((await written())['settings'], containsPair('profileTrafficStatistics', false));
      expect(jsonEncode(await written()), isNot(contains('autoSelect')));

      daemon.groupRows = [
        for (final g in daemon.groupRows)
          GroupRow(
            id: g.id,
            name: g.name,
            ungrouped: g.ungrouped,
            subscription: g.subscription,
            info: g.info,
            nodeId: g.nodeId,
            autoSelect: g.name == 'Работа' || g.subscription || g.ungrouped,
          ),
      ];
      final payload = await written();
      expect(payload['settings'], containsPair('raycontrolAutoSwitch', false));
      final to = BackupDaemon();
      final file = File('${dir.path}/b.json')..writeAsStringSync(jsonEncode(payload));
      final restore = ConfigBackup(() => to, saveTo: () => dir);
      await restore.apply(await restore.open(file.path));
      expect({for (final g in to.groupRows) g.name: g.autoSelect}, {'': true, 'Работа': true, 'Провайдер': true});

      // an ungrouped group in use is left as it is
      final used = BackupDaemon()
        ..profileRows = [const ProfileRow(id: 90, groupId: 1, order: 1, type: 'socks', name: 'Свой', address: '192.0.2.90:1080')];
      final again = ConfigBackup(() => used, saveTo: () => dir);
      await again.apply(await again.open(file.path));
      expect(used.groupRows.singleWhere((g) => g.ungrouped).autoSelect, isNull);
    });

    test('none of the never-carried settings is in the file, set as they are', () async {
      final daemon = source();
      final (payload, _) = await buildBackup(daemon);
      final settings = payload['settings']! as Map<String, Object>;
      expect(settings.keys.toSet().intersection(neverCarriedSettings), isEmpty);
      expect(carriedSettings.keys, containsAll(settings.keys));
      expect(settings['mtu'], 1400);
      expect(settings['remoteDns'], 'https://dns.example.com/dns-query');
      final text = jsonEncode(payload);
      for (final value in ['lan-user', 'lan-test-password', '2081', '/usr/bin/firefox', '8080=192.0.2.1', 'vpn']) {
        expect(text, isNot(contains(value)), reason: value);
      }
    });
  });

  group('import', () {
    test('a round trip: saved, read, previewed and applied to another computer\'s daemon', () async {
      final from = source();
      final backup = ConfigBackup(() => from, saveTo: () => dir, now: () => DateTime(2026, 12, 10, 9, 5, 7));
      final written = await backup.save();
      expect(written.path, endsWith('niko-backup-20261210-090507.json'));

      final to = BackupDaemon();
      final restore = ConfigBackup(() => to, saveTo: () => dir);
      final plan = await restore.open(written.path);
      expect((plan.groups, plan.subscriptions, plan.profiles, plan.rules), (1, 1, 2, 3));
      expect(plan.settings.keys, containsAll(['mtu', 'remoteDns', 'logLevel']));
      expect(plan.skippedSettings, 0);
      expect(plan.containsSecrets, isTrue);
      expect(to.groupRows, hasLength(1), reason: 'nothing written before it is applied');

      final applied = await restore.apply(plan);
      expect((applied.groups, applied.subscriptions, applied.profiles, applied.rules), (1, 1, 2, 3));
      expect(applied.refused, isEmpty);
      final work = to.groupRows.singleWhere((g) => g.name == 'Работа');
      final sub = to.groupRows.singleWhere((g) => g.subscription);
      expect(sub.name, 'Провайдер');
      expect(sub.info!.link, _subscriptionLink);
      expect(sub.info!.autoUpdate, isTrue);
      expect(sub.info!.autoUpdateDelay, 720);
      expect(sub.info!.deduplication, isTrue);
      expect(to.groupRows.where((g) => g.nodeId.isNotEmpty || g.name == 'Домашний узел'), isEmpty);
      expect(to.savedProfiles.map((p) => (p.groupId, p.type, p.beanJson)), [
        (1, 'socks', _socksBean),
        (work.id, 'vmess', _vlessBean),
      ]);
      final vless = to.profileRows.singleWhere((p) => to.profileBeans[p.id] == _vlessBean);
      expect(vless.id, isNot(11), reason: 'the ids are the daemon\'s');
      expect(to.ruleRows.map((r) => (r.name, r.outbound, r.enabled)), [
        ('Прямо', RuleOutbound.direct, true),
        ('Блок', RuleOutbound.block, false),
        ('Через VLESS', vless.id, true),
      ]);
      expect(to.ruleRows.last.programs, ['firefox']);
      expect(to.settingValues['mtu'], 1400);
      expect(to.settingValues['logLevel'], 2);
      for (final key in [
        'allowAccess',
        'globalAllowInsecure',
        'mixedPassword',
        'mixedPort',
        'serviceMode',
        'programs',
      ]) {
        expect(to.settingValues[key], MemoryDaemon.defaultSettings[key], reason: key);
      }

      // the same file again adds nothing
      final again = await restore.apply(plan);
      expect((again.groups, again.subscriptions, again.profiles, again.rules), (0, 0, 0, 0));
      expect(again.existing, 1 + 2 + 3);
      expect(to.groupRows, hasLength(3));
      expect(to.profileRows, hasLength(2));
      expect(to.ruleRows, hasLength(3));
    });

    test('chains and the groups\' proxies: by their places in the file, a chain inside another first; the same file '
        'again adds nothing; nothing without its hop', () async {
      String socks(int n) => '{"serverAddress":"192.0.2.$n","serverPort":1080}';
      final from = BackupDaemon()
        ..groupRows = [
          const GroupRow(id: 1, name: '', ungrouped: true, frontProxy: 0, landingProxy: 0),
          const GroupRow(id: 2, name: 'Через первый', frontProxy: 10, landingProxy: 0),
          const GroupRow(
            id: 3,
            name: 'Провайдер',
            subscription: true,
            landingProxy: 21,
            info: SubscriptionInfo(link: _subscriptionLink),
          ),
          const GroupRow(id: 4, name: 'Домашний узел', nodeId: 'n1'),
          const GroupRow(id: 5, name: 'Через узел', frontProxy: 40),
        ]
        ..profileRows = [
          const ProfileRow(id: 12, groupId: 1, order: 1, type: 'chain', name: 'Внешняя', address: ''),
          const ProfileRow(id: 11, groupId: 1, order: 2, type: 'chain', name: 'Внутри', address: ''),
          const ProfileRow(id: 10, groupId: 1, order: 3, type: 'socks', name: 'Первый', address: '192.0.2.10:1080'),
          const ProfileRow(id: 13, groupId: 1, order: 4, type: 'chain', name: 'Через узел', address: ''),
          const ProfileRow(id: 14, groupId: 1, order: 5, type: 'chain', name: 'Через неё', address: ''),
          const ProfileRow(id: 20, groupId: 2, order: 1, type: 'socks', name: 'А', address: '192.0.2.20:1080'),
          const ProfileRow(id: 21, groupId: 2, order: 2, type: 'socks', name: 'Б', address: '192.0.2.21:1080'),
          const ProfileRow(id: 40, groupId: 4, order: 1, type: 'vmess', name: 'REALITY', address: '203.0.113.7:443'),
          const ProfileRow(id: 50, groupId: 5, order: 1, type: 'socks', name: 'В', address: '192.0.2.50:1080'),
        ];
      from.profileBeans.addAll({
        12: '{"name":"outer","proxies":[11,20]}',
        11: '{"name":"inner","proxies":[10,21]}',
        13: '{"name":"lost","proxies":[10,40]}',
        14: '{"name":"lost too","proxies":[13,20]}',
        for (final n in [10, 20, 21, 50]) n: socks(n),
      });
      from.ruleRows = [const RuleRow(id: 1, name: 'В цепочку', ip: '198.51.100.0/24', outbound: 12)];
      final (payload, written) = await buildBackup(from);
      expect(payload['version'], backupVersionHops);
      expect((written.groups, written.subscriptions, written.profiles, written.rules), (1, 1, 5, 1));
      expect(written.other, 3, reason: 'two chains and the profile of a group, all through the node\'s');
      expect(jsonEncode(payload), isNot(contains('proxies')));

      final plan = parseBackup(jsonEncode(payload));
      final to = BackupDaemon()
        ..api = 24
        ..groupRows = [
          const GroupRow(id: 1, name: '', ungrouped: true, frontProxy: 0, landingProxy: 0),
          // of the same name, and through nothing
          const GroupRow(id: 7, name: 'Через первый', frontProxy: 0, landingProxy: 0),
        ];
      final applied = await applyBackup(to, plan);
      expect(applied.refused, isEmpty);
      expect((applied.groups, applied.subscriptions, applied.profiles, applied.rules), (1, 1, 5, 1));
      int byBean(String bean) => to.profileRows.singleWhere((p) => to.profileBeans[p.id] == bean).id;
      final hopped = to.groupRows.singleWhere((g) => g.name == 'Через первый' && g.id != 7);
      expect((hopped.frontProxy, hopped.landingProxy), (byBean(socks(10)), 0));
      final sub = to.groupRows.singleWhere((g) => g.subscription);
      expect((sub.frontProxy, sub.landingProxy, sub.info!.link), (0, byBean(socks(21)), _subscriptionLink));
      expect(to.profileRows.singleWhere((p) => p.id == byBean(socks(20))).groupId, hopped.id);
      final inner = byBean('{"name":"inner","proxies":[${byBean(socks(10))},${byBean(socks(21))}]}');
      final outer = byBean('{"name":"outer","proxies":[$inner,${byBean(socks(20))}]}');
      expect(to.ruleRows.single.outbound, outer);
      final again = await applyBackup(to, plan);
      expect((again.groups, again.subscriptions, again.profiles, again.rules, again.existing), (0, 0, 0, 0, 1 + 5 + 1));
      expect(to.groupRows, hasLength(4));

      // a daemon that knows no hops takes the group without them: the group and what is in it are taken back
      final old = _NoHops();
      final less = await applyBackup(old, plan);
      expect(old.groupRows.map((g) => g.name), ['']);
      expect(old.profileRows.map((p) => old.profileBeans[p.id]), [socks(10)]);
      expect(less.refused, {BackupItem.group: 1, BackupItem.subscription: 1, BackupItem.profile: 4, BackupItem.rule: 1});
      expect((less.groups, less.profiles), (0, 1));
    });

    group('groups with hops', () {
      Map<String, Object?> socks(int group, int n) => {
        'groupIndex': group,
        'type': 'socks',
        'beanJson': '{"serverAddress":"192.0.2.$n","serverPort":1080}',
      };
      BackupDaemon empty([BackupDaemon? daemon]) => (daemon ?? BackupDaemon())
        ..api = 24
        ..groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, frontProxy: 0, landingProxy: 0)];
      BackupPlan plan(List<Map<String, Object?>> groups, List<Map<String, Object?>> profiles) => parseBackup(
        backupJson(version: 2, groups: [
          {'name': '', 'ungrouped': true},
          ...groups,
        ], profiles: profiles),
      );

      for (final (what, groups) in [
        ('a hop and none', [
          {'name': 'X', 'frontProfileIndex': 0},
          {'name': 'X'},
        ]),
        ('none and a hop', [
          {'name': 'X'},
          {'name': 'X', 'frontProfileIndex': 0},
        ]),
        ('the same hop', [
          {'name': 'X', 'frontProfileIndex': 0},
          {'name': 'X', 'frontProfileIndex': 0},
        ]),
      ]) {
        test('two of one name, $what: each its own, and nothing the second time', () async {
          final file = plan(groups, [socks(0, 1), socks(1, 2), socks(2, 3)]);
          final daemon = empty();
          final applied = await applyBackup(daemon, file);
          expect((applied.groups, applied.profiles), (2, 3));
          final fronts = [for (final g in daemon.groupRows.skip(1)) (g.frontProxy ?? 0) != 0];
          expect(fronts, [for (final g in groups) g.containsKey('frontProfileIndex')]);
          final again = await applyBackup(daemon, file);
          expect((again.groups, again.profiles, again.existing), (0, 0, 3));
        });
      }

      test('one whose hop was not taken goes, and one that goes through its profile too; each profile counted once', () async {
        final daemon = empty(_Refusing());
        final applied = await applyBackup(
          daemon,
          plan([
            {'name': 'A', 'frontProfileIndex': 1},
            {'name': 'B', 'frontProfileIndex': 3},
          ], [socks(1, 1), socks(2, 2), socks(2, 2), socks(0, 66)]),
        );
        expect(daemon.groupRows.map((g) => g.id), [1]);
        expect(daemon.profileRows, isEmpty);
        expect((applied.groups, applied.profiles, applied.existing), (0, 0, 0));
        expect(applied.refused, {BackupItem.group: 2, BackupItem.profile: 4});
      });
    });

    test('a hop that is no place in the file: refused', () {
      for (final hops in [
        {'frontProfileIndex': 1},
        {'landingProfileIndex': -1},
      ]) {
        final json = backupJson(
          version: 2,
          groups: [{'name': 'Г', ...hops}],
          profiles: [{'groupIndex': 0, 'type': 'socks', 'beanJson': _socksBean}],
        );
        expect(() => parseBackup(json), throwsA(problem(BackupProblem.malformed)));
      }
      for (final hops in [[0, 1], ['0'], 0]) {
        final json = backupJson(
          groups: [{'name': 'Г'}],
          profiles: [{'groupIndex': 0, 'type': 'chain', 'hops': hops, 'beanJson': '{"name":"x"}'}],
        );
        expect(() => parseBackup(json), throwsA(problem(BackupProblem.malformed)));
      }
    });

    test('the never-carried settings of a file are skipped and counted, never applied', () async {
      final plan = parseBackup(
        backupJson(
          settings: {
            'allowAccess': true,
            'globalAllowInsecure': true,
            'mixedPassword': '',
            'forwards': 'tcp:8080=192.0.2.1:80',
            'mtu': 1500,
            'logLevel': 'debug',
          },
        ),
      );
      expect(plan.settings, {'mtu': 1500});
      expect(plan.skippedSettings, 5, reason: 'four not carried, and a number given as a text');
      final daemon = BackupDaemon();
      final applied = await applyBackup(daemon, plan);
      expect(applied.settings, 1);
      expect(daemon.settingsChanged, [
        {'mtu': 1500},
      ]);
      expect(daemon.settingValues['allowAccess'], isFalse);
      expect(daemon.settingValues['globalAllowInsecure'], isFalse);
    });

    test('a daemon\'s refusal of an item is counted by its kind, and the rest go on', () async {
      final daemon = BackupDaemon()..refused.add('mtu');
      final plan = parseBackup(
        backupJson(
          groups: [
            {'name': '', 'ungrouped': true},
            {
              'name': 'Старая',
              'subscription': true,
              'info': {'link': 'ftp://sub.example.com/list'},
            },
            {
              'name': 'Новая',
              'subscription': true,
              'info': {'link': 'https://sub.example.com/new'},
            },
          ],
          profiles: [
            {'groupIndex': 0, 'type': 'socks', 'beanJson': _socksBean},
          ],
          rules: [
            {'name': 'Отказ', 'domains': 'refused.example', 'outbound': 'direct'},
            {'name': 'Через SOCKS', 'domains': 'ok.example.com', 'outbound': 'profile', 'outboundProfileIndex': 0},
          ],
          settings: {'mtu': 100, 'logLevel': 3},
        ),
      );
      final applied = await applyBackup(daemon, plan);
      expect(applied.refused, {BackupItem.subscription: 1, BackupItem.rule: 1, BackupItem.setting: 1});
      expect(applied.refusedSettings, ['mtu']);
      expect((applied.subscriptions, applied.profiles, applied.rules, applied.settings), (1, 1, 1, 1));
      expect(daemon.ruleRows.single.name, 'Через SOCKS');
      expect(daemon.settingValues['logLevel'], 3);
      expect(daemon.settingValues['mtu'], 9000);

      // what the window says of it names the kinds and the setting, never what they held
      final applied2 = applied;
      final s = NikoStrings.of(const Locale('ru'));
      final said = s.backupLoadedText(
        '',
        applied2.existing,
        [for (final e in applied2.refused.entries) '${s.backupItem(e.key)} ${e.value}'].join(', '),
      );
      expect(said, isNot(contains('ftp://')));
      expect(said, isNot(contains('refused.example')));
    });

    test('a file of another format or version, malformed, or too large is refused, never with its words', () async {
      expect(() => parseBackup(backupJson(version: 3)), throwsA(problem(BackupProblem.newerVersion)));
      expect(() => parseBackup(backupJson(version: '1')), throwsA(problem(BackupProblem.malformed)));
      expect(
        () => parseBackup(jsonEncode({'format': 'other', 'version': 1})),
        throwsA(problem(BackupProblem.notBackup)),
      );
      expect(() => parseBackup('[1, 2]'), throwsA(problem(BackupProblem.notBackup)));
      const secret = 'test-password';
      final broken = '{"format": "$backupFormat", "version": 1, "profiles": [{"beanJson": "$secret"';
      expect(() => parseBackup(broken), throwsA(problem(BackupProblem.notJson)));
      final misplaced = backupJson(
        profiles: [
          {'groupIndex': 7, 'type': 'socks', 'beanJson': '{"password":"$secret"}'},
        ],
      );
      expect(() => parseBackup(misplaced), throwsA(problem(BackupProblem.malformed)));
      // a profile into a subscription's group, a rule naming a profile by an id: refused
      expect(
        () => parseBackup(
          backupJson(
            groups: [
              {
                'name': 'S',
                'subscription': true,
                'info': {'link': 'https://sub.example.com/a'},
              },
            ],
            profiles: [
              {'groupIndex': 0, 'type': 'socks', 'beanJson': '{}'},
            ],
          ),
        ),
        throwsA(problem(BackupProblem.malformed)),
      );
      expect(
        () => parseBackup(
          backupJson(
            rules: [
              {'name': 'R', 'outbound': 42},
            ],
          ),
        ),
        throwsA(problem(BackupProblem.malformed)),
      );
      final s = NikoStrings.of(const Locale('en'));
      for (final text in [broken, misplaced]) {
        try {
          parseBackup(text);
          fail('not refused');
        } on BackupException catch (e) {
          expect(e.toString(), isNot(contains(secret)));
          expect(s.backupProblem(e.problem), isNot(contains(secret)));
        }
      }

      final big = File('${dir.path}/big.json');
      await big.writeAsString('{"format":"$backupFormat","version":1,"pad":"${'A' * backupMaxBytes}"}');
      await expectLater(readBackupFile(big.path), throwsA(problem(BackupProblem.tooLarge)));
      await expectLater(readBackupFile('${dir.path}/none.json'), throwsA(problem(BackupProblem.notFound)));
      await expectLater(readBackupFile(dir.path), throwsA(problem(BackupProblem.notFile)));
      final bytes = File('${dir.path}/bytes.json')..writeAsBytesSync([0xff, 0xfe, 0x00]);
      await expectLater(readBackupFile(bytes.path), throwsA(problem(BackupProblem.notJson)));
    });

    test('a path as pasted: quoted, a file:// URL, under ~', () async {
      final file = File('${dir.path}/b.json')..writeAsStringSync(backupJson());
      expect(await readBackupFile('  "${file.path}"  '), backupJson());
      expect(await readBackupFile(file.uri.toString()), backupJson());
      expect(await readBackupFile('~/b.json', environment: {'HOME': dir.path}), backupJson());
    });
  });

  group('the file of keys', () {
    test('made 0600 before a byte is in it, renamed into place, nothing else left', () async {
      final modes = <int>[];
      final sizes = <int>[];
      final file = await saveSecretNew(
        dir,
        'niko-backup.json',
        utf8.encode('{"password":"test-password"}'),
        onTemp: (path) {
          final stat = File(path).statSync();
          modes.add(stat.mode & 0x1ff);
          sizes.add(stat.size);
        },
      );
      expect(modes, [0x180], reason: 'the temporary file is 0600 as it is made');
      expect(sizes, [0], reason: 'and empty then');
      expect(file.statSync().mode & 0x1ff, 0x180);
      expect(file.readAsStringSync(), '{"password":"test-password"}');
      expect(dir.listSync().map((e) => e.path), [file.path]);

      // never over a file there: the next name
      final second = await saveSecretNew(dir, 'niko-backup.json', utf8.encode('{}'));
      expect(second.path, endsWith('niko-backup (2).json'));
      expect(file.readAsStringSync(), '{"password":"test-password"}');
      expect(second.statSync().mode & 0x1ff, 0x180);
    }, skip: !Platform.isLinux);

    test('a failed write leaves no file behind and says nothing of the data', () async {
      Object? error;
      try {
        await saveSecretNew(
          dir,
          'niko-backup.json',
          utf8.encode('{"password":"test-password"}'),
          onTemp: (_) => throw const FileSystemException('disk full'),
        );
      } catch (e) {
        error = e;
      }
      expect(error, isA<FileSystemException>());
      expect(error.toString(), isNot(contains('test-password')));
      expect(dir.listSync(), isEmpty);
      final missing = Directory('${dir.path}/missing');
      await expectLater(saveSecretNew(missing, 'b.json', [1]), throwsA(isA<FileSystemException>()));
    }, skip: !Platform.isLinux);

    test('a save with no daemon or no folder is refused before anything is read', () async {
      await expectLater(ConfigBackup(() => null, saveTo: () => dir).save(), throwsA(problem(BackupProblem.noDaemon)));
      await expectLater(ConfigBackup(source, saveTo: () => null).save(), throwsA(problem(BackupProblem.noFolder)));
      expect(dir.listSync(), isEmpty);
    });
  });

  test('the client\'s SaveGroup: a subscription with its address and settings, read back by ListGroups', () async {
    final server = FakeDaemonServer();
    await server.serve();
    addTearDown(server.shutdown);
    final daemon = GrpcDaemon.dev(DevEndpoint.parse('127.0.0.1:${server.port}')!);
    addTearDown(daemon.close);
    final saved = await daemon.saveGroup(
      const GroupRow(
        id: 0,
        name: 'Провайдер',
        subscription: true,
        info: SubscriptionInfo(
          link: _subscriptionLink,
          autoUpdate: true,
          autoUpdateDelay: 720,
          customUserAgent: 'niko-test',
        ),
      ),
    );
    final request = server.groupSaves.single;
    expect(request.type, nk.Group_Type.SUBSCRIPTION);
    expect(request.subscription.link, _subscriptionLink);
    expect(request.subscription.autoUpdateDelay, 720);
    expect(saved.id, isNot(0));
    expect(server.groupSaves.last.hasAutoSelect(), isFalse, reason: 'left as it is');
    expect((await daemon.saveGroup(const GroupRow(id: 0, name: 'Работа', autoSelect: true))).autoSelect, isTrue);
    expect(server.groupSaves.last.type, nk.Group_Type.BASIC);
    expect(server.groupSaves.last.hasSubscription(), isFalse);
    final groups = await daemon.groups();
    final sub = groups.singleWhere((g) => g.subscription);
    expect(
      (sub.name, sub.info!.link, sub.info!.autoUpdate, sub.info!.autoUpdateDelay, sub.info!.customUserAgent),
      ('Провайдер', _subscriptionLink, true, 720, 'niko-test'),
    );
    expect(groups.singleWhere((g) => !g.subscription).name, 'Работа');
  });
}
