import 'dart:convert';

import '../daemon/daemon.dart' show AdminError;
import '../l10n/admin_strings.dart';
import '../ui/format.dart';
import 'node_text.dart';

// What the admin panel says of the node's answers (raycontrol's api-v1 §5), apart from the screen: the app's
// ui/admin/AdminLogic.kt, AdminLimits.kt and AdminAttest.kt, with its words, so that both say the same.

/// A message of the node's API in the protobuf JSON mapping: int64 are strings, defaults (false, 0, empty) left out.
typedef Json = Map<String, Object?>;

extension JsonFields on Json {
  String s(String name) => switch (this[name]) {
        final String text => text,
        final num number => '$number',
        final bool value => '$value',
        _ => '',
      };

  int l(String name) => switch (this[name]) {
        final int number => number,
        final String text => int.tryParse(text) ?? 0,
        _ => 0,
      };

  bool b(String name) => this[name] == true;

  /// The message in [name]; null without one.
  Json? obj(String name) => switch (this[name]) {
        final Map<String, Object?> value => value,
        _ => null,
      };

  List<Json> arr(String name) => switch (this[name]) {
        final List<Object?> list => [for (final item in list) if (item is Map<String, Object?>) item],
        _ => const [],
      };

  List<String> strs(String name) => switch (this[name]) {
        final List<Object?> list => [for (final item in list) if (item is String) item],
        _ => const [],
      };
}

String adminCode(Object error) => error is AdminError ? error.code : '';
bool answerLost(Object error) => error is AdminError && error.lost;
bool unimplemented(Object error) => error is AdminError && error.unimplemented;

/// A moment of the node's answers, unix seconds; «—» for none.
String adminDate(int seconds) => seconds == 0 ? '—' : formatMoment(DateTime.fromMillisecondsSinceEpoch(seconds * 1000));

String adminTime(int seconds) => formatMoment(DateTime.fromMillisecondsSinceEpoch(seconds * 1000)).split(' ').last;

/// A size counted as the limits are typed: a gigabyte is a billion bytes here, as on the node, not 2³⁰.
String adminSize(int bytes) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB', 'PB'];
  var value = bytes < 0 ? 0.0 : bytes.toDouble();
  var unit = 0;
  while (value >= 1000 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  final text = unit == 0 || value >= 100 ? value.toStringAsFixed(0) : value.toStringAsFixed(value >= 10 ? 1 : 2);
  return '${text.contains('.') ? text.replaceFirst(RegExp(r'\.?0+$'), '') : text} ${units[unit]}';
}

/// A text of the node's, a tag, a user's name, its words of a refusal: cleaned, in one line.
String nodeWords(String text) => nodeNote(text, 300);

// ---- the node's state

/// The node's warnings to its admin, or its other lines in [field]: each cleaned, one line, isolated; sixteen at most.
List<String> nodeLines(Json answer, [String field = 'warnings']) => [
      for (final line in answer.strs(field).map((l) => nodeNote(l, 300)).where((l) => l.isNotEmpty).take(16)) isolated(line),
    ];

bool _since(Json status, String version) => status.s('version').isNotEmpty && isNewerVersion(status.s('version'), version);

/// The node has a name to set (raycontrol v0.15.0), a note for its users (v0.21.0).
bool hasName(Json status) => status.containsKey('name') || _since(status, '0.14.99');
bool hasNote(Json status) => status.containsKey('note') || _since(status, '0.20.99');

String noteShown(String note, AdminStrings t) {
  final text = nodeNote(note);
  return text.isEmpty ? t.nodeNoteNone : isolated(text);
}

/// Addresses as typed, a line, a comma or a space apart.
List<String> typedAddresses(String text) => text.split(RegExp(r'[\n, ]')).map((a) => a.trim()).where((a) => a.isNotEmpty).toList();

