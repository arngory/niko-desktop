import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:grpc/grpc.dart' show GrpcError, StatusCode;

import '../daemon/daemon.dart';
import 'connection_controller.dart';

/// The order of the list: the group's own, by the name, by the last test.
enum ProfileSort { own, name, ping }

/// The groups and profiles for the section Узлы (D-MAIN-07, B-Profiles): read from the daemon's store while the
/// section is shown, and again as NikoService.Watch says what changed. The group shown is the user's to choose; the
/// selected profile is the daemon's (NikoService.Select), whatever group it is in.
class ProfilesFeed extends ChangeNotifier {
  ProfilesFeed(this._link);

  final ConnectionController _link;

  List<GroupRow> groups = const [];

  /// The raycontrol nodes (D-NODE-01…07): each has a group of its own among [groups].
  List<NodeRow> nodes = const [];

  /// What each node's subscription enforces (rules-v1), by the node's id: the nodes that set rules, and the ones that
  /// still have a note of a change; empty with a daemon older than [nodeRulesApi].
  Map<String, NodeRulesInfo> nodeRules = const {};

  /// The daemon's API that enforces the nodes' rules (NikoService.GetNodeRules).
  static const nodeRulesApi = 17;

  /// The rule whose words are open, by its place in the shown node's; null: none.
  int? openedRule;

  /// The lists' state is open.
  bool listsOpen = false;

  /// Why the check of the lists did not begin; empty when it did.
  String listsError = '';

  /// The group of the selected profile, for the node it may be of (D-MAIN-13); 0: none read.
  int selectedGroup = 0;

  /// The group of the profile the core runs for the user (Info.connection), for the node it may be of; 0: none, or not
  /// read (a profile deleted since).
  int connectedGroup = 0;
  int _connectedId = 0;

  /// The selected profile itself, when readable (for route check outbound label); null for none.
  ProfileRow? selectedProfile;

  /// The group shown: 0 until the groups are read, then the first one, or the one chosen.
  int groupId = 0;
  List<ProfileRow> profiles = const [];

  /// The selected profile's id; 0: none.
  int selected = 0;

  /// The store has been read once since the section was shown: an empty list is empty, not unread.
  bool loaded = false;

  /// Why the last read or selection failed; empty when it did not.
  String error = '';

  /// The profile deleted last, while it can still be put back (D-PROFILE-09's «Вернуть»); null after [undoFor].
  DeletedProfile? deleted;

  /// How long a deletion can be undone.
  static const undoFor = Duration(seconds: 8);
  Timer? _undoTimer;

  /// The name of the profile whose link was copied last, while its notice shows; null after [noticeFor].
  String? copied;

  /// The profile whose share dialog is open; null: none.
  ProfileRow? sharing;

  /// The group whose settings are open (GroupDialog), id 0 for a new one; null: none.
  GroupRow? groupForm;

  /// All the subscriptions are being updated ([refreshAll]).
  bool refreshingAll = false;

  /// How the list of the group shown is looked at: what its profiles are searched by, and their order. Nothing of it is
  /// saved in the store.
  String query = '';
  ProfileSort sort = ProfileSort.own;

  /// How long the notice of a copied link shows.
  static const noticeFor = Duration(seconds: 4);
  Timer? _copiedTimer;

  /// What a subscription's update or import from the window did, while its notice shows ([noticeFor]): the daemon's
  /// line, or its words for why it failed ([updateFailed]); null after.
  String? updated;
  bool updateFailed = false;
  Timer? _updatedTimer;

  /// The group under test (D-MAIN-08, D-PROFILE-06's «Проверить группу»); 0: none runs. One test at a time, as the
  /// daemon runs one of a user's.
  int testingGroup = 0;

  /// The running test's results, by profile, over the rows read before it: they stand until the rows are read again
  /// after the test (the daemon's TESTS).
  Map<int, ProfileTest> liveTests = const {};

  /// Why the last test failed (a URL test of a user who does not own the service, the time ran out), while its
  /// notice shows ([noticeFor]); null after.
  String? testError;
  Timer? _testErrorTimer;
  StreamSubscription<ProfileTest>? _test;

  bool _shown = false;
  bool _disposed = false;
  StreamSubscription<StoreChange>? _subscription;
  Timer? _retry;
  // the reads a change asks for, one after another: a later change's read never lands before an earlier one's
  Future<void> _reading = Future.value();

  /// The section is shown: read the store and follow it.
  void show() {
    if (_shown || _disposed) return;
    _shown = true;
    _link.addListener(_sync);
    _sync();
  }

