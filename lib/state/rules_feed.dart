import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:grpc/grpc.dart' show GrpcError, StatusCode;

import '../daemon/daemon.dart';
import 'connection_controller.dart';

/// What the window's last update of the rule-sets said (D-RULES-03): the daemon's line, its words for a failure, or
/// the window's own for the two refusals that are no failure of a list: no core of the user's runs (the lists wait
/// for a connection) and an update that runs already.
enum RuleSetsNotice { done, failed, waits, running }

/// The route rules and their rule-sets for the section Правила (D-RULES-01, -03, -05): read from the daemon's store
/// while the section is shown, and again as NikoService.Watch says RULES or RULE_SETS. Each change is the daemon's:
/// the list follows what it says, not what the window asked.
class RulesFeed extends ChangeNotifier {
  RulesFeed(this._link);

  final ConnectionController _link;

  List<RuleRow> rules = const [];
  RuleSetStatus ruleSets = const RuleSetStatus();

  /// The names of the profiles the rules go through, by their ids; a profile deleted since has none.
  Map<int, String> exitNames = const {};

  /// The store has been read once since the section was shown: an empty list is empty, not unread.
  bool loaded = false;

  /// Why the last read or change failed; empty when it did not.
  String error = '';

  /// What the window's last update of the rule-sets (or preset) did, while its notice shows ([noticeFor]): the
  /// daemon's line, or its words for why it failed ([noticeFailed]); null after. For [RuleSetsNotice.waits] and
  /// [RuleSetsNotice.running] the screen says it in its own words and this holds the daemon's.
  String? notice;
  RuleSetsNotice noticeKind = RuleSetsNotice.done;
  bool get noticeFailed => noticeKind == RuleSetsNotice.failed;

  /// A core runs: the daemon fetches a user's rule-sets through that user's own running core alone, and refuses
  /// UpdateRuleSets with FAILED_PRECONDITION, before anything is asked, where none does (D-RULES-03). The window
  /// knows the core as the service's status says it; the core of another user, which the daemon refuses too, it
  /// cannot tell, and the refusal that comes is said.
  bool get coreRuns => _link.service.phase == ServicePhase.started;

  /// Whether the update on demand is offered as working.
  bool get canUpdate => coreRuns && !updating;

  static const noticeFor = Duration(seconds: 6);
  Timer? _noticeTimer;

  /// An update of the rule-sets asked from the window runs.
  bool updating = false;

  bool _shown = false;
  bool _disposed = false;
  bool _coreRan = false;
  StreamSubscription<StoreChange>? _subscription;
  Timer? _retry;
  Future<void> _reading = Future.value();

  void show() {
    if (_shown || _disposed) return;
    _shown = true;
    _coreRan = coreRuns;
    _link.addListener(_sync);
    _sync();
  }

  void hide() {
    if (!_shown) return;
    _shown = false;
    _link.removeListener(_sync);
    _stop();
  }