String portLine(Json port, AdminStrings t) {
  final from = port.l('from'), to = port.l('to');
  final access = switch (port.s('access')) {
    'everyone' => t.portEveryone,
    'spa' => t.portSpa,
    'admin' => t.portAdmin,
    'acme' => t.portAcme,
    final other => nodeWords(other),
  };
  final source = switch (port.s('source')) {
    'fixed' => t.portFixed,
    'random' => t.portRandom,
    'chosen' => t.portChosen,
    'sshd' => t.portSshd,
    final other => nodeWords(other),
  };
  final protos = port.strs('protos').map((p) => p.toUpperCase()).join('+');
  final current = port.l('current');
  return [
    '$protos ${to > from ? '$from-$to' : '$from'} ${nodeWords(port.s('name'))}: '
        '${[access, source].where((p) => p.isNotEmpty).join(', ')}',
    if (current > 0) t.portCurrent(current, adminTime(port.l('currentUntil'))),
  ].join('; ');
}

/// The metrics' samples only: their help and type lines double the size.
String metricSamples(String text) {
  final samples = text.split('\n').where((l) => l.trim().isNotEmpty && !l.startsWith('#')).join('\n');
  return samples.isEmpty ? text : samples;
}

String mirrorSummary(Json mirror, AdminStrings t) {
  if (!mirror.b('enabled')) return t.mirrorOff;
  final held = mirror.arr('releases').map((r) => '${r.s('tag')} (${adminSize(r.l('bytes'))})').join(', ');
  return [
    t.mirrorOn(held.isEmpty ? t.mirrorEmpty : held),
    t.mirrorChecked(adminDate(mirror.l('checked'))),
    if (mirror.s('error').trim().isNotEmpty) t.mirrorError(nodeWords(mirror.s('error'))),
  ].join('\n');
}

String summaryText(Json summary, AdminStrings t) => !summary.b('enabled')
    ? t.summaryOff
    : t.summaryOn(summary.arr('networks').length, summary.l('otherReports'), summary.l('days') > 0 ? summary.l('days') : 7);

String summaryNetworks(Json summary) => summary
    .arr('networks')
    .map((n) => 'AS${n.l('asn')} ${nodeWords(n.s('name'))} ${nodeWords(n.s('country'))}: ${n.l('reports')}')
    .join('\n');

// ---- the node's update and its relays'

/// The release an update would take: the latest, where it is newer than the node's; else null.
String? newerRelease(Json update) {
  final latest = update.s('latest');
  return latest.isNotEmpty && isNewerVersion(latest, update.s('installed')) ? latest : null;
}

/// The newest patch release of the node's minor version, where it is not the latest one; else null.
String? latestPatch(Json update) {
  final patch = update.s('latestPatch');
  return patch.isNotEmpty && patch != update.s('latest') && isNewerVersion(patch, update.s('installed')) ? patch : null;
}

/// A version as typed, vX.Y.Z with or without the v; null when it is not one.
String? updateVersion(String text) {
  final typed = text.trim();
  final version = typed.startsWith('v') ? typed : 'v$typed';
  return RegExp(r'^v[0-9]+\.[0-9]+\.[0-9]+$').hasMatch(version) ? version : null;
}

/// The node's own update is asked for or under way.
bool nodeUpdating(Json update) => const {'requested', 'running'}.contains(update.obj('status')?.s('state'));

/// A relay is still on its way to the node's version: each of these states ends by itself.
bool relaysPending(Json update) =>
    update.arr('relays').any((r) => const {'waiting', 'offered', 'requested', 'running'}.contains(r.s('state')));

/// The last update in a line; null before any.
String? updateState(Json status, AdminStrings t) {
  final state = status.s('state').isEmpty ? 'idle' : status.s('state');
  final release = nodeWords(status.s('release').isEmpty ? status.s('target') : status.s('release'));
  final from = nodeWords(status.s('from'));
  if (state == 'idle') return null;
  final line = switch (state) {
    'requested' => t.updateRequested(release, nodeWords(status.s('by'))),
    'running' => t.updateRunning(from, release),
    'done' => t.updateDone(from, nodeWords(status.s('to')), adminDate(status.l('endedAt'))),
    'rolled_back' => t.updateRolledBack(release, from),
    'failed' => t.updateFailed(release),
    _ => nodeWords(state),
  };
  final error = state == 'rolled_back' || state == 'failed' ? nodeWords(status.s('error')) : '';
  return error.isEmpty ? line : '$line: $error';
}