  /// The section is gone: stop following the store.
  void hide() {
    if (!_shown) return;
    _shown = false;
    // the dialogs are of the screen that is left
    sharing = null;
    groupForm = null;
    checkedNode = null;
    lanNode = null;
    openedRule = null;
    listsOpen = false;
    _link.removeListener(_sync);
    _stop();
  }

  void _sync() {
    if (_link.link != LinkPhase.ready) {
      _stop();
      return;
    }
    _followConnected();
    if (_subscription != null || _retry != null) return;
    final daemon = _link.daemon;
    if (daemon == null) return;
    _subscription = daemon.storeChanges().listen(
      (change) => _reading = _reading.then((_) => _changed(daemon, change)),
      onError: (Object e) => _ended(e),
      onDone: () => _ended(null),
      cancelOnError: true,
    );
  }

  // the profile the daemon says the core runs: the group it is in, for the node of D-MAIN-13
  void _followConnected() {
    final id = (_link.connection?.named ?? false) ? _link.connection!.profileId : 0;
    if (id == _connectedId) return;
    _connectedId = id;
    connectedGroup = 0;
    final daemon = _link.daemon;
    if (id == 0 || daemon == null) return;
    unawaited(() async {
      try {
        final group = (await daemon.profile(id)).row.groupId;
        if (id != _connectedId || _disposed) return;
        connectedGroup = group;
        notifyListeners();
      } catch (_) {
        // deleted since, or its secrets sealed elsewhere: no node to show of it
      }
    }());
  }

  Future<void> _changed(Daemon daemon, StoreChange change) async {
    try {
      final all = change.reset;
      // moved by the daemon itself, not by the window: no status of the core's tells of it
      if (change.kind == StoreKind.connection) unawaited(_link.readConnection());
      if (all || change.kind == StoreKind.groups || change.kind == StoreKind.profiles) {
        // a group's count changes with its profiles
        groups = await daemon.groups();
        if (!groups.any((g) => g.id == groupId)) groupId = groups.isEmpty ? 0 : groups.first.id;
      }
      if (all ||
          change.kind == StoreKind.profiles ||
          change.kind == StoreKind.groups ||
          change.kind == StoreKind.tests ||
          change.kind == StoreKind.traffic) {
        // a group chosen meanwhile (a subscription's import shows its group) reads its own
        final shown = groupId;
        final read = shown == 0 ? const <ProfileRow>[] : await daemon.profiles(groupId: shown);
        if (shown == groupId) profiles = read;
        // the rows have the test's results now
        if (change.kind == StoreKind.tests && testingGroup == 0) liveTests = const {};
      }
      if (all || change.kind == StoreKind.nodes || change.kind == StoreKind.groups) {
        nodes = await daemon.nodes();
      }
      if (all || change.kind == StoreKind.nodes || change.kind == StoreKind.nodeRules) {
        await _readRules(daemon);
      }
      if (all || change.kind == StoreKind.selected) {
        selected = await daemon.selected();
        selectedGroup = 0;
        selectedProfile = null;
        if (selected != 0) {
          try {
            final row = (await daemon.profile(selected)).row;
            selectedProfile = row;
            selectedGroup = row.groupId;
            // the first read: the list opens at the group of the profile in use, not at the first one, often empty
            if (!loaded && groupId != row.groupId && groups.any((g) => g.id == row.groupId)) {
              groupId = row.groupId;
              profiles = await daemon.profiles(groupId: groupId);
            }
          } catch (_) {
            // its secrets sealed elsewhere: no node to show of it
          }
        }
      }
      if ((all || change.kind == StoreKind.settings) && lanNode != null) await _readHome(daemon);
      loaded = true;
      // rules that were not read are said, not taken for none; the traffic, told every few seconds, says nothing of an
      // error shown
      if (change.kind != StoreKind.traffic || all) error = _rulesUnread;
    } catch (e) {
      // the traffic is read again in seconds, and nothing else would take the word of one failed read off
      if (change.kind != StoreKind.traffic || !loaded) error = '$e';
    }
    if (!_disposed) notifyListeners();
  }

  // why some node's rules were not read by the last try; empty where all were
  String _rulesUnread = '';
  Timer? _rulesRetry;

