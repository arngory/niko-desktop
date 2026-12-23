import 'dart:async';

import 'package:flutter/foundation.dart';

import '../daemon/daemon.dart' show daemonError, AdminError, NodeRow;
import '../l10n/admin_strings.dart';
import '../ui/fields.dart' show FieldInput;
import 'admin_logic.dart';
import 'node_text.dart';

/// A page of the admin panel; what is typed on it is kept in it while it is open.
sealed class AdminPage {}

/// The node: its name and note ([name], [note] as typed, null: as the node has them), its numbers, where to go.
class StatusPage extends AdminPage {
  String? name;
  String? note;
  String noteError = '';
}

class UsersPage extends AdminPage {}

class UserPage extends AdminPage {
  UserPage(this.name);

  final String name;
}

/// A new user in one form: the limits and the node's services they get.
class NewUserPage extends AdminPage {
  String name = '';
  String days = '0';
  String gb = '0';
  String note = '';

  /// The services ticked; null until the node's are read, whose enabled ones are ticked then.
  Set<String>? services;
}

/// One device's invite for [user]; [created]: the user was made just now.
class InvitePage extends AdminPage {
  InvitePage(this.user, {this.created = false});

  final String user;
  final bool created;
  String device = 'phone';
  String role = 'user';

  /// How long it holds: of [inviteTtls].
  int ttl = 1;
  bool pin = false;

  /// The invite made of the form as it is: a change of the form takes it off the page.
  InviteResult? result;

  /// Counts the form's changes: an invite asked for before one is not shown after it.
  int revision = 0;
}

/// A made invite: its [code] for the QR, what to tell with it, the [pin] told apart. It registers a device: it is shown
/// and copied on demand, and kept nowhere else.
typedef InviteResult = ({String code, String message, String pin});

const inviteTtls = [3600, 86400, 7 * 86400];

class ServicesPage extends AdminPage {}

class ServicePage extends AdminPage {
  ServicePage(this.name);

  final String name;
}

class NetworkPage extends AdminPage {}

class AttestPage extends AdminPage {}

class AuditPage extends AdminPage {}

class UpdatePage extends AdminPage {}

class MirrorPage extends AdminPage {}

class SummaryPage extends AdminPage {}

class PortsPage extends AdminPage {}

/// A text of the node's to read.
class TextPage extends AdminPage {
  TextPage(this.title, this.text, {this.mono = false});

  final String title;
  final String text;
  final bool mono;
}

/// What is asked over a page.
sealed class AdminSheet {}

/// A question before something is done.
class ConfirmSheet extends AdminSheet {
  ConfirmSheet(this.text);

  final String text;
}

/// What was done, to read.
class MessageSheet extends AdminSheet {
  MessageSheet(this.text);

  final String text;
}

/// Rows to pick one of; [selected] the one in effect, null where they are actions.
class ChoiceSheet extends AdminSheet {
  ChoiceSheet(this.title, this.options, [this.selected]);

  final String title;
  final List<String> options;
  final int? selected;
}

/// Fields to fill: [help] over them, [error] why the last try was not taken.
class InputSheet extends AdminSheet {
  InputSheet(this.title, this.fields, {this.help = '', this.error = ''}) : values = [for (final f in fields) f.value];

  final String title;
  final List<AdminField> fields;
  final String help;
  final String error;
  final List<String> values;
}

typedef AdminField = ({String label, String value, FieldInput input});

AdminField _field(String label, [String value = '', FieldInput input = FieldInput.text]) =>
    (label: label, value: value, input: input);

/// The lists of the attest page.
enum AttestList { tags, trusted, bootKeys }

/// StartApply's refusals the node words for the admin: told as they are, not as a failure.
const _applyRefusals = {'failed_precondition', 'aborted', 'resource_exhausted'};

/// SetAttest's, told the same.
const _attestRefusals = {'invalid_argument', 'failed_precondition', 'not_found'};

/// The admin mode for a raycontrol node (api-v1 §5): the node's own service over its remote API, for a computer
/// registered as an admin. The app's ui/admin/AdminModel.kt: the same calls with the same bodies, the same questions
/// before them. The daemon keeps the keys and sends each call once; nothing here is repeated unasked.
class AdminModel extends ChangeNotifier {
  AdminModel({
    required this.node,
    required this.call,
    required this.refreshNode,
    required this.strings,
    this.now = DateTime.now,
    this.failedLate,
  }) {
    unawaited(refresh());
  }

  /// The daemon's API with NodeAdminCall.
  static const api = 17;

  final NodeRow node;
  final Future<Json> Function(String method, Json body) call;

  /// This computer's own subscription of the node fetched anew: a changed name, note or service is seen at once.
  final Future<void> Function() refreshNode;
  final AdminStrings Function() strings;
  final DateTime Function() now;

  /// Told why a change still on its way when the panel was closed was not made: the panel has nowhere to say it.
  final void Function(String text)? failedLate;

  AdminStrings get _t => strings();
  int get _seconds => now().millisecondsSinceEpoch ~/ 1000;

  final List<AdminPage> pages = [StatusPage()];
  AdminPage get page => pages.last;
  AdminSheet? sheet;

  /// Calls under way.
  bool get busy => _calls > 0;
  int _calls = 0;

  /// Why the page could not be read; empty when it was.
  String error = '';

  /// What a change did or why it did not, while it shows.
  String? notice;
  Timer? _noticeTimer;
  static const noticeFor = Duration(seconds: 8);

  // the node's answers the pages are made of; null until read
  Json? status, self, access;

  /// Null from a node without them.
  Json? mirror, summary, update, attest;
  List<Json>? users;
  List<Json>? services;
  List<String> kinds = const [];

  /// The devices of [devicesOf], and their proofs.
  Json? devices;
  List<Json> proofs = const [];
  String devicesOf = '';
  bool networkRead = false;
  Json? dns, zones;
  List<Json> relays = const [];
  List<Json>? audit;

  /// The node does not list its ports (before raycontrol v0.27.0).
  bool noPorts = false;

  /// The update as it goes, while it is watched.
  String? updateProgress;
  int _updateWatch = 0;
  bool _updateWatched = false;

  /// Root on the node lets admins ask for rayctl apply; the one asked for here, as it goes and once it ended.
  bool remoteApply = false;
  String? applyProgress;
  bool applyRunning = false;

