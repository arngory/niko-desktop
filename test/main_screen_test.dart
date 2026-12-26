import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niko_desktop/app.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/daemon/release.dart';
import 'package:niko_desktop/l10n/strings.dart';
import 'package:niko_desktop/screens/faq_screen.dart';
import 'package:niko_desktop/screens/group_dialog.dart';
import 'package:niko_desktop/screens/profile_picker.dart';
import 'package:niko_desktop/screens/share_dialog.dart';
import 'package:niko_desktop/settings/settings_screen.dart';
import 'package:niko_desktop/state/connection_controller.dart';
import 'package:niko_desktop/state/rules_feed.dart';
import 'package:niko_desktop/state/settings_feed.dart';
import 'package:niko_desktop/state/profiles_feed.dart';
import 'package:niko_desktop/state/window_settings.dart';
import 'package:niko_desktop/ui/connect_button.dart';
import 'package:niko_desktop/ui/controls.dart';
import 'package:niko_desktop/ui/fields.dart';
import 'package:niko_desktop/ui/qr_code.dart';

import 'fonts.dart';

/// A test of profiles the window asked (NikoService.TestProfiles): its group and mode, the results the test gives it,
/// and whether the window stopped it.
class TestRun {
  TestRun(this.groupId, this.url) {
    results = StreamController<ProfileTest>(onCancel: () => cancelled = true);
  }

  final int groupId;
  final bool url;
  late final StreamController<ProfileTest> results;
  bool cancelled = false;
}

/// A Ping or a Trace the window asked (NikoService.Ping, Trace): its host, the steps the test gives it, and whether
/// the window cancelled the call.
class EchoRun<T> {
  EchoRun(this.host, [this.count = 0]) {
    steps = StreamController<T>(onCancel: () => cancelled = true);
  }

  final String host;
  final int count;
  late final StreamController<T> steps;
  bool cancelled = false;
}

/// A daemon in memory: the test says what the core does, and reads what the window asked.
class MemoryDaemon implements Daemon {
  final status = StreamController<ServiceState>.broadcast();
  final rates = StreamController<Traffic>.broadcast();
  final started = <String>[];
  int stopped = 0;
  DateTime at = DateTime.utc(2026, 11, 16, 20);
  Completer<void>? holdStart;

  @override
  Future<String> version() async => '1.14.4-niko';
  ServiceOwner whose = ServiceOwner.me;
  int claims = 0;
  int takeOvers = 0;
  @override
  Future<ServiceOwner> owner() async => whose;
  @override
  Future<void> claim() async {
    claims++;
    if (claimFails case final error?) throw error;
    whose = ServiceOwner.me;
  }

  GrpcError? claimFails;
  @override
  Future<void> takeOver() async {
    takeOvers++;
    whose = ServiceOwner.me;
  }

  @override
  Stream<ServiceState> serviceStatus() => status.stream;
  @override
  Stream<Traffic> traffic(Duration interval) => rates.stream;
  @override
  Future<DateTime> startedAt() async => at;
  @override
  Future<void> start(String config) async {
    started.add(config);
    await holdStart?.future;
  }

  @override
  Future<void> stop({bool whileConnecting = false}) async {
    stopped++;
    stoppedWhileConnecting.add(whileConnecting);
    await holdStop?.future;
  }

  /// A stop on its way: held until the test lets it go.
  Completer<void>? holdStop;

  final stoppedWhileConnecting = <bool>[];

  final logBatches = StreamController<LogBatch>.broadcast();
  int cleared = 0;
  final connectionBatches = StreamController<ConnectionBatch>.broadcast();
  final closedConnections = <String>[];
  int closedAll = 0;

  @override
  Stream<LogBatch> logs() => logBatches.stream;
  @override
  Future<void> clearLogs() async => cleared++;
  @override
  Stream<ConnectionBatch> connections(Duration interval) => connectionBatches.stream;
  @override
  Future<void> closeConnection(String id) async => closedConnections.add(id);
  @override
  Future<void> closeAllConnections() async => closedAll++;

  var reportList = <ReportEntry>[];
  final exportedReports = <String>[];
  @override
  Future<List<ReportEntry>> reports() async => reportList;
  @override
  Future<ReportArchive> exportReport(ReportEntry report) async {
    exportedReports.add(report.name);
    return ReportArchive('${report.name}.zip', 'PK'.codeUnits);
  }

  @override
  Future<void> markReportRead(ReportEntry report) async {}

  /// The STUN test: each run gets a stream of its own, fed by the test.
  final stunRuns = <(String, StreamController<StunProgress>)>[];
  /// Ping and Trace: each run gets a stream of its own, fed by the test; a run the daemon refuses at once is an error
  /// the call fails with ([echoRefusal]).
  final pingRuns = <EchoRun<PingStep>>[];
  final traceRuns = <EchoRun<TraceStep>>[];
  Object? echoRefusal;
  @override
  Stream<PingStep> ping(String host, {int count = 0}) {
    final refusal = echoRefusal;
    if (refusal != null) return Stream.error(refusal);
    final run = EchoRun<PingStep>(host, count);
    pingRuns.add(run);
    return run.steps.stream;
  }

  /// The window's updates: the version there is, the file's parts as the test gives them, what an installer comes to.
  Object? newer;
  int updateChecks = 0;
  Stream<UpdatePart> Function()? updateParts;
  Object installOutcome = InstallOutcome.started;
  final installedUpdates = <String>[];
  bool? updateThroughCore;
  @override
  Future<UpdateFound?> checkUpdate(UpdateKind kind, String installed, {bool throughCore = false}) async {
    updateChecks++;
    updateThroughCore = throughCore;
    return switch (newer) { null => null, final UpdateFound found => found, final error => throw error };
  }

  @override
  Stream<UpdatePart> fetchUpdate(UpdateKind kind, String installed, String version) => updateParts!();
  @override
  Future<InstallOutcome> installUpdate(String path) async {
    installedUpdates.add(path);
    return switch (installOutcome) { final InstallOutcome outcome => outcome, final error => throw error };
  }

  /// The connection test and the exit lookup: what each call answers (a value, or an error it fails with), and what
  /// was asked.
  Object connectionTest = 42;
  Object exitAnswer = const ExitAddress(provider: 'ipinfo', ip: '203.0.113.9', countryCode: 'NL', city: 'Amsterdam');
  int connectionTests = 0;
  final exitLookups = <String>[];
  @override
  Future<int> testConnection() async {
    connectionTests++;
    final answer = connectionTest;
    if (answer is int) return answer;
    throw answer;
  }

  @override
  Future<ExitAddress> exitAddress(String provider) async {
    exitLookups.add(provider);
    final answer = exitAnswer;
    if (answer is ExitAddress) return answer;
    throw answer;
  }

  @override
  Stream<TraceStep> trace(String host) {
    final refusal = echoRefusal;
    if (refusal != null) return Stream.error(refusal);
    final run = EchoRun<TraceStep>(host);
    traceRuns.add(run);
    return run.steps.stream;
  }

  /// NikoService's version: 1 for a daemon without the store and Connect.
  int api = 1;
  @override
  Future<NikoInfo> nikoInfo() async => NikoInfo(
        nikoVersion: '1.58.0',
        coreVersion: '1.14.4-niko',
        storeSchema: 0,
        api: api,
        connection: connection,
      );

  /// What the daemon says the core runs (Info.connection); null: it says nothing, as before 1.69.2.
  Connected? connection;

  final routeCalls = <({String host, int port, String network, String inbound, bool resolve})>[];
  Future<RouteVerdict> Function(String host, int port, String network, String inbound, bool resolve)? onRouteTest;

  @override
  Future<RouteVerdict> routeTest(
    String host,
    int port, {
    String network = 'tcp',
    String inbound = '',
    bool resolve = false,
  }) async {
    routeCalls.add((host: host, port: port, network: network, inbound: inbound, resolve: resolve));
    if (onRouteTest case final fn?) return fn(host, port, network, inbound, resolve);
    return const RouteVerdict(index: -1, rule: '', action: 'final', outbound: 'proxy');
  }

  @override
  Stream<StunProgress> stunTest(String server) {
    final steps = StreamController<StunProgress>();
    stunRuns.add((server, steps));
    return steps.stream;
  }

  /// The store: what the test puts in it, and the selection the window makes.
  final storeEvents = StreamController<StoreChange>.broadcast();
  var groupRows = <GroupRow>[const GroupRow(id: 1, name: '', ungrouped: true)];
  var profileRows = <ProfileRow>[];
  int selectedId = 0;
  int _revision = 0;

  @override
  Stream<StoreChange> storeChanges() async* {
    yield StoreChange(revision: _revision, reset: true);
    yield* storeEvents.stream;
  }

  bool profilesUnread = false;
  @override
  Future<List<ProfileRow>> profiles({int groupId = 0}) async => profilesUnread
      ? throw GrpcError.internal('the store is busy')
      : [for (final p in profileRows) if (groupId == 0 || p.groupId == groupId) p];
  int _nextId = 100;
  void _changed(StoreKind kind, List<int> ids) => storeEvents.add(StoreChange(revision: ++_revision, kind: kind, ids: ids));

  /// An input as the daemon would see it: a line with :// is a profile named by what follows its #.
  List<ProfileRow> _parse(String text, int groupId) => [
        for (final line in text.split('\n').map((l) => l.trim()).where((l) => l.contains('://')))
          ProfileRow(
            id: 0,
            groupId: groupId,
            order: 0,
            type: line.split('://').first.replaceAll('socks5', 'socks'),
            name: line.contains('#') ? line.split('#').last : line.split('://').first,
            address: '198.51.100.1:443',
          ),
      ];

  @override
  Future<ImportPreview> recognize(String text) async {
    if (text.trim().startsWith('rcinv1:')) {
      return const ImportPreview(
        kind: ImportKind.node,
        node: NodePreview(invite: true, host: '203.0.113.7', pinRequired: true, expires: 1790086400),
      );
    }
    if (text.trim().startsWith('https://')) return ImportPreview(kind: ImportKind.subscription, subscription: text.trim());
    final rows = _parse(text, 0);
    return rows.isEmpty ? const ImportPreview() : ImportPreview(kind: ImportKind.profiles, profiles: rows);
  }

  /// The files recognized and imported, by name; a file is read as its text of links here.
  final filesRecognized = <String>[];
  final filesImported = <String>[];

  @override
  Future<ImportPreview> recognizeFile(ImportFile file) {
    filesRecognized.add(file.name);
    return recognize(utf8.decode(file.bytes));
  }

  @override
  Future<List<int>> importFile(ImportFile file, {int groupId = 0}) {
    filesImported.add(file.name);
    return importLinks(utf8.decode(file.bytes), groupId: groupId);
  }

  @override
  Future<List<int>> importLinks(String text, {int groupId = 0}) async {
    final group = groupId == 0 ? groupRows.firstWhere((g) => g.ungrouped).id : groupId;
    final ids = <int>[];
    for (final row in _parse(text, group)) {
      final id = ++_nextId;
      profileRows.add(ProfileRow(id: id, groupId: group, order: id, type: row.type, name: row.name, address: row.address));
      ids.add(id);
    }
    _changed(StoreKind.profiles, ids);
    return ids;
  }

  /// What ShareProfile answers with instead of a link, to test a refusal.
  Object? shareError;

  @override
  Future<String> shareLink(int id) async {
    if (shareError case final error?) throw error;
    return 'socks5://shared.example:1080/#$id';
  }

  /// What ExportConfig answers with instead of a config.
  Object? exportError;

  @override
  Future<String> exportConfig(int id) async {
    if (exportError case final error?) throw error;
    return '{"outbounds": [$id]}';
  }

  /// A subscription's import makes a group of one profile, with what its provider said; the updates the window asked.
  final refreshed = <int>[];
  @override
  Future<TaskResult> importSubscription(String text) async {
    final group = ++_nextId;
    groupRows = [
      ...groupRows,
      GroupRow(
        id: group,
        name: 'Провайдер',
        subscription: true,
        profiles: 1,
        info: const SubscriptionInfo(used: 1073741824, total: 10737418240, lastUpdated: 1790000000),
      ),
    ];
    final id = ++_nextId;
    profileRows.add(ProfileRow(id: id, groupId: group, order: 1, type: 'socks', name: 'Из подписки', address: '192.0.2.80:1080'));
    _changed(StoreKind.groups, [group]);
    return TaskResult(line: 'Провайдер: 1 added, 0 changed, 0 deleted', groupId: group, ids: [id]);
  }

  @override
  Future<TaskResult> refreshSubscription(int groupId) async {
    refreshed.add(groupId);
    return TaskResult(line: 'Провайдер: no difference', groupId: groupId);
  }

  /// The profiles' tests the window asked: each with a stream of its own, which the test feeds and ends.
  final testRuns = <TestRun>[];
  @override
  Stream<ProfileTest> testProfiles({int groupId = 0, List<int> ids = const [], bool url = false}) {
    final run = TestRun(groupId, url);
    testRuns.add(run);
    return run.results.stream;
  }

  /// A raycontrol node's invite: «rcinv1:» and anything, which needs the PIN 123456; its import makes the node's
  /// group of two profiles. The nodes kept, the PINs and updates the window asked, the nodes it removed.
  var nodeRows = <NodeRow>[];
  final pins = <String>[];
  final nodeRefreshed = <String>[];
  final nodesDeleted = <String>[];

  @override
  Future<List<NodeRow>> nodes() async => nodeRows;

  /// The rules each node's subscription enforces, by its id; the checks of the lists the window asked.
  var nodeRulesOf = <String, NodeRulesInfo>{};
  var ruleChecks = 0;

  @override
  Stream<NodeCheckStep> checkNode(String id) {
    checkedNodes.add(id);
    return nodeCheck.stream;
  }

  final checkedNodes = <String>[];
  var nodeCheck = StreamController<NodeCheckStep>();

  @override
  Future<NodeRulesInfo> nodeRules(String id) async {
    if (nodeRulesError case final e?) throw e;
    return nodeRulesOf[id] ?? NodeRulesInfo(nodeId: id);
  }

  /// Why the rules are not read; null: they are.
  GrpcError? nodeRulesError;

  /// A node's admin API: what each method answers (a function of its request, or an error to throw), and what was asked.
  final adminAnswers = <String, Object? Function(Map<String, Object?> body)>{};
  final adminCalls = <(String, Map<String, Object?>)>[];

  @override
  Future<Map<String, Object?>> nodeAdmin(String id, String method, [Map<String, Object?> body = const {}]) async {
    adminCalls.add((method, body));
    final answer = adminAnswers[method];
    if (answer == null) throw const AdminError(code: 'unimplemented');
    return answer(body)! as Map<String, Object?>;
  }

  @override
  Future<void> clearTraffic(int groupId) async => trafficCleared.add(groupId);
  final trafficCleared = <int>[];

  @override
  Future<void> checkNodeRules() async => ruleChecks++;

  @override
  Future<TaskResult> importNode(String text, {String pin = ''}) async {
    pins.add(pin);
    if (pin != '123456') {
      return TaskResult(code: 9, error: 'the invite needs its PIN', pin: PinNeeded(host: '203.0.113.7', left: pin.isEmpty ? -1 : 2, wrong: pin.isNotEmpty));
    }
    final group = ++_nextId;
    groupRows = [...groupRows, GroupRow(id: group, name: 'Домашний узел', profiles: 2, nodeId: 'n1')];
    final ids = [++_nextId, ++_nextId];
    profileRows.add(ProfileRow(id: ids[0], groupId: group, order: 1, type: 'vmess', name: 'REALITY', address: '203.0.113.7:443'));
    profileRows.add(ProfileRow(id: ids[1], groupId: group, order: 2, type: 'hysteria', name: 'Hysteria2', address: '203.0.113.7:443'));
    nodeRows = [
      NodeRow(
        id: 'n1',
        host: '203.0.113.7',
        name: 'Домашний узел',
        note: 'Оплата до 5-го числа',
        groupId: group,
        profiles: 2,
        subscription: true,
        updated: 1790000000,
        expires: 1790259200,
        nextUpdate: 1790194400,
        traffic: const NodeTraffic(used: 966367641, limit: 1073741824, reset: 1790500000, nearLimit: true),
      ),
    ];
    _changed(StoreKind.groups, [group]);
    _changed(StoreKind.nodes, const []);
    return TaskResult(line: 'registered at 203.0.113.7 as user\nДомашний узел: 2 profiles', groupId: group, ids: ids, nodeId: 'n1');
  }

  @override
  Future<TaskResult> refreshNode(String id) async {
    nodeRefreshed.add(id);
    return TaskResult(line: 'Домашний узел: 2 profiles', nodeId: id);
  }

  /// The choices of this computer's showing on the nodes' networks.
  final lanChoices = <(String, bool)>[];

  @override
  Future<void> showOnNodeLan(String id, {required bool show}) async {
    if (refused.contains('lan')) throw GrpcError.failedPrecondition('the node has no subscription');
    lanChoices.add((id, show));
  }

  /// The trusted networks and the one now; a change of them is told as the daemon does (SETTINGS).
  HomeNetworks home = const HomeNetworks();

  void homeIs(HomeNetworks now) {
    home = now;
    _changed(StoreKind.settings, const []);
  }

  HomeNetworks _trusting(List<HomeNetwork> trusted) => HomeNetworks(
      trusted: trusted, interface: home.interface, router: home.router, key: home.key,
      active: trusted.any((n) => n.key == home.key));

  @override
  Future<HomeNetworks> homeNetworks() async => home;

  @override
  Future<void> trustNetwork(HomeNetwork network) async {
    if (refused.contains('trust')) throw GrpcError.failedPrecondition('this computer has left that network');
    homeIs(_trusting([...home.trusted, network]));
  }

  @override
  Future<void> forgetNetwork(String key) async =>
      homeIs(_trusting([for (final n in home.trusted) if (n.key != key) n]));

  @override
  Future<void> deleteNode(String id) async {
    nodesDeleted.add(id);
    final node = nodeRows.firstWhere((n) => n.id == id);
    nodeRows = [];
    groupRows = groupRows.where((g) => g.id != node.groupId).toList();
    profileRows.removeWhere((p) => p.groupId == node.groupId);
    _changed(StoreKind.groups, [node.groupId]);
    _changed(StoreKind.nodes, const []);
  }

  /// The profiles the window connected with, 0 for the selected one, and the modes it asked.
  final connected = <int>[];
  final connectModes = <ConnectMode?>[];

  /// A Connect on its way: held until the test lets it go, then [onConnect] says how it ends (it may throw).
  Completer<void>? holdConnect;
  Future<void> Function()? onConnect;
  @override
  Future<void> connect(int profileId, {ConnectMode? mode}) async {
    connected.add(profileId);
    connectModes.add(mode);
    await holdConnect?.future;
    await onConnect?.call();
  }

  /// The computer's settings as the daemon keeps them: a computer's defaults; [refused] are the names of those whose
  /// change it refuses, as a value out of its range.
  final settingValues = <String, Object>{...MemoryDaemon.defaultSettings};
  final refused = <String>{};
  final settingsChanged = <Map<String, Object>>[];

  /// NikoService's defaults of a computer (nikoconf.DesktopSettings).
  static const defaultSettings = <String, Object>{
    'serviceMode': 'proxy',
    'systemProxy': false,
    'tunImplementation': 0,
    'mtu': 9000,
    'ipv6Mode': 0,
    'globalAllowInsecure': false,
    'remoteDns': 'https://cloudflare-dns.com/dns-query\nhttps://dns.quad9.net/dns-query',
    'directDns': 'local',
    'enableFakeDns': true,
    'domainStrategyForRemote': '',
    'domainStrategyForDirect': '',
    'domainStrategyForServer': '',
    'dnsOptimisticCache': false,
    'bypassLanInCore': false,
    'mixedPort': 2080,
    'mixedUsername': '',
    'mixedPassword': '',
    'allowAccess': false,
    'trafficSniffing': 1,
    'resolveDestination': false,
    'refuseQuicOverStreams': false,
    'icmpNoLocalReply': false,
    'logLevel': 0,
    'programsMode': 0,
    'programs': '',
  };

  @override
  Future<Map<String, Object>> settings() async => {...settingValues};

  @override
  Future<Map<String, Object>> updateSettings(Map<String, Object> values) async {
    final bad = values.keys.where(refused.contains);
    if (bad.isNotEmpty) throw GrpcError.invalidArgument('invalid: ${bad.first}: out of range');
    settingsChanged.add(values);
    settingValues.addAll(values);
    _changed(StoreKind.settings, const []);
    return {...settingValues};
  }

  /// The beans of the profiles, by id, where the test gives them; else a profile's bean is its id alone.
  final profileBeans = <int, String>{};

  /// What the editor saved (NikoService.SaveProfile): a stored profile's new bean, or a new profile's (id 0) and its
  /// group; set, [saveRefusal] is the daemon's answer to either.
  final savedProfiles = <({int id, int groupId, String type, String beanJson})>[];
  GrpcError? saveRefusal;

  @override
  Future<SavedProfile> profile(int id) async =>
      SavedProfile(row: profileRows.firstWhere((p) => p.id == id), beanJson: profileBeans[id] ?? '{"id":$id}');

  @override
  Future<void> saveProfile(int id, {required String type, required String beanJson}) async {
    if (saveRefusal case final refusal?) throw refusal;
    final at = profileRows.indexWhere((p) => p.id == id);
    if (at < 0) throw GrpcError.notFound('no such profile');
    savedProfiles.add((id: id, groupId: profileRows[at].groupId, type: type, beanJson: beanJson));
    profileBeans[id] = beanJson;
    _changed(StoreKind.profiles, [id]);
  }

  @override
  Future<int> addProfile({required int groupId, required String type, required String beanJson}) async {
    if (saveRefusal case final refusal?) throw refusal;
    savedProfiles.add((id: 0, groupId: groupId, type: type, beanJson: beanJson));
    final id = ++_nextId;
    final was = beans[beanJson];
    profileRows.add(ProfileRow(
        id: id, groupId: groupId, order: id, type: type, name: was?.name ?? 'new', address: was?.address ?? ''));
    _changed(StoreKind.profiles, [id]);
    return id;
  }

  /// The rows of the beans the window read, to put them back as they were.
  final beans = <String, ProfileRow>{};

  @override
  Future<void> deleteProfiles(List<int> ids) async {
    for (final p in profileRows.where((p) => ids.contains(p.id))) {
      beans['{"id":${p.id}}'] = p;
    }
    profileRows.removeWhere((p) => ids.contains(p.id));
    _changed(StoreKind.profiles, ids);
    if (ids.contains(selectedId)) {
      selectedId = 0;
      _changed(StoreKind.selected, const []);
    }
  }