String updateSummary(Json update, AdminStrings t) {
  final installed = update.s('installed');
  final latest = newerRelease(update);
  final patch = latestPatch(update);
  final held = update.strs('held');
  final state = update.obj('status');
  return [
    latest != null ? t.updateAvailable(installed, latest) : t.updateCurrent(installed),
    if (patch != null) t.updatePatch(installed, patch),
    update.s('remote') == 'on' ? t.updateRemoteOn : t.updateRemoteOff,
    if (update.s('auto') == 'patch') t.updateAuto(update.s('window'), update.s('timezone')),
    if (state != null) ?updateState(state, t),
    if (held.isNotEmpty) t.updateHeld(held.join(', ')),
    ?relaysSummary(update, t),
  ].join('\n');
}

/// How many relays are in which state, in a line; null without relays.
String? relaysSummary(Json update, AdminStrings t) {
  final counts = <String, int>{};
  for (final relay in update.arr('relays')) {
    counts.update(relayState(relay.s('state'), t), (n) => n + 1, ifAbsent: () => 1);
  }
  return counts.isEmpty ? null : t.relaysCount(counts.entries.map((e) => '${e.key} ${e.value}').join(', '));
}

String relayState(String state, AdminStrings t) => switch (nodeNote(state, 32)) {
      'waiting' => t.relayWaiting,
      'offered' => t.relayOffered,
      'requested' => t.relayRequested,
      'running' => t.relayRunning,
      'done' => t.relayDone,
      'rolled_back' => t.relayRolledBack,
      'failed' => t.relayFailed,
      'current' => t.relayCurrent,
      'off' => t.relayOff,
      'unknown' || '' => t.relayUnknown,
      final other => other,
    };

String relayReason(String reason, AdminStrings t) => switch (reason) {
      'policy' => t.relayReasonPolicy,
      'stale' => t.relayReasonStale,
      'version' => t.relayReasonVersion,
      'busy' => t.relayReasonBusy,
      'unfinished' => t.relayReasonUnfinished,
      'bundle' => t.relayReasonBundle,
      'ssh' => t.relayReasonSsh,
      'download' => t.relayReasonDownload,
      'signature' => t.relayReasonSignature,
      'place' => t.relayReasonPlace,
      'install' => t.relayReasonInstall,
      'check' => t.relayReasonCheck,
      'interrupted' => t.relayReasonInterrupted,
      'open' => t.relayReasonOpen,
      'not_taken' => t.relayReasonNotTaken,
      'no_word' => t.relayReasonNoWord,
      _ => nodeNote(reason, 32),
    };

// well above the ten minutes between a connected relay's words, and a clock a few minutes off the node's
const _relayQuiet = 30 * 60;

/// A relay's lines: its name, version, state and the version it is offered; why it failed; that it has not been heard for
/// a while; what root on it can do where it is off or unknown. [now] is this computer's clock.
String relayLine(Json relay, AdminStrings t, int now) {
  final state = nodeNote(relay.s('state'), 32);
  final version = nodeNote(relay.s('version'), 64);
  final target = nodeNote(relay.s('target'), 64);
  final changed = relay.l('changedAt'), seen = relay.l('seenAt');
  final reason = relayReason(relay.s('reason'), t);
  final error = nodeNote(relay.s('error'), 200);
  return [
    [
      '${nodeNote(relay.s('name'), 64)} · ${version.isEmpty ? t.relayNoVersion : version} · ${relayState(state, t)}'
          '${target.isNotEmpty && target != version ? ' → $target' : ''}',
      if (changed > 0) t.relaySince(adminTime(changed)),
    ].join(' · '),
    if (reason.isNotEmpty || error.isNotEmpty)
      [if (reason.isNotEmpty) reason, if (error.isNotEmpty) isolated(error)].join(': '),
    if (seen == 0) t.relayNeverHeard else if (now - seen > _relayQuiet) t.relayLastHeard(adminTime(seen)),
    if (state == 'off') t.relayHintOff,
    if (state == 'unknown' || state.isEmpty) t.relayHintUnknown,
  ].join('\n');
}