  bool _gone = false;

  @override
  void dispose() {
    _gone = true;
    _updateWatch++;
    _noticeTimer?.cancel();
    final answer = _answer;
    _answer = null;
    if (answer != null && !answer.isCompleted) answer.complete(null);
    super.dispose();
  }

  void _changed() {
    if (!_gone) notifyListeners();
  }

  void say(String text) {
    if (_gone) return;
    notice = text;
    _noticeTimer?.cancel();
    _noticeTimer = Timer(noticeFor, () {
      notice = null;
      _changed();
    });
    _changed();
  }

  // ---- calls

  String _failure(Object e) => switch (e) {
        AdminError(code: 'permission_denied') => _t.denied,
        AdminError(code: 'unauthenticated') => _t.unauthenticated,
        AdminError(lost: true) => _t.lost,
        AdminError() => nodeWords('$e'),
        _ => daemonError(e),
      };

  /// What [work] answers, the page busy meanwhile; null where it failed: said, unless [handled] took the failure.
  /// [read]: the work reads the page shown, and its failure stays on it. [change]: it changes the node, so its failure is
  /// told even once the panel is closed ([failedLate]).
  Future<T?> _api<T extends Object>(
    Future<T> Function() work, {
    bool read = false,
    bool change = true,
    FutureOr<bool> Function(Object e)? handled,
  }) async {
    _calls++;
    if (read) error = '';
    _changed();
    T? answer;
    Object? failed;
    try {
      answer = await work();
    } catch (e) {
      failed = e;
    }
    _calls--;
    if (_gone) {
      if (failed != null && change && !read) failedLate?.call(unimplemented(failed) ? _t.adNodeOld : _failure(failed));
      return null;
    }
    _changed();
    if (failed == null) return answer;
    if (handled != null && await handled(failed)) return null;
    if (read) {
      error = _failure(failed);
      _changed();
    } else {
      say(_failure(failed));
    }
    return null;
  }

  Future<Json> _node(String method, [Json body = const {}]) => call(method, body);

  /// A method's answer, or null where the node does not have it yet: its row is left out.
  Future<Json?> _optional(String method, [Json body = const {}]) async {
    try {
      return await _node(method, body);
    } catch (e) {
      if (unimplemented(e)) return null;
      rethrow;
    }
  }

  // a call read again and again: its failure is one more try
  Future<Json?> _quiet(String method) async {
    try {
      return await _node(method);
    } catch (_) {
      return null;
    }
  }

  // ---- what is asked: one sheet at a time; one that is replaced or closed answers null

  Completer<Object?>? _answer;

  Future<Object?> _open(AdminSheet next) {
    final before = _answer;
    final answer = _answer = Completer<Object?>();
    if (before != null && !before.isCompleted) before.complete(null);
    if (_gone) {
      answer.complete(null);
    } else {
      sheet = next;
      _changed();
    }
    return answer.future;
  }

  Future<bool> _ask(String text) async => await _open(ConfirmSheet(text)) == true;
  Future<void> _message(String text) => _open(MessageSheet(text));
  Future<int?> _pick(String title, List<String> options, [int? selected]) async =>
      await _open(ChoiceSheet(title, options, selected)) as int?;
  Future<List<String>?> _fill(String title, List<AdminField> fields, {String help = '', String error = ''}) async =>
      await _open(InputSheet(title, fields, help: help, error: error)) as List<String>?;

  /// The sheet's answer: true for a question, a row's number, the fields' values; null closes it.
  void answer([Object? value]) {
    final answer = _answer;
    _answer = null;
    sheet = null;
    _changed();
    if (answer != null && !answer.isCompleted) answer.complete(value);
  }

  // ---- pages

  void _push(AdminPage page) {
    pages.add(page);
    error = '';
    _changed();
  }

  /// The page under this one; false on the first.
  bool back() {
    if (pages.length == 1) return false;
    // closing leaves the update running
    if (pages.removeLast() is UpdatePage) _stopUpdateWatch();
    error = '';
    _changed();
    return true;
  }

  /// Typed on a page or ticked: shown.
  void edit(void Function() change) {
    change();
    _changed();
  }

  void open(AdminPage page) {
    if (page is AuditPage) audit = null;
    if (page is UserPage && page.name != devicesOf) devices = null;
    _push(page);
    switch (page) {
      case UpdatePage():
        _watchIfUpdating();
      // made of what the status page read
      case MirrorPage() || SummaryPage() || PortsPage() || TextPage() || InvitePage():
        break;
      case NewUserPage() when services != null:
        _tickServices();
      default:
        unawaited(refresh());
    }
  }

  /// The shown page read from the node.
  Future<void> refresh() async {
    switch (page) {
      case StatusPage() || MirrorPage() || SummaryPage():
        await _loadStatus();
      case UsersPage() || NewUserPage():
        await _loadUsers();
      case UserPage(:final name):
        await Future.wait([_loadUsers(), _loadDevices(name)]);
      case ServicesPage() || ServicePage():
        await _loadServices();
      case NetworkPage():
        await _loadNetwork();
      case AttestPage():
        final answer = await _api(() => _node('GetAttest'), read: true);
        if (answer != null) attest = answer;
        _changed();
      case AuditPage():
        final answer = await _api(() => _node('ListAudit', {'limit': 200}), read: true);
        if (answer != null) audit = answer.arr('entries');
        _changed();
      // a watch under way goes on reading by itself: a refresh that fails must not end it
      case UpdatePage():
        if (_updateWatched) return;
        await _loadStatus();
        _watchIfUpdating();
      case PortsPage() || TextPage() || InvitePage():
        break;
    }
  }

  // ---- the node

  Future<void> _loadStatus() async {
    final read = await _api(
      () => Future.wait([
        _node('GetStatus'), _node('GetSelf'), _node('GetAdminAccess'),
        // not on an older node: v0.18.0, v0.11.0, v0.19.0, v0.37.5
        _optional('GetAppMirror'), _optional('GetSummary'), _optional('GetUpdateStatus'), _optional('GetAttest'),
      ]),
      read: true,
    );
    if (read == null) return;
    status = read[0];
    self = read[1];
    access = read[2];
    mirror = read[3];
    summary = read[4];
    update = read[5];
    attest = read[6];
    _changed();
  }