  void _sync() {
    // the lists' `waiting` is the daemon's word for whether a core runs for them: read again when that changes
    if (_coreRan != coreRuns) {
      _coreRan = coreRuns;
      if (!_disposed) notifyListeners();
      final daemon = _link.daemon;
      if (daemon != null && _subscription != null && loaded) _reading = _reading.then((_) => _readSets(daemon));
    }
    if (_link.link != LinkPhase.ready) {
      _stop();
      return;
    }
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

  Future<void> _changed(Daemon daemon, StoreChange change) async {
    final all = change.reset;
    if (!all && change.kind != StoreKind.rules && change.kind != StoreKind.ruleSets) return;
    try {
      // a rule names its rule-sets: a change of the rules changes them too
      if (all || change.kind == StoreKind.rules) {
        final next = await daemon.rules();
        final ids = {for (final r in next) if (r.outbound > 0) r.outbound};
        exitNames = ids.isEmpty
            ? const {}
            : {
                for (final p in await daemon.profiles())
                  if (ids.contains(p.id)) p.id: p.name,
              };
        rules = next;
      }
      _took(await daemon.ruleSets());
      loaded = true;
      error = '';
    } catch (e) {
      error = daemonError(e);
    }
    if (!_disposed) notifyListeners();
  }

  // A config leaves out a list that is not on the disk yet, and the daemon downloads it through the core that config
  // runs in: once it is here, the core is started again with it.
  void _took(RuleSetStatus next) {
    final missing = {for (final set in ruleSets.ruleSets) if (set.enabled && !set.downloaded) set.item};
    ruleSets = next;
    if (next.ruleSets.any((set) => set.enabled && set.downloaded && missing.contains(set.item))) _link.configChanged();
  }

  Future<void> _readSets(Daemon daemon) async {
    try {
      _took(await daemon.ruleSets());
      error = '';
    } catch (e) {
      error = daemonError(e);
    }
    if (!_disposed) notifyListeners();
  }

  void _ended(Object? error) {
    _subscription = null;
    if (error != null) this.error = daemonError(error);
    if (!_shown || _disposed) return;
    notifyListeners();
    _retry = Timer(const Duration(seconds: 2), () {
      _retry = null;
      if (_shown) _sync();
    });
  }

  void _stop() {
    _retry?.cancel();
    _retry = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  // a change asked of the daemon: its error said, the list read again by what Watch says. [lists]: its lists are
  // downloaded next, through the core that runs, which is not started again before they are here (_update)
  Future<bool> _ask(Future<void> Function(Daemon daemon) call, {bool lists = false}) async {
    final daemon = _link.daemon;
    if (daemon == null) return false;
    try {
      await call(daemon);
      if (!lists) _link.configChanged();
      error = '';
      if (!_disposed) notifyListeners();
      return true;
    } catch (e) {
      error = daemonError(e);
      if (!_disposed) notifyListeners();
      return false;
    }
  }

  /// Saves a rule (a new one at the end): null where it was saved, else the daemon's words for why not, which the
  /// editor shows (the list's own error stays as it was).
  Future<String?> save(RuleRow rule) async {
    final daemon = _link.daemon;
    if (daemon == null) return 'no daemon';
    try {
      await daemon.saveRule(rule);
      _link.configChanged();
      return null;
    } catch (e) {
      return daemonError(e);
    }
  }

  /// The profiles a rule may go through, by their groups; the daemon's refusal is thrown.
  Future<List<(GroupRow, List<ProfileRow>)>> exits() async {
    final daemon = _link.daemon;
    return daemon == null ? const [] : profilesByGroup(daemon);
  }

  /// The list of ads' domains, of the same source as the Russian preset's.
  static const adsList = 'srs:https://raw.githubusercontent.com/runetfreedom/russia-v2ray-rules-dat/release/sing-box/'
      'rule-set-geosite/geosite-category-ads-all.srs';

  /// A rule of the list of ads is there already, whoever made it.
  bool get blocksAds => rules.any((r) => r.domains.contains('category-ads-all'));

  /// Blocks ads: a rule ahead of the others, for one below a rule that takes the same names would never be asked; then
  /// its list downloaded.
  Future<void> blockAds({required String name}) async {
    final daemon = _link.daemon;
    if (daemon == null || updating || blocksAds) return;
    updating = true;
    if (!_disposed) notifyListeners();
    final first = rules.firstOrNull?.id ?? 0;
    final saved = await _ask((d) async {
      final rule = await d.saveRule(RuleRow(name: name, domains: adsList, outbound: RuleOutbound.block));
      if (first != 0) await d.moveRules([rule.id], before: first);
    }, lists: true);
    if (!saved) {
      updating = false;
      if (!_disposed) notifyListeners();
      return;
    }
    await _update(daemon, const [adsList]);
    _link.configChanged();
  }

  /// Turns a rule on or off.
  Future<void> setEnabled(RuleRow rule, bool on) => _ask((d) => d.saveRule(rule.copyWith(enabled: on)));

  Future<void> delete(RuleRow rule) => _ask((d) => d.deleteRules([rule.id]));

  /// Moves a rule one place up (earlier: the config takes it first) or down.
  Future<void> move(RuleRow rule, {required bool up}) {
    final at = rules.indexWhere((r) => r.id == rule.id);
    if (at < 0 || (up && at == 0) || (!up && at == rules.length - 1)) return Future.value();
    final before = up ? rules[at - 1].id : (at + 2 < rules.length ? rules[at + 2].id : 0);
    return _ask((d) => d.moveRules([rule.id], before: before));
  }

  /// The Russian preset (D-RULES-05): its rules in place of its earlier ones, then its lists downloaded.
  Future<void> applyRussia({required String blockedName, required String directName}) async {
    final daemon = _link.daemon;
    if (daemon == null || updating) return;
    // busy from the press: a second one while the preset is applied starts no second preset and update
    updating = true;
    if (!_disposed) notifyListeners();
    PresetApplied? applied;
    if (!await _ask((d) async => applied = await d.applyRussiaPreset(blockedName: blockedName, directName: directName),
        lists: true)) {
      updating = false;
      if (!_disposed) notifyListeners();
      return;
    }
    await _update(daemon, applied!.ruleSets);
    _link.configChanged();
  }

  /// Downloads the enabled rules' rule-sets again, fresh or not (D-RULES-03).
  Future<void> updateAll() async {
    final daemon = _link.daemon;
    if (daemon == null || updating) return;
    await _update(daemon, const []);
  }

  Future<void> _update(Daemon daemon, List<String> items) async {
    updating = true;
    if (!_disposed) notifyListeners();
    if (!coreRuns) {
      // no core: the daemon would refuse it before asking anything; the lists wait for a connection
      _say('', RuleSetsNotice.waits);
    } else {
      try {
        final result = await daemon.updateRuleSets(items: items, force: true);
        if (result.ok) {
          _say(result.line, RuleSetsNotice.done);
        } else {
          _say(result.error, _noticeFor(result.code));
        }
      } catch (e) {
        _say(daemonError(e), _noticeFor(e is GrpcError ? e.code : StatusCode.unknown));
      }
    }
    updating = false;
    if (!_disposed) notifyListeners();
    // the lists that wait or no longer wait: as the daemon says now
    if (noticeKind == RuleSetsNotice.waits) _reading = _reading.then((_) => _readSets(daemon));
  }

  // FAILED_PRECONDITION: no core runs (before the update, or it stopped during it: the lists not fetched wait);
  // ABORTED: an update runs already
  static RuleSetsNotice _noticeFor(int code) => switch (code) {
        StatusCode.failedPrecondition => RuleSetsNotice.waits,
        StatusCode.aborted => RuleSetsNotice.running,
        _ => RuleSetsNotice.failed,
      };

  void _say(String text, RuleSetsNotice kind) {
    _noticeTimer?.cancel();
    notice = text;
    noticeKind = kind;
    _noticeTimer = Timer(noticeFor, () {
      notice = null;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _noticeTimer?.cancel();
    hide();
    super.dispose();
  }
}