/// The relays' lines, with what they are about first; null without relays.
String? relaysText(Json update, AdminStrings t, int now) {
  final relays = update.arr('relays');
  return relays.isEmpty ? null : '${t.relaysHelp}\n\n${relays.map((r) => relayLine(r, t, now)).join('\n\n')}';
}

// ---- users

String userFacts(Json user, AdminStrings t) {
  final services = user.strs('services').join(', ');
  final expires = user.l('expiresAt'), limit = user.l('trafficLimitBytes');
  final note = nodeNote(user.s('note'));
  return [
    services.isEmpty ? t.noServices : services,
    expires == 0 ? t.noExpiry : t.expires(adminDate(expires)),
    limit == 0 ? t.noLimit : t.limit(adminSize(limit)),
    if (user.b('trafficExhausted')) t.adTrafficExhausted,
    if (note.isNotEmpty) note,
  ].join(' · ');
}

/// A new user's request (CreateUser): the expiry from the days, the limit from the gigabytes.
Json newUserBody({
  required String name,
  required String days,
  required String gb,
  required String note,
  required List<String> services,
  required int now,
}) {
  final term = int.tryParse(days.trim()) ?? 0, limit = int.tryParse(gb.trim()) ?? 0;
  return {
    'name': name,
    'expiresAt': '${term > 0 ? now + term * 86400 : 0}',
    'trafficLimitBytes': '${limit > 0 ? limit * 1000000000 : 0}',
    'note': note.trim(),
    'services': services,
  };
}

const maxResetDay = 28;
const expiryDays = [30, 90, 365];

/// The last second of a day as typed, 2027-01-31 or 31.01.2027, where the admin is: access until a day has that day too.
/// Null for anything else, and for a day no month has.
int? typedDayEnd(String text) {
  final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(text.trim());
  final dots = RegExp(r'^(\d{1,2})\.(\d{1,2})\.(\d{4})$').firstMatch(text.trim());
  final parts = iso != null ? [iso[1]!, iso[2]!, iso[3]!] : dots != null ? [dots[3]!, dots[2]!, dots[1]!] : null;
  if (parts == null) return null;
  final [year, month, day] = parts.map(int.parse).toList();
  final at = DateTime(year, month, day);
  if (at.year != year || at.month != month || at.day != day) return null;
  return DateTime(year, month, day + 1).millisecondsSinceEpoch ~/ 1000 - 1;
}

String expiryText(Json user, AdminStrings t, int now) {
  final at = user.l('expiresAt');
  if (at == 0) return t.noExpiry;
  return at <= now ? t.adUserExpired(adminDate(at)) : t.expires(adminDate(at));
}

/// A user's traffic in words: used up by the node's word, not by comparing the two.
String trafficText(Json user, AdminStrings t) {
  final limit = user.l('trafficLimitBytes'), reset = user.l('trafficNextReset');
  if (limit == 0) return t.noLimit;
  if (user.s('trafficPeriod').isEmpty) return t.limit(adminSize(limit));
  return [
    t.adTrafficUsed(adminSize(user.l('trafficUsedBytes')), adminSize(limit)),
    reset == 0 ? t.adTrafficNoReset : t.adTrafficReset(adminDate(reset)),
    if (user.b('trafficExhausted')) t.adTrafficExhausted,
  ].join(' · ');
}

/// A limit typed in gigabytes, 0.5 or 0,5 too, as bytes; 0: none. Null for what is no such number.
int? limitBytes(String text) {
  final match = RegExp(r'^(\d{1,9})(?:\.(\d{0,9}))?$').firstMatch(text.trim().replaceAll(',', '.'));
  if (match == null) return null;
  return int.parse(match[1]!) * 1000000000 + int.parse((match[2] ?? '').padRight(9, '0'));
}