  StatusPage get _status => pages.first as StatusPage;

  /// The node's name (SetNodeName): clients show it in place of its address; empty takes it away.
  Future<void> saveName() async {
    final typed = _status.name;
    if (typed == null || typed == status?.s('name')) return;
    final answer = await _api(() => _node('SetNodeName', {'name': typed.trim()}));
    if (answer == null) return;
    say(_t.nodeNameSet(answer.s('name').isEmpty ? _t.nodeNameNone : isolated(nodeWords(answer.s('name')))));
    _status.name = null;
    await _loadStatus();
    _refreshOwn();
  }

  /// The note for the node's users (SetNodeNote): one line, cleaned as clients show it, so the node does not refuse it
  /// for a character; longer than the node takes, it stays as typed.
  Future<void> saveNote() async {
    final typed = _status.note;
    if (typed == null || typed == status?.s('note')) return;
    final note = nodeNote(typed, typed.length + 1);
    final length = note.runes.length;
    if (length > maxNote) {
      edit(() => _status.noteError = _t.nodeNoteTooLong(length, maxNote));
      return;
    }
    final answer = await _api(() => _node('SetNodeNote', {'note': note}));
    if (answer == null) return;
    say(_t.nodeNoteSet(noteShown(answer.s('note'), _t)));
    _status
      ..note = null
      ..noteError = '';
    await _loadStatus();
    _refreshOwn();
  }

  void _refreshOwn() => unawaited(refreshNode().catchError((Object _) {}));

  Future<void> editAccess() async {
    final typed = await _fill(
      _t.access,
      [_field(_t.accessHint, access?.strs('cidrs').join('\n') ?? '', FieldInput.lines)],
      help: _t.accessHelp,
    );
    if (typed == null) return;
    if (await _api(() => _node('SetAdminAccess', {'cidrs': typedAddresses(typed[0])})) != null) await _loadStatus();
  }

  Future<void> toggleMirror({required bool on}) async {
    if (!await _ask(on ? _t.mirrorTurnOn : _t.mirrorTurnOff)) return;
    if (await _api(() => _node('SetAppMirror', {'enabled': on})) != null) await _loadStatus();
  }

  Future<void> toggleSummary({required bool on}) async {
    if (await _api(() => _node('SetSummary', {'enabled': on ? 'on' : 'off'})) != null) await _loadStatus();
  }

  void showNetworks() {
    final text = summaryNetworks(summary ?? const {});
    _push(TextPage(_t.summaryNetworks, text.isEmpty ? _t.empty : text, mono: true));
  }

  Future<void> showMetrics() async {
    final answer = await _api(() => _node('GetMetrics'), change: false);
    if (answer != null) _push(TextPage(_t.metrics, metricSamples(answer.s('text')), mono: true));
  }

  /// Every port of the node for a provider's firewall (GetPorts); a node without it is said once, and the row goes.
  Future<void> showPorts() async {
    final answer = await _api(() => _node('GetPorts'), change: false, handled: (e) {
      if (!unimplemented(e)) return false;
      noPorts = true;
      say(_t.portsOld);
      return true;
    });
    if (answer == null) return;
    final lines = answer.arr('ports').map((p) => portLine(p, _t)).join('\n');
    _push(TextPage(_t.ports, '${_t.portsHelp}\n\n${lines.isEmpty ? _t.empty : lines}', mono: true));
  }

  // ---- the node's update by request (node-update-v1): a signed release, while root allows it

  Future<void> updateTo(String version) async {
    if (!await _ask(_t.updateConfirm(version))) return;
    // an answer lost while rayd restarts, or «requested already»: it may be under way, and its status only reads
    final answer = await _api(() => _node('StartUpdate', {'version': version}), handled: (e) {
      if (!answerLost(e) && adminCode(e) != 'failed_precondition') return false;
      say(_failure(e));
      unawaited(_watchUpdate(asked: true));
      return true;
    });
    if (answer != null) unawaited(_watchUpdate(asked: true));
  }

  Future<void> updateToTyped() async {
    final typed = await _fill(_t.updateVersion, [_field(_t.updateVersionHint)]);
    if (typed == null) return;
    final version = updateVersion(typed[0]);
    if (version == null) return say(_t.updateVersionBad);
    await updateTo(version);
  }

  void showRelays() {
    final text = relaysText(update ?? const {}, _t, _seconds);
    if (text != null) _push(TextPage(_t.adRelays, text));
  }

  void _watchIfUpdating() {
    final update = this.update;
    if (update == null || update.s('remote') != 'on') return;
    final own = nodeUpdating(update);
    if (own || relaysPending(update)) unawaited(_watchUpdate(asked: own));
  }

  void _stopUpdateWatch() {
    _updateWatch++;
    _updateWatched = false;
    updateProgress = null;
  }

  /// The update as it goes: GetUpdateStatus every 7 s until it ends or 20 minutes have gone, the node out of reach
  /// while it restarts; then its relays, every 30 s, three hours at most. [asked]: the node's own update is asked for or
  /// under way; else only its relays are on their way. Leaving the page leaves it all running.
  Future<void> _watchUpdate({required bool asked}) async {
    _stopUpdateWatch();
    final watch = _updateWatch;
    bool watched() => !_gone && watch == _updateWatch;
    _updateWatched = true;
    updateProgress = _t.updateWaiting;
    if (!pages.any((p) => p is UpdatePage)) {
      _push(UpdatePage());
    } else {
      _changed();
    }
    final started = now();
    var ended = !asked;
    // asked for and a minute on neither requested nor running: no outcome of the node's to wait for
    var gaveUp = false;
    try {
      while (watched()) {
        final update = await _quiet('GetUpdateStatus');
        if (!watched()) return;
        final status = update?.obj('status');
        final elapsed = now().difference(started);
        void show() {
          final own = update == null
              ? _t.updateUnreachable
              : (status == null ? null : updateState(status, _t)) ?? (asked && !gaveUp ? _t.updateWaiting : _t.updateIdle);
          final relays = update == null ? null : relaysText(update, _t, _seconds);
          updateProgress = [own, ?relays].join('\n\n');
          _changed();
        }

        show();
        if (!ended && const {'done', 'rolled_back', 'failed'}.contains(status?.s('state'))) {
          ended = true;
          unawaited(_loadStatus());
        }
        if (!ended && update != null && !nodeUpdating(update) && elapsed > const Duration(minutes: 1)) {
          ended = gaveUp = true;
          show();
          unawaited(_loadStatus());
        }
        if (ended && update != null && !relaysPending(update)) return;
        if (!ended && elapsed > const Duration(minutes: 20)) {
          // no outcome is not a failure: the node calls a run without one failed only after an hour
          updateProgress = _t.updateNoOutcome;
          _changed();
          return;
        }
        if (ended && elapsed > const Duration(hours: 3)) return;
        await Future<void>.delayed(Duration(seconds: ended ? 30 : 7));
      }
    } finally {
      if (watch == _updateWatch) _updateWatched = false;
    }
  }

