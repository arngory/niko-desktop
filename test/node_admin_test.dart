import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show GrpcError, StatusCode;
import 'package:niko_desktop/admin/admin_logic.dart';
import 'package:niko_desktop/admin/admin_model.dart';
import 'package:niko_desktop/admin/node_text.dart';
import 'package:niko_desktop/daemon/daemon.dart' show AdminError, GrpcDaemon, NodeRow, adminCallLost;
import 'package:niko_desktop/daemon/endpoint.dart';
import 'package:niko_desktop/gen/niko/v1/niko_service.pb.dart' as nk;
import 'package:niko_desktop/l10n/admin_strings.dart';

import 'fake_daemon_server.dart';

// The admin panel apart from its screen: what it says of the node's answers (the app's AdminLogicTest and
// AdminLimitsTest), and what it asks and sends (its calls, in their order).

const t = AdminStrings(false);
Json j(String text) => jsonDecode(text) as Json;
String day(int seconds) => adminDate(seconds);

/// A node's API of answers by the method: a function of the request, or an error to throw.
class Node {
  Node() {
    on('GetStatus', (_) => {'host': '203.0.113.7', 'version': 'v0.37.5', 'users': '2'});
    on('GetSelf', (_) => {'user': 'alice', 'name': 'pc', 'role': 'admin'});
    on('GetAdminAccess', (_) => {});
  }

  final calls = <String>[];
  final bodies = <String, Json>{};
  final _answers = <String, FutureOr<Json> Function(Json body)>{};
  int refreshed = 0;
  final late = <String>[];
  DateTime now = DateTime.utc(2026, 12, 23, 12);

  void on(String method, FutureOr<Json> Function(Json body) answer) => _answers[method] = answer;

  late final model = AdminModel(
    node: const NodeRow(id: 'n1', host: '203.0.113.7', name: 'Home', admin: true),
    call: (method, body) async {
      calls.add(method);
      bodies[method] = body;
      final answer = _answers[method];
      if (answer == null) throw const AdminError(code: 'unimplemented');
      return answer(body);
    },
    refreshNode: () async => refreshed++,
    strings: () => t,
    now: () => now,
    failedLate: late.add,
  );
}

Future<void> settle() => pumpEventQueue(times: 60);