/// A limit in bytes as the form takes it, to the byte: one set in other units does not change unseen.
String limitTyped(int bytes) {
  final rest = '${bytes % 1000000000}'.padLeft(9, '0').replaceFirst(RegExp(r'0+$'), '');
  return rest.isEmpty ? '${bytes ~/ 1000000000}' : '${bytes ~/ 1000000000}.$rest';
}

/// With a limit of [bytes] for [name] the node starts to count traffic, or no longer does: the first user with a limit
/// or the last one. Xray restarts for it, and everyone's connections through it drop.
bool countingFlips(List<Json> users, String name, int bytes) {
  final limited = [for (final u in users) if (u.l('trafficLimitBytes') > 0) u.s('name')];
  return bytes > 0 ? limited.isEmpty : limited.length == 1 && limited.single == name;
}

/// A limit of [bytes] takes the user off the node at once: they have used that much in this period already.
bool limitCuts(Json user, int bytes) =>
    bytes > 0 && user.l('trafficLimitBytes') > 0 && user.l('trafficUsedBytes') >= bytes;

String? revokeText(Json answer, String user, String name, AdminStrings t) {
  if (answer.b('invite')) return t.revokedInvite(user, name);
  final owner = answer.s('user');
  // a node before v0.27.0 says nothing of it: the list shows what changed
  if (owner.isEmpty) return null;
  final device = answer.s('device').isEmpty ? name : answer.s('device');
  final credentials = answer.l('credentials');
  if (answer.b('already')) return t.revokedAlready(owner, device);
  return credentials == 0 ? t.revokedNoCredentials(owner, device) : t.revokedRenewed(owner, device, credentials);
}

String renewText(Json answer, String user, AdminStrings t) {
  final name = answer.s('name').isEmpty ? user : answer.s('name');
  final credentials = answer.l('credentials');
  return credentials == 0 ? t.renewedNone(name) : t.renewed(name, credentials);
}

/// A device of a user, or an invite not used yet; [revocable]: not revoked already.
typedef DeviceRow = ({String id, String name, String title, String sub, bool invite, bool revocable});

/// The user's devices, then the invites not used yet. [proofs] are ListAttestedDevices' of the same user, by the
/// device's name; a revoked device has none, though another of its name may.
List<DeviceRow> deviceRows(Json list, List<Json> proofs, AdminStrings t) => [
      for (final d in list.arr('devices'))
        () {
          final revoked = d.l('revokedAt') != 0;
          final proof = revoked ? null : proofs.where((p) => p.s('device') == d.s('name')).firstOrNull;
          return (
            id: d.s('id'),
            name: nodeWords(d.s('name')),
            title: '${nodeWords(d.s('name'))} · ${d.s('role')}',
            sub: [
              [
                revoked ? t.revoked : t.active,
                if (d.b('registered')) t.registered,
                adminDate(d.l('createdAt')),
              ].join(' · '),
              if (proof != null) t.nodeAttestProven(_proofLevel(proof), adminDate(proof.l('until'))),
            ].join('\n'),
            invite: false,
            revocable: !revoked,
          );
        }(),
      for (final i in list.arr('invites'))
        (
          id: i.s('id'),
          name: nodeWords(i.s('name')),
          title: '${nodeWords(i.s('name'))} · ${i.s('role')}',
          sub: t.invitePending(adminDate(i.l('expiresAt'))),
          invite: true,
          revocable: true,
        ),
    ];

// ---- services

/// The service waits for rayctl apply on the node (raycontrol v0.37.2): no process, no line of it in subscriptions.
bool awaitsApply(Json service) => service.b('awaitsApply');

/// What to tell after a service was made or enabled: that it waits for rayctl apply, and the node's own warnings; null
/// with neither.
String? serviceNotice(String name, Json answer, AdminStrings t, {required bool awaits}) {
  final lines = nodeLines(answer);
  if (!awaits && lines.isEmpty) return null;
  final head = awaits ? t.serviceAwaits(name) : t.serviceWarned(name);
  return lines.isEmpty ? head : '$head\n\n${lines.join('\n')}';
}