  // ---- users

  Future<void> _loadUsers() async {
    final read = await _api(() => Future.wait([_node('ListUsers'), _node('ListServices')]), read: true);
    if (read == null) return;
    users = read[0].arr('users');
    _takeServices(read[1]);
    // a user who is gone takes their page along
    pages.removeWhere((p) => p is UserPage && user(p.name) == null);
    _tickServices();
    _changed();
  }

  void _tickServices() {
    if (page case final NewUserPage form) {
      form.services ??= {for (final s in services ?? const <Json>[]) if (s.b('enabled')) s.s('name')};
    }
  }

  Json? user(String name) => users?.where((u) => u.s('name') == name).firstOrNull;

  Future<void> _loadDevices(String name) async {
    final read = await _api(() => Future.wait([
          _node('ListDevices', {'user': name}),
          // the proofs beside: not on a node before v0.37.5
          _optional('ListAttestedDevices', {'user': name}),
        ]), change: false);
    if (read == null) return;
    devices = read[0];
    proofs = read[1]?.arr('devices') ?? const [];
    devicesOf = name;
    _changed();
  }

  Future<void> setUserEnabled(String name, {required bool on}) async {
    if (await _api(() => _node('SetUserEnabled', {'name': name, 'enabled': on})) != null) await _loadUsers();
  }

  // the switches turned and not taken by the node yet, by the user and the service; sent one after another
  final _grants = <(String, String), bool>{};
  Future<void> _granting = Future.value();

  /// The user's services as their switches show them: the node's, with what is on its way to it.
  bool hasService(Json user, String service) =>
      _grants[(user.s('name'), service)] ?? user.strs('services').contains(service);

  /// One service given to the user or taken away. The node takes the whole list, so each change waits for the one before
  /// and is made of the list read just then: nothing given or taken meanwhile, here or by another admin, is undone.
  Future<void> setUserService(String name, String service, {required bool on}) {
    _grants[(name, service)] = on;
    _changed();
    // sent even once the panel is closed: a switch turned off must not leave the access on
    return _granting = _granting.then((_) async {
      await _api(() async {
        final read = (await _node('ListUsers')).arr('users');
        final has = read.where((u) => u.s('name') == name).firstOrNull?.strs('services');
        if (has == null || has.contains(service) == on) return const <String, Object?>{};
        return _node('SetUserServices', {
          'name': name,
          'services': on ? [...has, service] : [for (final s in has) if (s != service) s],
        });
      });
      // turned again meanwhile: that change is still to come
      if (_grants[(name, service)] == on) _grants.remove((name, service));
      if (!_gone) await _loadUsers();
    });
  }

  /// A change of a user that an older node may not have; sent again it leaves the same, so a lost answer only has the
  /// users read.
  Future<void> _changeUser(String method, Json body) async {
    final answer = await _api(() => _node(method, body), handled: (e) {
      if (unimplemented(e)) {
        say(_t.adNodeOld);
        return true;
      }
      if (answerLost(e)) unawaited(_loadUsers());
      return false;
    });
    if (answer != null) await _loadUsers();
  }

  /// Until when the user has access: never, some days from now, or the end of a day.
  Future<void> expiry(String name) async {
    final from = _seconds;
    final picked = await _pick(_t.adExpiry, [
      _t.adExpiryNever,
      for (final days in expiryDays) _t.adExpiryDays(days, adminDate(from + days * 86400)),
      _t.adExpiryDate,
    ]);
    if (picked == null) return;
    var at = picked == 0 ? 0 : picked <= expiryDays.length ? from + expiryDays[picked - 1] * 86400 : -1;
    var typed = '', problem = '';
    while (at < 0) {
      final fields = await _fill(_t.adExpiry, [_field(_t.adExpiryDateHint, typed)], help: _t.adExpiryDateHelp, error: problem);
      if (fields == null) return;
      typed = fields[0];
      final end = typedDayEnd(typed);
      if (end == null) {
        problem = _t.adExpiryDateBad;
      } else if (end <= _seconds) {
        problem = _t.adExpiryDatePast;
      } else {
        at = end;
      }
    }
    await _changeUser('SetUserExpiry', {'name': name, 'expiresAt': '$at'});
  }

  /// The user's traffic: the limit; with one, its period, the day it starts again, the count zeroed.
  Future<void> traffic(String name) async {
    final user = this.user(name);
    if (user == null) return;
    // without a limit there is nothing to count; a node before v0.22.0 names no period
    if (user.l('trafficLimitBytes') == 0 || user.s('trafficPeriod').isEmpty) return _trafficLimit(user);
    final monthly = user.s('trafficPeriod') == 'monthly';
    final day = user.l('trafficResetDay');
    final actions = <(String, Future<void> Function())>[
      (_t.adTrafficLimit, () => _trafficLimit(user)),
      (
        _t.adTrafficPeriod,
        () async {
          final i = await _pick(_t.adTrafficPeriod, [_t.adTrafficMonthly, _t.adTrafficNone], monthly ? 0 : 1);
          if (i != null) await _changeUser('SetUserTraffic', {'name': name, 'period': i == 0 ? 'monthly' : 'none'});
        },
      ),
      if (monthly) (_t.adTrafficDay(day), () => _trafficDay(name, day)),
      (
        _t.adTrafficZero,
        () async {
          if (await _ask(_t.adTrafficZeroConfirm(nodeWords(name), adminSize(user.l('trafficUsedBytes'))))) {
            await _changeUser('SetUserTraffic', {'name': name, 'resetUsage': true});
          }
        },
      ),
    ];
    final picked = await _pick(_t.adTraffic, [for (final (title, _) in actions) title]);
    if (picked != null) await actions[picked].$2();
  }