  @override
  Future<void> moveProfiles(List<int> ids, {required int groupId, int before = 0}) async {
    final moved = [
      for (final p in profileRows.where((p) => ids.contains(p.id)))
        ProfileRow(id: p.id, groupId: groupId, order: p.order, type: p.type, name: p.name, address: p.address, test: p.test),
    ];
    profileRows.removeWhere((p) => ids.contains(p.id));
    final at = before == 0 ? profileRows.length : profileRows.indexWhere((p) => p.id == before);
    profileRows.insertAll(at < 0 ? profileRows.length : at, moved);
    _changed(StoreKind.profiles, ids);
  }

  @override
  Future<List<GroupRow>> groups() async => groupsUnread ? throw GrpcError.internal('the store is busy') : groupRows;
  bool groupsUnread = false;

  /// A group the window saved (NikoService.SaveGroup): a new one gets the next id, one of its id is changed where it
  /// is; a subscription's address that is no http(s) URL is refused, as the daemon refuses it.
  @override
  Future<GroupRow> saveGroup(GroupRow group) async {
    final link = group.info?.link ?? '';
    if (group.subscription && !link.startsWith('https://') && !link.startsWith('http://')) {
      throw GrpcError.invalidArgument('invalid: the subscription\'s address is no http(s) URL');
    }
    final saved = GroupRow(
      id: group.id == 0 ? ++_nextId : group.id,
      name: group.name,
      ungrouped: group.ungrouped,
      subscription: group.subscription,
      info: group.info,
      autoSelect: group.autoSelect,
      frontProxy: group.frontProxy,
      landingProxy: group.landingProxy,
    );
    final at = groupRows.indexWhere((g) => g.id == saved.id);
    groupRows = at < 0 ? [...groupRows, saved] : [...groupRows.take(at), saved, ...groupRows.skip(at + 1)];
    _changed(StoreKind.groups, [saved.id]);
    return saved;
  }

  /// The groups the window deleted (NikoService.DeleteGroup), with their profiles.
  final deletedGroups = <int>[];
  @override
  Future<void> deleteGroup(int id) async {
    deletedGroups.add(id);
    groupRows = groupRows.where((g) => g.id != id).toList();
    profileRows = profileRows.where((p) => p.groupId != id).toList();
    _changed(StoreKind.groups, [id]);
  }

  @override
  Future<int> selected() async => selectedId;
  @override
  Future<void> select(int profileId) async {
    selectedId = profileId;
    storeEvents.add(StoreChange(revision: ++_revision, kind: StoreKind.selected, ids: [profileId]));
  }

  /// The rules as the daemon keeps them, and the rule-sets they name; the updates the window asked.
  var ruleRows = <RuleRow>[];
  var ruleSetRows = <RuleSetRow>[];
  final ruleSetUpdates = <(List<String>, bool)>[];

  /// Set: the update of the rule-sets is refused with this, as the daemon refuses it where no core of the user's runs.
  Object? ruleSetsRefusal;
  int _nextRule = 0;

  RuleRow _ordered(RuleRow r, int order) => RuleRow(
        id: r.id,
        name: r.name,
        order: order,
        enabled: r.enabled,
        domains: r.domains,
        ip: r.ip,
        port: r.port,
        sourcePort: r.sourcePort,
        network: r.network,
        source: r.source,
        protocol: r.protocol,
        outbound: r.outbound,
        programs: r.programs,
        dpiBypass: r.dpiBypass,
        config: r.config,
      );

  @override
  Future<List<RuleRow>> rules() async => [...ruleRows];

  @override
  Future<RuleRow> saveRule(RuleRow rule) async {
    if (rule.domains.contains('refused.example')) throw GrpcError.invalidArgument('invalid: the rule\'s JSON is not an object');
    final RuleRow saved;
    if (rule.id == 0) {
      saved = RuleRow(
        id: ++_nextRule,
        name: rule.name,
        order: ruleRows.length + 1,
        enabled: rule.enabled,
        domains: rule.domains,
        ip: rule.ip,
        port: rule.port,
        sourcePort: rule.sourcePort,
        network: rule.network,
        source: rule.source,
        protocol: rule.protocol,
        outbound: rule.outbound,
        programs: rule.programs,
        dpiBypass: rule.dpiBypass,
        config: rule.config,
      );
      ruleRows.add(saved);
    } else {
      final at = ruleRows.indexWhere((r) => r.id == rule.id);
      saved = _ordered(rule, ruleRows[at].order);
      ruleRows[at] = saved;
    }
    _changed(StoreKind.rules, [saved.id]);
    return saved;
  }

  @override
  Future<void> deleteRules(List<int> ids) async {
    ruleRows.removeWhere((r) => ids.contains(r.id));
    _changed(StoreKind.rules, ids);
  }

  @override
  Future<void> moveRules(List<int> ids, {int before = 0}) async {
    final moved = ruleRows.where((r) => ids.contains(r.id)).toList();
    ruleRows.removeWhere((r) => ids.contains(r.id));
    final at = before == 0 ? ruleRows.length : ruleRows.indexWhere((r) => r.id == before);
    ruleRows.insertAll(at, moved);
    ruleRows = [for (final (i, r) in ruleRows.indexed) _ordered(r, i + 1)];
    _changed(StoreKind.rules, ids);
  }

  static const russiaLists = [
    'srs:https://lists.example.com/geosite-ru-blocked.srs',
    'srs:https://lists.example.com/geoip-ru-blocked.srs',
  ];

  @override
  Future<PresetApplied> applyRussiaPreset({required String blockedName, required String directName}) async {
    final blocked = await saveRule(RuleRow(name: blockedName, domains: russiaLists[0], ip: russiaLists[1]));
    final direct = await saveRule(RuleRow(name: directName, domains: 'domain:ru', outbound: RuleOutbound.direct));
    ruleSetRows = [for (final item in russiaLists) RuleSetRow(item: item, url: item.substring(4), enabled: true)];
    _changed(StoreKind.ruleSets, const []);
    return PresetApplied(rules: [blocked, direct], ruleSets: russiaLists);
  }

  @override
  Future<RuleSetStatus> ruleSets() async => RuleSetStatus(ruleSets: [...ruleSetRows], updateHours: 24);

  @override
  Future<TaskResult> updateRuleSets({List<String> items = const [], bool force = false}) async {
    ruleSetUpdates.add((items, force));
    if (ruleSetsRefusal case final refusal?) throw refusal;
    ruleSetRows = [
      for (final r in ruleSetRows)
        RuleSetRow(
          item: r.item,
          url: r.url,
          enabled: r.enabled,
          downloaded: true,
          size: 812000,
          updated: 1790000000,
          kinds: r.item.contains('geoip') ? 2 : 1,
        ),
    ];
    _changed(StoreKind.ruleSets, const []);
    return TaskResult(line: 'rule-sets: ${ruleSetRows.length} fetched');
  }

  final locales = <String>[];

  @override
  Future<void> setLocale(String locale) async => locales.add(locale);

  @override
  Future<void> close() async {}
}