  Future<void> _readRules(Daemon daemon) async {
    _rulesRetry?.cancel();
    _rulesUnread = '';
    if (_link.nikoApi < nodeRulesApi) {
      nodeRules = const {};
      return;
    }
    final read = <String, NodeRulesInfo>{};
    for (final node in nodes) {
      try {
        final rules = await daemon.nodeRules(node.id);
        if (rules.rules.isNotEmpty || rules.news != null) read[node.id] = rules;
      } catch (e) {
        // removed between the two reads; anything else is said, what was shown of it stays, and it is read again
        if (e is GrpcError && e.code == StatusCode.notFound) continue;
        if (nodeRules[node.id] case final before?) read[node.id] = before;
        _rulesUnread = daemonError(e);
      }
    }
    nodeRules = Map.unmodifiable(read);
    if (_rulesUnread.isEmpty) return;
    _rulesRetry = Timer(const Duration(seconds: 10), () {
      if (!_shown || _disposed || _link.daemon != daemon) return;
      _reading = _reading.then((_) => _changed(daemon, const StoreChange(revision: 0, kind: StoreKind.nodeRules)));
    });
  }

  /// The rules of the node shown; null where it sets none.
  NodeRulesInfo? get shownRules {
    final rules = nodeRules[nodeOfGroup(groupId)?.id];
    return rules == null || rules.rules.isEmpty ? null : rules;
  }

  /// Opens the words of the shown node's rule at [index]; null closes them.
  void openRule(int? index) {
    openedRule = index;
    notifyListeners();
  }

  /// The daemon's API that checks a node's channel (NikoService.CheckNode).
  static const checkApi = 21;

  bool get checkable => _link.nikoApi >= checkApi;

  /// The node whose check is open; null: none.
  NodeRow? checkedNode;

  void openCheck(NodeRow? node) {
    checkedNode = node;
    if (!_disposed) notifyListeners();
  }

  /// The daemon's API with the settings of the user's own mesh node (yggdrasilEnabled and on).
  static const meshApi = 27;

  bool get hasMesh => _link.nikoApi >= meshApi;

  /// The id of the node whose network of the user's devices is open; null: none.
  String? lanNode;

  /// A core runs or starts: only then may one keep the nodes' networks as they were.
  bool get coreRuns => switch (_link.service.phase) {
        ServicePhase.starting || ServicePhase.started => true,
        _ => false,
      };

  void openLan(String? id) {
    lanNode = id;
    home = null;
    if (!_disposed) notifyListeners();
    final daemon = _link.daemon;
    if (id == null || daemon == null) return;
    _reading = _reading.then((_) async {
      try {
        await _readHome(daemon);
      } catch (e) {
        error = daemonError(e);
      }
      if (!_disposed) notifyListeners();
    });
  }

  /// The daemon's API with the direct link of the user's devices in a trusted network.
  static const directApi = 28;

  /// The trusted networks and the one now, read while [lanNode] is open; null: not read, or an older daemon.
  HomeNetworks? home;
  bool lanDirect = false;

  Future<void> _readHome(Daemon daemon) async {
    if (_link.nikoApi < directApi) return;
    final read = await daemon.homeNetworks();
    lanDirect = (await daemon.settings())['lanDirect'] == true;
    if (lanNode != null) home = read;
  }

  Future<String?> linkDirectly({required bool on}) => _told((daemon) => daemon.updateSettings({'lanDirect': on}));
  Future<String?> trustNetwork(HomeNetwork network) => _told((daemon) => daemon.trustNetwork(network));
  Future<String?> forgetNetwork(String key) => _told((daemon) => daemon.forgetNetwork(key));

  /// Shows this computer on the node's network or hides it: null once the daemon has the choice, else its reason. What
  /// the node says to it comes with the node's next state (Change NODES).
  Future<String?> showOnLan(String id, {required bool show}) => _told((daemon) => daemon.showOnNodeLan(id, show: show));

  /// The ports this computer opens to the user's devices, one setting for all the nodes.
  Future<String> lanPorts() async {
    final daemon = _link.daemon;
    if (daemon == null) throw StateError('daemon unavailable');
    return '${(await daemon.settings())['lanInboundPorts'] ?? ''}';
  }

  Future<String?> openLanPorts(String ports) => _told((daemon) => daemon.updateSettings({'lanInboundPorts': ports}));

  Future<String?> _told(Future<void> Function(Daemon daemon) call) async {
    final daemon = _link.daemon;
    if (daemon == null) return 'daemon unavailable';
    try {
      await call(daemon);
      return null;
    } catch (e) {
      return daemonError(e);
    }
  }

  Stream<NodeCheckStep> checkNode(NodeRow node) {
    final daemon = _link.daemon;
    return daemon == null ? Stream.error(StateError('no daemon')) : daemon.checkNode(node.id);
  }

  void openLists({required bool open}) {
    listsOpen = open;
    listsError = '';
    notifyListeners();
  }