  Future<void> _trafficLimit(Json user) async {
    final name = user.s('name');
    var typed = limitTyped(user.l('trafficLimitBytes')), problem = '';
    int? limit;
    while (limit == null) {
      final fields = await _fill(_t.adTraffic, [_field(_t.userGb, typed)], error: problem);
      if (fields == null) return;
      typed = fields[0];
      limit = limitBytes(typed);
      problem = _t.adTrafficLimitBad;
    }
    if (limitCuts(user, limit)) {
      if (!await _ask(_t.adTrafficCuts(nodeWords(name), adminSize(user.l('trafficUsedBytes'))))) return;
    } else if (countingFlips(users ?? const [], name, limit)) {
      if (!await _ask(_t.adTrafficRestart)) return;
    }
    await _changeUser('SetUserTraffic', {'name': name, 'limitBytes': '$limit'});
  }

  Future<void> _trafficDay(String name, int now) async {
    var typed = '$now', problem = '';
    while (true) {
      final fields = await _fill(_t.adTraffic, [_field(_t.adTrafficDayHint(maxResetDay), typed)], help: _t.adTrafficDayHelp, error: problem);
      if (fields == null) return;
      typed = fields[0];
      final day = int.tryParse(typed.trim()) ?? 0;
      if (day >= 1 && day <= maxResetDay) return _changeUser('SetUserTraffic', {'name': name, 'resetDay': day});
      problem = _t.adTrafficDayHint(maxResetDay);
    }
  }

  Future<void> deleteUser(String name) async {
    if (!await _ask(_t.deleteUser(nodeWords(name)))) return;
    if (await _api(() => _node('DeleteUser', {'name': name})) != null) await _loadUsers();
  }

  Future<void> createUser() async {
    final form = page;
    if (form is! NewUserPage) return;
    final name = form.name.trim();
    if (name.isEmpty) return say(_t.userNameRequired);
    final body = newUserBody(
      name: name,
      days: form.days,
      gb: form.gb,
      note: form.note,
      services: [for (final s in services ?? const <Json>[]) if (form.services?.contains(s.s('name')) ?? false) s.s('name')],
      now: _seconds,
    );
    final limit = body.l('trafficLimitBytes');
    if (limit > 0 && users != null && countingFlips(users!, name, limit) && !await _ask(_t.adTrafficRestart)) return;
    final answer = await _api(() => _node('CreateUser', body), handled: (e) {
      // the user may be there, the list shows it; no invite on its own, as the name may be another user's
      if (answerLost(e)) unawaited(_loadUsers());
      return false;
    });
    if (answer == null) return;
    // a user reaches the node through their devices: the first one's invite now, in the form's place
    if (page == form) pages.removeLast();
    _push(InvitePage(name, created: true));
    await _loadUsers();
  }

  /// New credentials for a user at once (RenewUser), for a leak: every device of the user is cut until it fetches its
  /// subscription.
  Future<void> renew(String name) async {
    if (!await _ask(_t.renewConfirm(nodeWords(name)))) return;
    final answer = await _api(() => _node('RenewUser', {'name': name}), handled: (e) {
      if (!unimplemented(e)) return false;
      say(_t.renewOld);
      return true;
    });
    if (answer != null) await _message(renewText(answer, nodeWords(name), _t));
  }

  // ---- devices and invites

  /// A device revoked, or an unused invite withdrawn (RevokeDevice).
  Future<void> revoke(String user, DeviceRow device) async {
    final who = nodeWords(user);
    if (!await _ask(device.invite ? _t.inviteWithdraw(who, device.name) : _t.revoke(who, device.name))) return;
    final answer = await _api(() => _node('RevokeDevice', {'id': device.id}));
    if (answer == null) return;
    final text = revokeText(answer, who, device.name, _t);
    if (text != null) await _message(text);
    await _loadDevices(user);
  }

  void editInvite(InvitePage form, void Function() change) => edit(() {
        change();
        form
          ..revision += 1
          ..result = null;
      });

  Future<void> pickTtl() async {
    final form = page;
    if (form is! InvitePage) return;
    final picked = await _pick(_t.inviteTtl, _t.ttls, form.ttl);
    if (picked != null) {
      editInvite(form, () => form.ttl = picked);
    }
  }

  /// One device's invite for the user; the short code where the node gives one, a smaller QR.
  Future<void> createInvite() async {
    final form = page;
    if (form is! InvitePage) return;
    final user = form.user, role = form.role, asked = form.revision;
    final device = form.device.trim().isEmpty ? 'phone' : form.device.trim();
    final answer = await _api(() => _node('CreateInvite', {
          'user': user,
          'name': device,
          'role': role,
          'ttlSeconds': '${inviteTtls[form.ttl]}',
          // only when asked: a node before the PIN refuses a field it does not know
          if (form.pin) 'pin': true,
        }));
    if (answer == null) return;
    final invite = answer.obj('invite');
    if (form.revision != asked) {
      // the form says something else by now: this invite is not shown under it, and not left valid
      final id = invite?.s('id') ?? '';
      if (id.isEmpty || await _api(() => _node('RevokeDevice', {'id': id})) != null) say(_t.inviteFormChanged);
      if (devicesOf == user) await _loadDevices(user);
      return;
    }
    final pin = answer.s('pin');
    form.result = (
      code: answer.s('inviteCodeShort').isEmpty ? answer.s('inviteCode') : answer.s('inviteCodeShort'),
      message: [
        _t.inviteCreated(nodeWords(user), device, adminDate(invite?.l('expiresAt') ?? 0)),
        if (role == 'admin') _t.roleAdmin,
        if (pin.isNotEmpty) _t.invitePinIs(pin),
      ].join('\n\n'),
      pin: pin,
    );
    _changed();
    // the user's page under it lists the invite
    if (devicesOf == form.user) await _loadDevices(form.user);
  }

  // ---- services

  Future<void> _loadServices() async {
    final read = await _api(() => _node('ListServices'), read: true);
    if (read == null) return;
    _takeServices(read);
    _changed();
  }

  void _takeServices(Json list) {
    services = list.arr('services');
    kinds = list.strs('kinds');
    remoteApply = list.s('remoteApply') == 'on';
    pages.removeWhere((p) => p is ServicePage && service(p.name) == null);
  }