/// The node refused to turn off or delete its last enabled ssh service unforced: the one failed_precondition of those
/// calls that a force answers.
bool lastSshRefused(String kind, Object error, {required bool force}) =>
    !force && kind == 'ssh' && adminCode(error) == 'failed_precondition';

/// Until when (unix seconds) the previous key is accepted, from the node's refusal to rotate again within its grace; 0
/// for another refusal.
int graceUntil(Object error) {
  if (adminCode(error) != 'failed_precondition') return 0;
  final match = RegExp(r'still accepted until (\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z)').firstMatch((error as AdminError).message);
  final at = match == null ? null : DateTime.tryParse(match[1]!);
  return at == null ? 0 : at.millisecondsSinceEpoch ~/ 1000;
}

/// A setting of a service that may change after its creation (SetServiceOption): what it takes ([values] to pick from,
/// else a number, or text where [text]) and its value now.
typedef ServiceOption = ({String key, String title, List<String>? values, String current, bool text});

Json _settings(Json service) {
  try {
    final settings = jsonDecode(service.s('settingsJson'));
    return settings is Map<String, Object?> ? settings : const {};
  } on FormatException {
    return const {};
  }
}

/// A number of the service's settings (a key's grace: seal_prev_until, key_prev_until); 0 without it.
int settingNumber(Json service, String key) => _settings(service).l(key);

List<ServiceOption> optionsOf(Json service, AdminStrings t) {
  final settings = _settings(service);
  // the setting as kept (a list: its size), «—» where the node keeps its default
  String now(String key) => switch (settings[key]) {
        final List<Object?> list => '${list.length}',
        null || Map() => '—',
        final value => '$value',
      };
  ServiceOption option(String key, String title, {List<String>? values, String? current, bool text = false}) =>
      (key: key, title: title, values: values, current: current ?? now(key), text: text);
  const modes = ['off', 'optional', 'required'];
  const onOff = ['true', 'false'];
  final spare = settings.strs('spare_zones');
  return switch (service.s('kind')) {
    'dnstt' || 'masterdns' => [
        option('auth', t.optionAuth, values: modes),
        option('auth_hint', t.optionAuthHint, values: modes),
        option('seal', t.optionSeal, values: modes),
        option('spare_zones', t.optionSpareZones),
        // a spare zone made the main one: clients have it already; the main one leaves
        if (spare.isNotEmpty) option('zone', t.optionZone, values: spare),
      ],
    'slipstream' => [
        option('max_connections', t.optionMaxConnections),
        option('device_connections', t.optionDeviceConnections),
      ],
    'site' => [option('answer', t.optionAnswer, values: const ['404', '403', 'silent', 'pages'])],
    'reality' => [
        option('rotate_sni', t.optionRotateSni, values: onOff),
        option('open', t.optionOpen, values: onOff),
        // for a target of the service's own: one that steals from the node's site has that site's name
        if (settings.s('site').isEmpty) option('target', t.optionTarget, text: true),
      ],
    'xhttp-reality' => [option('rotate_sni', t.optionRotateSni, values: onOff)],
    'hy2-masq' || 'hy2-obfs' => [option('up_mbps', t.optionUpMbps), option('down_mbps', t.optionDownMbps)],
    'yggdrasil' => [
        option('peers', t.optionPeers,
            current: settings.strs('peers').isEmpty ? '—' : settings.strs('peers').join(', '), text: true),
      ],
    _ => const [],
  };
}

/// The keys a service changes: REALITY's by plan or now, dnstt's seal key, masterdns's service key.
enum ServiceKey { reality, seal, service }

ServiceKey? keyOf(String kind) => switch (kind) {
      'reality' || 'xhttp-reality' => ServiceKey.reality,
      'dnstt' => ServiceKey.seal,
      'masterdns' => ServiceKey.service,
      _ => null,
    };