void main() {
  setUpAll(loadFonts);

  late MemoryDaemon daemon;
  late ConnectionController controller;
  // the clock of the tests: 42 minutes and 17 seconds after the core's start
  final daemonClock = DateTime.utc(2026, 11, 16, 20).add(const Duration(minutes: 42, seconds: 17));

  Future<void> show(
    WidgetTester tester, {
    Brightness brightness = Brightness.dark,
    String locale = 'ru',
    bool withDaemon = true,
    bool withConfig = true,
    String? daemonAddress,
    int api = 1,
    WindowSettings? settings,
    Directory? Function()? saveTo,
    Size size = const Size(960, 720),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    daemon = MemoryDaemon()..api = api;
    controller = ConnectionController(
      daemon: withDaemon ? daemon : null,
      loadConfig: withConfig ? () async => '{}' : null,
    )..attach();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      NikoApp(
        controller: controller,
        settings: settings,
        saveTo: saveTo ?? () => null,
        daemonAddress: daemonAddress ?? (withDaemon ? '127.0.0.1:18080' : ''),
        configName: withConfig && withDaemon ? 'direct.json' : '',
        locale: Locale(locale),
        brightness: brightness,
        now: () => daemon.at.add(const Duration(minutes: 42, seconds: 17)),
      ),
    );
    await tester.pump();
  }

  Future<void> core(WidgetTester tester, ServicePhase phase, [String error = '']) async {
    daemon.status.add(ServiceState(phase, error));
    await tester.pump();
    await tester.pump();
  }

  ConnectLook look(WidgetTester tester) => tester.widget<ConnectButton>(find.byType(ConnectButton)).look;

  // the pictures are compared on Linux, where they were made: text is drawn a little differently elsewhere
  Future<void> picture(String name) async {
    if (Platform.isLinux) await expectLater(find.byType(NikoApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('off: the button connects, nothing ticks', (tester) async {
    await show(tester);
    await core(tester, ServicePhase.idle);
    expect(find.text('Отключено'), findsOneWidget);
    expect(look(tester), ConnectLook.off);
    expect(find.bySemanticsLabel('Подключить'), findsOneWidget);
    expect(find.text('127.0.0.1:18080 · 1.14.4-niko'), findsOneWidget);
    await picture('main_off_dark');
  });

  testWidgets('a press starts the config and shows it at once; connected: the time and the rates', (tester) async {
    await show(tester);
    await core(tester, ServicePhase.idle);
    daemon.holdStart = Completer<void>();
    await tester.tap(find.byType(ConnectButton));
    await tester.pump();
    expect(daemon.started, ['{}']);
    // the daemon has not answered yet
    expect(find.text('Подключение'), findsOneWidget);
    expect(look(tester), ConnectLook.connecting);
    await picture('main_connecting_dark');

    daemon.holdStart!.complete();
    await core(tester, ServicePhase.started);
    daemon.rates.add(
      const Traffic(up: 312 * 1024, down: 4404019, upTotal: 12 * 1024 * 1024, downTotal: 409 * 1024 * 1024),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Подключено'), findsOneWidget);
    expect(find.text('00:42:17 · ↓ 4.2 MB/s · ↑ 312 KB/s'), findsOneWidget);
    expect(find.text('↓ 409 MB · ↑ 12 MB'), findsOneWidget);
    expect(look(tester), ConnectLook.on);
    expect(find.bySemanticsLabel('Отключить'), findsOneWidget);
    await picture('main_on_dark');

    await tester.tap(find.byType(ConnectButton));
    await tester.pump();
    expect(daemon.stopped, 1);
    await core(tester, ServicePhase.stopping);
    expect(find.text('Отключение'), findsOneWidget);
    await core(tester, ServicePhase.idle);
    expect(find.text('Отключено'), findsOneWidget);
    expect(find.textContaining('MB/s'), findsNothing);
  });

  testWidgets('the keyboard: Enter on the focused button connects', (tester) async {
    await show(tester);
    await core(tester, ServicePhase.idle);
    // the header first: five sections and the two views; then the button
    for (var stop = 0; stop < 8; stop++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    }
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(daemon.started, ['{}']);
    await core(tester, ServicePhase.started);
  });

  testWidgets('a failed start: the reason in words and an icon, the button retries', (tester) async {
    await show(tester, brightness: Brightness.light);
    await core(tester, ServicePhase.fatal, 'start service: listen tcp 127.0.0.1:2080: bind: address already in use');
    expect(find.text('Ошибка'), findsOneWidget);
    expect(find.text('Ошибка подключения'), findsOneWidget);
    expect(find.textContaining('address already in use'), findsOneWidget);
    expect(look(tester), ConnectLook.error);
    expect(find.bySemanticsLabel('Повторить'), findsOneWidget);
    await picture('main_error_light');
    await tester.tap(find.byType(ConnectButton));
    await tester.pump();
    expect(daemon.started, ['{}']);
  });

  testWidgets('no service: said, and the button does nothing', (tester) async {
    await show(tester, brightness: Brightness.light, withDaemon: false);
    expect(find.text('Служба не установлена'), findsOneWidget);
    expect(tester.widget<ConnectButton>(find.byType(ConnectButton)).onPressed, isNull);
    await picture('main_no_service_light');
  });

  testWidgets('the service silent: work without it is offered, taken once and remembered (D-STATE-SVC)', (tester) async {
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = WindowSettings.memory();
    var stopped = 0;
    final channel = ClientChannel('127.0.0.1', port: 9);
    final way = WithoutService(channel, channel, stopOwn: () => stopped++);
    final controller = ConnectionController(daemon: MemoryDaemon(), loadConfig: null, withoutService: way);
    addTearDown(controller.dispose);
    await tester.pumpWidget(NikoApp(controller: controller, settings: settings, locale: const Locale('ru')));
    controller
      ..link = LinkPhase.lost
      ..linkError = 'нет сокета';
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    controller.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('Служба не отвечает'), findsOneWidget);
    await tester.ensureVisible(find.text('Без службы'));
    await tester.tap(find.text('Без службы'));
    await tester.pump();
    expect((way.on, settings.withoutService, stopped), (true, true, 0));
    await tester.pump();
    expect(find.text('Без службы'), findsNothing);
    // back to the service: not while the core runs or a press is on its way, which would leave it with no window
    controller
      ..link = LinkPhase.ready
      ..service = const ServiceState(ServicePhase.started);
    expect((controller.setWithoutService(false), way.on, stopped), (false, true, 0));
    controller
      ..link = LinkPhase.lost
      ..busy = true;
    expect(controller.setWithoutService(false), isFalse);
    controller.busy = false;
    expect((controller.setWithoutService(false), way.on, stopped), (true, false, 1));
    await tester.pump();
  });

  testWidgets('another user\'s service: said, and taken over at a press alone', (tester) async {
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final daemon = MemoryDaemon()..whose = ServiceOwner.other;
    final controller = ConnectionController(daemon: daemon, loadConfig: null)..attach();
    await tester.pumpWidget(
      NikoApp(controller: controller, settings: WindowSettings.memory(), locale: const Locale('ru')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Службой пользуется другой пользователь'), findsOneWidget);
    expect(find.text('Служба не отвечает'), findsNothing);
    expect((daemon.takeOvers, daemon.claims), (0, 0));
    await tester.ensureVisible(find.text('Забрать'));
    await tester.tap(find.text('Забрать'));
    await tester.pumpAndSettle();
    expect((daemon.takeOvers, controller.link, controller.ownedByOther), (1, LinkPhase.ready, false));
    expect(find.text('Забрать'), findsNothing);
    controller.dispose();
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the portable archive: its own daemon alone, no way to the service and no switch', (tester) async {
    tester.view.physicalSize = const Size(1100, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = WindowSettings.memory();
    final channel = ClientChannel('127.0.0.1', port: 9);
    final way = WithoutService(channel, channel, stopOwn: () {}, only: true);
    final controller = ConnectionController(daemon: MemoryDaemon(), loadConfig: null, withoutService: way);
    addTearDown(controller.dispose);
    await tester.pumpWidget(NikoApp(controller: controller, settings: settings, locale: const Locale('ru')));
    controller.link = LinkPhase.lost;
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    controller.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('Без службы'), findsNothing);
    way.on = false;
    expect((controller.setWithoutService(false), way.on, settings.withoutService), (false, true, false));
    await tester.tap(find.text('Настройки').first);
    await tester.pumpAndSettle();
    expect(find.text('Без службы'), findsNothing);
    // the same place with a service to go to: the switch is there
    final installed = ConnectionController(
      daemon: MemoryDaemon(),
      loadConfig: null,
      withoutService: WithoutService(channel, channel, stopOwn: () {}, on: true),
    );
    addTearDown(installed.dispose);
    await tester.pumpWidget(
      NikoApp(key: UniqueKey(), controller: installed, settings: settings, locale: const Locale('ru')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Настройки').first);
    await tester.pumpAndSettle();
    expect(find.text('Без службы'), findsOneWidget);
  });

  testWidgets('no config: said, and the button does nothing', (tester) async {
    await show(tester, withConfig: false);
    await core(tester, ServicePhase.idle);
    expect(find.text('Нет конфига'), findsOneWidget);
    expect(tester.widget<ConnectButton>(find.byType(ConnectButton)).onPressed, isNull);
  });

  testWidgets('NikoService and no config: the selected profile connected in the mode chosen here (D-NAV-02)', (
    tester,
  ) async {
    await show(tester, brightness: Brightness.light, withConfig: false, api: 8);
    await daemon.select(9);
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    await core(tester, ServicePhase.idle);
    await settle();
    // the settings' mode, and no word of a missing config
    expect(find.text('Нет конфига'), findsNothing);
    final mode = find.byType(NikoSegmented<ConnectMode>);
    expect(tester.widget<NikoSegmented<ConnectMode>>(mode).value, ConnectMode.proxy);
    await picture('main_mode_light');

    // chosen while off: kept as the settings' mode, nothing started; the press connects in it
    await tester.tap(find.text('VPN'));
    await settle();
    expect(daemon.settingsChanged.last, {'serviceMode': 'vpn'});
    expect(daemon.connected, isEmpty);
    expect(tester.widget<NikoSegmented<ConnectMode>>(mode).value, ConnectMode.vpn);
    await tester.tap(find.byType(ConnectButton));
    await settle();
    expect(daemon.connected, [0]);
    expect(daemon.connectModes, [ConnectMode.vpn]);
    expect(daemon.started, isEmpty, reason: 'no config of the window\'s');

    // chosen while connected: the core started again in it
    await core(tester, ServicePhase.started);
    await tester.tap(find.text('Прокси'));
    await settle();
    expect(daemon.connectModes, [ConnectMode.vpn, ConnectMode.proxy]);
    expect(daemon.settingValues['serviceMode'], 'proxy');
    // the same mode again starts nothing
    await tester.tap(find.text('Прокси'));
    await settle();
    expect(daemon.connectModes, hasLength(2));
    // the button stops it
    await tester.tap(find.byType(ConnectButton));
    await settle();
    expect(daemon.stopped, 1);
  });

  testWidgets('a profile selected while connected: the connection goes over to it, in its mode', (tester) async {
    await show(tester, brightness: Brightness.light, withConfig: false, api: 17);
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    void runs(int id, {String mode = 'vpn'}) =>
        daemon.connection = Connected(running: id != 0, profileId: id, name: id == 0 ? '' : 'p$id', mode: id == 0 ? '' : mode);

    // off: the selection alone
    runs(0);
    await core(tester, ServicePhase.idle);
    await settle();
    await controller.switchProfile(2);
    expect(daemon.connected, isEmpty);

    // connected through another: Connect with the selection, in the mode it runs in, not the settings'
    runs(1);
    await core(tester, ServicePhase.started);
    await settle();
    daemon.onConnect = () async => runs(2);
    await controller.switchProfile(2);
    expect(daemon.connected, [0]);
    expect(daemon.connectModes, [ConnectMode.vpn]);
    // through it already
    await controller.switchProfile(2);
    expect(daemon.connected, hasLength(1));

    // two selected while a Connect is on its way: the last one after it, once
    final hold = daemon.holdConnect = Completer<void>();
    daemon.onConnect = () async => runs(daemon.connected.length == 2 ? 3 : 5);
    final first = controller.switchProfile(3);
    await settle();
    await controller.switchProfile(4);
    await controller.switchProfile(5);
    expect(daemon.connected, hasLength(2));
    hold.complete();
    await first;
    await settle();
    expect(daemon.connected, hasLength(3));
    expect(controller.connection?.profileId, 5);

    // the core runs another user's profile: it is not taken over
    daemon.connection = const Connected(running: true);
    await core(tester, ServicePhase.starting);
    await core(tester, ServicePhase.started);
    await settle();
    await controller.switchProfile(2);
    expect(daemon.connected, hasLength(3));
  });

  testWidgets('no profile yet: the main screen says so, and its button opens Adding, as the empty list does', (tester) async {
    await show(tester, withConfig: false, api: 15);
    await core(tester, ServicePhase.idle);
    await tester.pumpAndSettle();
    expect(find.text('Подключаться пока не к чему'), findsOneWidget);
    await tester.tap(find.byType(ConnectButton));
    await tester.pumpAndSettle();
    expect(daemon.connected, isEmpty);
    expect(find.text('Вставьте ссылку'), findsOneWidget);
    await tester.tap(find.text('Главная'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Узлы'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Добавить узел или подписку'));
    await tester.pumpAndSettle();
    expect(find.text('Вставьте ссылку'), findsOneWidget);

    // the first one added is selected: the button connects it; a second one leaves the choice as it is
    final feed = ProfilesFeed(controller);
    addTearDown(feed.dispose);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 2)];
    final first = await feed.add('socks5://198.51.100.40:1080#A');
    await feed.add('socks5://198.51.100.41:1080#B');
    expect(first, isNotEmpty);
    expect(daemon.selectedId, first.first);
    await tester.tap(find.text('Главная'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ConnectButton));
    await tester.pumpAndSettle();
    expect(daemon.connected, [0]);

    // none selected with some there: the button leads to the list
    await daemon.select(0);
    await tester.pumpAndSettle();
    expect(find.text('Профиль не выбран'), findsOneWidget);
    await tester.tap(find.byType(ConnectButton));
    await tester.pumpAndSettle();
    expect(daemon.connected, [0]);
    expect(find.text('ГРУППЫ').evaluate().isNotEmpty || find.text('Группы').evaluate().isNotEmpty, isTrue);
  });

  testWidgets('a setting or a rule changed while connected: in force at once, one start for several changes', (tester) async {
    await show(tester, brightness: Brightness.light, withConfig: false, api: 17);
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    final settings = SettingsFeed(controller);
    addTearDown(settings.dispose);
    final rules = RulesFeed(controller);
    addTearDown(rules.dispose);

    // off: kept for the next press
    daemon.connection = const Connected(running: false);
    await core(tester, ServicePhase.idle);
    await settle();
    await settings.save(flags: {'systemProxy': false});
    await tester.pump(ConnectionController.settle * 2);
    expect(daemon.connected, isEmpty);

    // connected: two changes, one start, in the mode it runs in
    daemon.connection = const Connected(running: true, profileId: 1, name: 'p1', mode: 'vpn');
    await core(tester, ServicePhase.started);
    await settle();
    await settings.save(texts: {'programs': 'firefox.exe'});
    await tester.pump(ConnectionController.settle ~/ 2);
    await settings.save(flags: {'systemProxy': true});
    await tester.pump(ConnectionController.settle ~/ 2);
    expect(daemon.connected, isEmpty);
    await tester.pump(ConnectionController.settle);
    await settle();
    expect(daemon.connected, [1]);
    expect(daemon.connectModes, [ConnectMode.vpn]);

    // what the core does not hold, and what the daemon refused: nothing
    await settings.save(flags: {'profileTrafficStatistics': true});
    daemon.refused.add('mixedPort');
    expect(await settings.save(texts: {'mixedPort': '1'}), isNotNull);
    await tester.pump(ConnectionController.settle * 2);
    expect(daemon.connected, hasLength(1));

    expect(await rules.save(const RuleRow(name: 'r', domains: 'example.com')), isNull);
    await tester.pump(ConnectionController.settle * 2);
    await settle();
    expect(daemon.connected, hasLength(2));

    // disconnected before the time has passed: it stays off
    await settings.save(flags: {'systemProxy': false});
    daemon.connection = const Connected(running: false);
    await core(tester, ServicePhase.idle);
    await settle();
    await tester.pump(ConnectionController.settle * 2);
    expect(daemon.connected, hasLength(2));
  });

  group('the connection check and the exit address (API 16)', () {
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    // the main screen scrolls: what is pressed is brought into view first
    Future<void> press(WidgetTester tester, String text) async {
      // a button's label, where the same words title a row too
      final buttons = find.ancestor(of: find.text(text), matching: find.byType(NikoTonalButton));
      final target = buttons.evaluate().isEmpty ? find.text(text) : buttons;
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
      await settle(tester);
    }

    testWidgets('offered while connected on API 16; the check shows the time, the exit only after the notice', (
      tester,
    ) async {
      await show(tester, withConfig: false, api: 16);
      await core(tester, ServicePhase.idle);
      await settle(tester);
      expect(find.text('Проверить соединение'), findsNothing, reason: 'nothing runs to check');

      await core(tester, ServicePhase.started);
      await settle(tester);
      await press(tester, 'Проверить соединение');
      expect(daemon.connectionTests, 1);
      expect(find.text('42 ms'), findsOneWidget);

      // the exit: the notice and the choice of the service first, nothing asked
      await press(tester, 'Адрес выхода');
      expect(find.text('Сервис узнает адрес ноды'), findsOneWidget);
      expect(daemon.exitLookups, isEmpty);
      await press(tester, 'ipinfo.io');
      await press(tester, 'Спросить');
      expect(daemon.exitLookups, ['ipinfo']);
      expect(find.text('Сервис узнает адрес ноды'), findsNothing);
      expect(find.textContaining('203.0.113.9 · NL · Amsterdam'), findsOneWidget);
      expect(find.textContaining('Ответил ipinfo.io'), findsOneWidget);

      // cancelled: nothing asked
      await press(tester, 'Адрес выхода');
      await press(tester, 'Отмена');
      expect(daemon.exitLookups, ['ipinfo']);

      // a stop forgets what was measured
      await core(tester, ServicePhase.idle);
      await settle(tester);
      expect(find.text('42 ms'), findsNothing);
      expect(find.textContaining('203.0.113.9'), findsNothing);
    });

    testWidgets('a refusal is said in the daemon\'s words; an older daemon is not offered either', (tester) async {
      await show(tester, withConfig: false, api: 16);
      daemon.connectionTest = GrpcError.unavailable('the test URL did not answer');
      daemon.exitAnswer = GrpcError.permissionDenied('another user\'s core');
      await core(tester, ServicePhase.started);
      await settle(tester);
      await press(tester, 'Проверить соединение');
      expect(find.textContaining('the test URL did not answer'), findsOneWidget);
      await press(tester, 'Адрес выхода');
      await press(tester, 'Спросить');
      expect(daemon.exitLookups, ['cloudflare'], reason: 'the first service by default');
      expect(find.textContaining('Cloudflare не ответил: '), findsOneWidget);
      expect(find.textContaining('another user\'s core'), findsOneWidget);
    });

    testWidgets('API 15: not offered', (tester) async {
      await show(tester, withConfig: false, api: 15);
      await core(tester, ServicePhase.started);
      await settle(tester);
      expect(find.text('Проверить соединение'), findsNothing);
      expect(find.text('Адрес выхода'), findsNothing);
    });
  });

  group('Connect through NikoService (API 15)', () {
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    // the daemon at 1.69.4 telling what it runs; the button connects the selected profile
    Future<void> shown(WidgetTester tester, {String locale = 'ru', Connected? runs}) async {
      await show(tester, withConfig: false, api: 15, locale: locale);
      daemon.connection = runs ?? const Connected(running: false);
      daemon.profileRows = [
        const ProfileRow(id: 5, groupId: 1, order: 1, type: 'socks', name: 'Старый', address: '192.0.2.5:1080'),
        const ProfileRow(id: 9, groupId: 1, order: 2, type: 'socks', name: 'Новый', address: '192.0.2.9:1080'),
      ];
      await daemon.select(9);
      await core(tester, ServicePhase.idle);
      await settle(tester);
    }

    bool pressable(WidgetTester tester) => tester.widget<ConnectButton>(find.byType(ConnectButton)).onPressed != null;

    testWidgets('a Connect longer than 90 s is waited for: connecting, the button cancels, then connected', (
      tester,
    ) async {
      await shown(tester);
      daemon.holdConnect = Completer<void>();
      daemon.onConnect = () async {
        daemon.connection = const Connected(running: true, profileId: 9, name: 'Новый', mode: 'proxy');
        daemon.status.add(const ServiceState(ServicePhase.started));
      };
      await tester.tap(find.byType(ConnectButton));
      await tester.pump();
      daemon.status.add(const ServiceState(ServicePhase.starting));
      await settle(tester);
      expect(daemon.connected, [0]);
      // a start with its knock, a resolver probe and a slipstream trial: more than the 90 s of a plain start
      await tester.pump(const Duration(seconds: 200));
      expect(find.text('Подключение'), findsOneWidget);
      expect(look(tester), ConnectLook.connecting);
      expect(find.text('Ошибка подключения'), findsNothing);
      // the window stays usable: the button is there, and says what a press does
      expect(pressable(tester), isTrue);
      expect(find.bySemanticsLabel('Отключить'), findsOneWidget);

      daemon.holdConnect!.complete();
      await settle(tester);
      expect(find.text('Подключено'), findsOneWidget);
      expect(look(tester), ConnectLook.on);
      expect(find.text('Ошибка подключения'), findsNothing);
      expect(daemon.stopped, 0);
      // the profile the core runs, and the selection is the same: no word of another
      expect(find.text('ТРАФИК ИДЁТ ЧЕРЕЗ'), findsOneWidget);
      expect(find.text('Новый'), findsOneWidget);
      expect(find.text('Прокси'), findsWidgets);
      expect(find.text('ВЫБРАН'), findsNothing);
    });

    testWidgets('a press while connecting cancels: Disconnecting, the stop with the Connect\'s time, no failure', (
      tester,
    ) async {
      await shown(tester);
      daemon.holdConnect = Completer<void>();
      daemon.holdStop = Completer<void>();
      daemon.onConnect = () async {
        daemon.status.add(const ServiceState(ServicePhase.fatal, 'start service: refused'));
        throw GrpcError.unknown('start service: refused; not connected: Старый (id 5) was stopped and did not start '
            'again (the service was stopped meanwhile)');
      };
      await tester.tap(find.byType(ConnectButton));
      await tester.pump();
      daemon.status.add(const ServiceState(ServicePhase.starting));
      await settle(tester);
      await tester.pump(const Duration(seconds: 100));
      expect(pressable(tester), isTrue);

      await tester.tap(find.byType(ConnectButton));
      await settle(tester);
      expect(daemon.stopped, 1);
      expect(daemon.stoppedWhileConnecting, [true]);
      // not pressed twice; the Connect has not answered yet
      expect(find.text('Отключение'), findsOneWidget);
      expect(pressable(tester), isFalse);

      // the Connect's start fails first (the core says FATAL), then the stop that waited for it ends the core
      daemon.holdConnect!.complete();
      await settle(tester);
      daemon.holdStop!.complete();
      daemon.status.add(const ServiceState(ServicePhase.idle));
      await settle(tester);
      // the refusal of a start the user cancelled is not shown as a failure
      expect(find.text('Ошибка подключения'), findsNothing);
      expect(find.textContaining('start service: refused'), findsNothing);
      expect(find.text('Отключение'), findsNothing);
    });

    testWidgets('a failed Connect that brought the earlier profile back: the failure, then the profile that runs', (
      tester,
    ) async {
      await shown(tester, runs: const Connected(running: true, profileId: 5, name: 'Старый', mode: 'vpn'));
      await core(tester, ServicePhase.started);
      daemon.onConnect = () async {
        daemon.status.add(const ServiceState(ServicePhase.starting));
        daemon.status.add(const ServiceState(ServicePhase.started));
        throw GrpcError.unknown('start service: unknown field "x"; connected again through Старый (id 5)');
      };
      // the sentence is the daemon's own, in English: what is shown of the state comes from Info.connection, which
      // here says the opposite of the sentence's words (a window that read them would name the wrong profile)
      daemon.connection = const Connected(running: true, profileId: 5, name: 'Старый', mode: 'vpn');
      await tester.tap(find.descendant(of: find.byType(NikoSegmented<ConnectMode>), matching: find.text('Прокси')));
      await settle(tester);
      expect(daemon.connected, [0]);
      expect(find.text('Ядро не приняло конфиг или не запустилось'), findsOneWidget);
      expect(find.textContaining('unknown field "x"'), findsOneWidget);
      expect(find.text('Подключено'), findsOneWidget);
      expect(find.text('ТРАФИК ИДЁТ ЧЕРЕЗ'), findsOneWidget);
      expect(find.text('Старый'), findsOneWidget);
      // the selection is another profile: said beside, as the selection and not connected
      expect(find.text('ВЫБРАН'), findsOneWidget);
      expect(find.text('Новый'), findsOneWidget);
      expect(find.text('не подключён'), findsOneWidget);
    });

    testWidgets('a changed setting it does not start with: said on the main screen and in Settings, the rest as it was', (
      tester,
    ) async {
      await shown(tester, runs: const Connected(running: true, profileId: 5, name: 'Старый', mode: 'vpn'));
      await core(tester, ServicePhase.started);
      daemon.onConnect = () async {
        daemon.status.add(const ServiceState(ServicePhase.starting));
        daemon.status.add(const ServiceState(ServicePhase.started));
        throw GrpcError.unknown('start service: address already in use; connected again through Старый (id 5)');
      };
      await tester.tap(find.text('Настройки'));
      await settle(tester);
      final page = tester.state(find.byType(SettingsScreen));
      controller.configChanged();
      await tester.pump(ConnectionController.settle);
      await settle(tester);
      expect(tester.state(find.byType(SettingsScreen)), same(page), reason: 'the page stays as it was scrolled');
      await tester.tap(find.text('Главная'));
      await settle(tester);
      const said = 'С этим изменением подключиться не вышло: соединение работает как раньше';
      expect(find.text('Подключено'), findsOneWidget);
      expect(find.text(said), findsOneWidget);
      // right under the status: seen without scrolling
      expect(tester.getTopLeft(find.text(said)).dy, lessThan(tester.getTopLeft(find.text('ТРАФИК ИДЁТ ЧЕРЕЗ')).dy));
      await tester.tap(find.text('Настройки'));
      await settle(tester);
      expect(find.text(said), findsOneWidget);
      expect(find.textContaining('address already in use'), findsOneWidget);
    });

    testWidgets('a failed Connect that left nothing: the failure, and Not connected', (tester) async {
      await shown(tester);
      daemon.onConnect = () async {
        daemon.status.add(const ServiceState(ServicePhase.fatal, 'start service: bind: address already in use'));
        throw GrpcError.unknown('start service: bind: address already in use; not connected');
      };
      await tester.tap(find.byType(ConnectButton));
      await settle(tester);
      expect(find.text('Ошибка'), findsOneWidget);
      expect(look(tester), ConnectLook.error);
      expect(find.text('Ядро не приняло конфиг или не запустилось'), findsOneWidget);
      // the daemon's own sentence, whole, is what the banner keeps (the core's raw status text is not preferred)
      expect(find.textContaining('address already in use; not connected'), findsOneWidget);
      expect(find.text('Не подключено'), findsOneWidget);
      expect(find.text('ТРАФИК ИДЁТ ЧЕРЕЗ'), findsNothing);
      expect(find.bySemanticsLabel('Повторить'), findsOneWidget);
    });

    testWidgets('a daemon that says nothing of what runs: no claim, the failure as before', (tester) async {
      await show(tester, withConfig: false, api: 15);
      daemon.connection = null;
      await daemon.select(9);
      await core(tester, ServicePhase.idle);
      await settle(tester);
      daemon.onConnect = () async {
        daemon.status.add(const ServiceState(ServicePhase.fatal, 'refused'));
        throw GrpcError.unknown('refused');
      };
      await tester.tap(find.byType(ConnectButton));
      await settle(tester);
      expect(find.text('Не подключено'), findsNothing);
      expect(find.text('ТРАФИК ИДЁТ ЧЕРЕЗ'), findsNothing);
      expect(find.text('Ядро не приняло конфиг или не запустилось'), findsOneWidget);
    });

    testWidgets('the core runs a profile the daemon does not name: no profile is claimed', (tester) async {
      await shown(tester, runs: const Connected(running: true));
      await core(tester, ServicePhase.started);
      expect(find.text('Подключено'), findsOneWidget);
      expect(find.text('ТРАФИК ИДЁТ ЧЕРЕЗ'), findsNothing);
      expect(find.text('ВЫБРАН'), findsNothing);
    });

    // each code the daemon documents for Connect (NikoService.Connect), and the window's own deadline and link
    final words = <int, (String, String)>{
      StatusCode.failedPrecondition: (
        'Подключиться нельзя: профиль или настройки не готовы',
        'Cannot connect: the profile or the settings are not ready',
      ),
      StatusCode.notFound: ('Такого профиля нет', 'There is no such profile'),
      StatusCode.invalidArgument: (
        'Профиль или настройки не подошли для подключения',
        'The profile or the settings do not fit a connection',
      ),
      StatusCode.unimplemented: ('Этот профиль служба подключить не может', 'The service cannot connect this profile'),
      StatusCode.permissionDenied: ('Службой владеет другой пользователь', 'Another user owns the service'),
      StatusCode.aborted: ('Подключение прервано, повторите', 'The connection was interrupted, try again'),
      StatusCode.unknown: (
        'Ядро не приняло конфиг или не запустилось',
        'The core refused the config or did not start',
      ),
      StatusCode.deadlineExceeded: (
        'Служба не ответила вовремя: подключение могло завершиться',
        'The service did not answer in time: the connection may have come up',
      ),
      StatusCode.unavailable: ('Служба не отвечает', 'The service does not answer'),
      StatusCode.internal: ('Ошибка подключения', 'Connection error'),
    };
    for (final MapEntry(key: code, value: (ru, en)) in words.entries) {
      testWidgets('${StatusCode.name(code)}: in the window\'s words, the daemon\'s sentence beside', (tester) async {
        await shown(tester);
        daemon.onConnect = () async {
          daemon.status.add(const ServiceState(ServicePhase.idle));
          throw GrpcError.custom(code, 'the daemon\'s sentence for ${StatusCode.name(code)}; not connected');
        };
        await tester.tap(find.byType(ConnectButton));
        await settle(tester);
        expect(find.text(ru), findsOneWidget);
        expect(find.text('the daemon\'s sentence for ${StatusCode.name(code)}; not connected'), findsOneWidget);
        expect(NikoStrings.of(const Locale('en')).connectFailure(code), en);
        expect(NikoStrings.of(const Locale('ru')).connectFailure(code), ru);
      });
    }
  });

  testWidgets('a config given: no mode here, the config is what starts', (tester) async {
    await show(tester, api: 8);
    await core(tester, ServicePhase.idle);
    expect(find.byType(NikoSegmented<ConnectMode>), findsNothing);
    await tester.tap(find.byType(ConnectButton));
    await tester.pump();
    expect(daemon.started, ['{}']);
    expect(daemon.connected, isEmpty);
  });

  testWidgets('English', (tester) async {
    await show(tester, locale: 'en');
    await core(tester, ServicePhase.idle);
    expect(find.text('Disconnected'), findsOneWidget);
    expect(find.bySemanticsLabel('Connect'), findsOneWidget);
    expect(find.text('DEVELOPMENT'), findsOneWidget);
  });

  group('the header', () {
    testWidgets('the simple view has the main screen and the log; the advanced one adds the connections', (
      tester,
    ) async {
      await show(tester);
      await core(tester, ServicePhase.idle);
      expect(find.text('Главная'), findsOneWidget);
      expect(find.text('Журнал'), findsOneWidget);
      expect(find.text('Соединения'), findsNothing);
      expect(find.bySemanticsLabel('Вид интерфейса'), findsOneWidget);

      await tester.tap(find.text('Расширенный'));
      await tester.pump();
      expect(find.text('Соединения'), findsOneWidget);
      // the view changes what is shown, not the connection
      expect(daemon.started, isEmpty);
      expect(daemon.stopped, 0);
      expect(find.byType(ConnectButton), findsOneWidget);

      await tester.tap(find.text('Соединения'));
      await tester.pump();
      expect(find.byType(ConnectButton), findsNothing);
      expect(find.text('Подключение выключено'), findsOneWidget);
      // back to the simple view: the section it does not have gives way to the main screen
      await tester.tap(find.text('Простой'));
      await tester.pump();
      expect(find.text('Соединения'), findsNothing);
      expect(find.byType(ConnectButton), findsOneWidget);
    });

    testWidgets('the keyboard reaches the sections and the view', (tester) async {
      await show(tester);
      await core(tester, ServicePhase.idle);
      // 1=Главная, 2=Узлы, 3=Проверка маршрута, 4=Журнал
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.byType(ConnectButton), findsNothing);
      expect(find.text('Журнал пуст'), findsOneWidget);
    });
  });

  group('the narrow window', () {
    testWidgets('the sections fold into three bars, which open them as a list', (tester) async {
      await show(tester, size: const Size(600, 640));
      await core(tester, ServicePhase.idle);
      // the sections are not in the line, the bars are
      expect(find.text('Журнал'), findsNothing);
      expect(find.bySemanticsLabel('Разделы'), findsOneWidget);
      await picture('narrow_dark');
      await tester.tap(find.bySemanticsLabel('Разделы'));
      await tester.pump();
      expect(find.text('Главная'), findsOneWidget);
      expect(find.text('Журнал'), findsOneWidget);
      await picture('narrow_menu_dark');
      // a choice opens the section and closes the list
      await tester.tap(find.text('Журнал'));
      await tester.pump();
      expect(find.text('Журнал пуст'), findsOneWidget);
      expect(find.text('Главная'), findsNothing);
      // Escape closes it too, and so does a press outside it
      await tester.tap(find.bySemanticsLabel('Разделы'));
      await tester.pump();
      expect(find.text('Главная'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('Главная'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Разделы'));
      await tester.pump();
      await tester.tapAt(const Offset(500, 600));
      await tester.pump();
      expect(find.text('Главная'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a window grown wide again shows the sections in the line', (tester) async {
      await show(tester, size: const Size(600, 640));
      await core(tester, ServicePhase.idle);
      await tester.tap(find.bySemanticsLabel('Разделы'));
      await tester.pump();
      tester.view.physicalSize = const Size(960, 720);
      await tester.pump();
      await tester.pump();
      expect(find.bySemanticsLabel('Разделы'), findsOneWidget);
      // one of each: the list closed when the line came back
      expect(find.text('Журнал'), findsOneWidget);
    });
  });

  group('the view remembered', () {
    testWidgets('the window opens in the view chosen last time, and keeps a new choice', (tester) async {
      final settings = WindowSettings.memory(advanced: true);
      await show(tester, settings: settings);
      await core(tester, ServicePhase.idle);
      expect(find.text('Соединения'), findsOneWidget);
      await tester.tap(find.text('Простой'));
      await tester.pump();
      expect(settings.advanced, isFalse);
      expect(find.text('Соединения'), findsNothing);
    });
  });

  group('the log', () {
    Future<void> openLog(WidgetTester tester, {Brightness brightness = Brightness.dark}) async {
      await show(tester, brightness: brightness);
      await core(tester, ServicePhase.started);
      await tester.tap(find.text('Журнал'));
      await tester.pump();
    }

    testWidgets('the core\'s lines, an error in the danger colour, and the clearing', (tester) async {
      await openLog(tester);
      expect(find.text('Журнал пуст'), findsOneWidget);
      expect(find.bySemanticsLabel('Журнал ядра'), findsOneWidget);
      daemon.logBatches.add(
        const LogBatch([
          LogLine(LogSeverity.info, 'INFO[0000] sing-box started (0.23s)'),
          LogLine(
            LogSeverity.debug,
            'DEBUG[0000] outbound/knock[proxy-knock]: UDP <node>:443 goes to the slot port 42028',
          ),
          LogLine(LogSeverity.info, 'INFO[0001] outbound/naive[proxy]: outbound connection to www.example.com:443'),
          LogLine(LogSeverity.error, 'ERROR[0011] connection: connection download closed: remote error: timeout'),
          LogLine(LogSeverity.info, 'INFO[0028] raycontrol: switching from naive to hy2, which works on this network'),
        ], reset: true),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Журнал пуст'), findsNothing);
      expect(find.textContaining('sing-box started'), findsOneWidget);
      final error = tester.widget<Text>(find.textContaining('remote error: timeout'));
      final quiet = tester.widget<Text>(find.textContaining('slot port 42028'));
      final plain = tester.widget<Text>(find.textContaining('sing-box started'));
      expect({error.style!.color, quiet.style!.color, plain.style!.color}.length, 3);
      await picture('log_dark');

      await tester.tap(find.bySemanticsLabel('Очистить журнал'));
      await tester.pump();
      expect(daemon.cleared, 1);
      // the daemon answers a clearing with a reset
      daemon.logBatches.add(const LogBatch([], reset: true));
      await tester.pump();
      await tester.pump();
      expect(find.text('Журнал пуст'), findsOneWidget);
    });

    testWidgets('the newest line is in view, and stays there as lines come', (tester) async {
      await openLog(tester);
      Future<void> frames() async {
        for (var frame = 0; frame < 5; frame++) {
          await tester.pump();
        }
      }

      daemon.logBatches.add(
        LogBatch([for (var i = 1; i <= 200; i++) LogLine(LogSeverity.info, 'line $i')], reset: true),
      );
      await frames();
      expect(find.text('line 200'), findsOneWidget);
      expect(find.text('line 1'), findsNothing);
      daemon.logBatches.add(const LogBatch([LogLine(LogSeverity.info, 'line 201')]));
      await frames();
      expect(find.text('line 201'), findsOneWidget);

      // the user scrolled up to read: new lines do not pull the view back down
      await tester.drag(find.text('line 195'), const Offset(0, 300));
      await frames();
      expect(find.text('line 201'), findsNothing);
      daemon.logBatches.add(const LogBatch([LogLine(LogSeverity.info, 'line 202')]));
      await frames();
      expect(find.text('line 202'), findsNothing);
      // a clearing starts over at the end
      daemon.logBatches.add(LogBatch([for (var i = 1; i <= 90; i++) LogLine(LogSeverity.info, 'new $i')], reset: true));
      await frames();
      expect(find.text('new 90'), findsOneWidget);
    });

    testWidgets('errors alone: the others hidden, new ones as they come', (tester) async {
      await openLog(tester);
      daemon.logBatches.add(const LogBatch([
        LogLine(LogSeverity.info, 'started'),
        LogLine(LogSeverity.error, 'refused'),
        LogLine(LogSeverity.warn, 'slow'),
      ], reset: true));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Ошибки'));
      await tester.pump();
      expect(find.text('refused'), findsOneWidget);
      expect(find.text('started'), findsNothing);
      expect(find.text('slow'), findsNothing);
      daemon.logBatches.add(const LogBatch([LogLine(LogSeverity.info, 'later'), LogLine(LogSeverity.fatal, 'over')]));
      await tester.pump();
      await tester.pump();
      expect(find.text('over'), findsOneWidget);
      expect(find.text('later'), findsNothing);
      daemon.logBatches.add(const LogBatch([LogLine(LogSeverity.info, 'anew')], reset: true));
      await tester.pump();
      await tester.pump();
      expect(find.text('Ошибок нет'), findsOneWidget);
      await tester.tap(find.text('Все'));
      await tester.pump();
      expect(find.text('anew'), findsOneWidget);
    });

    testWidgets('the NAT tool beside the log: the server typed, the steps, the result in words', (tester) async {
      await openLog(tester);
      expect(find.text('Инструменты'), findsOneWidget);
      expect(find.text('Поведение NAT'), findsOneWidget);
      await tester.enterText(find.byType(EditableText).first, 'stun.example.net:3478');
      await tester.tap(find.text('Определить'));
      await tester.pump();
      expect(daemon.stunRuns.single.$1, 'stun.example.net:3478');
      final steps = daemon.stunRuns.single.$2;
      // one test at a time
      await tester.tap(find.text('Определить'));
      expect(daemon.stunRuns, hasLength(1));

      steps.add(const StunProgress(externalAddress: '203.0.113.7:40312', latencyMs: 31));
      await tester.pump();
      expect(find.text('203.0.113.7:40312'), findsOneWidget);
      expect(find.text('Сопоставление'), findsNothing);
      steps.add(
        const StunProgress(
          externalAddress: '203.0.113.7:40312',
          latencyMs: 31,
          mapping: NatBehaviour.endpointIndependent,
          filtering: NatBehaviour.addressAndPortDependent,
          natTypeSupported: true,
          isFinal: true,
        ),
      );
      await tester.pump();
      expect(find.text('не зависит от адреса назначения'), findsOneWidget);
      expect(find.text('зависит от адреса и порта'), findsOneWidget);
      expect(find.text('31 ms'), findsOneWidget);
      await picture('log_tools_dark');

      // Enter in the field runs it again; a failure is said in the daemon's words
      await tester.showKeyboard(find.byType(EditableText).first);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(daemon.stunRuns, hasLength(2));
      daemon.stunRuns.last.$2.add(const StunProgress(isFinal: true, error: 'no answer from stun.example.net:3478'));
      await tester.pump();
      expect(find.text('NAT не определён'), findsOneWidget);
      expect(find.text('no answer from stun.example.net:3478'), findsOneWidget);
      expect(find.text('Сопоставление'), findsNothing);
    });

    testWidgets('the core stopped during a check: nothing of it shown, said, its late steps not read', (tester) async {
      await openLog(tester);
      await tester.tap(find.text('Определить'));
      await tester.pump();
      final steps = daemon.stunRuns.single.$2;
      steps.add(const StunProgress(externalAddress: '203.0.113.7:40312', latencyMs: 31));
      await tester.pump();
      expect(find.text('203.0.113.7:40312'), findsOneWidget);
      await core(tester, ServicePhase.stopping);
      expect(find.text('203.0.113.7:40312'), findsNothing);
      expect(find.text('Подключение остановилось во время проверки: подключитесь и проверьте снова'), findsOneWidget);
      // the closed sockets read as a NAT that lets nothing in: not shown as a measurement
      steps.add(
        const StunProgress(
          externalAddress: '203.0.113.7:40312',
          filtering: NatBehaviour.addressAndPortDependent,
          natTypeSupported: true,
          isFinal: true,
        ),
      );
      await tester.pump();
      expect(find.text('Фильтрация'), findsNothing);
      await core(tester, ServicePhase.started);
      expect(find.text('Подключение остановилось во время проверки: подключитесь и проверьте снова'), findsNothing);
      // stopped again with no check running: the plain note, not the interrupted check's
      await core(tester, ServicePhase.stopping);
      expect(find.text('Подключение остановилось во время проверки: подключитесь и проверьте снова'), findsNothing);
      expect(find.text('Проверка идёт через подключение: сначала подключитесь'), findsOneWidget);
      await core(tester, ServicePhase.started);
      await tester.tap(find.text('Определить'));
      await tester.pump();
      expect(daemon.stunRuns, hasLength(2));
    });

    testWidgets('a window crossing the width keeps the typed server and the log', (tester) async {
      await openLog(tester);
      daemon.logBatches.add(
        LogBatch([for (var i = 1; i <= 200; i++) LogLine(LogSeverity.info, 'line $i')], reset: true),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
      await tester.enterText(find.byType(EditableText).first, 'stun.example.net:3478');
      await tester.pump();
      expect(find.text('line 200'), findsOneWidget);
      tester.view.physicalSize = const Size(800, 720);
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
      expect(find.text('stun.example.net:3478'), findsOneWidget);
      expect(find.text('line 200'), findsOneWidget);
      tester.view.physicalSize = const Size(960, 720);
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
      expect(find.text('stun.example.net:3478'), findsOneWidget);
      expect(find.text('line 200'), findsOneWidget);
    });

    testWidgets('the NAT tool with the core off: says to connect, and does nothing', (tester) async {
      await show(tester);
      await tester.tap(find.text('Журнал'));
      await tester.pump();
      expect(find.text('Проверка идёт через подключение: сначала подключитесь'), findsOneWidget);
      await tester.tap(find.text('Определить'));
      await tester.pump();
      expect(daemon.stunRuns, isEmpty);
      await core(tester, ServicePhase.started);
      expect(find.text('Проверка идёт через подключение: сначала подключитесь'), findsNothing);
    });

    testWidgets('a narrow window: the tools under the log, nothing overflows', (tester) async {
      await show(tester, brightness: Brightness.light, size: const Size(800, 720));
      daemon.reportList = [ReportEntry(ReportKind.crash, 'crash-1', DateTime(2026, 11, 17, 0, 41))];
      await core(tester, ServicePhase.started);
      await tester.tap(find.text('Журнал'));
      await tester.pump();
      await tester.pump();
      final log = tester.getRect(find.bySemanticsLabel('Журнал ядра'));
      final tools = tester.getRect(find.text('Инструменты'));
      expect(tools.top, greaterThan(log.bottom));
      await picture('log_tools_narrow_light');
      tester.view.physicalSize = const Size(320, 360);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a crash the daemon kept: said above the log, saved by its action', (tester) async {
      late Directory folder;
      await tester.runAsync(() async => folder = await Directory.systemTemp.createTemp('niko-save-'));
      addTearDown(() => folder.deleteSync(recursive: true));
      await show(tester, brightness: Brightness.light, saveTo: () => folder);
      daemon.reportList = [ReportEntry(ReportKind.crash, 'crash-1', DateTime(2026, 11, 17, 0, 41))];
      await core(tester, ServicePhase.started);
      await tester.tap(find.text('Журнал'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Прошлый запуск завершился сбоем'), findsOneWidget);
      expect(find.text('17.11.2026 00:41'), findsOneWidget);
      await picture('log_report_light');
      await tester.runAsync(() async => tester.tap(find.text('Экспорт')));
      // until the window says it saved: the file is there as soon as it is opened (on Windows too), the archive still
      // being written into it and the file still open
      for (var i = 0; i < 150 && find.text('Сохранено').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      expect(daemon.exportedReports, ['crash-1']);
      expect(find.text('Сохранено'), findsOneWidget);
      expect(find.textContaining('crash-1.zip'), findsOneWidget);
      expect(find.text('Прошлый запуск завершился сбоем'), findsNothing);
    });

    testWidgets('the log copied whole, and said', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await show(tester);
      await core(tester, ServicePhase.started);
      await tester.tap(find.text('Журнал'));
      await tester.pump();
      daemon.logBatches.add(
        const LogBatch([
          LogLine(LogSeverity.info, 'INFO[0000] one'),
          LogLine(LogSeverity.error, 'ERROR[0001] two'),
        ], reset: true),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Скопировать журнал'));
      await tester.pump();
      await tester.pump();
      expect(copied, 'INFO[0000] one\nERROR[0001] two');
      expect(find.text('Журнал скопирован'), findsOneWidget);
    });

    testWidgets('the log is read only while its screen is shown', (tester) async {
      await show(tester);
      await core(tester, ServicePhase.idle);
      expect(daemon.logBatches.hasListener, isFalse);
      await tester.tap(find.text('Журнал'));
      await tester.pump();
      expect(daemon.logBatches.hasListener, isTrue);
      await tester.tap(find.text('Главная'));
      await tester.pump();
      expect(daemon.logBatches.hasListener, isFalse);
    });
  });

  group('the connections', () {
    final opened = daemonClock.subtract(const Duration(minutes: 4));
    ConnectionInfo one(
      String id,
      String destination, {
      String domain = '',
      String process = '',
      String rule = '',
      String outbound = 'arngory · naive',
      String type = 'naive',
      String network = 'tcp',
      String protocol = '',
      int up = 0,
      int down = 0,
      Duration age = const Duration(minutes: 4),
    }) => ConnectionInfo(
      id: id,
      network: network,
      destination: destination,
      domain: domain,
      protocol: protocol,
      process: process,
      rule: rule,
      outbound: outbound,
      outboundType: type,
      createdAt: opened.add(const Duration(minutes: 4)).subtract(age),
      up: up,
      down: down,
    );

    Future<void> openConnections(WidgetTester tester, {Brightness brightness = Brightness.light}) async {
      await show(tester, brightness: brightness);
      await core(tester, ServicePhase.started);
      await tester.tap(find.text('Расширенный'));
      await tester.pump();
      await tester.tap(find.text('Соединения'));
      await tester.pump();
      daemon.connectionBatches.add(
        ConnectionBatch([
          ConnectionChange.opened(
            one(
              'a',
              '93.184.216.34:443',
              domain: 'www.example.com',
              process: r'C:\Program Files\Browser\browser.exe',
              protocol: 'tls',
              up: 1258291,
              down: 50331648,
            ),
          ),
          ConnectionChange.opened(
            one(
              'b',
              '203.0.113.9:443',
              domain: 'video.example.net',
              process: '/usr/bin/browser',
              network: 'udp',
              protocol: 'quic',
              up: 6291456,
              down: 325058560,
              age: const Duration(minutes: 12),
            ),
          ),
          ConnectionChange.opened(
            one(
              'c',
              '198.51.100.4:443',
              domain: 'bank.example.ru',
              process: 'browser',
              rule: 'rule_set=geoip-ru',
              outbound: 'direct',
              type: 'direct',
              up: 98304,
              down: 839680,
              age: const Duration(seconds: 75),
            ),
          ),
          ConnectionChange.opened(
            one(
              'd',
              '10.0.0.7:22',
              process: '/usr/bin/ssh',
              rule: 'domain_suffix=corp.example',
              up: 9216,
              down: 14336,
              age: const Duration(minutes: 38),
            ),
          ),
        ], reset: true),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('each one: the target, the program, the rule, the way, the bytes and the age', (tester) async {
      await openConnections(tester);
      expect(find.text('открыто 4'), findsOneWidget);
      expect(find.text('www.example.com:443'), findsOneWidget);
      expect(find.text('browser · TCP (tls) · правило: остальное →'), findsOneWidget);
      expect(find.text('↓ 48 MB ↑ 1.2 MB · 4 min'), findsOneWidget);
      expect(find.text('browser · UDP (quic) · правило: остальное →'), findsOneWidget);
      expect(find.text('10.0.0.7:22'), findsOneWidget);
      expect(find.text('ssh · TCP · правило: domain_suffix=corp.example →'), findsOneWidget);
      expect(find.text('↓ 820 KB ↑ 96 KB · 1 min'), findsOneWidget);
      expect(find.text('DIRECT'), findsOneWidget);
      expect(find.text('ARNGORY · NAIVE'), findsNWidgets(3));
      await picture('connections_light');
    });

    testWidgets('a change moves the bytes; a closed one goes', (tester) async {
      await openConnections(tester);
      daemon.connectionBatches.add(
        const ConnectionBatch([ConnectionChange.moved('d', 1024, 2048), ConnectionChange.closed('b')]),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('открыто 3'), findsOneWidget);
      expect(find.text('video.example.net:443'), findsNothing);
      expect(find.text('↓ 16 KB ↑ 10 KB · 38 min'), findsOneWidget);
    });

    testWidgets('closing one, and all', (tester) async {
      await openConnections(tester);
      await tester.tap(find.bySemanticsLabel('Закрыть соединение с bank.example.ru:443'));
      await tester.pump();
      expect(daemon.closedConnections, ['c']);
      await tester.tap(find.text('Закрыть все'));
      await tester.pump();
      expect(daemon.closedAll, 1);
    });

    testWidgets('the search narrows the list by any of its words', (tester) async {
      await openConnections(tester);
      await tester.enterText(find.byType(EditableText), 'SSH');
      await tester.pump();
      expect(find.text('10.0.0.7:22'), findsOneWidget);
      expect(find.text('www.example.com:443'), findsNothing);
      // the count is of what is open, not of what is shown
      expect(find.text('открыто 4'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'direct');
      await tester.pump();
      expect(find.text('bank.example.ru:443'), findsOneWidget);
      expect(find.text('10.0.0.7:22'), findsNothing);
    });

    testWidgets('the core stopped: said, and nothing to close', (tester) async {
      await openConnections(tester, brightness: Brightness.dark);
      await core(tester, ServicePhase.idle);
      expect(find.text('Подключение выключено'), findsOneWidget);
      expect(find.text('открыто 0'), findsOneWidget);
      expect(find.text('www.example.com:443'), findsNothing);
      await picture('connections_idle_dark');
    });

    testWidgets('a narrow window: nothing overflows', (tester) async {
      await openConnections(tester);
      tester.view.physicalSize = const Size(420, 480);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Узлы: the groups, the profiles of one, the selected one; a press selects', (tester) async {
    await show(tester, brightness: Brightness.light);
    await core(tester, ServicePhase.idle);
    daemon.groupRows = [
      const GroupRow(id: 1, name: '', ungrouped: true, profiles: 2),
      const GroupRow(id: 2, name: 'Работа', profiles: 1),
    ];
    daemon.profileRows = [
      const ProfileRow(id: 1, groupId: 1, order: 1, type: 'naive', name: 'Хельсинки', address: '203.0.113.7:443'),
      const ProfileRow(id: 2, groupId: 1, order: 2, type: 'ss', name: 'Амстердам', address: '198.51.100.20:8443'),
      const ProfileRow(id: 3, groupId: 2, order: 1, type: 'socks', name: 'Офис', address: '192.0.2.10:1080'),
    ];
    daemon.selectedId = 2;
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    await tester.tap(find.text('Узлы'));
    await settle();
    expect(find.text('Свои профили'), findsNWidgets(2), reason: 'the group in the panel and as the title');
    expect(find.text('вручную и по ссылкам · 2'), findsOneWidget);
    expect(find.text('Хельсинки'), findsOneWidget);
    expect(find.text('Офис'), findsNothing);
    List<bool> radios() => tester.widgetList<NikoRadio>(find.byType(NikoRadio)).map((r) => r.on).toList();
    expect(radios(), [false, true]);
    await picture('nodes_light');

    await tester.tap(find.text('Хельсинки'));
    await settle();
    expect(daemon.selectedId, 1);
    expect(radios(), [true, false], reason: 'the list follows the daemon\'s SELECTED');

    await tester.tap(find.text('Работа'));
    await settle();
    expect(find.text('Офис'), findsOneWidget);
    expect(find.text('Хельсинки'), findsNothing);
    expect(radios(), [false], reason: 'the selected profile is in another group');
  });

  testWidgets('Узлы: «Проверить все» pings the group, each result in its row as it comes; the URL test refused; '
      'a stop ends the call (D-MAIN-08, -12, D-PROFILE-06)', (tester) async {
    await show(tester, brightness: Brightness.light, api: 12);
    await core(tester, ServicePhase.idle);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 3)];
    daemon.profileRows = [
      const ProfileRow(id: 1, groupId: 1, order: 1, type: 'naive', name: 'Хельсинки', address: '203.0.113.7:443'),
      const ProfileRow(id: 2, groupId: 1, order: 2, type: 'ss', name: 'Амстердам', address: '198.51.100.20:8443'),
      const ProfileRow(
        id: 3,
        groupId: 1,
        order: 3,
        type: 'socks',
        name: 'Офис',
        address: '192.0.2.10:1080',
        test: ProfileTest(id: 3, status: TestStatus.available, pingMs: 950),
      ),
    ];
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    await tester.tap(find.text('Узлы'));
    await settle();
    // the last test's result read with the rows: a slow one, one bar of three
    expect(find.text('950 мс'), findsOneWidget);
    expect(find.bySemanticsLabel('пинг 950 мс, 1 из 3'), findsOneWidget);

    await tester.tap(find.text('Проверить все'));
    await settle();
    expect(daemon.testRuns.single.groupId, 1);
    expect(daemon.testRuns.single.url, isFalse);
    expect(find.text('Остановить'), findsOneWidget);
    expect(find.text('Проверить все'), findsNothing);
    final run = daemon.testRuns.single;
    run.results.add(const ProfileTest(id: 1, status: TestStatus.available, pingMs: 120));
    await settle();
    expect(find.text('120 мс'), findsOneWidget, reason: 'a result shows as it comes');
    expect(find.bySemanticsLabel('пинг 120 мс, 3 из 3'), findsOneWidget);
    run.results.add(const ProfileTest(id: 2, status: TestStatus.unreachable, error: 'refused'));
    // one the daemon left out first: the row's last result stands until its real one
    run.results.add(const ProfileTest(id: 3, status: TestStatus.untested, error: 'a local address'));
    await settle();
    expect(find.text('950 мс'), findsOneWidget, reason: 'a profile left out keeps its last result');
    run.results.add(const ProfileTest(id: 3, status: TestStatus.available, pingMs: 410));
    await settle();
    expect(find.text('не отвечает'), findsOneWidget);
    expect(find.bySemanticsLabel('не отвечает: refused'), findsOneWidget);
    expect(find.text('410 мс'), findsOneWidget);
    expect(find.text('950 мс'), findsNothing, reason: 'the running test\'s result over the row\'s last one');
    await picture('nodes_ping_light');

    // the daemon keeps them with the profiles and says TESTS; the test's end gives the button back
    daemon.profileRows = [
      for (final p in daemon.profileRows)
        ProfileRow(
          id: p.id,
          groupId: p.groupId,
          order: p.order,
          type: p.type,
          name: p.name,
          address: p.address,
          test: switch (p.id) {
            1 => const ProfileTest(id: 1, status: TestStatus.available, pingMs: 120),
            2 => const ProfileTest(id: 2, status: TestStatus.unreachable, error: 'refused'),
            _ => const ProfileTest(id: 3, status: TestStatus.available, pingMs: 410),
          },
        ),
    ];
    daemon.storeEvents.add(const StoreChange(revision: 9, kind: StoreKind.tests, ids: [1, 2, 3]));
    await run.results.close();
    await settle();
    expect(find.text('Проверить все'), findsOneWidget);
    expect(find.text('120 мс'), findsOneWidget, reason: 'the rows read again keep the results');
    expect(find.text('410 мс'), findsOneWidget);

    // the URL test of a user who does not own the service: the daemon's words
    await tester.tap(find.text('URL-тест'));
    await settle();
    expect(daemon.testRuns.last.url, isTrue);
    daemon.testRuns.last.results.addError(GrpcError.permissionDenied("URL test needs the service's owner; TCP ping works"));
    await settle();
    expect(find.text("Проверка не удалась: URL test needs the service's owner; TCP ping works"), findsOneWidget);
    expect(find.text('Проверить все'), findsOneWidget);

    // a stop ends the call, which ends the daemon's test
    await tester.tap(find.text('Проверить все'));
    await settle();
    await tester.tap(find.text('Остановить'));
    await settle();
    expect(daemon.testRuns.last.cancelled, isTrue);
    expect(find.text('Проверить все'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Узлы: a node by its invite, the PIN asked for; its card, its update; removed after a word', (tester) async {
    await show(tester, brightness: Brightness.light);
    await core(tester, ServicePhase.idle);
    Future<void> settle([Duration wait = Duration.zero]) async {
      await tester.pump(wait);
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    await tester.tap(find.text('Узлы'));
    await settle();
    await tester.tap(find.bySemanticsLabel('Добавить'));
    await settle();
    await tester.enterText(find.byType(EditableText).first, 'rcinv1:AAAA');
    await settle(const Duration(milliseconds: 300));
    // D-ADD-06: the invite, its node, and the PIN it says it needs before anything is sent
    expect(find.text('Приглашение узла'), findsOneWidget);
    expect(find.textContaining('Компьютер зарегистрируется на узле 203.0.113.7'), findsOneWidget);
    expect(find.text('PIN приглашения'), findsOneWidget);
    final add = find.text('Добавить узел');
    expect(tester.widget<NikoPrimaryButton>(find.ancestor(of: add, matching: find.byType(NikoPrimaryButton))).onPressed, isNull,
        reason: 'no PIN yet');
    await tester.enterText(find.byType(EditableText).last, '111111');
    await settle();
    await tester.tap(add);
    await settle();
    expect(daemon.pins, ['111111']);
    expect(find.text('PIN неверный, попыток осталось: 2'), findsOneWidget);
    await picture('add_node_light');
    await tester.enterText(find.byType(EditableText).last, '123456');
    await settle();
    await tester.tap(add);
    await settle();
    expect(daemon.pins, ['111111', '123456']);

    // the node's group, its card: the note, traffic and term, the updates, the signature, its profiles
    expect(find.text('Вставьте ссылку'), findsNothing);
    expect(find.text('Домашний узел'), findsNWidgets(2), reason: 'the group in the panel and as the title');
    expect(find.text('\u2068Оплата до 5-го числа\u2069'), findsOneWidget);
    expect(find.textContaining('трафик 922 MB из 1.0 GB'), findsNWidgets(2), reason: 'in the panel and on the card');
    expect(find.textContaining('ed25519 и ML-DSA-65'), findsOneWidget);
    expect(find.text('REALITY'), findsOneWidget);
    expect(find.text('Hysteria2'), findsOneWidget);
    // salamander-device-v1 §6: a node's profiles are this computer's, no link to copy
    expect(find.bySemanticsLabel(RegExp('^Скопировать ссылку на')), findsNothing);
    await picture('node_light');
    await tester.tap(find.text('Обновить'));
    await settle();
    expect(daemon.nodeRefreshed, ['n1']);
    expect(find.text('Домашний узел: 2 profiles'), findsOneWidget);

    // D-NODE-07: removed only after the word that a new invite alone brings it back
    await tester.tap(find.text('Удалить узел'));
    await settle();
    expect(find.textContaining('Вернуть его можно только новым приглашением'), findsOneWidget);
    expect(daemon.nodesDeleted, isEmpty);
    await tester.tap(find.text('Удалить узел').last);
    await settle();
    expect(daemon.nodesDeleted, ['n1']);
    expect(find.text('Домашний узел'), findsNothing);
  });

  testWidgets('Узлы: the traffic of each profile and of the group, followed, and forgotten on a press', (tester) async {
    await show(tester, brightness: Brightness.light, api: 22);
    await core(tester, ServicePhase.idle);
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump();
      }
    }

    void carried(int up, int down) => daemon.profileRows = [
          ProfileRow(id: 4, groupId: 1, order: 1, type: 'naive', name: 'Хельсинки', address: '203.0.113.7:443', up: up, down: down),
          const ProfileRow(id: 5, groupId: 1, order: 2, type: 'socks', name: 'Рига', address: 'a-very-long-name-of-a-server.example.com:1080', up: 1536, down: 5 << 30),
          const ProfileRow(id: 6, groupId: 1, order: 3, type: 'socks', name: 'Новый', address: '192.0.2.9:1080'),
        ];
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 3)];
    carried(0, 0);
    daemon.storeEvents.add(const StoreChange(revision: 98, reset: true));
    await tester.tap(find.text('Узлы'));
    await settle();
    expect(find.text('↓ 5.0 GB ↑ 1.5 KB'), findsOneWidget);
    carried(12 << 20, 340 << 20);
    daemon.storeEvents.add(const StoreChange(revision: 99, kind: StoreKind.traffic, ids: [4]));
    await settle();
    expect(find.text('↓ 340 MB ↑ 12 MB'), findsOneWidget);
    expect(find.textContaining('↑'), findsNWidgets(3), reason: 'nothing of a profile that carried nothing');
    expect(find.text('Трафик группы: ↓ 5.3 GB ↑ 12 MB'), findsOneWidget);
    await picture('profiles_traffic_light');
    // a narrow window: the traffic goes under the address, nothing overflows
    final size = tester.view.physicalSize;
    for (final width in [420.0, 480.0, 560.0]) {
      tester.view.physicalSize = Size(width, 720);
      await settle();
      expect(tester.takeException(), isNull, reason: 'at $width');
      expect(find.text('↓ 340 MB ↑ 12 MB'), findsOneWidget);
    }
    tester.view.physicalSize = const Size(480, 720);
    await settle();
    await picture('profiles_traffic_narrow');
    tester.view.physicalSize = size;
    await settle();
    // what was not read stays said while the traffic goes on, until it is read
    daemon.groupsUnread = true;
    daemon.storeEvents.add(const StoreChange(revision: 100, kind: StoreKind.groups, ids: [1]));
    await settle();
    expect(find.text('Профили не прочитаны'), findsOneWidget);
    daemon.groupsUnread = false;
    daemon.storeEvents.add(const StoreChange(revision: 101, kind: StoreKind.traffic, ids: [4]));
    await settle();
    expect(find.text('Профили не прочитаны'), findsOneWidget);
    daemon.storeEvents.add(const StoreChange(revision: 102, kind: StoreKind.groups, ids: [1]));
    await settle();
    expect(find.text('Профили не прочитаны'), findsNothing);
    // one read of the traffic failed: the next is in seconds, and nothing is said of it
    daemon.profilesUnread = true;
    daemon.storeEvents.add(const StoreChange(revision: 103, kind: StoreKind.traffic, ids: [4]));
    await settle();
    expect(find.text('Профили не прочитаны'), findsNothing);
    daemon.profilesUnread = false;
    await tester.tap(find.text('Сбросить'));
    await settle();
    expect(daemon.trafficCleared, [1]);

    daemon.settingValues['profileTrafficStatistics'] = true;
    await tester.tap(find.text('Настройки'));
    await settle();
    await tester.ensureVisible(find.text('Трафик по профилям'));
    await settle();
    await tester.tap(find.text('Трафик по профилям'));
    await settle();
    expect(daemon.settingsChanged.last, {'profileTrafficStatistics': false});
  });

  testWidgets("Узлы: the user's devices on a node, shown to each other, and the ports they reach here", (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await show(tester, brightness: Brightness.light, api: 26);
    await core(tester, ServicePhase.idle);
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump();
      }
    }

    NodeRow node(NodeLan? lan, String error, bool refused) => NodeRow(
        id: 'n1', host: '203.0.113.7', name: 'Домашний узел', groupId: 5, profiles: 1, subscription: true, updated: 1790000000,
        lan: lan, error: error, refused: refused);
    Future<void> says(NodeLan? lan, {String error = '', bool refused = false}) async {
      daemon.nodeRows = [node(lan, error, refused)];
      daemon.storeEvents.add(const StoreChange(revision: 99, reset: true));
      await settle();
    }

    daemon.settingValues['lanInboundPorts'] = '22';
    daemon.groupRows = [const GroupRow(id: 5, name: 'Домашний узел', profiles: 1, nodeId: 'n1')];
    daemon.profileRows = const [
      ProfileRow(id: 7, groupId: 5, order: 1, type: 'vless', name: 'REALITY', address: '203.0.113.7:443'),
    ];
    await says(null);
    await tester.tap(find.text('Узлы'));
    await settle();
    expect(find.text('Локальная сеть'), findsNothing, reason: 'the node offers none');

    await says(const NodeLan(offered: true, ready: true, relayMbps: 20));
    await tester.tap(find.text('Локальная сеть'));
    await settle();
    expect(find.textContaining('Мои устройства'), findsNothing);
    await tester.tap(find.text('Показывать этот компьютер'));
    await settle();
    expect(daemon.lanChoices, [('n1', true)]);
    await says(const NodeLan(offered: true, ready: true, relayMbps: 20, show: true));
    expect(find.textContaining('в течение минуты'), findsOneWidget);
    // the node did not answer: its reason in place of a promise, and a core that keeps the network before
    await says(const NodeLan(offered: true, ready: true, relayMbps: 20, show: true, restartNeeded: true), error: 'no answer');
    expect(find.textContaining('в течение минуты'), findsNothing);
    expect(find.textContaining('no answer'), findsWidgets);
    expect(find.textContaining('подключитесь заново'), findsNothing, reason: 'no core runs');
    await core(tester, ServicePhase.started);
    await settle();
    expect(find.textContaining('подключитесь заново'), findsOneWidget);
    await core(tester, ServicePhase.idle);
    await settle();
    await says(const NodeLan(offered: true, ready: true, relayMbps: 20, show: true, listed: true, devices: [
      LanDevice(name: 'Телефон', host: 'phone.ams.niko.internal', address: '201:4444::4'),
      LanDevice(name: 'nas', address: '202:5555::5'),
    ]));
    expect(find.textContaining('в течение минуты'), findsNothing);
    expect(find.text('МОИ УСТРОЙСТВА · 2'), findsOneWidget);
    await tester.tap(find.text('phone.ams.niko.internal'));
    await settle();
    expect(copied, 'phone.ams.niko.internal');
    await picture('node_lan_light');

    // the ports: kept only once the daemon has them
    expect(find.text('Сохранить порты'), findsNothing);
    Future<void> save() async {
      await tester.ensureVisible(find.text('Сохранить порты'));
      await settle();
      await tester.tap(find.text('Сохранить порты'));
      await settle();
    }

    await tester.enterText(find.byType(EditableText), '22, 8000-8100');
    await settle();
    daemon.refused.add('lanInboundPorts');
    await save();
    expect(find.textContaining('out of range'), findsOneWidget);
    daemon.refused.clear();
    await save();
    expect(daemon.settingsChanged.last, {'lanInboundPorts': '22, 8000-8100'});
    expect(find.text('Сохранить порты'), findsNothing);

    await says(const NodeLan(show: true), refused: true);
    expect(find.textContaining('нужно новое приглашение'), findsWidgets);
    // the node offers it no more: this computer can still be hidden, and not shown again
    await says(const NodeLan(show: true));
    // the dialog is shorter now: its scroll comes back to the top first
    await tester.pumpAndSettle();
    await tester.tap(find.text('Показывать этот компьютер'));
    await settle();
    expect(daemon.lanChoices.last, ('n1', false));
    await says(const NodeLan());
    await tester.tap(find.text('Показывать этот компьютер'));
    await settle();
    expect(daemon.lanChoices, hasLength(2));
  });

  testWidgets('Узлы: the direct link in a trusted home network', (tester) async {
    await show(tester, brightness: Brightness.light, api: 28);
    await core(tester, ServicePhase.idle);
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump();
      }
    }

    Future<void> tap(String text) async {
      await tester.ensureVisible(find.text(text));
      await settle();
      await tester.tap(find.text(text));
      await settle();
    }

    daemon.settingValues['lanDirect'] = false;
    daemon.home = const HomeNetworks(interface: 'eth0', router: '192.168.1.1', key: 'g1:home');
    daemon.groupRows = [const GroupRow(id: 5, name: 'Домашний узел', profiles: 1, nodeId: 'n1')];
    daemon.nodeRows = const [
      NodeRow(
          id: 'n1', host: '203.0.113.7', name: 'Домашний узел', groupId: 5, profiles: 1, subscription: true,
          updated: 1790000000, lan: NodeLan(offered: true, ready: true, show: true, listed: true)),
    ];
    daemon.storeEvents.add(const StoreChange(revision: 99, reset: true));
    await settle();
    await tester.tap(find.text('Узлы'));
    await settle();
    await tap('Локальная сеть');
    expect(find.text('Доверять этой сети'), findsNothing, reason: 'the link is off');

    await tap('Напрямую в доверенной сети');
    expect(daemon.settingsChanged.last, {'lanDirect': true});
    expect(find.textContaining('192.168.1.1'), findsOneWidget);
    await picture('node_lan_direct_light');

    // left meanwhile: the daemon's word, and nothing trusted
    daemon.refused.add('trust');
    await tap('Доверять этой сети');
    expect(find.textContaining('has left that network'), findsOneWidget);
    daemon.refused.clear();
    await tester.enterText(find.byType(EditableText).first, ' Квартира ');
    await settle();
    await tap('Доверять этой сети');
    expect(daemon.home.trusted.single.name, 'Квартира');
    expect(find.text('Доверять этой сети'), findsNothing);
    expect(find.textContaining('Поиск начнётся'), findsOneWidget, reason: 'no core runs');
    await core(tester, ServicePhase.started);
    await settle();
    expect(find.textContaining('Niko ищет'), findsOneWidget);
    await picture('node_lan_trusted_light');

    // moved: another network, one that cannot be known, none
    final trusted = daemon.home.trusted;
    daemon.homeIs(HomeNetworks(trusted: trusted, interface: 'eth0', router: '192.168.1.1', key: 'g1:cafe'));
    await settle();
    expect(find.text('Доверять этой сети'), findsOneWidget);
    expect(find.textContaining('Niko ищет'), findsNothing);
    daemon.homeIs(HomeNetworks(trusted: trusted, interface: 'ppp0'));
    await settle();
    expect(find.textContaining('нельзя надёжно отличить'), findsOneWidget);
    expect(find.text('Доверять этой сети'), findsNothing);
    daemon.homeIs(HomeNetworks(trusted: trusted));
    await settle();
    expect(find.textContaining('не подключён к сети'), findsOneWidget);

    await tap('Забыть');
    expect(daemon.home.trusted, isEmpty);
  });

  testWidgets("Узлы: the check of a node's channel, asked for after a word of who sees it", (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await show(tester, brightness: Brightness.light, api: 21);
    await core(tester, ServicePhase.idle);
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump();
      }
    }

    daemon.groupRows = [const GroupRow(id: 5, name: 'Домашний узел', profiles: 3, nodeId: 'n1')];
    daemon.profileRows = const [
      ProfileRow(id: 7, groupId: 5, order: 1, type: 'vless', name: 'REALITY', address: '203.0.113.7:443'),
      ProfileRow(id: 8, groupId: 5, order: 2, type: 'hysteria2', name: 'Hysteria2', address: '203.0.113.7:443'),
      ProfileRow(id: 9, groupId: 5, order: 3, type: 'yggdrasil', name: 'Yggdrasil', address: '203.0.113.7:443'),
    ];
    daemon.nodeRows = const [
      NodeRow(id: 'n1', host: '203.0.113.7', name: 'Домашний узел', groupId: 5, profiles: 3, subscription: true, updated: 1790000000),
    ];
    daemon.storeEvents.add(const StoreChange(revision: 99, reset: true));
    await tester.tap(find.text('Узлы'));
    await settle();
    await tester.tap(find.text('Проверить канал'));
    await settle();
    expect(find.textContaining('speed.cloudflare.com'), findsOneWidget);
    expect(find.textContaining('1.1.1.1'), findsOneWidget);
    expect(daemon.checkedNodes, isEmpty, reason: 'nothing is sent before the user agrees');
    await picture('node_check_ask_light');

    await tester.tap(find.text('Проверить'));
    await settle();
    expect(daemon.checkedNodes, ['n1']);
    expect(find.text('Идёт проверка, готово профилей: 0 из 3'), findsOneWidget);
    daemon.nodeCheck
      ..add(const NodeWay(carrier: 'udp', udp: true, udpMtu: 1100))
      ..add(const NodeChannel(profileId: 7, tcpOk: true, kbps: 48200, firstByteMs: 84, udp: true, udpOk: true, udpLossPct: 3.3, udpRttMs: 61.4))
      ..add(const NodeChannel(profileId: 8, error: 'timeout', udp: true));
    await settle();
    expect(find.text('Отвечает по UDP. Пакеты UDP проходят до 1100 байт: для QUIC мало, нужно 1200'), findsOneWidget);
    expect(find.text('TCP 48.2 Мбит/с, первый байт за 84 мс. UDP: потери 3 %, задержка 61 мс'), findsOneWidget);
    expect(find.text('TCP не работает: timeout. UDP не работает'), findsOneWidget);
    expect(find.text('Идёт проверка, готово профилей: 2 из 3'), findsOneWidget);
    daemon.nodeCheck.add(const NodeChannel(profileId: 9, skipped: ChannelSkip.keyInUse, error: 'in use'));
    unawaited(daemon.nodeCheck.close());
    await settle();
    expect(find.textContaining('Не проверялся'), findsOneWidget);
    await picture('node_check_light');
    await tester.tap(find.text('Скопировать результат'));
    await settle();
    expect(copied, startsWith('Канал до узла «Домашний узел»\nУзел из этой сети: Отвечает по UDP'));
    expect(copied!.split('\n'), hasLength(5));
    expect(copied, isNot(contains('203.0.113.7')));
    expect(find.text('Результат скопирован'), findsOneWidget);

    // another user's daemon: in words that say who can
    daemon.nodeCheck = StreamController();
    await tester.tap(find.text('Проверить ещё раз'));
    await settle();
    expect(find.textContaining('Не проверялся'), findsNothing);
    daemon.nodeCheck.addError(const GrpcError.permissionDenied('owner'));
    await settle();
    expect(find.textContaining('который подключал Niko последним'), findsOneWidget);

    // closed while it runs: the call ends
    daemon.nodeCheck = StreamController();
    await tester.tap(find.text('Проверить ещё раз'));
    await settle();
    expect(daemon.nodeCheck.hasListener, isTrue);
    await tester.tap(find.text('Остановить'));
    await settle();
    expect(daemon.nodeCheck.hasListener, isFalse);
    expect(find.textContaining('Канал до'), findsNothing);

    // a node without a name is called by its address, which the copied result does not hold; and a stall says where
    daemon.nodeRows = const [
      NodeRow(id: 'n1', host: '203.0.113.7', name: 'raycontrol · 203.0.113.7', groupId: 5, profiles: 3, subscription: true, updated: 1790000000),
    ];
    daemon.storeEvents.add(const StoreChange(revision: 100, reset: true));
    await settle();
    daemon.nodeCheck = StreamController();
    await tester.tap(find.text('Проверить канал'));
    await settle();
    await tester.tap(find.text('Проверить'));
    await settle();
    daemon.nodeCheck.add(const NodeChannel(profileId: 8, stalledAt: 20480, error: 'stalled'));
    unawaited(daemon.nodeCheck.close());
    await settle();
    expect(find.text('TCP встаёт после 20 КБ'), findsOneWidget);
    await tester.tap(find.text('Скопировать результат'));
    await settle();
    expect(copied, 'Канал до узла «raycontrol · …»\nHysteria2: TCP встаёт после 20 КБ');
  });

  testWidgets('Узлы: the admin panel of a node this computer is an admin of (P-Admin)', (tester) async {
    await show(tester, brightness: Brightness.light, api: 17);
    await core(tester, ServicePhase.idle);
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump();
      }
    }

    Future<void> press(Pattern what) async {
      final found = what is RegExp ? find.bySemanticsLabel(what) : find.text(what as String);
      await tester.ensureVisible(found.first);
      await settle();
      await tester.tap(found.first);
      await settle();
    }

    daemon.groupRows = [
      const GroupRow(id: 5, name: 'Домашний узел', profiles: 1, nodeId: 'n1'),
      const GroupRow(id: 6, name: 'Чужой узел', profiles: 1, nodeId: 'n2'),
    ];
    daemon.profileRows = [
      const ProfileRow(id: 7, groupId: 5, order: 1, type: 'vmess', name: 'REALITY', address: '203.0.113.7:443'),
      const ProfileRow(id: 8, groupId: 6, order: 1, type: 'vmess', name: 'REALITY', address: '203.0.113.8:443'),
      const ProfileRow(id: 9, groupId: 5, order: 2, type: 'naive', name: 'Naive', address: '203.0.113.7:443'),
      const ProfileRow(id: 10, groupId: 6, order: 2, type: 'naive', name: 'Naive', address: '203.0.113.8:443'),
    ];
    daemon.nodeRows = [
      const NodeRow(id: 'n1', host: '203.0.113.7', name: 'Домашний узел', groupId: 5, profiles: 1, subscription: true, updated: 1790000000, admin: true, provenOnly: true),
      const NodeRow(id: 'n2', host: '203.0.113.8', name: 'Чужой узел', groupId: 6, profiles: 1, subscription: true, updated: 1790000000),
    ];
    daemon.selectedId = 7;
    daemon.storeEvents.add(const StoreChange(revision: 99, reset: true));
    await settle();

    Map<String, Object?> attest = {
      'mode': 'consider',
      'patchAge': 12,
      'allow': ['ru-inside-only', 'own:office'],
      'exempt': ['alice'],
      'bootKeys': [{'sha256': 'ab' * 32, 'name': 'Pixel 8'}],
      'haveList': true,
      'listFetched': '1790000000',
      'devices': [{'level': 'strongbox', 'rkp': true, 'count': 2}],
    };
    daemon.adminAnswers.addAll({
      'GetStatus': (_) => {
            'host': '203.0.113.7', 'version': 'v0.37.5', 'nodeId': 'n1', 'name': 'Домашний узел', 'note': 'Без торрентов',
            'users': '2', 'services': '3', 'activeDevices': '4', 'warnings': ['Hysteria2 hy2-1 has no Brutal ceiling'],
          },
      'GetSelf': (_) => {'user': 'alice', 'name': 'pc', 'role': 'admin'},
      'GetAdminAccess': (_) => {'cidrs': ['198.51.100.0/24']},
      'GetAppMirror': (_) => {'enabled': true},
      'GetUpdateStatus': (_) => {'installed': 'v0.37.5', 'latest': 'v0.37.6', 'remote': 'on'},
      'GetAttest': (_) => attest,
      'SetAttest': (body) => {'attest': attest = {...attest, 'unattestedDeny': body['unattestedDeny']}},
      'ListUsers': (_) => {
            'users': [
              {'name': 'alice', 'enabled': true, 'services': ['reality', 'hy2']},
              {
                'name': 'bob', 'enabled': true, 'services': ['reality'], 'note': 'Сосед', 'expiresAt': '1800000000',
                'trafficLimitBytes': '50000000000', 'trafficUsedBytes': '12300000000', 'trafficPeriod': 'monthly',
                'trafficResetDay': 1, 'trafficNextReset': '1798761600',
              },
            ],
          },
      'ListServices': (_) => {
            'kinds': ['reality', 'hy2-obfs'],
            'services': [
              {'id': '1', 'name': 'reality', 'kind': 'reality', 'enabled': true, 'createdAt': '1780000000', 'settingsJson': '{"rotate_sni": true}'},
              {'id': '2', 'name': 'hy2', 'kind': 'hy2-obfs', 'enabled': true, 'createdAt': '1780000000'},
              {'id': '3', 'name': 'xr', 'kind': 'xhttp-reality', 'enabled': true, 'awaitsApply': true, 'createdAt': '1790000000'},
            ],
          },
      'ListDevices': (_) => {
            'devices': [{'id': 'd1', 'name': 'phone', 'role': 'user', 'registered': true, 'createdAt': '1785000000'}],
            'invites': [{'id': 'i1', 'name': 'tablet', 'role': 'user', 'expiresAt': '1790086400'}],
          },
      'ListAttestedDevices': (_) => {'devices': [{'device': 'phone', 'level': 'strongbox', 'until': '1790600000'}]},
      'RevokeDevice': (_) => {'user': 'bob', 'device': 'phone', 'credentials': 2},
      'CreateInvite': (_) => {'inviteCodeShort': 'niko://invite/TEST', 'pin': '123456', 'invite': {'expiresAt': '1790086400'}},
      'SetUserEnabled': (_) => throw const AdminError(code: 'permission_denied'),
    });

    // only an admin's node has the button
    await tester.tap(find.text('Узлы'));
    await settle();
    await press('Чужой узел');
    expect(find.text('Управление узлом'), findsNothing);
    expect(find.textContaining('неподтверждённые устройства'), findsNothing);
    await press('Домашний узел');
    // naive of a node that takes proven phones only, and naive alone, says so
    expect(find.text('Узел не пускает неподтверждённые устройства'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Naive.*неподтверждённые устройства')), findsOneWidget);
    await picture('node_admin_light');
    await press('Управление узлом');
    expect(find.text('\u2068Hysteria2 hy2-1 has no Brutal ceiling\u2069'), findsOneWidget);
    expect(find.text('v0.37.5 → v0.37.6'), findsOneWidget);
    expect(find.text('Сводки клиентов'), findsNothing, reason: 'the node has none');
    await picture('admin_light');

    // a user: what they have, their devices with a proof, their services
    await press(RegExp('^Участники, 2'));
    await picture('admin_users_light');
    await press(RegExp('^bob'));
    expect(find.textContaining('12.3 GB'), findsOneWidget);
    expect(find.textContaining('подтверждён · StrongBox'), findsOneWidget);
    await picture('admin_user_light');
    await press('Доступ включён');
    expect(find.textContaining('Нода не разрешает это устройству'), findsOneWidget, reason: 'its refusal is said');
    expect(daemon.adminCalls.last.$2, {'name': 'bob', 'enabled': false});

    // a device is revoked after a question; Escape is a no
    await press(RegExp(r'^Отозвать phone$'));
    expect(find.textContaining('Отозвать bob/phone?'), findsOneWidget);
    await picture('admin_question_light');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle();
    expect(find.textContaining('Отозвать bob/phone?'), findsNothing);
    expect(daemon.adminCalls.where((c) => c.$1 == 'RevokeDevice'), isEmpty);
    await press(RegExp(r'^Отозвать phone$'));
    await press('Да');
    expect(daemon.adminCalls.where((c) => c.$1 == 'RevokeDevice').single.$2, {'id': 'd1'});
    await press('Закрыть');

    // a limit that is no number stays in its field with why
    await press(RegExp('^Трафик'));
    await press('Лимит');
    await tester.enterText(find.byType(EditableText), 'много');
    await press('ОК');
    expect(find.byType(EditableText), findsOneWidget);
    await picture('admin_field_light');
    await press('Отмена');

    // an invite: the code and the PIN, and the form's change takes them off
    await press(RegExp('^Пригласить устройство'));
    await press('Создать приглашение');
    expect(find.text('123 456'), findsOneWidget);
    await picture('admin_invite_light');
    await press('Админ');
    expect(find.text('123 456'), findsNothing);
    await press('Назад');
    await press('Назад');
    await press('Назад');

    // the services, one of which waits for root
    await press(RegExp('^Службы, 3'));
    expect(find.textContaining('rayctl apply от root'), findsOneWidget);
    await picture('admin_services_light');
    await press(RegExp('^reality'));
    expect(find.text('КЛЮЧИ'), findsOneWidget);
    await picture('admin_service_light');
    await press('Назад');
    await press('Назад');

    // attest: refusing the unproven is asked about
    await press(RegExp('^Аттестация телефонов'));
    await picture('admin_attest_light');
    await press(RegExp('^Отказывать неподтверждённым'));
    expect(find.textContaining('Отказывать неподтверждённым? Компьютеры'), findsOneWidget);
    await press('Да');
    expect(daemon.adminCalls.last.$1, 'SetAttest');
    expect(daemon.adminCalls.last.$2, {'unattestedDeny': true});
    await press('Назад');
    await press('Назад');
    expect(find.text('Управление узлом'), findsOneWidget, reason: 'back at the node');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Узлы: the rules a node enforces, their words, the lists and the note of new ones (rules-v1)', (tester) async {
    await show(tester, brightness: Brightness.light, api: 17);
    await core(tester, ServicePhase.idle);
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump();
      }
    }

    daemon.groupRows = [const GroupRow(id: 5, name: 'Домашний узел', profiles: 1, nodeId: 'n1')];
    daemon.profileRows = [const ProfileRow(id: 7, groupId: 5, order: 1, type: 'vmess', name: 'REALITY', address: '203.0.113.7:443')];
    daemon.nodeRows = [
      const NodeRow(id: 'n1', host: '203.0.113.7', name: 'Домашний узел', groupId: 5, profiles: 1, subscription: true, updated: 1790000000),
    ];
    daemon.selectedId = 7;
    const direct = NodeRuleRow(set: 'ru-inside-only', action: 'direct', setKind: 'inside-only', setCountry: 'ru');
    NodeRulesInfo rules({bool checking = false, bool waiting = false}) => NodeRulesInfo(
          nodeId: 'n1',
          rules: const [
            direct,
            NodeRuleRow(set: 'ads', action: 'block', setKind: 'ads', state: 'waiting'),
            NodeRuleRow(set: 'own:acme', action: 'node', own: OwnSetSize(names: 3, subnets: 1, ipv4: 0.5)),
            NodeRuleRow(set: 'ru.bank', action: 'relay', fallback: 'node', setNames: ['Банк']),
            NodeRuleRow(set: 'cdn-test', action: 'direct', setKind: 'cdn', state: 'dropped', reason: 'cdn'),
            NodeRuleRow(set: 'ru.post', action: 'relay', fallback: 'none', setNames: ['Почта'], relayWay: 'entry', relayCountry: 'ru'),
            NodeRuleRow(set: 'ru.taxi', action: 'relay', fallback: 'none', setNames: ['Такси'], relayWay: 'proof', relayCountry: 'ru'),
          ],
          lists: RuleListsInfo(
            version: 12,
            issued: 1790000000,
            source: 'node',
            freshness: 'confirmed',
            expires: 1790600000,
            reference: true,
            failures: 1,
            checking: checking,
            waiting: waiting,
            alarms: const [RuleListsAlarm('node-serves-old-lists', nodeId: 'n1')],
          ),
          news: const NodeRulesNote(id: 100, rules: [direct], direct: true),
        );
    daemon.nodeRulesOf = {'n1': rules()};
    daemon.storeEvents.add(const StoreChange(revision: 99, reset: true));
    await settle();

    // the note stands on the main screen and on the node's page until it is read, and is not said again after
    expect(find.text('\u2068Домашний узел\u2069 отправляет часть трафика напрямую'), findsOneWidget);
    expect(find.textContaining('Доступное только изнутри (Россия): Напрямую'), findsOneWidget);
    await picture('main_node_rules_light');
    await tester.tap(find.text('Узлы'));
    await settle();
    expect(find.text('\u2068Домашний узел\u2069 отправляет часть трафика напрямую'), findsOneWidget);
    await tester.tap(find.text('Понятно'));
    await settle();
    expect(find.textContaining('отправляет часть трафика напрямую'), findsNothing);

    // each rule with what is done and its state; a relay's does what it is set to do without one
    expect(find.text('ПРАВИЛА УЗЛА'), findsOneWidget);
    expect(find.bySemanticsLabel('Доступное только изнутри (Россия), Действует, Напрямую'), findsOneWidget);
    expect(find.bySemanticsLabel('Реклама и трекеры, Ждёт файлы, Блок'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'acme.*Набор узла · действует\n3 имени · 50 % IPv4, Через узел')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Банк.*Действует, Через узел')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Адреса CDN: test.*Отброшено')), findsOneWidget);
    await picture('node_rules_light');

    Future<void> open(Pattern row) async {
      await tester.ensureVisible(find.bySemanticsLabel(row));
      await settle();
      await tester.tap(find.bySemanticsLabel(row));
      await settle();
    }

    await open(RegExp('^Доступное только изнутри'));
    expect(find.text('ru-inside-only'), findsOneWidget);
    expect(find.text('Эти сервисы видят ваш настоящий адрес, а не адрес узла.'), findsOneWidget);
    await picture('node_rule_light');
    await tester.tap(find.text('Закрыть'));
    await settle();
    await open(RegExp('^Адреса CDN: test'));
    expect(find.text('Набор для проверки ретрансляторов.'), findsOneWidget);
    expect(find.text('Эти сервисы видят ваш настоящий адрес, а не адрес узла.'), findsNothing, reason: 'it is not in force');
    await tester.tap(find.text('Закрыть'));
    await settle();

    // a relay's rule: to the relay, or why not from here and what is done instead
    expect(find.bySemanticsLabel(RegExp('Почта.*Действует, Ретранслятор · RU')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Такси.*Действует, Блок')), findsOneWidget);
    await open(RegExp('Почта'));
    expect(find.text('Ретранслятор · Россия'), findsOneWidget);
    expect(find.text('Если ретранслятор недоступен'), findsOneWidget);
    expect(find.text('Ретранслятор в этой стране видит, куда идёт этот трафик.'), findsOneWidget);
    await picture('node_rule_relay_light');
    await tester.tap(find.text('Закрыть'));
    await settle();
    await open(RegExp('Такси'));
    expect(find.text('Узел просит'), findsOneWidget);
    expect(find.textContaining('Ретранслятор пускает только подтверждённые телефоны.'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await settle();
    await open(RegExp('Банк'));
    expect(find.textContaining('Служба Niko на этом компьютере старше окна'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await settle();

    // the lists: what to do, where they are from, the check
    await open(RegExp('^Списки'));
    expect(find.text('Узел \u2068Домашний узел\u2069 отдаёт старые списки'), findsOneWidget);
    await picture('rule_lists_light');
    await tester.ensureVisible(find.text('Проверить сейчас'));
    await tester.tap(find.text('Проверить сейчас'));
    await settle();
    expect(daemon.ruleChecks, 1);
    daemon.nodeRulesOf = {'n1': rules(checking: true)};
    daemon.storeEvents.add(const StoreChange(revision: 100, kind: StoreKind.nodeRules));
    await settle();
    expect(find.text('Проверяю…'), findsOneWidget);
    daemon.nodeRulesOf = {'n1': rules(waiting: true)};
    daemon.storeEvents.add(const StoreChange(revision: 101, kind: StoreKind.nodeRules));
    await settle();
    expect(find.text('Проверка идёт через подключение: сначала подключитесь.'), findsOneWidget);
    await tester.tap(find.text('Проверить сейчас'));
    await settle();
    expect(daemon.ruleChecks, 1, reason: 'nothing to check through');
    await tester.tap(find.text('Закрыть'));
    await settle();

    // rules that are not read are said, and those shown stay; read again after a while
    daemon.nodeRulesError = const GrpcError.internal('the lists cannot be read');
    daemon.storeEvents.add(const StoreChange(revision: 102, kind: StoreKind.nodeRules));
    await settle();
    expect(find.text('the lists cannot be read'), findsOneWidget);
    expect(find.text('ПРАВИЛА УЗЛА'), findsOneWidget);
    daemon.nodeRulesError = null;
    await tester.pump(const Duration(seconds: 11));
    await settle();
    expect(find.text('the lists cannot be read'), findsNothing);
  });

  testWidgets('Главная: the node of the selected profile, its term, traffic and last update (D-MAIN-13)', (tester) async {
    await show(tester, brightness: Brightness.light);
    await core(tester, ServicePhase.idle);
    daemon.groupRows = [
      const GroupRow(id: 1, name: '', ungrouped: true),
      const GroupRow(id: 5, name: 'Домашний узел', profiles: 1, nodeId: 'n1'),
    ];
    daemon.profileRows = [const ProfileRow(id: 7, groupId: 5, order: 1, type: 'vmess', name: 'REALITY', address: '203.0.113.7:443')];
    daemon.nodeRows = [
      const NodeRow(
        id: 'n1',
        host: '203.0.113.7',
        name: 'Домашний узел',
        groupId: 5,
        profiles: 1,
        subscription: true,
        updated: 1790000000,
        expires: 1790259200,
        traffic: NodeTraffic(used: 1073741824, limit: 1073741824, reset: 0, exhausted: true),
      ),
    ];
    daemon.selectedId = 7;
    // the store read again, as after a change the daemon lost
    daemon.storeEvents.add(const StoreChange(revision: 99, reset: true));
    for (var i = 0; i < 8; i++) {
      await tester.pump();
    }
    expect(find.text('УЗЕЛ'), findsOneWidget);
    expect(find.text('Домашний узел'), findsOneWidget);
    expect(find.textContaining('трафик израсходован: лимит поднимает администратор'), findsOneWidget);
  });

  testWidgets('Узлы: a profile added from a link; one deleted and put back where it was', (tester) async {
    await show(tester, brightness: Brightness.light);
    await core(tester, ServicePhase.idle);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 2)];
    daemon.profileRows = [
      const ProfileRow(id: 1, groupId: 1, order: 1, type: 'naive', name: 'Хельсинки', address: '203.0.113.7:443'),
      const ProfileRow(id: 2, groupId: 1, order: 2, type: 'ss', name: 'Амстердам', address: '198.51.100.20:8443'),
    ];
    daemon.selectedId = 1;
    Future<void> settle([Duration wait = Duration.zero]) async {
      await tester.pump(wait);
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    List<bool> radios() => tester.widgetList<NikoRadio>(find.byType(NikoRadio)).map((r) => r.on).toList();
    await tester.tap(find.text('Узлы'));
    await settle();

    // added: the link recognized first, nothing written until the button
    await tester.tap(find.bySemanticsLabel('Добавить'));
    await settle();
    expect(find.text('Вставьте ссылку'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'socks5://user:fake-pass@198.51.100.40:1080#Офис');
    await settle(const Duration(milliseconds: 300));
    expect(find.text('ПРОФИЛЕЙ В ССЫЛКЕ: 1'), findsOneWidget, reason: 'the overline, in capitals');
    expect(daemon.profileRows, hasLength(2));
    await picture('add_light');
    await tester.tap(find.text('Добавить: 1'));
    await settle();
    expect(find.text('Вставьте ссылку'), findsNothing);
    expect(find.text('Офис'), findsOneWidget);
    expect(daemon.profileRows.map((p) => p.name), ['Хельсинки', 'Амстердам', 'Офис']);

    // a subscription's link makes a group of the subscription, shown with what its provider said; it updates on
    // demand, and what the update did is said
    await tester.tap(find.bySemanticsLabel('Добавить'));
    await settle();
    await tester.enterText(find.byType(EditableText), 'https://provider.example/sub/0123456789');
    await settle(const Duration(milliseconds: 300));
    expect(find.text('Это ссылка подписки'), findsOneWidget);
    await tester.tap(find.text('Добавить подписку'));
    await settle();
    expect(find.text('Вставьте ссылку'), findsNothing);
    expect(find.text('Провайдер'), findsNWidgets(2), reason: 'the group in the panel and as the title');
    expect(find.text('Из подписки'), findsOneWidget);
    expect(find.textContaining('1.0 GB из 10 GB'), findsNWidgets(2), reason: 'in the panel and under the title');
    expect(find.text('Провайдер: 1 added, 0 changed, 0 deleted'), findsOneWidget);
    await tester.tap(find.text('Обновить'));
    await settle();
    expect(daemon.refreshed, [daemon.groupRows.last.id]);
    expect(find.text('Провайдер: no difference'), findsOneWidget);
    await tester.tap(find.text('Свои профили'));
    await settle();

    // deleted: gone, the selection with it; put back: in its place, selected again
    await tester.tap(find.bySemanticsLabel('Удалить «Хельсинки»'));
    await settle();
    expect(find.text('Хельсинки'), findsNothing);
    expect(find.text('Профиль «Хельсинки» удалён'), findsOneWidget);
    expect(radios(), [false, false]);
    await tester.tap(find.text('Вернуть'));
    await settle();
    expect(daemon.profileRows.where((p) => p.groupId == 1).map((p) => p.name), ['Хельсинки', 'Амстердам', 'Офис']);
    expect(radios(), [true, false, false]);
    expect(find.text('Профиль «Хельсинки» удалён'), findsNothing);

    // the way back lasts a while, then goes
    await tester.tap(find.bySemanticsLabel('Удалить «Офис»'));
    await settle();
    expect(find.text('Профиль «Офис» удалён'), findsOneWidget);
    await settle(const Duration(seconds: 9));
    expect(find.text('Профиль «Офис» удалён'), findsNothing);
  });

  testWidgets('Узлы: a profile\'s link copied, and said for a while', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await show(tester, brightness: Brightness.light);
    await core(tester, ServicePhase.idle);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 1)];
    daemon.profileRows = [
      const ProfileRow(id: 4, groupId: 1, order: 1, type: 'naive', name: 'Хельсинки', address: '203.0.113.7:443'),
    ];
    Future<void> settle([Duration wait = Duration.zero]) async {
      await tester.pump(wait);
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    await tester.tap(find.text('Узлы'));
    await settle();
    await tester.tap(find.bySemanticsLabel('Скопировать ссылку на «Хельсинки»'));
    await settle();
    expect(copied, 'socks5://shared.example:1080/#4');
    expect(find.text('Ссылка на «Хельсинки» скопирована'), findsOneWidget);
    expect(find.text('Вернуть'), findsNothing, reason: 'nothing to undo in a copy');
    await settle(const Duration(seconds: 5));
    expect(find.text('Ссылка на «Хельсинки» скопирована'), findsNothing);
  });

  testWidgets('Узлы: «Поделиться» opens the link hidden, shows it with its code, copies it', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await show(tester, brightness: Brightness.light, api: 23);
    await core(tester, ServicePhase.idle);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 1)];
    daemon.profileRows = [
      const ProfileRow(id: 4, groupId: 1, order: 1, type: 'naive', name: 'Хельсинки', address: '203.0.113.7:443'),
    ];
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    await tester.tap(find.text('Узлы'));
    await settle();
    await tester.tap(find.bySemanticsLabel('Поделиться «Хельсинки»'));
    await settle();
    // the link carries the profile's keys: dots, and no code, until it is asked for
    expect(find.byType(ShareDialog), findsOneWidget);
    expect(find.text('socks5://shared.example:1080/#4'), findsNothing);
    expect(find.byType(NikoQrCode), findsNothing);
    await tester.tap(find.text('Показать'));
    await settle();
    expect(find.text('socks5://shared.example:1080/#4'), findsOneWidget);
    expect(find.byType(NikoQrCode), findsOneWidget);
    await tester.tap(find.text('Копировать'));
    await settle();
    expect(copied, 'socks5://shared.example:1080/#4');
    expect(find.text('Скопировано'), findsOneWidget);

    // the config: said that its keys are in it, copied and never shown
    expect(find.textContaining('В нём пароли и ключи профиля'), findsOneWidget);
    await tester.tap(find.text('Скопировать конфиг'));
    await settle();
    expect(copied, '{"outbounds": [4]}');
    expect(find.text('Конфиг скопирован'), findsOneWidget);
    expect(find.text('Скопировано'), findsNothing);
    expect(find.textContaining('outbounds'), findsNothing);
    daemon.exportError = GrpcError.failedPrecondition('profile 9 is a raycontrol node\'s');
    await tester.tap(find.text('Скопировать конфиг'));
    await settle();
    expect(find.textContaining('был бы профиль узла raycontrol'), findsOneWidget);
    expect(find.text('Конфиг скопирован'), findsNothing);
    await tester.ensureVisible(find.text('Копировать'));
    await settle();
    await tester.tap(find.text('Копировать'));
    await settle();
    expect(find.textContaining('был бы профиль узла raycontrol'), findsNothing);
    await tester.tap(find.text('Закрыть'));
    await settle();
    expect(find.byType(ShareDialog), findsNothing);
  });

  testWidgets('Узлы: «Поделиться» refused: the window\'s words by the code, the daemon\'s sentence under them', (tester) async {
    await show(tester, brightness: Brightness.light);
    await core(tester, ServicePhase.idle);
    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 1)];
    daemon.profileRows = [
      const ProfileRow(id: 4, groupId: 1, order: 1, type: 'naive', name: 'Хельсинки', address: '203.0.113.7:443'),
    ];
    daemon.shareError = GrpcError.failedPrecondition('profile 4\'s secrets cannot be opened here');
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    await tester.tap(find.text('Узлы'));
    await settle();
    await tester.tap(find.bySemanticsLabel('Поделиться «Хельсинки»'));
    await settle();
    expect(find.text('Ссылку на этот профиль дать нельзя'), findsOneWidget);
    expect(find.text('profile 4\'s secrets cannot be opened here'), findsOneWidget);
    expect(find.text('Показать'), findsNothing);
    expect(find.text('Скопировать конфиг'), findsNothing, reason: 'a daemon that builds none');
    await tester.tap(find.text('Закрыть'));
    await settle();
    expect(find.byType(ShareDialog), findsNothing);
  });

  testWidgets('Настройки: the help opens from About and goes back', (tester) async {
    await show(tester, brightness: Brightness.light, size: const Size(1040, 2240));
    await core(tester, ServicePhase.idle);
    await tester.tap(find.text('Настройки'));
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
    // the shell gives the settings their backup: its section stands above About
    expect(find.text('Сохранить в файл…'), findsOneWidget);
    await tester.ensureVisible(find.text('Справка и частые вопросы'));
    await tester.pump();
    await tester.tap(find.text('Справка и частые вопросы'));
    await tester.pump();
    expect(find.text('Частые вопросы'), findsOneWidget);
    expect(find.text('Как поделиться профилем?'.toUpperCase()), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);
    await tester.tap(find.text('Назад'));
    await tester.pump();
    expect(find.byType(FaqScreen), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('Настройки: the daemon\'s settings; a change written at once, a refused one read back', (tester) async {
    await show(tester, brightness: Brightness.light, size: const Size(1040, 2240));
    await core(tester, ServicePhase.idle);
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    daemon.settingValues['mixedPort'] = 2081;
    await tester.tap(find.text('Настройки'));
    await settle();
    expect(find.text('2081'), findsOneWidget);
    expect(find.text('Прокси'), findsOneWidget);

    // «Пускать из локальной сети» with no password set: one write of the switch and a password made for the login
    // (D-SET-27): a port open to the network always asks for one
    await tester.tap(find.text('Пускать из локальной сети'));
    await settle();
    expect(daemon.settingsChanged, hasLength(1));
    expect(daemon.settingsChanged.single.keys, unorderedEquals(['allowAccess', 'mixedPassword']));
    expect(daemon.settingsChanged.single['allowAccess'], isTrue);
    expect(daemon.settingsChanged.single['mixedPassword'], matches(RegExp(r'^[a-km-zA-HJ-NP-Z2-9]{16}$')));
    expect(find.text(daemon.settingsChanged.single['mixedPassword'] as String), findsOneWidget);
    // a switch: written at once, by its name alone
    await tester.tap(find.text('Оптимистичный кэш'));
    await settle();
    expect(daemon.settingsChanged.last, {'dnsOptimisticCache': true});
    // a setting the app keeps as a number, shown as a switch
    await tester.tap(find.text('Сниффинг'));
    await settle();
    expect(daemon.settingsChanged.last, {'trafficSniffing': 0});
    // a choice, as its number
    await tester.tap(find.text('VPN'));
    await settle();
    expect(daemon.settingsChanged.last, {'serviceMode': 'vpn'});
    await tester.tap(find.text('Сначала'));
    await settle();
    expect(daemon.settingsChanged.last, {'ipv6Mode': 2});

    // a value row's dialog: the port as a number; refused, said and left open
    await tester.tap(find.text('Порт'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '3000');
    await tester.tap(find.text('Сохранить'));
    await settle();
    expect(daemon.settingsChanged.last, {'mixedPort': 3000});
    expect(find.text('3000'), findsOneWidget);
    daemon.refused.add('mtu');
    await tester.tap(find.text('MTU'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '100');
    await tester.tap(find.text('Сохранить'));
    await settle();
    expect(find.text('invalid: mtu: out of range'), findsOneWidget);
    await tester.tap(find.text('Отмена'));
    await settle();
    expect(find.text('9000'), findsOneWidget);

    // a refused switch: put back as the daemon has it, and said
    daemon.refused.add('bypassLanInCore');
    await tester.tap(find.text('Локальная сеть напрямую'));
    await settle();
    expect(find.text('Не сохранено'), findsOneWidget);
    expect(tester.widgetList<NikoSwitchRow>(find.byType(NikoSwitchRow)).where((r) => r.title == 'Локальная сеть напрямую').single.on,
        isFalse);

    // a change from elsewhere comes through Watch
    daemon.settingValues['mixedPort'] = 4000;
    daemon.storeEvents.add(const StoreChange(revision: 99, kind: StoreKind.settings));
    await settle();
    expect(find.text('4000'), findsOneWidget);
  });

  testWidgets('Настройки: the settings of API 18, absent from an older daemon', (tester) async {
    await show(tester, brightness: Brightness.light, size: const Size(1040, 2440));
    await core(tester, ServicePhase.idle);
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    await tester.tap(find.text('Настройки'));
    await settle();
    for (final title in ['Адрес проверки', 'Честное подключение', 'Резолвер dnstt', 'Резолверы MasterDnsVPN']) {
      expect(find.text(title), findsNothing);
    }
    daemon.settingValues.addAll({
      'connectionTestURL': 'http://cp.cloudflare.com/',
      'honestConnect': false,
      'raycontrolDnsttResolver': 'auto',
      'raycontrolMasterDnsResolvers': 'auto',
    });
    daemon.storeEvents.add(const StoreChange(revision: 99, kind: StoreKind.settings));
    await settle();

    Future<void> write(String title, String text) async {
      await tester.tap(find.text(title));
      await tester.pump();
      await tester.enterText(find.byType(EditableText), text);
      await tester.tap(find.text('Сохранить'));
      await settle();
    }

    await write('Адрес проверки', 'https://test.example/204');
    expect(daemon.settingsChanged.last, {'connectionTestURL': 'https://test.example/204'});
    expect(find.text('https://test.example/204'), findsOneWidget);
    await write('Резолвер dnstt', 'tcp://192.0.2.7');
    expect(daemon.settingsChanged.last, {'raycontrolDnsttResolver': 'tcp://192.0.2.7'});
    await write('Резолверы MasterDnsVPN', '192.0.2.1\n192.0.2.2');
    expect(daemon.settingsChanged.last, {'raycontrolMasterDnsResolvers': '192.0.2.1\n192.0.2.2'});

    // honest connect: whether it holds is known of a config that runs with it
    await tester.tap(find.text('Честное подключение'));
    await settle();
    expect(daemon.settingsChanged.last, {'honestConnect': true});
    expect(find.text('Действует ли, станет видно при следующем подключении'), findsOneWidget);
    daemon.connection = const Connected(running: true, profileId: 5, name: 'Узел', mode: 'proxy', honestOff: 'NODE');
    await core(tester, ServicePhase.started);
    await settle();
    expect(find.text('Не действует: у узла нет niko-ack'), findsOneWidget);
  });

  testWidgets('Настройки with no daemon: window settings stay available, daemon rows hidden', (tester) async {
    await show(tester, withDaemon: false);
    await tester.tap(find.text('Настройки'));
    await tester.pump();
    expect(find.text('Тема'), findsOneWidget);
    expect(find.text('Язык'), findsOneWidget);
    expect(find.text('Нет связи со службой'), findsOneWidget);
    expect(find.text('Порт'), findsNothing);
  });

  testWidgets('Соединения: Ctrl+F focuses search, Escape clears and unfocuses', (tester) async {
    await show(tester);
    await core(tester, ServicePhase.started);
    await tester.tap(find.text('Расширенный'));
    await tester.pump();
    await tester.tap(find.text('Соединения'));
    await tester.pump();
    daemon.connectionBatches.add(ConnectionBatch([
      ConnectionChange.opened(
        ConnectionInfo(
          id: '1',
          network: 'tcp',
          destination: '93.184.216.34:443',
          domain: 'alpha.example',
          protocol: 'tls',
          rule: 'final',
          outbound: 'proxy',
          outboundType: 'naive',
          createdAt: daemonClock,
          up: 100,
          down: 200,
          process: 'firefox',
        ),
      ),
      ConnectionChange.opened(
        ConnectionInfo(
          id: '2',
          network: 'tcp',
          destination: '198.51.100.5:443',
          domain: 'beta.example',
          protocol: 'tls',
          rule: 'final',
          outbound: 'direct',
          outboundType: 'direct',
          createdAt: daemonClock,
          up: 50,
          down: 80,
          process: 'curl',
        ),
      ),
    ], reset: true));
    await tester.pump();
    await tester.pump();
    expect(find.text('alpha.example:443'), findsOneWidget);
    expect(find.text('beta.example:443'), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    final searchEditable = tester.widget<EditableText>(find.byType(EditableText));
    expect(searchEditable.focusNode.hasFocus, isTrue);

    await tester.enterText(find.byType(EditableText), 'alpha');
    await tester.pump();
    expect(find.text('alpha.example:443'), findsOneWidget);
    expect(find.text('beta.example:443'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(searchEditable.controller.text, isEmpty);
    expect(searchEditable.focusNode.hasFocus, isFalse);
    expect(find.text('beta.example:443'), findsOneWidget);

    // Ctrl+F works a second time after Escape
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(searchEditable.focusNode.hasFocus, isTrue);

    // Escape returns focus to the screen, and Tab to header + Ctrl+F still focuses search
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(searchEditable.focusNode.hasFocus, isTrue);
  });

  testWidgets('Узлы: narrow layout stacks groups above profiles with no overflow', (tester) async {
    await show(tester, brightness: Brightness.light, size: const Size(700, 720));
    await core(tester, ServicePhase.idle);
    daemon.groupRows = [
      const GroupRow(id: 1, name: '', ungrouped: true, profiles: 2),
      const GroupRow(id: 2, name: 'Работа', ungrouped: false, profiles: 1),
    ];
    daemon.profileRows = [
      const ProfileRow(id: 1, groupId: 1, order: 1, type: 'naive', name: 'Хельсинки', address: '203.0.113.7:443'),
      const ProfileRow(id: 2, groupId: 1, order: 2, type: 'ss', name: 'Амстердам', address: '198.51.100.20:8443'),
    ];
    daemon.selectedId = 1;
    await tester.tap(find.bySemanticsLabel('Разделы'));
    await tester.pump();
    await tester.tap(find.text('Узлы'));
    for (var i = 0; i < 8; i++) {
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    expect(find.text('Группы'), findsOneWidget);
    expect(find.text('Хельсинки'), findsOneWidget);
    await picture('nodes_narrow_light');
  });

  testWidgets('theme override switches dark app to light and syncs niko/window channel', (tester) async {
    final sent = <bool>[];
    const channel = MethodChannel('niko/window');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setDark') sent.add(call.arguments as bool);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    final settings = WindowSettings.memory(theme: 'light');
    await show(tester, brightness: Brightness.dark, settings: settings);
    await core(tester, ServicePhase.idle);
    expect(sent, contains(false));
    expect(find.text('Отключено'), findsOneWidget);
    await picture('main_off_forced_light');
  });

  group('Правила', () {
    Future<void> settle(WidgetTester tester, [Duration wait = Duration.zero]) async {
      await tester.pump(wait);
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    Future<void> rules(WidgetTester tester) async {
      await show(tester, brightness: Brightness.light, size: const Size(960, 900));
      await core(tester, ServicePhase.idle);
      daemon.ruleRows = [
        const RuleRow(id: 1, name: 'Блок рекламы', order: 1, domains: 'ads.example', outbound: RuleOutbound.block),
        const RuleRow(
          id: 2,
          name: 'Офис напрямую',
          order: 2,
          ip: '203.0.113.0/24',
          outbound: RuleOutbound.direct,
          dpiBypass: true,
        ),
      ];
      daemon._nextRule = 2;
      await tester.tap(find.text('Расширенный'));
      await settle(tester);
      await tester.tap(find.text('Правила').first);
      await settle(tester);
    }

    List<String> names() => daemon.ruleRows.map((r) => r.name).toList();

    // the screen scrolls: what is pressed is brought into view first, once its own scrolling has ended
    Future<void> press(WidgetTester tester, Finder finder) async {
      // a field typed into scrolls itself into view: the screen takes no press until that ends
      await tester.pump(const Duration(milliseconds: 500));
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
      await settle(tester);
    }

    testWidgets('the simple view has no rules; the advanced one lists them with where each goes', (tester) async {
      await show(tester);
      expect(find.text('Правила'), findsNothing, reason: 'the advanced view\'s section (D-NAV-03)');
      await rules(tester);
      expect(find.text('Блок рекламы'), findsOneWidget);
      expect(find.text('Блок · ads.example'), findsOneWidget);
      expect(find.text('Напрямую · Обход DPI · 203.0.113.0/24'), findsOneWidget);
      expect(find.text('Правила не называют наборов'), findsOneWidget);
      await picture('rules_light');
    });

    testWidgets('a switch turns one off, the chevrons move it, the bin deletes it', (tester) async {
      await rules(tester);
      await press(tester, find.bySemanticsLabel('Включено: Блок рекламы'));
      expect(daemon.ruleRows.first.enabled, isFalse);
      await press(tester, find.bySemanticsLabel('Опустить: Блок рекламы'));
      expect(names(), ['Офис напрямую', 'Блок рекламы']);
      await press(tester, find.bySemanticsLabel('Поднять: Блок рекламы'));
      expect(names(), ['Блок рекламы', 'Офис напрямую']);
      await press(tester, find.bySemanticsLabel('Удалить правило: Офис напрямую'));
      expect(names(), ['Блок рекламы']);
      expect(find.text('Офис напрямую'), findsNothing);
    });

    testWidgets('a rule through a profile, found by its name, and with its own JSON', (tester) async {
      await rules(tester);
      daemon.groupRows = [
        const GroupRow(id: 1, name: '', ungrouped: true, profiles: 1),
        const GroupRow(id: 2, name: 'Работа', profiles: 2),
        const GroupRow(id: 3, name: 'Пустая'),
      ];
      ProfileRow row(int id, int group, String name) =>
          ProfileRow(id: id, groupId: group, order: id, type: 'naive', name: name, address: '192.0.2.$id:443');
      daemon.profileRows = [row(5, 1, 'Дом'), row(6, 2, 'Офис'), row(7, 2, 'Склад')];
      await press(tester, find.text('Блок рекламы'));
      await press(tester, find.text('Профиль'));
      expect(find.text('Через какой профиль'), findsOneWidget);
      expect(find.text('Работа'), findsOneWidget);
      expect(find.text('Пустая'), findsNothing);
      // closed without a pick: the rule goes where it went
      await press(tester, find.text('Отмена').last);
      expect(find.text('Через какой профиль'), findsNothing);
      await press(tester, find.text('Профиль'));
      await tester.enterText(find.byType(EditableText).last, 'скл');
      await settle(tester);
      expect(find.text('Офис'), findsNothing);
      await tester.tap(find.text('Склад'));
      await settle(tester);
      expect(find.text('Через \u2068Склад\u2069'), findsOneWidget);
      await tester.enterText(find.byType(EditableText).at(8), '{"invert": true}');
      await press(tester, find.text('Сохранить'));
      expect([daemon.ruleRows.first.outbound, daemon.ruleRows.first.config], [7, '{"invert": true}']);
      expect(find.textContaining('Через \u2068Склад\u2069'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ads blocked by one button: ahead of the other rules, its list downloaded, and the button gone', (
      tester,
    ) async {
      await rules(tester);
      await press(tester, find.text('Блокировать рекламу'));
      expect(names(), ['Блокировать рекламу', 'Блок рекламы', 'Офис напрямую']);
      expect(daemon.ruleRows.first.outbound, RuleOutbound.block);
      expect(daemon.ruleRows.first.domains, startsWith('srs:https://'));
      expect(find.widgetWithText(NikoTonalButton, 'Блокировать рекламу'), findsNothing);
      await settle(tester, const Duration(seconds: 6));
    });

    testWidgets('a new rule: refused with the daemon\'s words, then saved at the end; one edited where it is', (
      tester,
    ) async {
      await rules(tester);
      await press(tester, find.text('Новое правило'));
      final fields = find.byType(EditableText);
      await tester.enterText(fields.at(0), 'Сайты');
      await tester.enterText(fields.at(1), 'refused.example');
      await press(tester, find.text('Напрямую'));
      // «Обход DPI» is a direct rule's
      expect(find.text('Обход DPI'), findsOneWidget);
      await press(tester, find.text('Обход DPI'));
      await press(tester, find.text('Сохранить'));
      expect(find.text('Правило не сохранено'), findsOneWidget);
      expect(find.text('invalid: the rule\'s JSON is not an object'), findsOneWidget);
      expect(names(), hasLength(2));
      await tester.enterText(fields.at(1), 'domain:sites.example');
      // typed as it goes: a new line and a space in a path stay in the field until it is saved
      await tester.enterText(fields.at(7), 'firefox.exe\n');
      await tester.pump();
      expect(tester.widget<EditableText>(fields.at(7)).controller.text, 'firefox.exe\n');
      await tester.enterText(fields.at(7), 'firefox.exe\nC:\\Program ');
      await tester.pump();
      expect(tester.widget<EditableText>(fields.at(7)).controller.text, 'firefox.exe\nC:\\Program ');
      await tester.enterText(fields.at(7), 'firefox.exe\n\nC:\\Apps\\app.exe');
      await press(tester, find.text('UDP'));
      await press(tester, find.text('Сохранить'));
      expect(find.text('Правило не сохранено'), findsNothing);
      final added = daemon.ruleRows.last;
      expect([added.name, added.domains, added.outbound, added.dpiBypass, added.network, added.programs], [
        'Сайты',
        'domain:sites.example',
        RuleOutbound.direct,
        true,
        'udp',
        ['firefox.exe', r'C:\Apps\app.exe'],
      ]);
      expect(find.text('Сайты'), findsOneWidget);

      // edited: its fields in the editor, saved in its place
      await press(tester, find.text('Блок рекламы'));
      expect(find.text('ads.example'), findsOneWidget);
      await tester.enterText(find.byType(EditableText).at(0), 'Реклама');
      await press(tester, find.text('Сохранить'));
      expect(names(), ['Реклама', 'Офис напрямую', 'Сайты']);
      expect(daemon.ruleRows.first.outbound, RuleOutbound.block);
    });

    testWidgets('the Russian preset: its rules, then its lists fetched; the update on demand', (tester) async {
      await rules(tester);
      // the lists are fetched through a running core alone (D-RULES-03)
      await core(tester, ServicePhase.started);
      await press(tester, find.text('Пресет «Россия»'));
      expect(names().skip(2), ['Заблокированное в России — через прокси', 'Российские сервисы — напрямую']);
      expect(daemon.ruleSetUpdates, [(MemoryDaemon.russiaLists, true)]);
      expect(find.text('rule-sets: 2 fetched'), findsOneWidget);
      expect(find.text('lists.example.com/geosite-ru-blocked.srs'), findsOneWidget);
      expect(find.textContaining('793 KB, скачан'), findsNWidgets(2));
      expect(find.textContaining('· домены'), findsOneWidget);
      expect(find.textContaining('· адреса'), findsOneWidget);
      await press(tester, find.text('Обновить'));
      expect(daemon.ruleSetUpdates.last, (const <String>[], true));
      // the notice goes after a while
      await settle(tester, const Duration(seconds: 7));
      expect(find.text('rule-sets: 2 fetched'), findsNothing);
    });

    // the update on demand and the rows of the lists (D-RULES-03; NikoService API 13)
    group('the rule-sets', () {
      final waiting = RuleSetRow(
        item: 'srs:https://lists.example.com/waits.srs',
        url: 'https://lists.example.com/waits.srs',
        enabled: true,
        waiting: true,
      );
      final pending = RuleSetRow(
        item: 'rule-set:https://lists.example.com/pending.srs',
        url: 'https://lists.example.com/pending.srs',
        enabled: true,
        downloaded: true,
        size: 812000,
        updated: 1790000000,
        kinds: 1,
        pending: true,
      );

      Future<void> withLists(WidgetTester tester, List<RuleSetRow> lists) async {
        await rules(tester);
        daemon.ruleSetRows = lists;
        daemon.storeEvents.add(const StoreChange(revision: 1, reset: true));
        await settle(tester);
      }

      NikoTonalButton updateButton(WidgetTester tester) =>
          tester.widget(find.ancestor(of: find.text('Обновить'), matching: find.byType(NikoTonalButton)));

      testWidgets('no core runs: the update is not offered, and why; each list that waits says so', (tester) async {
        await withLists(tester, [waiting, pending]);
        expect(updateButton(tester).onPressed, isNull);
        expect(find.textContaining('Наборы скачиваются через подключение'), findsOneWidget);
        expect(find.textContaining('ждёт подключения'), findsOneWidget);
        expect(find.textContaining('ещё не скачан'), findsNothing, reason: 'it waits, which says more');
        // a list in use with a newer version kept: its own words, and the file's facts as they are
        expect(find.textContaining('новая версия применится при следующем подключении'), findsOneWidget);
        expect(find.textContaining('793 KB, скачан'), findsOneWidget);
        // the address as the daemon gives it, whichever the item's form
        expect(find.text('lists.example.com/waits.srs'), findsOneWidget);
        expect(find.text('lists.example.com/pending.srs'), findsOneWidget);
        expect(daemon.ruleSetUpdates, isEmpty);
        expect(tester.takeException(), isNull);
      });

      testWidgets('no core: the preset is applied, its lists wait, and nothing is asked of the daemon', (tester) async {
        await rules(tester);
        await press(tester, find.text('Пресет «Россия»'));
        expect(names().skip(2), ['Заблокированное в России — через прокси', 'Российские сервисы — напрямую']);
        expect(daemon.ruleSetUpdates, isEmpty);
        expect(find.text('Нет подключения: наборы скачаются, когда вы подключитесь'), findsOneWidget);
        expect(find.textContaining('Наборы не обновлены'), findsNothing, reason: 'no list failed');
        // the notice goes after a while (fake time)
        await settle(tester, const Duration(seconds: 7));
        expect(find.text('Нет подключения: наборы скачаются, когда вы подключитесь'), findsNothing);
      });

      testWidgets('a core runs: the update is offered; the core stops and starts: offered and not', (tester) async {
        await withLists(tester, [waiting]);
        await core(tester, ServicePhase.started);
        expect(updateButton(tester).onPressed, isNotNull);
        expect(find.textContaining('Наборы скачиваются через подключение'), findsNothing);
        await core(tester, ServicePhase.idle);
        expect(updateButton(tester).onPressed, isNull);
        await core(tester, ServicePhase.starting);
        expect(updateButton(tester).onPressed, isNull, reason: 'the core is not up yet');
        await core(tester, ServicePhase.started);
        await press(tester, find.text('Обновить'));
        expect(daemon.ruleSetUpdates, [(const <String>[], true)]);
      });

      testWidgets('a refusal that still arrives is said as what it is, not as the daemon\'s raw error', (tester) async {
        await withLists(tester, [waiting]);
        await core(tester, ServicePhase.started);
        // the running core is another user's, or it stopped between the status and the call
        daemon.ruleSetsRefusal = const GrpcError.failedPrecondition(
          'the service\'s VPN is another user\'s: your rule-sets are downloaded once you connect',
        );
        await press(tester, find.text('Обновить'));
        expect(daemon.ruleSetUpdates, hasLength(1));
        expect(find.text('Нет подключения: наборы скачаются, когда вы подключитесь'), findsOneWidget);
        expect(find.textContaining('another user'), findsNothing);
        expect(find.textContaining('Наборы не обновлены'), findsNothing);

        daemon.ruleSetsRefusal = const GrpcError.aborted('an update of the rule-sets runs already');
        await press(tester, find.text('Обновить'));
        expect(find.text('Обновление наборов уже идёт'), findsOneWidget);

        // a list that failed is a failure, with the daemon's words
        daemon.ruleSetsRefusal = const GrpcError.unavailable('lists.example.com: no answer');
        await press(tester, find.text('Обновить'));
        expect(find.text('Наборы не обновлены: lists.example.com: no answer'), findsOneWidget);
      });

      testWidgets('English', (tester) async {
        await show(tester, brightness: Brightness.light, size: const Size(960, 900), locale: 'en');
        await core(tester, ServicePhase.idle);
        await tester.tap(find.text('Advanced'));
        await settle(tester);
        await tester.tap(find.text('Rules').first);
        await settle(tester);
        daemon.ruleSetRows = [waiting, pending];
        daemon.storeEvents.add(const StoreChange(revision: 1, reset: true));
        await settle(tester);
        expect(find.textContaining('Rule-sets are fetched through the connection'), findsOneWidget);
        expect(find.textContaining('waits for a connection'), findsOneWidget);
        expect(find.textContaining('a newer version applies at the next connection'), findsOneWidget);
      });
    });

    testWidgets('a narrow window: the list and the editor fit', (tester) async {
      await rules(tester);
      tester.view.physicalSize = const Size(360, 720);
      await settle(tester);
      expect(find.text('Офис напрямую'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await press(tester, find.text('Новое правило'));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('release banner without --config says the service is older than the window', (tester) async {
    await show(tester, brightness: Brightness.light, withConfig: false, daemonAddress: '', api: 3);
    await core(tester, ServicePhase.idle);
    expect(find.text('Служба Niko старее окна'), findsOneWidget);
    expect(find.text('Нужен NikoService API 7, у службы — 3'), findsOneWidget);
    expect(find.text('--config <file.json>'), findsNothing);
    await picture('main_old_service_light');
  });

  group('Проверка маршрута', () {
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    Future<void> openCheck(
      WidgetTester tester, {
      Brightness brightness = Brightness.light,
      int api = 11,
      WindowSettings? settings,
    }) async {
      await show(tester, brightness: brightness, api: api, settings: settings, size: const Size(960, 760));
      daemon.groupRows = [const GroupRow(id: 2, name: 'arngory', nodeId: 'n1', profiles: 1)];
      daemon.profileRows = [
        const ProfileRow(id: 7, groupId: 2, order: 1, type: 'naive', name: 'Хельсинки', address: '203.0.113.7:443'),
      ];
      daemon.selectedId = 7;
      daemon.ruleRows = [
        const RuleRow(
          id: 1,
          name: 'Россия',
          order: 1,
          domains: 'srs:https://lists.example.com/ru-direct.srs',
          outbound: RuleOutbound.direct,
        ),
        const RuleRow(
          id: 2,
          name: 'Реклама',
          order: 2,
          domains: 'srs:https://lists.example.com/ads.srs',
          outbound: RuleOutbound.block,
        ),
      ];
      final updatedAt = daemonClock.subtract(const Duration(hours: 2));
      daemon.ruleSetRows = [
        RuleSetRow(
          item: 'srs:https://lists.example.com/ru-direct.srs',
          url: 'https://lists.example.com/ru-direct.srs',
          enabled: true,
          downloaded: true,
          updated: updatedAt.millisecondsSinceEpoch ~/ 1000,
        ),
        RuleSetRow(
          item: 'srs:https://lists.example.com/ads.srs',
          url: 'https://lists.example.com/ads.srs',
          enabled: true,
          downloaded: false,
          updated: 0,
        ),
      ];
      await core(tester, ServicePhase.started);
      daemon.storeEvents.add(const StoreChange(revision: 1, reset: true));
      await tester.tap(find.text('Проверка маршрута').first);
      await settle(tester);
    }

    testWidgets('proxy final verdict, freshness caption, and light/dark pictures (D-CHECK-02…06)', (tester) async {
      await openCheck(tester, brightness: Brightness.light);
      await tester.enterText(find.byType(EditableText), 'youtube.com');
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await settle(tester);

      expect(daemon.routeCalls.last, (
        host: 'youtube.com',
        port: 443,
        network: 'tcp',
        inbound: 'mixed-in',
        resolve: false,
      ));
      expect(find.text('Остальное'), findsOneWidget);
      expect(find.text('arngory · naive'), findsOneWidget);
      expect(find.text('Через прокси: не в «Россия»'), findsOneWidget);
      expect(find.textContaining('«Россия» обновлён сегодня,'), findsOneWidget);
      await picture('check_light');

      // dark theme picture
      await openCheck(tester, brightness: Brightness.dark);
      await tester.enterText(find.byType(EditableText), 'youtube.com');
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await settle(tester);
      await picture('check_dark');
    });

    testWidgets('direct, reject, verdict error, gRPC error, and recent history (D-CHECK-07)', (tester) async {
      final settings = WindowSettings.memory();
      await openCheck(tester, brightness: Brightness.light, settings: settings);

      daemon.onRouteTest = (host, port, network, inbound, resolve) async {
        if (host == 'gosuslugi.ru') {
          return const RouteVerdict(
            index: 0,
            rule: 'rule_set=srs:https://lists.example.com/ru-direct.srs',
            action: 'route',
            outbound: 'direct',
          );
        }
        if (host == 'ads.example.com') {
          return const RouteVerdict(
            index: 1,
            rule: 'rule_set=srs:https://lists.example.com/ads.srs',
            action: 'reject',
            outbound: 'block',
          );
        }
        if (host == 'broken.example') {
          return const RouteVerdict(
            index: -1,
            rule: '',
            action: 'final',
            outbound: 'proxy',
            error: 'dns lookup failed',
          );
        }
        if (host == 'rpc-fail.example') {
          throw const GrpcError.unavailable('core restarting');
        }
        return const RouteVerdict(index: -1, rule: '', action: 'final', outbound: 'proxy');
      };

      await tester.enterText(find.byType(EditableText), 'gosuslugi.ru');
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await settle(tester);
      expect(find.text('Напрямую: «Россия»'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'ads.example.com');
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await settle(tester);
      expect(find.text('Блок: «Реклама»'), findsOneWidget);
      expect(find.text('«Реклама» ещё не скачан'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'git.corp.example:22');
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await settle(tester);
      expect(find.text('НЕДАВНИЕ'), findsOneWidget);
      expect(settings.recentChecks.map((r) => r.target), ['git.corp.example:22', 'ads.example.com', 'gosuslugi.ru']);
      await picture('check_recent_light');

      // verdict with error is shown and NOT added to recent
      await tester.enterText(find.byType(EditableText), 'broken.example');
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await settle(tester);
      expect(find.text('Маршрута нет'), findsOneWidget);
      expect(find.text('dns lookup failed'), findsOneWidget);
      expect(settings.recentChecks, hasLength(3));

      // gRPC failure shows danger banner
      await tester.enterText(find.byType(EditableText), 'rpc-fail.example');
      await tester.pump();
      await tester.tap(find.text('Проверить'));
      await settle(tester);
      expect(find.text('Не удалось проверить'), findsOneWidget);

      // tapping a recent row replays the check
      await tester.tap(find.text('gosuslugi.ru'));
      await settle(tester);
      expect(daemon.routeCalls.last.host, 'gosuslugi.ru');

      // clear recent removes the section
      await tester.tap(find.bySemanticsLabel('Очистить недавние'));
      await settle(tester);
      expect(find.text('НЕДАВНИЕ'), findsNothing);
    });

    // a rule's rule-sets as `srs:` and as `rule-set:` (a remote one by its link, which the daemon downloads and checks
    // as srs:): the core names each by its item as its tag (D-CHECK-06, D-RULES-03)
    testWidgets('rule-set: items as srs: ones: matched in the core\'s rule text, their freshness said', (tester) async {
      await openCheck(tester);
      final updatedAt = daemonClock.subtract(const Duration(hours: 3)).millisecondsSinceEpoch ~/ 1000;
      RuleSetRow fetched(String item, {int at = 0}) => RuleSetRow(
            item: item,
            url: item.substring(item.indexOf(':') + 1),
            enabled: true,
            downloaded: at > 0,
            updated: at,
          );
      daemon.ruleRows = [
        // an address with an `=` in it, and two items on a line, split at a comma as the daemon splits them
        const RuleRow(
          id: 1,
          name: 'Россия',
          order: 1,
          domains: 'domain:ru, rule-set:https://lists.example.com/ru.srs?key=1',
          ip: 'srs:https://lists.example.com/ru-ip.srs',
          outbound: RuleOutbound.direct,
        ),
        const RuleRow(
          id: 2,
          name: 'Реклама',
          order: 2,
          domains: 'rule-set:https://lists.example.com/ads.srs',
          outbound: RuleOutbound.block,
        ),
        // the core's own download: the daemon lists no row for a list over http
        const RuleRow(
          id: 3,
          name: 'Старое',
          order: 3,
          domains: 'rule-set:http://lists.example.com/old.srs',
          outbound: RuleOutbound.direct,
        ),
      ];
      daemon.ruleSetRows = [
        fetched('rule-set:https://lists.example.com/ru.srs?key=1', at: updatedAt),
        fetched('srs:https://lists.example.com/ru-ip.srs', at: updatedAt),
        fetched('rule-set:https://lists.example.com/ads.srs'),
      ];
      daemon.storeEvents.add(const StoreChange(revision: 2, reset: true));
      await settle(tester);

      Future<void> check(String host) async {
        await tester.enterText(find.byType(EditableText), host);
        await tester.pump();
        await tester.tap(find.text('Проверить'));
        await settle(tester);
      }

      daemon.onRouteTest = (host, port, network, inbound, resolve) async => switch (host) {
            // one tag, then several in the brackets, the tag with an `=` among them
            'ru.example' => const RouteVerdict(
                index: 0,
                rule: 'rule_set=[srs:https://lists.example.com/other.srs rule-set:https://lists.example.com/ru.srs?key=1]',
                action: 'route',
                outbound: 'direct',
              ),
            'ads.example' => const RouteVerdict(
                index: 1,
                rule: 'rule_set=rule-set:https://lists.example.com/ads.srs',
                action: 'reject',
                outbound: 'block',
              ),
            // another tag that holds a rule's item as its start: not that rule's list
            'near.example' => const RouteVerdict(
                index: 0,
                rule: 'rule_set=srs:https://lists.example.com/ru-ip.srs.bak',
                action: 'route',
                outbound: 'direct',
              ),
            _ => const RouteVerdict(index: -1, rule: '', action: 'final', outbound: 'proxy'),
          };

      await check('ru.example');
      expect(find.text('Напрямую: «Россия»'), findsOneWidget);
      expect(find.textContaining('«Россия» обновлён сегодня,'), findsOneWidget);

      await check('ads.example');
      expect(find.text('Блок: «Реклама»'), findsOneWidget);
      expect(find.text('«Реклама» ещё не скачан'), findsOneWidget);

      await check('near.example');
      expect(find.text('Напрямую: «Россия»'), findsNothing, reason: 'the tag is another list\'s');
      expect(find.text('Напрямую: «Правило 1»'), findsOneWidget);
      expect(find.textContaining('обновлён'), findsNothing);

      // the final outbound: the proxy took it, the direct rules' lists named; the one over http has no file to date
      await check('other.example');
      expect(find.text('Через прокси: не в «Россия, Старое»'), findsOneWidget);
      expect(find.textContaining('«Россия, Старое» обновлён сегодня,'), findsOneWidget, reason: 'the http one is left out');
      expect(find.textContaining('ещё не скачан'), findsNothing);
    });

    testWidgets('states: old daemon without NikoService and stopped core disable check', (tester) async {
      await show(tester, brightness: Brightness.light, api: 0);
      await core(tester, ServicePhase.started);
      daemon.storeEvents.add(const StoreChange(revision: 1, reset: true));
      await tester.tap(find.text('Проверка маршрута').first);
      await settle(tester);
      expect(find.text('Проверке маршрута нужна служба Niko'), findsOneWidget);

      await show(tester, brightness: Brightness.light, api: 11);
      await core(tester, ServicePhase.idle);
      await tester.tap(find.text('Проверка маршрута').first);
      await settle(tester);
      expect(find.text('Подключение выключено'), findsOneWidget);
    });
  });

  testWidgets('a narrow and low window: nothing overflows', (tester) async {
    await show(tester);
    tester.view.physicalSize = const Size(320, 360);
    await core(tester, ServicePhase.fatal, 'a long reason ' * 12);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Узлы: a group made, renamed and deleted; a subscription\'s settings, its new address fetched; all updated',
      (tester) async {
    await show(tester, brightness: Brightness.light);
    await core(tester, ServicePhase.idle);
    daemon.groupRows = [
      const GroupRow(id: 1, name: '', ungrouped: true),
      const GroupRow(
        id: 2,
        name: 'Провайдер',
        subscription: true,
        profiles: 1,
        info: SubscriptionInfo(link: 'https://sub.example/a', autoUpdate: true, autoUpdateDelay: 60, forceResolve: true),
      ),
    ];
    daemon.profileRows = [
      const ProfileRow(id: 3, groupId: 2, order: 1, type: 'socks', name: 'Офис', address: '192.0.2.10:1080'),
    ];
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await settle();
    }

    Finder field(String label) => find.descendant(
          of: find.byWidgetPredicate((w) => w is NikoField && w.label == label),
          matching: find.byType(EditableText),
        );

    await press(find.text('Узлы'));
    expect(find.text('Настройки группы'), findsNothing, reason: 'the default group has none');

    await press(find.text('Новая группа'));
    await press(find.text('Сохранить'));
    expect(find.text('Введите название'), findsOneWidget);
    await tester.enterText(field('Название'), 'Дом');
    await press(find.text('Сохранить'));
    expect(find.byType(GroupDialog), findsNothing);
    final made = daemon.groupRows.last;
    expect((made.name, made.subscription), ('Дом', false));

    await press(find.text('Настройки группы'));
    await tester.enterText(field('Название'), 'Дача');
    await press(find.text('Сохранить'));
    expect((daemon.groupRows.last.id, daemon.groupRows.last.name), (made.id, 'Дача'));

    await press(find.text('Настройки группы'));
    await press(find.text('Удалить группу'));
    expect(daemon.deletedGroups, isEmpty, reason: 'asked first');
    await press(find.text('Да, удалить'));
    expect(daemon.deletedGroups, [made.id]);
    expect(find.byType(GroupDialog), findsNothing);

    await press(find.text('Провайдер').first);
    await press(find.text('Настройки группы'));
    await tester.enterText(field('Раз в столько минут, не меньше 15'), '5');
    await press(find.text('Сохранить'));
    expect(find.text('Интервал — не меньше 15 минут'), findsOneWidget);
    await tester.enterText(field('Раз в столько минут, не меньше 15'), '30');
    await press(find.text('Сохранить'));
    expect(daemon.refreshed, isEmpty, reason: 'the same address');
    final info = daemon.groupRows.last.info!;
    expect((info.autoUpdateDelay, info.forceResolve, info.link), (30, true, 'https://sub.example/a'));

    await press(find.text('Настройки группы'));
    await tester.enterText(field('Ссылка подписки'), 'nothing');
    await press(find.text('Сохранить'));
    expect(find.text('Не сохранено'), findsOneWidget, reason: 'the daemon refused it, and the dialog stays');
    await tester.enterText(field('Ссылка подписки'), 'https://sub.example/b');
    await press(find.text('Сохранить'));
    expect(daemon.refreshed, [2]);

    await press(find.text('Обновить все'));
    expect(daemon.refreshed, [2, 2]);
    expect(find.text('Обновлено групп: 1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the best profile of a group (API 19): set in any group, the one it is at shown, followed as it moves; '
      'the switch of ways', (tester) async {
    await show(tester, brightness: Brightness.light, size: const Size(1040, 2440), api: 19);
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    Future<void> press(String text) async {
      await tester.ensureVisible(find.text(text).first);
      await tester.tap(find.text(text).first);
      await settle();
    }

    daemon.groupRows = [const GroupRow(id: 1, name: '', ungrouped: true, profiles: 2, autoSelect: false)];
    daemon.connection = const Connected(
        running: true, profileId: 5, name: 'Первый', mode: 'proxy', autoSelect: true, throughId: 6, throughName: 'Второй');
    await core(tester, ServicePhase.started);
    await settle();
    expect(find.text('Быстрейший сейчас'), findsOneWidget);
    expect(find.text('Второй'), findsOneWidget);
    daemon.connection =
        const Connected(running: true, profileId: 5, name: 'Первый', mode: 'proxy', autoSelect: true, throughId: 7);
    daemon.storeEvents.add(const StoreChange(revision: 50, kind: StoreKind.connection));
    await settle();
    expect(find.text('#7'), findsOneWidget, reason: 'deleted since');

    await press('Узлы');
    await press('Настройки группы');
    expect(find.text('Название'), findsNothing, reason: 'the default group has no name of the user\'s');
    expect(find.text('Удалить группу'), findsNothing);
    await press('Быстрейший профиль');
    await press('Сохранить');
    expect(find.byType(GroupDialog), findsNothing);
    expect((daemon.groupRows.single.id, daemon.groupRows.single.autoSelect), (1, true));

    daemon.settingValues['raycontrolAutoSwitch'] = true;
    await press('Настройки');
    await press('Автосмена способов');
    expect(daemon.settingsChanged.last, {'raycontrolAutoSwitch': false});
  });

  testWidgets('a group\'s proxies before and after its servers (API 24): picked, taken off, one deleted since', (tester) async {
    await show(tester, brightness: Brightness.light, size: const Size(1040, 900), api: 24);
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await settle();
    }

    Finder offered(String text) => find.descendant(of: find.byType(ProfilePicker), matching: find.text(text));
    daemon.groupRows = [
      const GroupRow(id: 1, name: '', ungrouped: true, profiles: 3, autoSelect: false, frontProxy: 0, landingProxy: 99),
    ];
    daemon.profileRows = [
      const ProfileRow(id: 4, groupId: 1, order: 1, type: 'naive', name: 'Хельсинки', address: '203.0.113.7:443'),
      const ProfileRow(id: 5, groupId: 1, order: 2, type: 'socks', name: 'Рига', address: '192.0.2.9:1080'),
      const ProfileRow(id: 6, groupId: 1, order: 3, type: 'chain', name: 'Обход', address: ''),
    ];
    await core(tester, ServicePhase.idle);
    await press(find.text('Узлы').first);
    await press(find.text('Настройки группы'));
    expect(find.text('Профиль удалён'), findsOneWidget);
    await press(find.text('Сначала через'));
    expect(offered('Обход'), findsNothing, reason: 'one server, no chain');
    await press(offered('Рига'));
    await press(find.text('Выход через'));
    expect(offered('Рига'), findsNothing, reason: 'the one before is it already');
    await press(offered('Нет'));
    await picture('group_hops_light');
    await press(find.text('Сохранить'));
    expect(find.byType(GroupDialog), findsNothing);
    expect((daemon.groupRows.single.frontProxy, daemon.groupRows.single.landingProxy), (5, 0));
  });

  testWidgets('Узлы: a long list is searched and sorted; what does not answer and what repeats is deleted after a word; '
      'a profile dragged to another place and group', (tester) async {
    await show(tester, brightness: Brightness.light);
    await core(tester, ServicePhase.idle);
    daemon.groupRows = [
      const GroupRow(id: 1, name: '', ungrouped: true, profiles: 6),
      const GroupRow(id: 2, name: 'Работа'),
      const GroupRow(id: 3, name: 'Провайдер', subscription: true, info: SubscriptionInfo(link: 'https://sub.example/a')),
    ];
    ProfileTest test(int id, TestStatus status, [int ms = 0]) => ProfileTest(id: id, status: status, pingMs: ms);
    daemon.profileRows = [
      ProfileRow(id: 1, groupId: 1, order: 1, type: 'ss', name: 'Г', address: 'a.example:1', test: test(1, TestStatus.available, 90)),
      ProfileRow(id: 2, groupId: 1, order: 2, type: 'ss', name: 'Б', address: 'b.example:1', test: test(2, TestStatus.unreachable)),
      const ProfileRow(id: 3, groupId: 1, order: 3, type: 'hysteria', name: 'В', address: 'c.example:1'),
      ProfileRow(id: 4, groupId: 1, order: 4, type: 'ss', name: 'А', address: 'd.example:1', test: test(4, TestStatus.available, 30)),
      const ProfileRow(id: 5, groupId: 1, order: 5, type: 'ss', name: 'Г снова', address: 'a.example:1'),
      const ProfileRow(id: 6, groupId: 1, order: 6, type: 'trojan', name: 'Другой тип', address: 'a.example:1'),
    ];
    daemon.selectedId = 5;
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
    }

    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await settle();
    }

    // the names of the rows, from the top
    const names = ['А', 'Б', 'В', 'Г', 'Г снова', 'Другой тип'];
    List<String> listed() {
      final seen = [for (final name in names) if (find.text(name).evaluate().isNotEmpty) name];
      return seen..sort((a, b) => tester.getTopLeft(find.text(a)).dy.compareTo(tester.getTopLeft(find.text(b)).dy));
    }

    await press(find.text('Узлы'));
    expect(listed(), ['Г', 'Б', 'В', 'А', 'Г снова', 'Другой тип']);
    await press(find.text('Имя'));
    expect(listed(), ['А', 'Б', 'В', 'Г', 'Г снова', 'Другой тип']);
    await press(find.text('Пинг'));
    expect(listed(), ['А', 'Г', 'Б', 'В', 'Г снова', 'Другой тип']);
    final search = find.descendant(of: find.byType(NikoSearchField), matching: find.byType(EditableText));
    await tester.enterText(search, 'A.EXAMPLE');
    await settle();
    expect(listed(), ['Г', 'Г снова', 'Другой тип']);
    await tester.enterText(search, 'нет такого');
    await settle();
    expect(find.text('Ничего не найдено'), findsOneWidget);
    await tester.enterText(search, '');
    await press(find.text('Свой'));
    await picture('nodes_long_light');

    Future<void> drag(String name, Offset to) async {
      final gesture = await tester.startGesture(tester.getCenter(find.text(name)), kind: PointerDeviceKind.mouse);
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump();
      await gesture.moveTo(to);
      await tester.pump();
      await gesture.up();
      await settle();
    }

    await drag('А', tester.getCenter(find.text('Б')));
    expect(listed(), ['Г', 'А', 'Б', 'В', 'Г снова', 'Другой тип']);
    expect(daemon.selectedId, 5, reason: 'dragged, not pressed');
    await drag('В', tester.getCenter(find.text('Провайдер')));
    expect(daemon.profileRows.firstWhere((p) => p.id == 3).groupId, 1, reason: 'a subscription\'s group takes none');
    await drag('В', tester.getCenter(find.text('Работа')));
    expect(daemon.profileRows.firstWhere((p) => p.id == 3).groupId, 2);
    expect(listed(), ['Г', 'А', 'Б', 'Г снова', 'Другой тип']);

    // a node's own row is not taken either, whatever the group
    const node = GroupRow(id: 9, name: 'Узел', nodeId: 'n1');
    final feed = ProfilesFeed(ConnectionController(daemon: null, loadConfig: null))..groups = [...daemon.groupRows, node];
    const row = ProfileRow(id: 90, groupId: 9, order: 1, type: 'vmess', name: 'REALITY', address: '203.0.113.7:443');
    expect(feed.takesMoved(row, daemon.groupRows[1]), isFalse);
    expect(feed.takesMoved(daemon.profileRows.first, daemon.groupRows[1]), isTrue);

    // the selected of the two that repeat stays
    await press(find.text('Удалить повторы: 1'));
    expect(listed(), hasLength(5), reason: 'asked first');
    await press(find.text('Удалить'));
    expect(listed(), ['А', 'Б', 'Г снова', 'Другой тип']);
    await press(find.text('Удалить неотвечающие: 1'));
    await press(find.text('Удалить'));
    expect(listed(), ['А', 'Г снова', 'Другой тип']);
    expect(find.textContaining('Удалить '), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