  Json? service(String name) => services?.where((s) => s.s('name') == name).firstOrNull;

  /// What a new or enabled service warned of: where root allows a remote apply and the service waits for one, asked
  /// whether to apply now; else to read.
  Future<void> _notice(String name, Json answer) async {
    final awaits = awaitsApply(service(name) ?? const {});
    final text = serviceNotice(nodeWords(name), answer, _t, awaits: awaits);
    if (text == null) return;
    if (!awaits || !remoteApply || applyRunning) return _message(text);
    if (await _ask('$text\n\n${_t.applyNow}')) await apply();
  }

  /// The node's last enabled ssh service is not taken out unless forced: SSH would be closed to everyone. Asked, and
  /// forced only on a yes: an older node has no such field.
  Future<void> setServiceEnabled(String name, {required bool on, bool force = false}) async {
    final kind = service(name)?.s('kind') ?? '';
    var again = false;
    final answer = await _api(() => _node('SetServiceEnabled', {'name': name, 'enabled': on, if (force) 'force': true}),
        handled: (e) => again = !on && lastSshRefused(kind, e, force: force));
    if (again) {
      if (await _ask(_t.lastSshDisable(nodeWords(name)))) await setServiceEnabled(name, on: false, force: true);
      return;
    }
    if (answer == null) return;
    await _loadServices();
    if (on) await _notice(name, answer);
  }

  Future<void> deleteService(String name, {bool force = false}) async {
    if (!force && !await _ask(_t.deleteService(nodeWords(name)))) return;
    final kind = service(name)?.s('kind') ?? '';
    var again = false;
    final answer = await _api(() => _node('DeleteService', {'name': name, if (force) 'force': true}),
        handled: (e) => again = lastSshRefused(kind, e, force: force));
    if (again && await _ask(_t.lastSshDelete(nodeWords(name)))) return deleteService(name, force: true);
    if (answer != null) await _loadServices();
  }

  Future<void> newService() async {
    if (kinds.isEmpty) await _loadServices();
    if (kinds.isEmpty) return;
    final all = kinds;
    final picked = await _pick(_t.serviceKind, all);
    if (picked == null) return;
    final kind = all[picked];
    final typed = await _fill(kind, [_field(_t.serviceName, kind)], help: _t.serviceApply);
    if (typed == null) return;
    final name = typed[0].trim();
    final answer = await _api(() => _node('CreateService', {'kind': kind, 'name': name}));
    if (answer == null) return;
    await _loadServices();
    await _notice(answer.obj('service')?.s('name') ?? name, answer);
  }

  Future<void> rotate(String name, ServiceKey key) async {
    switch (key) {
      case ServiceKey.reality:
        final picked = await _pick(_t.rotate, [_t.rotatePlanned, _t.rotateNow]);
        if (picked == null) return;
        final answer = await _api(() => _node('RotateService', {'name': name, 'now': picked == 1}));
        if (answer != null) say(_t.rotateAt(adminDate(answer.l('switchAt'))));
      case ServiceKey.seal:
        await _rotateKey(name, 'seal_prev_until', _t.rotateSeal);
      case ServiceKey.service:
        await _rotateKey(name, 'key_prev_until', _t.rotateService);
    }
  }

  /// A key that switches at once: the previous one accepted for a while, or not at all (a leaked key). A rotation still
  /// in its grace is asked about: a second one drops the key the clients still use.
  Future<void> _rotateKey(String name, String prevUntilKey, String title) async {
    final until = settingNumber(service(name) ?? const {}, prevUntilKey);
    final picked = await _pick(title, [_t.rotateKeyGrace, _t.rotateKeyNow]);
    if (picked == null) return;
    if (picked == 1) {
      if (await _ask(_t.rotateKeyNowConfirm)) await _rotateKeyNow(name, at: true);
    } else if (until <= _seconds) {
      await _rotateKeyNow(name);
    } else if (await _ask(_t.rotateKeyInGrace(adminDate(until)))) {
      await _rotateKeyNow(name, force: true);
    }
  }

  Future<void> _rotateKeyNow(String name, {bool at = false, bool force = false}) async {
    var until = 0;
    final answer = await _api(() => _node('RotateService', {'name': name, 'now': at, if (force) 'force': true}), handled: (e) {
      // it may have rotated: the list shows it, never a repeat here
      if (answerLost(e)) unawaited(_loadServices());
      // a grace this list did not show: another admin's rotation, or this one's whose answer was lost
      if (!at && !force) until = graceUntil(e);
      return until > 0;
    });
    if (until > 0) {
      unawaited(_loadServices());
      if (await _ask(_t.rotateKeyInGrace(adminDate(until)))) await _rotateKeyNow(name, force: true);
      return;
    }
    if (answer == null) return;
    final accepted = answer.l('prevUntil');
    say(accepted > 0 ? _t.rotateKeyUntil(adminDate(accepted)) : _t.rotateKeyGone);
    await _loadServices();
  }

  /// A setting of the service: what it takes, then a question, as the node applies it at once.
  Future<void> setOption(String name, ServiceOption option) async {
    if (option.key == 'target') return _setTarget(name, option);
    final String value;
    if (option.values case final values?) {
      final picked = await _pick(option.title, values, values.contains(option.current) ? values.indexOf(option.current) : null);
      if (picked == null) return;
      value = values[picked];
    } else {
      final now = option.current != '—' ? option.current : option.text ? '' : '0';
      final typed = await _fill(option.title, [_field(option.title, now)]);
      if (typed == null) return;
      value = typed[0].trim();
    }
    if (!await _ask(_t.optionConfirm(option.title, nodeWords(name), option.current, value))) return;
    if (await _api(() => _node('SetServiceOption', {'name': name, 'key': option.key, 'value': value})) == null) return;
    say(_t.optionSet(option.key, value));
    await _loadServices();
  }