/// A REALITY target as typed, HOST:PORT (an IPv6 address in brackets), trimmed; null when it is not of that form. The
/// node checks the target itself, and says why it refuses one.
String? realityTarget(String text) {
  final value = text.trim();
  final match = RegExp(r'^(?:\[([0-9A-Fa-f:.]*:[0-9A-Fa-f:.]*)\]|([\p{L}\p{Nd}._-]+)):([0-9]{1,5})$', unicode: true).firstMatch(value);
  if (match == null) return null;
  final port = int.parse(match[3]!);
  return port >= 1 && port <= 65535 ? value : null;
}

/// A node before v0.27.0 refuses the target as an option it does not have.
bool targetUnknown(Object error) => error is AdminError && error.message.contains('no option "target"');

// ---- the remote apply (remote-apply-v1)

bool applyEnded(Json status) => const {'done', 'failed'}.contains(status.s('state'));
bool applyGoing(Json status) => const {'requested', 'running'}.contains(status.s('state'));

/// What a GetApplyStatus answer is to the apply the panel follows.
enum ApplyStep {
  /// No status read: asked again.
  unreachable,

  /// The followed apply's, under way or ended.
  ours,

  /// After StartApply's aborted, the first status is not one under way: the node is busy otherwise.
  busy,

  /// The status is another apply's: the followed one's outcome was not read.
  lost,
}

/// What [status] (null: none read) is to the apply [followed]: the ID StartApply gave, or null after its aborted, when
/// the first status under way is that one.
ApplyStep applyStep(String? followed, Json? status) {
  if (status == null) return ApplyStep.unreachable;
  if (followed == null) return applyGoing(status) && status.s('id').isNotEmpty ? ApplyStep.ours : ApplyStep.busy;
  return status.s('id') == followed ? ApplyStep.ours : ApplyStep.lost;
}

/// An apply's state in words; null where there is none.
String? applyStateText(Json status, AdminStrings t) {
  final state = status.s('state');
  final error = [status.s('error'), status.s('reason')].map((e) => nodeNote(e, 300)).where((e) => e.isNotEmpty).firstOrNull ?? '?';
  final head = switch (state) {
    'requested' => t.applyWaiting,
    'running' => t.applyRunning,
    'done' => t.applyDone,
    'failed' => t.applyFailed(isolated(error)),
    _ => null,
  };
  if (head == null) return null;
  final warnings = nodeLines(status);
  return [
    head,
    if (state == 'failed' && status.b('untouched')) t.applyUntouched,
    if (state == 'failed' && status.s('reason') == 'human') t.applyHuman,
    if (applyEnded(status) && warnings.isNotEmpty) '\n${warnings.join('\n')}',
  ].join('\n');
}

// ---- the node's DNS

/// The DNS provider's lines, and whether one is set; null from a node that says nothing of it.
(String, bool)? dnsSummary(Json? dns, AdminStrings t) {
  if (dns == null) return (t.dnsNone, false);
  final status = dns.obj('status');
  if (status == null) return null;
  final provider = status.s('provider');
  if (provider.isEmpty) return (t.dnsNone, false);
  return (
    [
      '$provider · ${status.s('zone')}',
      t.dnsRecords(status.arr('records').length),
      for (final problem in status.strs('problems')) '⚠ ${nodeWords(problem)}',
    ].join('\n'),
    true,
  );
}

/// The last periodic check of the tunnels' zones in a line.
String zonesSummary(Json last, AdminStrings t) {
  if (last.l('checkedAt') == 0) return t.dnsCheckSummary;
  final states = <String, int>{};
  for (final zone in last.arr('zones')) {
    states.update(zone.s('state').isEmpty ? '?' : zone.s('state'), (n) => n + 1, ifAbsent: () => 1);
  }
  return t.dnsCheckLast(adminDate(last.l('checkedAt')),
      states.isEmpty ? '—' : states.entries.map((e) => '${e.key} ${e.value}').join(', '));
}

String dnsSyncText(Json status, AdminStrings t) {
  final lines = [
    ...status.strs('changes').map(nodeWords),
    for (final problem in status.strs('problems')) '⚠ ${nodeWords(problem)}',
  ];
  return lines.isEmpty ? t.dnsInSync : lines.join('\n');
}