void main() {
  test('a node\'s text in one line', () {
    expect(nodeNote('  two\n\tlines \u202e'), 'two lines');
    expect(nodeNote('\u200b\u0007\ue000'), '');
    expect(nodeNote('a\u0301\u0302\u0303\u0304\u0305\u0306'), 'a\u0301\u0302\u0303\u0304', reason: 'four marks at most');
    expect(nodeNote('\u0301a'), 'a', reason: 'a mark on nothing');
    expect(nodeNote('👨\u200d👩\u200d👧'), '👨\u200d👩\u200d👧');
    expect(nodeNote('a\u200d'), 'a');
    final scotland = String.fromCharCodes([0x1F3F4, 0xE0067, 0xE0062, 0xE0073, 0xE0063, 0xE0074, 0xE007F]);
    expect(nodeNote(scotland), scotland);
    expect(nodeNote(String.fromCharCodes([0x61, 0xE0067, 0xE0062])), 'a', reason: 'tags without their flag');
    expect(nodeNote('x' * 300), '${'x' * 200}…');
    expect(nodeNote('abc👨\u200d👩', 5), 'abc…', reason: 'never cut in the middle of a character');
    expect(nodeNote('ab🇩🇪', 3), 'ab…');
    // the app's own cases (RayNodesTest)
    for (final (raw, text) in [
      (' Лимит 100 ГБ.\n\tПравила:\u2028без торрентов ', 'Лимит 100 ГБ. Правила: без торрентов'),
      ('\u200Da\u200D b\u200C', 'a b'),
      ('a\u200D\u200Db', 'a\u200Db'),
      ('\u202Eev\u2066il\u200B\uFEFF\uE000', 'evil'),
      ('\u0301a \u0301b\u0301', 'a b\u0301'),
      ('Tiếng Việt', 'Tiếng Việt'),
      ('${'x' * 200} \u200B', 'x' * 200),
      ('🙂' * 250, '${'🙂' * 200}…'),
      ('${'x' * 198}🇷🇺🇺🇦', '${'x' * 198}🇷🇺…'),
      ('a\u{1FAFF}', 'a\u{1FAFF}'),
      ('a\u0378b', 'ab'),
    ]) {
      expect(nodeNote(raw), text);
    }
  });

  test('versions', () {
    expect(isNewerVersion('v0.37.10', 'v0.37.9'), isTrue);
    expect(isNewerVersion('v1.0', 'v1.0.0'), isFalse);
    expect(isNewerVersion('1.5.1', 'v1.5.1-beta.2'), isTrue);
    expect(isNewerVersion('1.5.1-beta.10', '1.5.1-beta.2'), isTrue);
    expect(isNewerVersion('1.5.1-beta', '1.5.1-2'), isTrue);
    expect(isNewerVersion('1.5.1+7', '1.5.1'), isFalse);
  });

  test('sizes are counted as the limits are typed', () {
    expect(adminSize(0), '0 B');
    expect(adminSize(999), '999 B');
    expect(adminSize(50000000000), '50 GB');
    expect(adminSize(1230000000), '1.23 GB');
    expect(adminSize(500000000000), '500 GB');
  });

  test('revoked and renewed', () {
    // a node before v0.27.0 answers {}: nothing to say, the list shows it
    expect(revokeText(j('{}'), 'alice', 'phone', t), isNull);
    expect(revokeText(j('{"invite":true}'), 'alice', 'tablet', t), t.revokedInvite('alice', 'tablet'));
    expect(revokeText(j('{"already":true,"user":"alice","device":"phone"}'), 'alice', 'phone', t), t.revokedAlready('alice', 'phone'));
    expect(revokeText(j('{"user":"alice","device":"phone"}'), 'alice', 'phone', t), t.revokedNoCredentials('alice', 'phone'));
    expect(revokeText(j('{"user":"bob","device":"laptop","credentials":7}'), 'alice', 'phone', t), t.revokedRenewed('bob', 'laptop', 7));
    expect(revokeText(j('{"user":"alice","credentials":"3"}'), 'alice', 'phone', t), t.revokedRenewed('alice', 'phone', 3));
    expect(renewText(j('{"name":"alice","credentials":5}'), 'alice', t), t.renewed('alice', 5));
    expect(renewText(j('{}'), 'alice', t), t.renewedNone('alice'));
  });

  test('refusals', () {
    const refused = AdminError(code: 'failed_precondition');
    expect(lastSshRefused('ssh', refused, force: false), isTrue);
    expect(lastSshRefused('ssh', refused, force: true), isFalse);
    expect(lastSshRefused('ssh', const AdminError(code: 'invalid_argument'), force: false), isFalse);
    expect(lastSshRefused('reality', refused, force: false), isFalse);
    expect(targetUnknown(const AdminError(code: 'invalid_argument', message: 'reality-1 has no option "target" (site: answer)')), isTrue);
    expect(targetUnknown(const AdminError(code: 'invalid_argument', message: 'invalid target "x": HOST:PORT')), isFalse);
    expect(graceUntil(const AdminError(code: 'failed_precondition', message: 'the key is still accepted until 2027-01-31T10:00:00Z')), 1801389600);
    expect(graceUntil(const AdminError(code: 'aborted', message: 'still accepted until 2027-01-31T10:00:00Z')), 0);
    expect(graceUntil(refused), 0);
  });

  test('REALITY targets', () {
    for (final good in [
      'www.example.org:443', '127.0.0.1:8443', 'localhost:8443', '[2001:db8::1]:443', '[::1]:65535', 'sub_1.example-host.net:1',
      '0.0.0.0:443', '[::]:443',
    ]) {
      expect(realityTarget(' $good '), good);
    }
    for (final bad in [
      '', '  ', 'www.example.org', 'www.example.org:', ':443', 'www.example.org:0', 'www.example.org:65536', 'www.example.org:x',
      'www.example.org:443x', 'www.example.org:-1', '2001:db8::1:443', '[2001:db8::1]', '[2001:db8::1]443', '[2001:db8::1:443',
      '[www.example.org]:443', '[]:443', 'a b:443', 'https://www.example.org:443', '/run/site.sock', 'www.example.org:0443443',
    ]) {
      expect(realityTarget(bad), isNull, reason: bad);
    }
  });

  test('ports', () {
    expect(
      portLine(j('{"name":"spa","protos":["tcp","udp"],"from":40000,"to":40099,"source":"random","access":"everyone","current":40042,"currentUntil":"1763200000"}'), t),
      'TCP+UDP 40000-40099 spa: ${t.portEveryone}, ${t.portRandom}; ${t.portCurrent(40042, adminTime(1763200000))}',
    );
    expect(portLine(j('{"name":"ssh","protos":["tcp"],"from":22,"to":22,"source":"sshd","access":"admin"}'), t), 'TCP 22 ssh: ${t.portAdmin}, ${t.portSshd}');
    // what this build does not know yet stays as the node says it
    expect(portLine(j('{"name":"api","protos":["tcp"],"from":8443,"source":"other","access":"relay"}'), t), 'TCP 8443 api: relay, other');
  });

  test('releases and relays', () {
    expect(latestPatch(j('{"installed":"v0.27.0","latest":"v0.28.0","latestPatch":"v0.27.3"}')), 'v0.27.3');
    expect(latestPatch(j('{"installed":"v0.27.0","latest":"v0.27.3","latestPatch":"v0.27.3"}')), isNull);
    expect(latestPatch(j('{"installed":"v0.27.3","latest":"v0.28.0","latestPatch":"v0.27.3"}')), isNull);
    expect(updateVersion(' 0.37.5 '), 'v0.37.5');
    expect(updateVersion('v0.37'), isNull);
    expect(relaysSummary(j('{}'), t), isNull);
    final update = j('''{"relays":[
      {"name":"r1","version":"v0.27.0","state":"running","target":"v0.28.0","changedAt":"9900","seenAt":"9990"},
      {"name":"r2","version":"v0.28.0","state":"current","seenAt":"9995"},
      {"name":"r3","version":"v0.27.0","state":"waiting","target":"v0.28.0","changedAt":"9800","seenAt":"7000"}]}''');
    expect(relaysPending(update), isTrue);
    expect(relaysPending(j('{"relays":[{"name":"r2","state":"current"},{"name":"r4","state":"failed"}]}')), isFalse);
    expect(relaysSummary(update, t), t.relaysCount('${t.relayRunning} 1, ${t.relayCurrent} 1, ${t.relayWaiting} 1'));
    String line(String text) => relayLine(j(text), t, 10000);
    expect(relayLine(update.arr('relays')[0], t, 10000), 'r1 · v0.27.0 · ${t.relayRunning} → v0.28.0 · ${t.relaySince(adminTime(9900))}');
    expect(relayLine(update.arr('relays')[1], t, 10000), 'r2 · v0.28.0 · ${t.relayCurrent}');
    // not heard for over half an hour: said; 20 minutes is within the node's own pace
    expect(relayLine(update.arr('relays')[2], t, 10000), endsWith('\n${t.relayLastHeard(adminTime(7000))}'));
    expect(line('{"name":"r8","version":"v0.28.0","state":"current","seenAt":"8800"}'), 'r8 · v0.28.0 · ${t.relayCurrent}');
    // what a relay says goes in one line: no lines of its own
    expect(
      line('{"name":"r9\\u202e","version":"v0.28.0\\n","state":"failed","reason":"install","error":"nft: bad rule\\nlast\\u0007","changedAt":9900,"seenAt":9990}'),
      'r9 · v0.28.0 · ${t.relayFailed} · ${t.relaySince(adminTime(9900))}\n${t.relayReasonInstall}: \u2068nft: bad rule last\u2069',
    );
    expect(line('{"name":"r6","state":"\\u0007"}'), 'r6 · ${t.relayNoVersion} · ${t.relayUnknown}\n${t.relayNeverHeard}\n${t.relayHintUnknown}');
    expect(line('{"name":"r7","version":"v0.29.0","state":"paused","seenAt":9990}'), 'r7 · v0.29.0 · paused');
  });

  test('the node\'s warnings, each a line of its own', () {
    expect(
      nodeLines(j('{"warnings": ["hy2-1 has no Brutal ceiling", "two\\nlines\\u202e", "\\u200b", 7, {"a": 1}]}')),
      ['\u2068hy2-1 has no Brutal ceiling\u2069', '\u2068two lines\u2069'],
    );
    expect(nodeLines({'warnings': [for (var i = 0; i < 40; i++) 'w$i']}), hasLength(16));
    expect(nodeLines({'warnings': ['x' * 1000]}).single.length, 303);
    expect(serviceNotice('xr', j('{}'), t, awaits: true), t.serviceAwaits('xr'));
    expect(serviceNotice('xr', j('{"warnings": ["\\u200b"]}'), t, awaits: false), isNull);
    expect(serviceNotice('hy2', j('{"warnings": ["two\\nlines"]}'), t, awaits: false), '${t.serviceWarned('hy2')}\n\n\u2068two lines\u2069');
  });

  test('the remote apply in words, and whose status it is', () {
    expect(applyStateText(j('{"state": "idle"}'), t), isNull);
    expect(applyStateText(j('{"state": "paused"}'), t), isNull);
    expect(applyStateText(j('{"state": "done", "untouched": true, "warnings": ["let in: udp 443"]}'), t), '${t.applyDone}\n\n\u2068let in: udp 443\u2069');
    expect(
      applyStateText(j('{"state": "failed", "reason": "human", "untouched": true, "error": "no binary\\nx\\u202e"}'), t),
      '${t.applyFailed('\u2068no binary x\u2069')}\n${t.applyUntouched}\n${t.applyHuman}',
    );
    expect(applyStateText(j('{"state": "failed"}'), t), t.applyFailed('\u2068?\u2069'));
    final running = j('{"id": "a1", "state": "running"}'), done = j('{"id": "a1", "state": "done"}');
    final older = j('{"id": "a0", "state": "done"}'), idle = j('{"state": "idle"}');
    expect(applyStep('a1', null), ApplyStep.unreachable);
    expect(applyStep(null, null), ApplyStep.unreachable);
    expect(applyStep('a1', running), ApplyStep.ours);
    expect(applyStep('a1', done), ApplyStep.ours);
    expect(applyStep('a1', older), ApplyStep.lost);
    expect(applyStep('a1', idle), ApplyStep.lost);
    expect(applyStep(null, running), ApplyStep.ours);
    expect(applyStep(null, done), ApplyStep.busy);
    expect(applyStep(null, j('{"state": "running"}')), ApplyStep.busy);
  });

  test('days, expiry, limits and traffic', () {
    final end = DateTime(2027, 2).millisecondsSinceEpoch ~/ 1000 - 1;
    expect(typedDayEnd(' 2027-01-31 '), end);
    expect(typedDayEnd('31.01.2027'), end);
    for (final bad in ['', '31.02.2027', '2027-13-01', '31.01.27', '31/01/2027', 'tomorrow', '2027-01-31T10:00']) {
      expect(typedDayEnd(bad), isNull, reason: bad);
    }
    expect(expiryText(j('{}'), t, 50), t.noExpiry);
    expect(expiryText(j('{"expiresAt": "51"}'), t, 50), t.expires(day(51)));
    expect(expiryText(j('{"expiresAt": "50"}'), t, 50), t.adUserExpired(day(50)));

    expect([' 50 ', '0,5', '0.5', '5.', '0', '999999999.999999999'].map(limitBytes),
        [50000000000, 500000000, 500000000, 5000000000, 0, 999999999999999999]);
    for (final bad in ['', '-1', 'x', '1e9', '1 000', '.5', '1.2.3', '9999999999', '0.0000000001']) {
      expect(limitBytes(bad), isNull, reason: bad);
    }
    // a limit set in other units (50 GiB) goes through the form unchanged
    for (final bytes in [0, 1, 53687091200, 50000000000, 100000000000]) {
      expect(limitBytes(limitTyped(bytes)), bytes);
    }
    final user = j('{"trafficLimitBytes": "100", "trafficUsedBytes": "40"}');
    expect([40, 41, 0].map((b) => limitCuts(user, b)), [true, false, false]);
    expect(limitCuts(j('{}'), 40), isFalse, reason: 'counted from the limit on: nothing used yet');
    // the first limit and the last one gone have the node restart Xray
    final alice = j('{"name": "alice", "trafficLimitBytes": "5"}'), bob = j('{"name": "bob"}');
    expect(countingFlips([bob], 'bob', 7), isTrue);
    expect(countingFlips([alice, bob], 'alice', 0), isTrue);
    expect(countingFlips([alice, bob], 'bob', 7), isFalse);
    expect(countingFlips([alice, bob], 'alice', 7), isFalse);

    expect(trafficText(j('{}'), t), t.noLimit);
    expect(trafficText(j('{"trafficLimitBytes": "50"}'), t), t.limit('50 B'));
    expect(
      trafficText(j('{"trafficLimitBytes": "50", "trafficUsedBytes": "60", "trafficPeriod": "none", "trafficExhausted": true}'), t),
      [t.adTrafficUsed('60 B', '50 B'), t.adTrafficNoReset, t.adTrafficExhausted].join(' · '),
    );
  });

  test('attest: its facts, its questions, what is typed', () {
    final attest = j('''{"mode": "consider", "haveList": true, "listFetched": "7", "error": "no\\nroute",
      "devices": [{"level": "strongbox", "rkp": true, "count": 2}, {"level": "tee", "count": 1}, {"level": "tee", "rkp": true}]}''');
    expect(attestFacts(attest, t), '${t.adAttestDevices('StrongBox + RKP: 2, TEE: 1')}\n${t.adAttestList(day(7))}\n⚠ \u2068no route\u2069');
    expect(attestFacts(j('{}'), t), '${t.adAttestDevicesNone}\n${t.adAttestListNone}');
    expect(attestModeText(j('{}'), t), t.adOff);
    expect(attestModeText(j('{"mode": "later"}'), t), 'later');
    final offDeny = j('{"unattestedDeny": true}'), deny = j('{"mode": "consider", "unattestedDeny": true}'), strict = j('{"mode": "strict"}');
    expect(modeCuts(j('{}'), 'consider'), isFalse);
    expect(modeCuts(offDeny, 'consider'), isTrue);
    expect(modeCuts(j('{}'), 'strict'), isTrue);
    expect(modeCuts(strict, 'consider'), isFalse);
    expect([offDeny, j('{"mode": "consider"}'), deny, strict].map(refusesUnproven), [false, false, true, true]);
    expect(attestTag(' ru-inside-only '), 'ru-inside-only');
    expect(attestTag('own:office'), 'own:office');
    for (final bad in ['own:', 'own:a.b', 'own:Office', 'other:a', 'own:own:a', '', 'Ads', 'a..b', '.a', 'a b', 'a' * 129]) {
      expect(attestTag(bad), isNull, reason: bad);
    }
    final key = 'ab' * 32;
    expect(bootKey('${List.filled(32, 'AB').join(':')}\n'), key);
    for (final bad in ['', key.substring(1), '${key}a', 'g${key.substring(1)}']) {
      expect(bootKey(bad), isNull, reason: bad);
    }
  });

  test('a proof stands in the row of its device: by the name, not of a revoked one', () {
    final list = j('''{"devices": [{"id": "1", "name": "phone", "role": "user", "revokedAt": "3"},
      {"id": "2", "name": "phone", "role": "user"}, {"id": "4", "name": "pc", "role": "user"}],
      "invites": [{"id": "5", "name": "phone", "role": "user"}]}''');
    final rows = deviceRows(list, [j('{"device": "phone", "level": "tee", "until": "9"}')], t);
    expect([for (final r in rows) if (r.sub.contains(t.nodeAttestProven('TEE', day(9)))) r.id], ['2']);
    expect(rows.map((r) => r.revocable), [false, true, true, true]);
    expect(rows.last.invite, isTrue);
  });

  test('a service\'s settings that may change', () {
    List<String> keys(Json service) => [for (final o in optionsOf(service, t)) '${o.key}=${o.current}'];
    expect(keys({'kind': 'reality', 'settingsJson': '{"rotate_sni": true, "target": "a.example:443"}'}), ['rotate_sni=true', 'open=—', 'target=a.example:443']);
    expect(keys({'kind': 'reality', 'settingsJson': '{"site": "blog"}'}), ['rotate_sni=—', 'open=—']);
    expect(keys({'kind': 'dnstt', 'settingsJson': '{"spare_zones": ["a.example", "b.example"]}'}).last, 'zone=—');
    expect(keys({'kind': 'hy2-obfs', 'settingsJson': 'not json'}), ['up_mbps=—', 'down_mbps=—']);
    expect(keys({'kind': 'naive'}), isEmpty);
  });

  // ---- the model

  test('the first page is read, what the node does not have is left out; the numbers of int64 go as text', () async {
    final node = Node()..on('GetAppMirror', (_) => {'enabled': true});
    final m = node.model;
    await settle();
    expect(m.status!.l('users'), 2);
    expect(m.mirror!.b('enabled'), isTrue);
    expect([m.summary, m.update, m.attest], [null, null, null]);
    expect(m.error, isEmpty);

    node
      ..on('ListUsers', (_) => {'users': []})
      ..on('ListServices', (_) => {'services': [{'name': 'reality', 'kind': 'reality', 'enabled': true}, {'name': 'hy2', 'kind': 'hy2-obfs'}]})
      ..on('CreateUser', (_) => {});
    m.open(NewUserPage());
    await settle();
    final form = m.page as NewUserPage;
    expect(form.services, {'reality'}, reason: 'those enabled are ticked');
    form
      ..name = ' bob '
      ..days = '10'
      ..gb = '5';
    final created = m.createUser();
    await settle();
    expect((m.sheet! as ConfirmSheet).text, t.adTrafficRestart, reason: 'the first limit restarts Xray');
    expect(node.calls, isNot(contains('CreateUser')));
    m.answer(true);
    await created;
    expect(node.bodies['CreateUser'], {
      'name': 'bob',
      'expiresAt': '${node.now.millisecondsSinceEpoch ~/ 1000 + 864000}',
      'trafficLimitBytes': '5000000000',
      'note': '',
      'services': ['reality'],
    });
    expect(m.page, isA<InvitePage>().having((p) => p.user, 'user', 'bob').having((p) => p.created, 'created', isTrue));
    m.dispose();
  });

  test('an invite: the PIN is asked for only when it is on, a change of the form takes the invite off the page', () async {
    final node = Node()..on('CreateInvite', (body) => {'inviteCode': 'long', 'inviteCodeShort': 'short', if (body['pin'] == true) 'pin': '123456'});
    final m = node.model..open(InvitePage('bob'));
    await settle();
    await m.createInvite();
    expect(node.bodies['CreateInvite'], {'user': 'bob', 'name': 'phone', 'role': 'user', 'ttlSeconds': '86400'});
    final page = m.page as InvitePage;
    expect(page.result!.code, 'short');
    page.pin = true;
    await m.createInvite();
    expect(node.bodies['CreateInvite']!['pin'], isTrue);
    expect(page.result!.pin, '123456');
    final picked = m.pickTtl();
    m.answer(0);
    await picked;
    expect(page.result, isNull);
    m.dispose();
  });

  test('an invite asked for before the form changed is withdrawn, not shown', () async {
    final held = Completer<Json>();
    final node = Node()
      ..on('CreateInvite', (_) => held.future)
      ..on('RevokeDevice', (_) => {'invite': true});
    final m = node.model..open(InvitePage('bob')..role = 'admin');
    await settle();
    final page = m.page as InvitePage;
    final made = m.createInvite();
    await settle();
    m.editInvite(page, () => page.role = 'user');
    held.complete({'inviteCodeShort': 'short', 'invite': {'id': 'i7'}});
    await made;
    expect(page.result, isNull);
    expect(node.bodies['RevokeDevice'], {'id': 'i7'});
    expect(m.notice, t.inviteFormChanged);
    m.dispose();
  });

  test('services given one after another: each of the list as it is then, none undone', () async {
    var has = ['reality'];
    final slow = Completer<void>();
    var first = true;
    final node = Node()
      ..on('ListUsers', (_) => {'users': [{'name': 'bob', 'services': has}]})
      ..on('ListServices', (_) => {'services': [for (final s in ['reality', 'hy2', 'xr']) {'name': s, 'kind': s}]})
      ..on('SetUserServices', (body) async {
        if (first) await slow.future;
        // another admin's comes between the two
        has = [...body['services']! as List<String>, if (first) 'xr'];
        first = false;
        return {};
      });
    final m = node.model..open(UsersPage());
    await settle();
    final one = m.setUserService('bob', 'hy2', on: true);
    final two = m.setUserService('bob', 'reality', on: false);
    await settle();
    expect(node.calls.where((c) => c == 'SetUserServices'), hasLength(1), reason: 'the second waits');
    final bob = m.user('bob')!;
    expect([for (final s in ['reality', 'hy2', 'xr']) m.hasService(bob, s)], [false, true, false]);
    slow.complete();
    await one;
    await two;
    expect(has, ['hy2', 'xr']);
    expect([for (final s in ['reality', 'hy2', 'xr']) m.hasService(m.user('bob')!, s)], [false, true, true]);
    m.dispose();
  });

  test('a service taken away is taken away even when the panel is closed at once', () async {
    final slow = Completer<void>();
    var has = ['reality', 'hy2'];
    final node = Node()
      ..on('ListUsers', (_) => {'users': [{'name': 'bob', 'services': has}]})
      ..on('ListServices', (_) => {})
      ..on('SetUserServices', (body) async {
        await slow.future;
        has = [...body['services']! as List<String>];
        return {};
      });
    final m = node.model;
    await settle();
    final one = m.setUserService('bob', 'hy2', on: false), two = m.setUserService('bob', 'reality', on: false);
    await settle();
    m.dispose();
    slow.complete();
    await Future.wait([one, two]);
    expect(has, isEmpty);
  });

  test('a service not taken away after the panel is closed is said in the window', () async {
    final slow = Completer<void>();
    final node = Node()
      ..on('ListUsers', (_) => {'users': [{'name': 'bob', 'services': ['hy2']}]})
      ..on('ListServices', (_) => {})
      ..on('SetUserServices', (_) async {
        await slow.future;
        throw const AdminError(code: 'permission_denied');
      });
    final m = node.model;
    await settle();
    final off = m.setUserService('bob', 'hy2', on: false);
    await settle();
    m.dispose();
    expect(node.late, isEmpty);
    slow.complete();
    await off;
    expect(node.late, [t.denied]);
  });

  test('the daemon gone under a call: a change may have been made, a read has only failed', () {
    for (final code in [
      StatusCode.unavailable,
      StatusCode.deadlineExceeded,
      StatusCode.cancelled,
      StatusCode.unknown,
    ]) {
      expect(adminCallLost('RenewUser', GrpcError.custom(code)), isTrue);
      expect(adminCallLost('ListUsers', GrpcError.custom(code)), isFalse);
      expect(adminCallLost('GetSelf', GrpcError.custom(code)), isFalse);
    }
    expect(adminCallLost('RenewUser', const GrpcError.permissionDenied()), isFalse);
  });

  test('the connection to the daemon breaks under a call it took; what the daemon says itself is no loss', () async {
    final server = FakeDaemonServer();
    await server.serve();
    // the way to the daemon, cut as a daemon that crashes cuts it
    final cut = <Socket>[];
    final way = await ServerSocket.bind('127.0.0.1', 0);
    way.listen((client) async {
      final there = await Socket.connect('127.0.0.1', server.port);
      cut.addAll([client, there]);
      client.listen(there.add, onError: (Object _) {}, onDone: there.destroy);
      there.listen(client.add, onError: (Object _) {}, onDone: client.destroy);
    });
    final daemon = GrpcDaemon.dev(DevEndpoint.parse('127.0.0.1:${way.port}')!);
    Future<Object> failure(String method) =>
        daemon.nodeAdmin('n1', method).then<Object>((_) => 'answered', onError: (Object e) => e);

    for (final said in const [GrpcError.unknown('its own word'), GrpcError.unavailable('the node did not answer')]) {
      server.onNodeAdmin = (_) async => throw said;
      expect(await failure('RenewUser'), isA<GrpcError>().having((e) => e.message, 'message', said.message));
    }

    final never = Completer<nk.NodeAdminReply>();
    for (final (method, lost) in [('RenewUser', true), ('ListUsers', false)]) {
      final taken = Completer<void>();
      server.onNodeAdmin = (_) {
        taken.complete();
        return never.future;
      };
      final failed = failure(method);
      await taken.future;
      for (final socket in cut) {
        socket.destroy();
      }
      cut.clear();
      final error = await failed;
      expect(error, isNot('answered'));
      expect(answerLost(error), lost, reason: '$method: $error');
    }
    never.complete(nk.NodeAdminReply());
    await daemon.close();
    await way.close();
    await server.shutdown();
  });

  test('a read that fails after the panel is closed is not told; an old node is told in plain words', () async {
    final slow = Completer<void>();
    final node = Node();
    for (final method in ['GetMetrics', 'GetPorts', 'SetUserEnabled']) {
      node.on(method, (_) async {
        await slow.future;
        throw const AdminError(code: 'unimplemented');
      });
    }
    final m = node.model;
    final presses = [m.showMetrics(), m.showPorts(), m.setUserEnabled('bob', on: false)];
    await settle();
    m.dispose();
    slow.complete();
    await Future.wait(presses);
    expect(node.late, [t.adNodeOld]);
  });

  test('a change whose answer is lost is not sent again: the list is read', () async {
    final node = Node()
      ..on('ListUsers', (_) => {'users': [{'name': 'bob', 'enabled': true}]})
      ..on('ListServices', (_) => {})
      ..on('SetUserExpiry', (_) => throw const AdminError(lost: true));
    final m = node.model..open(UsersPage());
    await settle();
    node.calls.clear();
    final done = m.expiry('bob');
    m.answer(0);
    await done;
    await settle();
    expect(node.calls, ['SetUserExpiry', 'ListUsers', 'ListServices']);
    expect(node.bodies['SetUserExpiry'], {'name': 'bob', 'expiresAt': '0'});
    expect(m.notice, t.lost);
    m.dispose();
  });

  test('the last ssh service is turned off only by force, asked first', () async {
    final node = Node()
      ..on('ListServices', (_) => {'services': [{'name': 'ssh', 'kind': 'ssh', 'enabled': true}]})
      ..on('SetServiceEnabled', (body) => body['force'] == true ? {} : throw const AdminError(code: 'failed_precondition'));
    final m = node.model..open(ServicesPage());
    await settle();
    final done = m.setServiceEnabled('ssh', on: false);
    await settle();
    expect((m.sheet! as ConfirmSheet).text, t.lastSshDisable('ssh'));
    expect(node.calls.where((c) => c == 'SetServiceEnabled'), hasLength(1));
    m.answer();
    await done;
    expect(node.calls.where((c) => c == 'SetServiceEnabled'), hasLength(1), reason: 'not on a no');
    final again = m.setServiceEnabled('ssh', on: false);
    await settle();
    m.answer(true);
    await again;
    expect(node.bodies['SetServiceEnabled'], {'name': 'ssh', 'enabled': false, 'force': true});
    m.dispose();
  });

  test('attest: a question before the node refuses more or less, none for the first tag', () async {
    var now = <String, Object?>{'mode': 'off', 'patchAge': 12};
    final node = Node()
      ..on('GetAttest', (_) => now)
      ..on('SetAttest', (body) => {'attest': now = {...now, if (body['mode'] case final Map<String, Object?> m) 'mode': m['mode'], if (body['allow'] != null) 'allow': ['ads']}});
    final m = node.model..open(AttestPage());
    await settle();
    // strict without a tag: the node would refuse it
    unawaited(m.setAttestMode('strict'));
    await settle();
    expect((m.sheet! as MessageSheet).text, t.adAttestStrictNoTags);
    m.answer();
    final tag = m.addAttest(AttestList.tags);
    m.answer(['Ads']);
    await settle();
    expect((m.sheet! as InputSheet).error, t.adAttestTagBad);
    m.answer(['ads']);
    await tag;
    expect(node.bodies['SetAttest'], {'allow': {'tags': ['ads']}});
    final strict = m.setAttestMode('strict');
    await settle();
    expect((m.sheet! as ConfirmSheet).text, t.adAttestStrictConfirm);
    m.answer(true);
    await strict;
    expect(m.attest!.s('mode'), 'strict');
    final off = m.setAttestMode('off');
    await settle();
    expect((m.sheet! as ConfirmSheet).text, t.adAttestLoosenConfirm);
    m.answer();
    await off;
    expect(m.attest!.s('mode'), 'strict', reason: 'not on a no');
    m.dispose();
  });

  test('a remote apply is followed to its end, and the subscription fetched anew', () async {
    var waits = true;
    final node = Node()
      ..on('ListServices', (_) => {'remoteApply': 'on', 'services': [{'name': 'xr', 'kind': 'xhttp-reality', 'enabled': true, if (waits) 'awaitsApply': true}]})
      ..on('StartApply', (_) => {'status': {'id': 'a1', 'state': 'requested'}})
      ..on('GetApplyStatus', (_) {
        waits = false;
        return {'status': {'id': 'a1', 'state': 'done'}};
      });
    final m = node.model..open(ServicesPage());
    await settle();
    expect(m.remoteApply, isTrue);
    await m.apply();
    await settle();
    expect(m.applyRunning, isFalse);
    expect(m.applyProgress, t.applyDone);
    expect((m.sheet! as MessageSheet).text, t.applyDone);
    expect(node.refreshed, 1);
    m.dispose();
  });

  test('nothing is said or asked once the panel is closed', () async {
    final held = Completer<Json>();
    final node = Node()
      ..on('ListServices', (_) => {'services': [{'name': 'xr', 'kind': 'naive', 'enabled': true}]})
      ..on('DeleteService', (_) => held.future);
    final m = node.model..open(ServicesPage());
    await settle();
    final gone = m.deleteService('xr');
    m.answer(true);
    await settle();
    m.dispose();
    held.complete({});
    await gone;
    expect(node.calls.last, 'DeleteService');
  });
}