  /// A REALITY service's target: its form checked here, the rest by the node. Refused, the form comes back with what was
  /// typed and the node's words.
  Future<void> _setTarget(String name, ServiceOption option) async {
    var typed = option.current == '—' ? '' : option.current, problem = '';
    while (true) {
      final fields = await _fill(option.title, [_field(option.title, typed)], help: _t.optionTargetHelp, error: problem);
      if (fields == null) return;
      typed = fields[0];
      final target = realityTarget(typed);
      if (target == null) {
        problem = _t.optionTargetBad;
        continue;
      }
      if (!await _ask(_t.optionTargetConfirm(nodeWords(name), option.current, target))) return;
      problem = '';
      final answer = await _api(() => _node('SetServiceOption', {'name': name, 'key': 'target', 'value': target}), handled: (e) {
        if (targetUnknown(e)) {
          say(_t.optionTargetOld);
          return true;
        }
        if (adminCode(e) != 'invalid_argument') return false;
        problem = nodeWords('$e');
        return true;
      });
      if (problem.isNotEmpty) continue;
      if (answer == null) return;
      say(_t.optionSet(option.key, target));
      return _loadServices();
    }
  }

  // ---- the remote apply (remote-apply-v1 §4)

  /// rayctl apply on the node by request, then its outcome followed. The node says why not.
  Future<void> apply() async {
    if (applyRunning) return;
    Object? refused;
    final answer = await _api(() => _node('StartApply'), handled: (e) {
      if (!unimplemented(e) && !_applyRefusals.contains(adminCode(e))) return false;
      refused = e;
      return true;
    });
    if (refused case final e?) {
      if (unimplemented(e)) {
        remoteApply = false;
        return _message(_t.applyOld);
      }
      // one under way (another admin's, or an update's): followed if it is an apply, else the node's words
      if (adminCode(e) == 'aborted') return _watchApply(null, nodeWords('$e'));
      // the option as root has it now
      if (adminCode(e) == 'failed_precondition') unawaited(_loadServices());
      return _message(_t.applyRefused(nodeWords('$e')));
    }
    if (answer == null) return;
    say(_t.applyRequested);
    final id = answer.obj('status')?.s('id') ?? '';
    unawaited(_watchApply(id.isEmpty ? null : id, ''));
  }

  /// The apply [id] (null, after an aborted: the one the node has under way, if any) as it goes: its status every 3 s
  /// until it ends, 10 minutes at most; done, the services every 5 s until none waits, two minutes at most, and this
  /// computer's own subscription fetched anew.
  Future<void> _watchApply(String? id, String busy) async {
    void end(String? text) {
      applyRunning = false;
      applyProgress = text;
      _changed();
      if (text != null) _tellOutcome(text);
    }

    applyRunning = true;
    applyProgress = _t.applyWaiting;
    _changed();
    final started = now();
    var followed = id;
    while (true) {
      final status = (await _quiet('GetApplyStatus'))?.obj('status');
      if (_gone) return;
      switch (applyStep(followed, status)) {
        case ApplyStep.unreachable:
          applyProgress = _t.applyUnreachable;
        case ApplyStep.busy:
          // said once, not kept: the node is free again soon
          end(null);
          return _tellOutcome([_t.applyBusy, if (busy.isNotEmpty) busy].join('\n'));
        case ApplyStep.lost:
          // it may have ended done: the services and the subscription are read again
          unawaited(_loadServices());
          _refreshOwn();
          return end(_t.applyLost);
        case ApplyStep.ours:
          followed = status!.s('id');
          applyProgress = applyStateText(status, _t);
          if (status.s('state') == 'failed') return end(applyProgress);
          if (status.s('state') == 'done') return _awaitServices(end);
      }
      _changed();
      if (now().difference(started) > const Duration(minutes: 10)) return end(_t.applyNoOutcome);
      await Future<void>.delayed(const Duration(seconds: 3));
      if (_gone) return;
    }
  }

  Future<void> _awaitServices(void Function(String? text) end) async {
    _changed();
    final started = now();
    while (true) {
      final list = await _quiet('ListServices');
      if (_gone) return;
      if (list != null) {
        _takeServices(list);
        _changed();
      }
      if (!(services ?? const []).any(awaitsApply)) break;
      if (now().difference(started) > const Duration(minutes: 2)) {
        applyProgress = '$applyProgress\n\n${_t.applyStillWaits}';
        break;
      }
      await Future<void>.delayed(const Duration(seconds: 5));
      if (_gone) return;
    }
    _refreshOwn();
    end(applyProgress);
  }

  // an outcome that comes by itself does not take the place of a sheet the admin has open
  void _tellOutcome(String text) {
    if (sheet == null) {
      unawaited(_message(text));
    } else {
      say(text);
    }
  }

  // ---- the node's DNS and its relays

  Future<void> _loadNetwork() async {
    final read = await _api(
      () => Future.wait([
        _optional('GetDNS'), _optional('ListRelays'),
        // the last periodic check runs none now; a node without it, or one that failed at it, says nothing
        _quiet('CheckDNSZones'),
      ]),
      read: true,
    );
    if (read == null) return;
    dns = read[0];
    relays = read[1]?.arr('relays') ?? const [];
    zones = read[2];
    networkRead = true;
    _changed();
  }

  Future<void> editDns() async {
    final configured = dnsSummary(dns, _t)?.$2 ?? false;
    final picked = await _pick(_t.dns, [if (configured) _t.dnsSync, _t.dnsToken, if (configured) _t.dnsRemove]);
    if (picked == null) return;
    switch (configured ? picked : 1) {
      case 0:
        final answer = await _api(() => _node('SyncDNS'));
        if (answer == null) return;
        _push(TextPage(_t.dnsSync, dnsSyncText(answer.obj('status') ?? const {}, _t), mono: true));
        await _loadNetwork();
      case 1:
        // the provider's API token: kept by the node, never shown again
        final typed = await _fill(_t.dnsToken, [_field(_t.dnsTokenHint, '', FieldInput.secret)], help: _t.dnsTokenHelp);
        if (typed == null) return;
        final body = {'provider': 'cloudflare', 'token': typed[0].trim()};
        if (await _api(() => _node('SetDNSProvider', body)) != null) await _loadNetwork();
      default:
        if (!await _ask(_t.dnsRemoveConfirm)) return;
        if (await _api(() => _node('RemoveDNS', {'keepRecords': false})) != null) await _loadNetwork();
    }
  }

  Future<void> checkZones() async {
    final answer = await _api(() => _node('CheckDNSZones', {'now': true}), change: false);
    if (answer != null) _push(TextPage(_t.dnsCheck, zonesText(answer, _t), mono: true));
  }