String zonesText(Json answer, AdminStrings t) {
  final zones = answer.arr('zones').map((z) {
    final summary = nodeWords(z.s('summary')), error = nodeWords(z.s('error'));
    return [
      '${z.s('zone')} (${z.s('service')}, ${z.s('kind')}): ${z.s('state')}',
      if (summary.isNotEmpty) summary,
      if (error.isNotEmpty) '⚠ $error',
      for (final step in const ['parent', 'front', 'backend'])
        if (z.obj(step) case final st?)
          '  $step: ${st.s('state')} ${nodeWords(st.s('detail'))}${st.s('fix').trim().isEmpty ? '' : ' → ${nodeWords(st.s('fix'))}'}',
      for (final r in z.arr('resolvers'))
        () {
          final states = [for (final query in const ['soa', 'small', 'large']) r.obj(query)?.s('state')];
          final worst = states.contains('fail') ? 'fail' : states.contains('warn') ? 'warn' : 'ok';
          return '  ${nodeWords(r.s('resolver'))} ${nodeWords(r.s('network'))}: $worst';
        }(),
    ].join('\n');
  }).join('\n\n');
  return [
    t.dnsChecked(adminDate(answer.l('checkedAt'))),
    if (answer.b('limited')) t.dnsCheckLimited,
    '',
    zones.isEmpty ? t.empty : zones,
  ].join('\n');
}

// ---- app attest (app-attest-v1 §11): the proofs are phones'; from a computer the node's settings are set the same

const attestModes = ['off', 'consider', 'strict'];
const patchAgeMin = 1, patchAgeMax = 36;

String attestModeOf(Json attest) => attest.s('mode').isEmpty ? 'off' : attest.s('mode');

/// The mode in a word; one this build does not know as the node names it.
String attestModeText(Json attest, AdminStrings t) => switch (attestModeOf(attest)) {
      'off' => t.adOff,
      'consider' => t.adAttestConsiderShort,
      'strict' => t.adAttestStrictShort,
      final other => nodeNote(other, 32),
    };

String _proofLevel(Json proof) {
  final level = switch (proof.s('level')) { 'strongbox' => 'StrongBox', 'tee' => 'TEE', final other => nodeNote(other) };
  return proof.b('rkp') ? '$level + RKP' : level;
}

/// The proven devices by their level and the age of Google's revocation list, a line each.
String attestFacts(Json attest, AdminStrings t) {
  final devices = attest.arr('devices').where((d) => d.l('count') > 0).map((d) => '${_proofLevel(d)}: ${d.l('count')}').join(', ');
  final error = nodeWords(attest.s('error'));
  return [
    devices.isEmpty ? t.adAttestDevicesNone : t.adAttestDevices(devices),
    attest.b('haveList') ? t.adAttestList(adminDate(attest.l('listFetched'))) : t.adAttestListNone,
    if (error.isNotEmpty) '⚠ ${isolated(error)}',
  ].join('\n');
}

/// Turned to [mode], the node lets fewer of naive's streams through than now: said before it is.
bool modeCuts(Json now, String mode) =>
    mode == 'strict' || (mode == 'consider' && attestModeOf(now) == 'off' && now.b('unattestedDeny'));

/// Unproven clients are refused as the node is set now.
bool refusesUnproven(Json now) =>
    attestModeOf(now) == 'strict' || (attestModeOf(now) != 'off' && now.b('unattestedDeny'));

/// A tag as the node takes one: of a set of the lists, or of the node's own (own: and its name); null for another.
String? attestTag(String text) {
  final tag = text.trim();
  return tag.length <= 128 && RegExp(r'^(?:[a-z0-9-]+(?:\.[a-z0-9-]+)*|own:[a-z0-9-]+)$').hasMatch(tag) ? tag : null;
}

/// A verified-boot key's SHA-256 as typed or pasted, spaces and colons in it: 64 hex digits, else null.
String? bootKey(String text) {
  final key = text.replaceAll(RegExp(r'[\s:]'), '').toLowerCase();
  return RegExp(r'^[0-9a-f]{64}$').hasMatch(key) ? key : null;
}