  /// Checks the lists against GitHub now; how it ended the daemon says by a change (NODE_RULES).
  Future<void> checkLists() async {
    final daemon = _link.daemon;
    if (daemon == null) return;
    listsError = '';
    try {
      await daemon.checkNodeRules();
    } catch (e) {
      listsError = daemonError(e);
    }
    if (!_disposed) notifyListeners();
  }

  void _ended(Object? error) {
    _subscription = null;
    if (error != null) this.error = '$error';
    if (!_shown || _disposed) return;
    notifyListeners();
    // the daemon may come back: read again in a while
    _retry = Timer(const Duration(seconds: 2), () {
      _retry = null;
      if (_shown) _sync();
    });
  }

  void _stop() {
    _rulesRetry?.cancel();
    _retry?.cancel();
    _retry = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  /// Shows another group's profiles.
  Future<void> choose(int id) async {
    if (id == groupId) return;
    groupId = id;
    query = '';
    profiles = const [];
    openedRule = null;
    listsOpen = false;
    notifyListeners();
    final daemon = _link.daemon;
    if (daemon == null) return;
    try {
      profiles = await daemon.profiles(groupId: id);
      error = '';
    } catch (e) {
      error = '$e';
    }
    if (!_disposed && groupId == id) notifyListeners();
  }

  /// The group an import from the window goes into: the one shown, unless it is a subscription's or a node's.
  int get importGroup {
    final group = groups.where((g) => g.id == groupId).firstOrNull;
    return group == null || group.subscription || group.nodeId.isNotEmpty ? 0 : group.id;
  }

  /// Whether the group shown is a raycontrol node's: its profiles are this computer's, not shared (salamander-device-v1
  /// §6, NikoService.ShareProfile refuses them); another device takes an invite of its own.
  bool get shownIsNode => groups.where((g) => g.id == groupId).firstOrNull?.nodeId.isNotEmpty ?? false;

  /// The node whose group [id] is; null for none.
  NodeRow? nodeOfGroup(int id) => nodes.where((n) => n.groupId == id && id != 0).firstOrNull;

  /// The node of the selected profile (D-MAIN-13); null for none.
  NodeRow? get selectedNode => nodeOfGroup(selectedGroup);

  /// The node of the profile the core runs (D-MAIN-13); null for none.
  NodeRow? get connectedNode => nodeOfGroup(connectedGroup);

  /// Imports a node's invite or device package (D-ADD-06): its result, a PIN asked for in [TaskResult.pin]; once
  /// the node is kept, its group is shown and what its first update did is said.
  Future<TaskResult> addNode(String text, {String pin = ''}) async {
    final daemon = _link.daemon;
    if (daemon == null) return const TaskResult(code: 14, error: 'no link to the service');
    final result = await daemon.importNode(text, pin: pin);
    if (result.nodeId.isNotEmpty) {
      groups = await daemon.groups();
      nodes = await daemon.nodes();
      if (result.groupId != 0) await choose(result.groupId);
      await _selectFirst(daemon);
      _notice(result);
    }
    return result;
  }

  /// Updates a node's subscription (D-NODE-02); what it did is said.
  Future<void> refreshNode(String id) async {
    final daemon = _link.daemon;
    if (daemon == null) return;
    try {
      _notice(await daemon.refreshNode(id));
      error = '';
    } catch (e) {
      error = '$e';
      if (!_disposed) notifyListeners();
    }
  }

  /// Removes a node with its group and key (D-NODE-07): it comes back only with a new invite.
  Future<void> deleteNode(String id) async {
    final daemon = _link.daemon;
    if (daemon == null) return;
    try {
      await daemon.deleteNode(id);
      error = '';
    } catch (e) {
      error = '$e';
      if (!_disposed) notifyListeners();
    }
  }

  /// What an input would add; nothing is written.
  Future<ImportPreview> recognize(String text) async {
    final daemon = _link.daemon;
    if (daemon == null || text.trim().isEmpty) return const ImportPreview();
    return daemon.recognize(text);
  }

  /// What a file's import would add (D-ADD-09); nothing is written.
  Future<ImportPreview> recognizeFile(ImportFile file) async {
    final daemon = _link.daemon;
    if (daemon == null) return const ImportPreview();
    return daemon.recognizeFile(file);
  }

  /// Imports a file's profiles into [importGroup] and shows that group, as [add] does: their ids.
  Future<List<int>> addFile(ImportFile file) => _addWith((daemon, group) => daemon.importFile(file, groupId: group));

  /// Imports a subscription's link (D-SUB-01): the daemon makes its group and updates it; that group is shown, and
  /// what its first update did is said. Fails where the group was not made.
  Future<void> addSubscription(String text) async {
    final daemon = _link.daemon;
    if (daemon == null) return;
    final result = await daemon.importSubscription(text);
    if (result.groupId == 0) throw StateError(result.error.isEmpty ? 'the subscription was not added' : result.error);
    groups = await daemon.groups();
    await choose(result.groupId);
    await _selectFirst(daemon);
    _notice(result);
  }

  /// Updates a subscription's group (D-SUB-03): the daemon says the group's changes, and what the update did is said.
  Future<void> refresh(int groupId) async {
    final daemon = _link.daemon;
    if (daemon == null) return;
    try {
      _notice(await daemon.refreshSubscription(groupId));
      error = '';
    } catch (e) {
      error = '$e';
      if (!_disposed) notifyListeners();
    }
  }

  /// The groups [refreshAll] updates: the subscriptions' and the nodes'.
  Iterable<GroupRow> get _updated => groups.where((g) => g.subscription || g.nodeId.isNotEmpty);
  bool get hasUpdates => _updated.isNotEmpty;

  /// Updates every subscription and node, one after another; [done] words how many were, and those that were not are
  /// named.
  Future<void> refreshAll(String Function(int count) done) async {
    final daemon = _link.daemon;
    if (daemon == null || refreshingAll) return;
    refreshingAll = true;
    notifyListeners();
    final failed = <String>[];
    var count = 0;
    for (final group in _updated.toList()) {
      if (_disposed) return;
      try {
        final result = group.nodeId.isNotEmpty
            ? await daemon.refreshNode(group.nodeId)
            : await daemon.refreshSubscription(group.id);
        result.ok ? count++ : failed.add('${group.name} (${result.error})');
      } catch (e) {
        failed.add('${group.name} ($e)');
      }
    }
    refreshingAll = false;
    _notice(failed.isEmpty ? TaskResult(line: done(count)) : TaskResult(code: 2, error: failed.join('; ')));
  }

  /// The daemon has chains and ShadowTLS, and a group's proxies before and after its own servers.
  static const chainsApi = 24;
  bool get chains => _link.nikoApi >= chainsApi;

  /// The profiles by their groups, to pick one a chain or a group goes through; the daemon's refusal is thrown.
  Future<List<(GroupRow, List<ProfileRow>)>> pickable() async {
    final daemon = _link.daemon;
    return daemon == null ? const [] : profilesByGroup(daemon);
  }

  /// The daemon builds a profile's config to take elsewhere (NikoService.ExportConfig).
  static const exportApi = 23;
  bool get exportsConfig => _link.nikoApi >= exportApi;

  /// The daemon's API that counts the profiles' traffic (Profile.up, ClearTraffic).
  static const trafficApi = 22;
  bool get countsTraffic => _link.nikoApi >= trafficApi;

  /// Forgets the traffic of the group shown.
  Future<void> clearTraffic() async {
    final daemon = _link.daemon;
    if (daemon == null || groupId == 0) return;
    try {
      await daemon.clearTraffic(groupId);
      error = '';
    } catch (e) {
      error = daemonError(e);
    }
    if (!_disposed) notifyListeners();
  }

  /// The daemon's API that chooses the best profile of a group (Group.auto_select).
  static const choiceApi = 19;
  bool get choosesBest => _link.nikoApi >= choiceApi;

  /// The group's name and settings are the user's: not the default group's, nor a node's.
  bool ownSettings(GroupRow group) => !group.ungrouped && group.nodeId.isEmpty;

  /// The group has something to set: how its profile is chosen, in any of them.
  bool takesSettings(GroupRow group) => ownSettings(group) || choosesBest;

  /// Opens a group's settings, or a new group's.
  void openGroup([GroupRow group = const GroupRow(id: 0, name: '')]) {
    groupForm = group;
    notifyListeners();
  }

  void closeGroup() {
    groupForm = null;
    if (!_disposed) notifyListeners();
  }

  /// Saves the group of the open settings and shows it; a subscription with another address is updated from it. Why it
  /// was not saved, empty where it was.
  Future<String> saveGroup(GroupRow group) async {
    final daemon = _link.daemon;
    if (daemon == null) return 'no link to the service';
    final before = groups.where((g) => g.id == group.id).firstOrNull;
    final GroupRow saved;
    try {
      saved = await daemon.saveGroup(group);
      groups = await daemon.groups();
    } catch (e) {
      return e is GrpcError ? e.message ?? '$e' : '$e';
    }
    closeGroup();
    await choose(saved.id);
    if (group.subscription && group.info?.link != before?.info?.link) unawaited(refresh(saved.id));
    return '';
  }

  /// Deletes the group of the open settings with its profiles. Why it was not, empty where it was.
  Future<String> deleteGroup(int id) async {
    final daemon = _link.daemon;
    if (daemon == null) return 'no link to the service';
    try {
      await daemon.deleteGroup(id);
    } catch (e) {
      return e is GrpcError ? e.message ?? '$e' : '$e';
    }
    closeGroup();
    return '';
  }

  /// The daemon's API that tests profiles (NikoService.TestProfiles).
  static const testApi = 12;

  /// The daemon tests profiles: an older one has no TestProfiles, and its rows no results.
  bool get testable => _link.nikoApi >= testApi;

  /// A profile's test: the running test's result, else its last one; null for none.
  ProfileTest? testOf(ProfileRow row) => liveTests[row.id] ?? row.test;

  /// Tests the profiles of the group shown (D-MAIN-08, D-PROFILE-06): a TCP ping, or a URL test ([url]), which the
  /// daemon runs for its owner alone. Each result shows as it comes; the daemon keeps them with the profiles.
  void testGroup({bool url = false}) {
    final daemon = _link.daemon;
    if (daemon == null || _test != null || groupId == 0 || _disposed) return;
    testingGroup = groupId;
    liveTests = const {};
    _testErrorTimer?.cancel();
    testError = null;
    _test = daemon
        .testProfiles(groupId: groupId, url: url)
        .listen(
          (result) {
            // a profile the daemon left out (another user's ping to a local address): its last result stands
            if (result.status == TestStatus.untested) return;
            liveTests = {...liveTests, result.id: result};
            if (!_disposed) notifyListeners();
          },
          onError: (Object e) => _testEnded(e),
          onDone: () => _testEnded(null),
          cancelOnError: true,
        );
    notifyListeners();
  }

  /// Stops the test: the daemon ends it with the call, what was tested by then is kept.
  void stopTest() {
    final test = _test;
    if (test == null) return;
    unawaited(test.cancel());
    _testEnded(null);
  }

  void _testEnded(Object? error) {
    _test = null;
    testingGroup = 0;
    // the rows read again with what the daemon kept, then they stand alone
    final daemon = _link.daemon;
    if (daemon != null && !_disposed) {
      _reading = _reading.then((_) async {
        try {
          final shown = groupId;
          final read = shown == 0 ? const <ProfileRow>[] : await daemon.profiles(groupId: shown);
          if (shown == groupId) profiles = read;
          if (testingGroup == 0) liveTests = const {};
        } catch (_) {
          // the results so far stay shown; the next change reads the rows again
        }
        if (!_disposed) notifyListeners();
      });
    }
    if (error != null) {
      _testErrorTimer?.cancel();
      testError = daemonError(error);
      _testErrorTimer = Timer(noticeFor, () {
        testError = null;
        if (!_disposed) notifyListeners();
      });
    }
    if (!_disposed) notifyListeners();
  }

  void _notice(TaskResult result) {
    _updatedTimer?.cancel();
    updated = result.ok ? result.line : result.error;
    updateFailed = !result.ok;
    _updatedTimer = Timer(noticeFor, () {
      updated = null;
      if (!_disposed) notifyListeners();
    });
    if (!_disposed) notifyListeners();
  }

  /// Imports an input's profiles into [importGroup] and shows that group: their ids.
  Future<List<int>> add(String text) => _addWith((daemon, group) => daemon.importLinks(text, groupId: group));

  Future<List<int>> _addWith(Future<List<int>> Function(Daemon daemon, int group) import) async {
    final daemon = _link.daemon;
    if (daemon == null) return const [];
    final target = importGroup;
    final ids = await import(daemon, target);
    if (target == 0 && ids.isNotEmpty) {
      // the ungrouped group: where the daemon put them
      final ungrouped = groups.where((g) => g.ungrouped).firstOrNull;
      if (ungrouped != null) await choose(ungrouped.id);
    }
    await _selectFirst(daemon, ids.firstOrNull);
    return ids;
  }

  // Where no profile is selected, the first one added is: a computer's first node is connected by the button at once.
  // [id]: that profile; null: the first of the group shown
  Future<void> _selectFirst(Daemon daemon, [int? id]) async {
    try {
      if (await daemon.selected() != 0) return;
      final first = id ?? (await daemon.profiles(groupId: groupId)).firstOrNull?.id;
      if (first != null) await daemon.select(first);
    } catch (e) {
      error = '$e';
    }
  }

  /// Whether profiles may be made by hand in the group shown: a group of the user's, not a subscription's or a node's
  /// (their profiles are their updates', and NikoService.SaveProfile refuses a new one there).
  bool get shownTakesProfiles {
    final group = groups.where((g) => g.id == groupId).firstOrNull;
    return group != null && !group.subscription && group.nodeId.isEmpty;
  }

  /// A profile with its bean, for the editor; null where it cannot be read (deleted meanwhile, its secrets sealed on
  /// another computer), the daemon's words for why in [error].
  Future<SavedProfile?> open(int id) async {
    final daemon = _link.daemon;
    if (daemon == null) return null;
    try {
      final saved = await daemon.profile(id);
      error = '';
      return saved;
    } catch (e) {
      error = daemonError(e);
      if (!_disposed) notifyListeners();
      return null;
    }
  }

  /// Saves the editor's bean (NikoService.SaveProfile): the profile of [id] where it is, or with [id] 0 a new one at
  /// the end of [groupId] (0: the ungrouped one, which is then shown, as an import's). The daemon's refusal is thrown
  /// as it came, for the editor to say; the list follows the store's change.
  Future<void> save({required int id, int groupId = 0, required String type, required String beanJson}) async {
    final daemon = _link.daemon;
    if (daemon == null) throw StateError('no link to the service');
    if (id != 0) {
      await daemon.saveProfile(id, type: type, beanJson: beanJson);
      return;
    }
    final added = await daemon.addProfile(groupId: groupId, type: type, beanJson: beanJson);
    if (groupId == 0) {
      final ungrouped = groups.where((g) => g.ungrouped).firstOrNull;
      if (ungrouped != null) await choose(ungrouped.id);
    }
    await _selectFirst(daemon, added);
  }

  void search(String text) {
    query = text.trim().toLowerCase();
    notifyListeners();
  }

  void sortBy(ProfileSort by) {
    sort = by;
    notifyListeners();
  }

  /// The profiles of the group shown, as [query] and [sort] have them: by the ping, those that do not answer are after
  /// the answering ones, those without a test last.
  List<ProfileRow> get listed {
    final found = query.isEmpty
        ? [...profiles]
        : profiles.where((p) => '${p.name}\n${p.address}\n${p.type}'.toLowerCase().contains(query)).toList();
    int ping(ProfileRow p) => switch (testOf(p)) {
          null => 1 << 31,
          final test => test.available ? test.pingMs : 1 << 30,
        };
    final by = switch (sort) {
      ProfileSort.own => null,
      ProfileSort.name => (ProfileRow a, ProfileRow b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      ProfileSort.ping => (ProfileRow a, ProfileRow b) => ping(a).compareTo(ping(b)),
    };
    if (by != null) {
      // List.sort may exchange equal ones
      final at = {for (final (i, p) in found.indexed) p.id: i};
      found.sort((a, b) => switch (by(a, b)) { 0 => at[a.id]! - at[b.id]!, final order => order });
    }
    return found;
  }

  /// The profiles whose last test failed.
  List<ProfileRow> get unanswering => profiles
      .where((p) => switch (testOf(p)?.status) { TestStatus.unreachable || TestStatus.failed => true, _ => false })
      .toList();

  /// The profiles with a server and type another one of the group has too, as the phone counts them: the first stays, or
  /// the selected one.
  List<ProfileRow> get repeated {
    final kept = <String>{};
    String key(ProfileRow p) => '${p.type} ${p.address}';
    kept.addAll(profiles.where((p) => p.id == selected && p.address.isNotEmpty).map(key));
    return profiles.where((p) => p.address.isNotEmpty && p.id != selected && !kept.add(key(p))).toList();
  }

  /// Deletes several profiles, without a way back: the window asks first.
  Future<void> deleteAll(List<ProfileRow> rows) => _change((daemon) => daemon.deleteProfiles([for (final p in rows) p.id]));

  /// The profiles of the group shown can be put in another order or group: the user's own, not what an update sets.
  bool get movable => groups.any((g) => g.id == groupId && _own(g));
  bool _own(GroupRow group) => !group.subscription && group.nodeId.isEmpty;

  /// Whether a profile can be put into a group. A raycontrol node's stays in its group: the daemon refuses it.
  bool takesMoved(ProfileRow row, GroupRow group) =>
      _own(group) && group.id != row.groupId && !groups.any((g) => g.id == row.groupId && g.nodeId.isNotEmpty);

  /// Puts a profile before another ([before]) or at the end of a group.
  Future<void> move(ProfileRow row, {required int groupId, int before = 0}) =>
      _change((daemon) => daemon.moveProfiles([row.id], groupId: groupId, before: before));

  Future<void> _change(Future<void> Function(Daemon daemon) change) async {
    final daemon = _link.daemon;
    if (daemon == null) return;
    try {
      await change(daemon);
      error = '';
    } catch (e) {
      error = '$e';
    }
    if (!_disposed) notifyListeners();
  }

  /// Deletes a profile, keeping its bean and place to put it back for [undoFor].
  Future<void> delete(ProfileRow row) async {
    final daemon = _link.daemon;
    if (daemon == null) return;
    try {
      // a profile whose secrets cannot be opened here has no bean to keep: deleted without a way back
      SavedProfile? saved;
      try {
        saved = await daemon.profile(row.id);
      } catch (_) {}
      final at = profiles.indexWhere((p) => p.id == row.id);
      final next = at >= 0 && at + 1 < profiles.length ? profiles[at + 1].id : 0;
      final wasSelected = row.id == selected;
      await daemon.deleteProfiles([row.id]);
      _undoTimer?.cancel();
      deleted = saved == null ? null : DeletedProfile(saved, next, wasSelected);
      if (deleted != null) {
        _undoTimer = Timer(undoFor, () {
          deleted = null;
          if (!_disposed) notifyListeners();
        });
      }
      error = '';
    } catch (e) {
      error = '$e';
    }
    if (!_disposed) notifyListeners();
  }

  /// Copies the link to share a profile by (NikoService.ShareProfile) with [copy], and says so for [noticeFor].
  Future<void> share(ProfileRow row, Future<void> Function(String link) copy) async {
    final daemon = _link.daemon;
    if (daemon == null) return;
    try {
      await copy(await daemon.shareLink(row.id));
      _copiedTimer?.cancel();
      copied = row.name;
      _copiedTimer = Timer(noticeFor, () {
        copied = null;
        if (!_disposed) notifyListeners();
      });
      error = '';
    } catch (e) {
      error = '$e';
    }
    if (!_disposed) notifyListeners();
  }

  void openShare(ProfileRow row) {
    sharing = row;
    notifyListeners();
  }

  void closeShare() {
    sharing = null;
    if (!_disposed) notifyListeners();
  }

  /// The link to give a profile by (NikoService.ShareProfile), for the dialog that shows it. A failure is the caller's
  /// to say; the link is kept nowhere here.
  Future<String> linkOf(ProfileRow row) {
    final daemon = _link.daemon;
    if (daemon == null) return Future.error(StateError('no daemon'));
    return daemon.shareLink(row.id);
  }

  /// A profile's config for another sing-box; as [linkOf] otherwise.
  Future<String> configOf(ProfileRow row) {
    final daemon = _link.daemon;
    if (daemon == null) return Future.error(StateError('no daemon'));
    return daemon.exportConfig(row.id);
  }

  /// Puts the profile deleted last back where it was, selected again if it was.
  Future<void> undo() async {
    final daemon = _link.daemon;
    final gone = deleted;
    if (daemon == null || gone == null) return;
    deleted = null;
    _undoTimer?.cancel();
    notifyListeners();
    try {
      final row = gone.saved.row;
      final id = await daemon.addProfile(groupId: row.groupId, type: row.type, beanJson: gone.saved.beanJson);
      if (gone.before != 0) await daemon.moveProfiles([id], groupId: row.groupId, before: gone.before);
      if (gone.selected) await daemon.select(id);
      error = '';
    } catch (e) {
      error = '$e';
      if (!_disposed) notifyListeners();
    }
  }

  /// Selects a profile: the daemon says SELECTED, and the list follows it. A running connection goes over to it, as on
  /// the phone ([ConnectionController.switchProfile]); the selected one pressed again does so too, where another runs.
  Future<void> select(int profileId) async {
    final daemon = _link.daemon;
    if (daemon == null) return;
    if (profileId != selected) {
      try {
        await daemon.select(profileId);
        error = '';
      } catch (e) {
        error = '$e';
        if (!_disposed) notifyListeners();
        return;
      }
    }
    await _link.switchProfile(profileId);
  }

  @override
  void dispose() {
    _disposed = true;
    _undoTimer?.cancel();
    _copiedTimer?.cancel();
    _updatedTimer?.cancel();
    _testErrorTimer?.cancel();
    unawaited(_test?.cancel());
    _test = null;
    hide();
    super.dispose();
  }
}

/// A profile deleted from the window: its bean, the profile it stood before (0: the group's last) and whether it was
/// the selected one.
class DeletedProfile {
  const DeletedProfile(this.saved, this.before, this.selected);

  final SavedProfile saved;
  final int before;
  final bool selected;
}