  /// A relay host's SSH: its port and the addresses that reach it without SPA; empty keeps.
  Future<void> editRelay(String name) async {
    final typed = await _fill(
      _t.relay(nodeWords(name)),
      [_field(_t.relaySshPort, '', FieldInput.port), _field(_t.accessHint, '', FieldInput.lines)],
      help: _t.relayAccessHelp,
    );
    if (typed == null) return;
    final body = {'name': name, 'sshPort': int.tryParse(typed[0]) ?? 0, 'admin': typedAddresses(typed[1])};
    if (await _api(() => _node('SetRelayAccess', body)) != null) await _loadNetwork();
  }

  // ---- app attest (app-attest-v1 §11)

  /// One setting changed; the answer is all of them after it. What the node refuses is told in its words.
  Future<void> _setAttest(Json change) async {
    Object? refused;
    final answer = await _api(() => _node('SetAttest', change), handled: (e) {
      if (answerLost(e)) unawaited(refresh());
      if (!_attestRefusals.contains(adminCode(e))) return false;
      refused = e;
      return true;
    });
    if (refused case final e?) return _message(_t.adAttestRefused(nodeWords('$e')));
    attest = answer?.obj('attest') ?? attest;
    _changed();
  }

  Future<void> setAttestMode(String mode) async {
    final now = attest;
    if (now == null || mode == attestModeOf(now)) return;
    if (mode == 'strict' && now.strs('allow').isEmpty) return _message(_t.adAttestStrictNoTags);
    if (modeCuts(now, mode)) {
      if (!await _ask(mode == 'strict' ? _t.adAttestStrictConfirm : _t.adAttestDenyConfirm)) return;
    } else if (refusesUnproven(now)) {
      // a press must not take the node's protection away unasked
      if (!await _ask(_t.adAttestLoosenConfirm)) return;
    }
    await _setAttest({'mode': {'mode': mode}});
  }

  Future<void> setAttestDeny({required bool on}) async {
    final now = attest;
    if (now == null) return;
    // in strict they are refused already, in off nobody is
    if (attestModeOf(now) == 'consider' && !await _ask(on ? _t.adAttestDenyConfirm : _t.adAttestLoosenConfirm)) return;
    await _setAttest({'unattestedDeny': on});
  }

  /// A tighter condition has the node check the proven phones anew: asked while the mode is on.
  Future<bool> _tighten({required bool tighter}) async =>
      !tighter || attestModeOf(attest ?? const {}) == 'off' || await _ask(_t.adAttestTightenConfirm);

  Future<void> setAttestRkp({required bool on}) async {
    if (attest != null && await _tighten(tighter: on)) await _setAttest({'rkpOnly': on});
  }

  Future<void> editPatchAge() async {
    final now = attest?.l('patchAge') ?? 0;
    final hint = _t.adAttestPatchHint(patchAgeMin, patchAgeMax);
    var typed = '$now', problem = '';
    while (true) {
      final fields = await _fill(_t.adAttestPatch, [_field(hint, typed)], help: _t.adAttestPatchHelp, error: problem);
      if (fields == null) return;
      typed = fields[0];
      final months = int.tryParse(typed.trim()) ?? 0;
      if (months < patchAgeMin || months > patchAgeMax) {
        problem = hint;
        continue;
      }
      if (await _tighten(tighter: months < now)) await _setAttest({'patchAge': months});
      return;
    }
  }

  Future<void> addAttest(AttestList list) async {
    var typed = ['', ''], problem = '';
    switch (list) {
      case AttestList.tags:
        while (true) {
          final fields = await _fill(_t.adAttestTags, [_field(_t.adAttestTag, typed[0])], help: _t.adAttestTagsHelp, error: problem);
          if (fields == null) return;
          typed = fields;
          final tag = attestTag(fields[0]);
          if (tag != null) return _setAttest({'allow': {'tags': [tag]}});
          problem = _t.adAttestTagBad;
        }
      case AttestList.bootKeys:
        while (true) {
          final fields = await _fill(
            _t.adAttestBoot,
            [_field(_t.adAttestBootKey, typed[0]), _field(_t.serviceName, typed[1])],
            help: _t.adAttestBootHelp,
            error: problem,
          );
          if (fields == null) return;
          typed = fields;
          final key = bootKey(fields[0]);
          if (key != null) return _setAttest({'bootKeyAdd': {'sha256': key, 'name': fields[1].trim()}});
          problem = _t.adAttestBootBad;
        }
      case AttestList.trusted:
        // of the node's users as they are now
        final answer = await _api(() => _node('ListUsers'), change: false);
        // the page left, or a question over it, meanwhile
        if (answer == null || page is! AttestPage || sheet != null) return;
        final trusted = attest?.strs('exempt') ?? const [];
        final names = [for (final u in answer.arr('users')) if (!trusted.contains(u.s('name'))) u.s('name')];
        if (names.isEmpty) return say(_t.adAttestTrustedAll);
        final picked = await _pick(_t.adAttestTrusted, names.map(nodeWords).toList());
        if (picked == null || !await _ask(_t.adAttestTrustConfirm(nodeWords(names[picked])))) return;
        await _setAttest({'exemptAdd': {'users': [names[picked]]}});
    }
  }

  /// [id]: a tag, a user's name, a boot key's SHA-256.
  Future<void> removeAttest(AttestList list, String id) async {
    final now = attest;
    if (now == null) return;
    switch (list) {
      case AttestList.tags:
        if (attestModeOf(now) == 'strict' && now.strs('allow').length == 1) return _message(_t.adAttestLastTag);
        if (await _ask(_t.adAttestRemoveTag(nodeWords(id)))) await _setAttest({'disallow': {'tags': [id]}});
      case AttestList.trusted:
        if (await _ask(_t.adAttestRemoveTrusted(nodeWords(id)))) await _setAttest({'exemptRemove': {'users': [id]}});
      case AttestList.bootKeys:
        final name = nodeWords(now.arr('bootKeys').where((k) => k.s('sha256') == id).firstOrNull?.s('name') ?? '');
        if (await _ask(_t.adAttestRemoveBoot(name.isEmpty ? id.substring(0, 8) : name))) await _setAttest({'bootKeyRemove': id});
    }
  }
}
