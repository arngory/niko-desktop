import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fixnum/fixnum.dart';
import 'package:grpc/grpc.dart' show GrpcError, StatusCode;
import 'package:flutter_test/flutter_test.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/daemon/endpoint.dart';
import 'package:niko_desktop/gen/daemon/started_service.pb.dart' as pb;
import 'package:niko_desktop/gen/niko/v1/niko_service.pb.dart' as nk;
import 'package:niko_desktop/gen/experimental/boxdd/desktop_service.pb.dart' as desktop;
import 'package:niko_desktop/gen/niko/v1/niko_service.pb.dart' as nikopb;
import 'package:niko_desktop/state/connection_controller.dart';
import 'package:niko_desktop/state/connections_feed.dart';
import 'package:niko_desktop/state/echo_tool.dart';
import 'package:niko_desktop/state/log_feed.dart';
import 'package:niko_desktop/state/ping_tool.dart';
import 'package:niko_desktop/state/profiles_feed.dart';
import 'package:niko_desktop/state/rules_feed.dart';
import 'package:niko_desktop/state/stun_tool.dart';
import 'package:niko_desktop/state/trace_tool.dart';

import 'fake_daemon_server.dart';

/// What the window asked of the daemon and what came back, in order, with the time since the test began: printed
/// when a wait times out, since an order of events that only one system shows cannot be read otherwise.
final trace = <String>[];
final _clock = Stopwatch();

void note(String what) => trace.add('${_clock.elapsedMilliseconds.toString().padLeft(6)} ms  $what');

/// Waits for [condition] with real time: these tests talk gRPC over a socket of 127.0.0.1.
Future<void> until(bool Function() condition, String what) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('timed out waiting for $what; what happened:\n${trace.join('\n')}');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// The real client, every call and stream event of it noted.
class TracedDaemon implements Daemon {
  TracedDaemon(this._inner);

  final Daemon _inner;

  Stream<T> _traced<T>(String name, Stream<T> stream, String Function(T) describe) {
    note('$name: asked');
    return stream.transform(
      StreamTransformer.fromHandlers(
        handleData: (value, sink) {
          note('$name: ${describe(value)}');
          sink.add(value);
        },
        handleError: (error, stack, sink) {
          note('$name: error ${daemonError(error)}');
          sink.addError(error, stack);
        },
        handleDone: (sink) {
          note('$name: done');
          sink.close();
        },
      ),
    );
  }

  @override
  Future<String> version() => _inner.version();
  @override
  Future<ServiceOwner> owner() => _inner.owner();
  @override
  Future<void> claim() => _inner.claim();
  @override
  Future<void> takeOver() => _inner.takeOver();
  @override
  Stream<ServiceState> serviceStatus() => _traced('status', _inner.serviceStatus(), (s) => s.phase.name);
  @override
  Stream<Traffic> traffic(Duration interval) => _inner.traffic(interval);
  @override
  Future<DateTime> startedAt() => _inner.startedAt();
  @override
  Future<void> start(String config) {
    note('start');
    return _inner.start(config);
  }

  @override
  Future<void> stop({bool whileConnecting = false}) {
    note('stop');
    return _inner.stop(whileConnecting: whileConnecting);
  }

  @override
  Stream<LogBatch> logs() => _traced('log', _inner.logs(), (b) => '${b.lines.length} lines${b.reset ? ', reset' : ''}');
  @override
  Future<void> clearLogs() => _inner.clearLogs();
  @override
  Stream<ConnectionBatch> connections(Duration interval) => _traced(
    'connections',
    _inner.connections(interval),
    (b) => '${b.changes.length} changes${b.reset ? ', reset' : ''}',
  );
  @override
  Future<void> closeConnection(String id) => _inner.closeConnection(id);
  @override
  Future<void> closeAllConnections() => _inner.closeAllConnections();
  @override
  Future<List<ReportEntry>> reports() => _inner.reports();
  @override
  Future<ReportArchive> exportReport(ReportEntry report) => _inner.exportReport(report);
  @override
  Future<void> markReportRead(ReportEntry report) => _inner.markReportRead(report);
  @override
  Future<NikoInfo> nikoInfo() => _inner.nikoInfo();
  @override
  Future<RouteVerdict> routeTest(
    String host,
    int port, {
    String network = 'tcp',
    String inbound = '',
    bool resolve = false,
  }) => _inner.routeTest(host, port, network: network, inbound: inbound, resolve: resolve);
  @override
  Stream<StunProgress> stunTest(String server) =>
      _traced('stun', _inner.stunTest(server), (p) => '${p.externalAddress}${p.isFinal ? ', final' : ''}');
  @override
  Stream<PingStep> ping(String host, {int count = 0}) => _traced(
    'ping',
    _inner.ping(host, count: count),
    (step) => switch (step) {
      PingStarted() => 'start ${step.address}',
      PingAnswer() => 'probe ${step.seq} ${step.outcome.name}',
      PingSummary() => 'summary ${step.sent}/${step.received}',
    },
  );
  @override
  Future<UpdateFound?> checkUpdate(UpdateKind kind, String installed, {bool throughCore = false}) =>
      _inner.checkUpdate(kind, installed, throughCore: throughCore);
  @override
  Stream<UpdatePart> fetchUpdate(UpdateKind kind, String installed, String version) =>
      _inner.fetchUpdate(kind, installed, version);
  @override
  Future<InstallOutcome> installUpdate(String path) => _inner.installUpdate(path);
  @override
  Future<int> testConnection() => _inner.testConnection();
  @override
  Future<ExitAddress> exitAddress(String provider) => _inner.exitAddress(provider);
  @override
  Stream<TraceStep> trace(String host) => _traced(
    'trace',
    _inner.trace(host),
    (step) => switch (step) {
      TraceStarted() => 'start ${step.address}',
      TraceAnswer() => 'probe hop ${step.hop} ${step.outcome.name}',
      TraceSummary() => 'summary ${step.hops.length} hops',
    },
  );
  @override
  Stream<StoreChange> storeChanges() =>
      _traced('store', _inner.storeChanges(), (c) => '${c.revision} ${c.kind.name}${c.reset ? ', reset' : ''}');
  @override
  Future<List<ProfileRow>> profiles({int groupId = 0}) => _inner.profiles(groupId: groupId);
  @override
  Future<List<int>> importLinks(String text, {int groupId = 0}) => _inner.importLinks(text, groupId: groupId);
  @override
  Future<List<int>> importFile(ImportFile file, {int groupId = 0}) => _inner.importFile(file, groupId: groupId);
  @override
  Future<List<GroupRow>> groups() => _inner.groups();
  @override
  Future<GroupRow> saveGroup(GroupRow group) => _inner.saveGroup(group);
  @override
  Future<TaskResult> importSubscription(String text) => _inner.importSubscription(text);
  @override
  Future<TaskResult> refreshSubscription(int groupId) => _inner.refreshSubscription(groupId);
  @override
  Stream<ProfileTest> testProfiles({int groupId = 0, List<int> ids = const [], bool url = false}) =>
      _inner.testProfiles(groupId: groupId, ids: ids, url: url);
  @override
  Future<List<NodeRow>> nodes() => _inner.nodes();
  @override
  Future<TaskResult> importNode(String text, {String pin = ''}) => _inner.importNode(text, pin: pin);
  @override
  Future<TaskResult> refreshNode(String id) => _inner.refreshNode(id);
  @override
  Future<void> deleteNode(String id) => _inner.deleteNode(id);
  @override
  Future<void> showOnNodeLan(String id, {required bool show}) => _inner.showOnNodeLan(id, show: show);
  @override
  Future<HomeNetworks> homeNetworks() => _inner.homeNetworks();
  @override
  Future<void> trustNetwork(HomeNetwork network) => _inner.trustNetwork(network);
  @override
  Future<void> forgetNetwork(String key) => _inner.forgetNetwork(key);
  @override
  Stream<NodeCheckStep> checkNode(String id) => _inner.checkNode(id);
  @override
  Future<NodeRulesInfo> nodeRules(String id) => _inner.nodeRules(id);
  @override
  Future<Map<String, Object?>> nodeAdmin(String id, String method, [Map<String, Object?> body = const {}]) =>
      _inner.nodeAdmin(id, method, body);
  @override
  Future<void> clearTraffic(int groupId) => _inner.clearTraffic(groupId);
  @override
  Future<void> checkNodeRules() => _inner.checkNodeRules();
  @override
  Future<List<RuleRow>> rules() => _inner.rules();
  @override
  Future<RuleRow> saveRule(RuleRow rule) => _inner.saveRule(rule);
  @override
  Future<void> deleteRules(List<int> ids) => _inner.deleteRules(ids);
  @override
  Future<void> moveRules(List<int> ids, {int before = 0}) => _inner.moveRules(ids, before: before);
  @override
  Future<PresetApplied> applyRussiaPreset({required String blockedName, required String directName}) =>
      _inner.applyRussiaPreset(blockedName: blockedName, directName: directName);
  @override
  Future<RuleSetStatus> ruleSets() => _inner.ruleSets();
  @override
  Future<TaskResult> updateRuleSets({List<String> items = const [], bool force = false}) =>
      _inner.updateRuleSets(items: items, force: force);
  @override
  Future<void> deleteGroup(int id) => _inner.deleteGroup(id);
  @override
  Future<int> selected() => _inner.selected();
  @override
  Future<void> select(int profileId) => _inner.select(profileId);
  @override
  Future<ImportPreview> recognize(String text) => _inner.recognize(text);
  @override
  Future<ImportPreview> recognizeFile(ImportFile file) => _inner.recognizeFile(file);
  @override
  Future<SavedProfile> profile(int id) => _inner.profile(id);
  @override
  Future<int> addProfile({required int groupId, required String type, required String beanJson}) =>
      _inner.addProfile(groupId: groupId, type: type, beanJson: beanJson);
  @override
  Future<void> saveProfile(int id, {required String type, required String beanJson}) =>
      _inner.saveProfile(id, type: type, beanJson: beanJson);
  @override
  Future<void> deleteProfiles(List<int> ids) => _inner.deleteProfiles(ids);
  @override
  Future<String> shareLink(int id) => _inner.shareLink(id);

  @override
  Future<String> exportConfig(int id) => _inner.exportConfig(id);
  @override
  Future<void> connect(int profileId, {ConnectMode? mode}) {
    note('connect $profileId');
    return _inner.connect(profileId, mode: mode);
  }

  @override
  Future<Map<String, Object>> settings() => _inner.settings();
  @override
  Future<Map<String, Object>> updateSettings(Map<String, Object> values) => _inner.updateSettings(values);

  @override
  Future<void> moveProfiles(List<int> ids, {required int groupId, int before = 0}) =>
      _inner.moveProfiles(ids, groupId: groupId, before: before);
  @override
  Future<void> setLocale(String locale) => _inner.setLocale(locale);
  @override
  Future<void> close() => _inner.close();
}

pb.Connection connection(String id, String destination, {String domain = '', int at = 0}) => pb.Connection(
  id: id,
  network: 'tcp',
  destination: destination,
  domain: domain,
  protocol: 'tls',
  rule: 'domain_suffix=example.com',
  outbound: 'proxy',
  outboundType: 'naive',
  createdAt: Int64(DateTime.utc(2026, 11, 17, 1, 0, at).millisecondsSinceEpoch),
  uplinkTotal: Int64(100),
  downlinkTotal: Int64(1000),
  processInfo: pb.ProcessInfo(processPath: r'C:\Program Files\Browser\browser.exe'),
);

void main() {
  late FakeDaemonServer server;
  late ConnectionController controller;

  setUp(() async {
    server = FakeDaemonServer()..onEvent = note;
    await server.serve();
    trace.clear();
    _clock
      ..reset()
      ..start();
    controller = ConnectionController(
      daemon: TracedDaemon(GrpcDaemon.dev(DevEndpoint.parse('127.0.0.1:${server.port}')!)),
      loadConfig: () async => '{}',
      retry: const Duration(milliseconds: 100),
      trafficInterval: const Duration(milliseconds: 50),
    )..attach();
    await until(() => controller.link == LinkPhase.ready, 'the daemon');
  });

  tearDown(() async {
    controller.dispose();
    await server.shutdown();
  });

  group('the log', () {
    test('what the daemon keeps, then each line; without the terminal colours; a clearing', () async {
      server.log(pb.LogLevel.INFO, '\x1b[36mINFO\x1b[0m[0000] sing-box started (0.23s)');
      final feed = LogFeed(controller);
      addTearDown(feed.dispose);
      expect(feed.lines, isEmpty);
      feed.open();
      await until(() => feed.lines.length == 1, 'the kept line');
      expect(feed.lines.single.text, 'INFO[0000] sing-box started (0.23s)');
      expect(feed.lines.single.level, LogSeverity.info);
      expect(feed.resets, 1);

      server.log(pb.LogLevel.ERROR, 'ERROR[0011] [\x1b[38;5;120m42\x1b[0m 5.0s] connection: download closed');
      await until(() => feed.lines.length == 2, 'the new line');
      expect(feed.lines.last.level, LogSeverity.error);
      expect(feed.lines.last.text, 'ERROR[0011] [42 5.0s] connection: download closed');

      await feed.clear();
      expect(server.logClears, 1);
      await until(() => feed.lines.isEmpty, 'the clearing');
      expect(feed.resets, 2);
      expect(feed.notice, LogNotice.none);
    });

    test('the reports nobody saved: shown, saved as the daemon packs them, then read', () async {
      final folder = await Directory.systemTemp.createTemp('niko-save-');
      addTearDown(() => folder.delete(recursive: true));
      server.crashes.add(desktop.CrashReportEntry(name: 'crash-1', crashedAt: Int64(1_800_000_000_000)));
      server.crashes.add(desktop.CrashReportEntry(name: 'crash-0', crashedAt: Int64(1_700_000_000_000), isRead: true));
      server.outOfMemory.add(desktop.OOMReportEntry(name: 'oom-1', recordedAt: Int64(1_800_000_100_000)));
      final feed = LogFeed(controller, saveTo: () => folder);
      addTearDown(feed.dispose);
      feed.open();
      await until(() => feed.unread.length == 2, 'the unread reports');
      // newest first; the one read before is not shown
      expect(feed.unread.map((r) => (r.kind, r.name)), [
        (ReportKind.outOfMemory, 'oom-1'),
        (ReportKind.crash, 'crash-1'),
      ]);

      await feed.saveReport(feed.unread.first);
      expect(feed.notice, LogNotice.saved, reason: feed.noticeDetail);
      expect(File(feed.noticeDetail).readAsStringSync(), 'PK memory oom-1');
      expect(feed.noticeDetail, endsWith('oom-1.zip'));
      // the core's log in it, its config never
      expect(server.exported, ['memory oom-1 with the log']);
      expect(feed.unread.map((r) => r.name), ['crash-1']);
      expect(server.outOfMemory.single.isRead, isTrue);

      // a second save of the same name does not replace the first
      await feed.saveReport(feed.unread.first);
      await feed.saveReport(ReportEntry(ReportKind.crash, 'crash-1', DateTime(2026)));
      expect(folder.listSync().map((f) => f.uri.pathSegments.last).toSet(), {
        'oom-1.zip',
        'crash-1.zip',
        'crash-1 (2).zip',
      });
    });

    test('the log saved as text; nowhere to save is said', () async {
      final folder = await Directory.systemTemp.createTemp('niko-save-');
      addTearDown(() => folder.delete(recursive: true));
      server.log(pb.LogLevel.INFO, 'INFO[0000] one');
      server.log(pb.LogLevel.WARN, 'WARN[0001] two');
      final feed = LogFeed(controller, saveTo: () => folder, now: () => DateTime(2026, 11, 17, 1, 2, 3));
      addTearDown(feed.dispose);
      feed.open();
      await until(() => feed.lines.length == 2, 'the lines');
      expect(feed.text, 'INFO[0000] one\nWARN[0001] two');
      await feed.saveLog();
      expect(feed.notice, LogNotice.saved, reason: feed.noticeDetail);
      expect(feed.noticeDetail, endsWith('niko-log-20261117-010203.txt'));
      final saved = utf8.decode(File(feed.noticeDetail).readAsBytesSync());
      expect(saved, startsWith('sing-box 1.14.0-fake\n${Platform.operatingSystem} '));
      expect(saved, endsWith('\n\nINFO[0000] one\nWARN[0001] two\n'));

      final homeless = LogFeed(controller, saveTo: () => null);
      addTearDown(homeless.dispose);
      await homeless.saveLog();
      expect(homeless.notice, LogNotice.saveFailed);
      expect(homeless.noticeDetail, isNotEmpty);
    });

    test('keeps the last lines only', () async {
      final feed = LogFeed(controller, capacity: 3);
      addTearDown(feed.dispose);
      feed.open();
      await until(() => feed.resets == 1, 'the first batch');
      for (var i = 1; i <= 5; i++) {
        server.log(pb.LogLevel.DEBUG, 'line $i');
      }
      await until(() => feed.lines.isNotEmpty && feed.lines.last.text == 'line 5', 'the last line');
      expect(feed.lines.map((line) => line.text), ['line 3', 'line 4', 'line 5']);
    });

    test('closed: not read; opened again: the daemon\'s lines once, not twice', () async {
      final feed = LogFeed(controller);
      addTearDown(feed.dispose);
      feed.open();
      server.log(pb.LogLevel.INFO, 'one');
      await until(() => feed.lines.length == 1, 'one');
      feed.close();
      server.log(pb.LogLevel.INFO, 'two');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(feed.lines.length, 1);
      feed.open();
      await until(() => feed.lines.length == 2, 'both');
      expect(feed.lines.map((line) => line.text), ['one', 'two']);
    });

    test('a daemon that went away and came back is read again', () async {
      final feed = LogFeed(controller);
      addTearDown(feed.dispose);
      feed.open();
      await until(() => feed.resets == 1, 'the first batch');
      final port = server.port;
      await server.shutdown();
      await until(() => controller.link == LinkPhase.lost, 'the loss');
      server = FakeDaemonServer();
      server.log(pb.LogLevel.WARN, 'after the restart');
      await server.serve(port);
      await until(() => feed.lines.isNotEmpty && feed.lines.last.text == 'after the restart', 'the new daemon\'s log');
    });
  });

  group('the NAT tool', () {
    test('not asked while the core is not running; running: the steps, the result in the core\'s numbers', () async {
      final tool = StunTool(controller);
      addTearDown(tool.dispose);
      var told = 0;
      tool.addListener(() => told++);
      expect(tool.available, isFalse);
      tool.run('stun.example.net:3478');
      expect(tool.running, isFalse);

      await controller.toggle();
      await until(() => tool.available, 'the core');
      expect(told, greaterThan(0), reason: 'the button follows the core');
      tool.run('  stun.example.net:3478 ');
      expect(tool.running, isTrue);
      await until(() => !tool.running, 'the result');
      expect(server.stunServers, ['stun.example.net:3478']);
      final result = tool.progress!;
      expect(result.isFinal, isTrue);
      expect((result.externalAddress, result.latencyMs), ('203.0.113.7:40312', 31));
      // the mapping keeps 1 reserved: its 2 and the filtering's 3 are not the same scale
      expect(
        (result.mapping, result.filtering),
        (NatBehaviour.endpointIndependent, NatBehaviour.addressAndPortDependent),
      );
      expect(result.natTypeSupported, isTrue);
      expect(tool.error, isEmpty);
      expect(trace, contains(endsWith('stun: 203.0.113.7:40312, final')));
      // the stream is let end by the daemon, not cancelled across its end: the link does not drop
      await until(() => trace.any((line) => line.endsWith('stun: done')), 'the stream\'s end');
      expect(controller.drops, 0);
    });

    test('a test that failed: the daemon\'s words, and it can run again', () async {
      final tool = StunTool(controller);
      addTearDown(tool.dispose);
      await controller.toggle();
      await until(() => tool.available, 'the core');
      server.stunSteps = [pb.STUNTestProgress(isFinal: true, error: 'no answer from stun.example.net:3478')];
      tool.run('stun.example.net:3478');
      await until(() => !tool.running, 'the failure');
      expect(tool.error, 'no answer from stun.example.net:3478');

      server.stunSteps = [pb.STUNTestProgress(isFinal: true, externalAddr: '203.0.113.7:40312', natMapping: 3)];
      tool.run('');
      await until(() => !tool.running, 'the second test');
      expect(server.stunServers, ['stun.example.net:3478', '']);
      expect(tool.error, isEmpty);
      expect(tool.progress!.mapping, NatBehaviour.addressDependent);
      expect(tool.progress!.natTypeSupported, isFalse);
    });
  });

  group('Ping and Trace', () {
    // the daemon answers NikoService now; the window's link was made before and runs the core by its config
    setUp(() => server.niko = true);

    Future<void> coreRuns(PingTool tool) async {
      await controller.toggle();
      await until(() => tool.available, 'the core');
    }

    nk.PingReply probe(int seq, nk.PingProbe_Outcome outcome, {String from = '', int rttUs = 0}) => nk.PingReply(
      probe: nk.PingProbe(seq: seq, outcome: outcome, from: from, rttUs: Int64(rttUs)),
    );

    test(
      'Ping: not asked with no core; then the start, each probe as it comes, the summary; the call is let end',
      () async {
        final tool = PingTool(controller);
        addTearDown(tool.dispose);
        tool.start('example.com');
        expect(tool.running, isFalse);
        expect(server.pings, isEmpty);
        await coreRuns(tool);
        tool.start(' example.com ', countText: '3');
        expect(tool.running, isTrue);
        await until(() => server.pings.length == 1, 'the call');
        final run = server.pings.single;
        expect((run.request.host, run.request.count), ('example.com', 3));

        run.say(
          nk.PingReply(
            start: nk.PingStart(address: '198.51.100.7', outbound: 'proxy', outboundType: 'naive', size: 56, ttl: 64),
          ),
        );
        await until(() => tool.started != null, 'the start');
        expect(
          (tool.started!.address, tool.started!.outboundType, tool.started!.size, tool.started!.ttl),
          ('198.51.100.7', 'naive', 56, 64),
        );
        run.say(probe(1, nk.PingProbe_Outcome.REPLY, from: '198.51.100.7', rttUs: 23400));
        await until(() => tool.answers.length == 1, 'the first reply');
        expect(tool.running, isTrue, reason: 'one at a time, as they come');
        expect((tool.answers.single.seq, tool.answers.single.rttUs), (1, 23400));
        run.say(probe(2, nk.PingProbe_Outcome.TIMEOUT));
        run.say(probe(3, nk.PingProbe_Outcome.TIME_EXCEEDED, from: '192.0.2.1'));
        await until(() => tool.answers.length == 3, 'the others');
        expect(tool.answers.map((a) => a.outcome), [EchoOutcome.reply, EchoOutcome.timeout, EchoOutcome.timeExceeded]);
        run.say(
          nk.PingReply(
            summary: nk.PingSummary(
              sent: 3,
              received: 1,
              errors: 1,
              rttMinUs: Int64(23400),
              rttAvgUs: Int64(23400),
              rttMaxUs: Int64(23400),
            ),
          ),
        );
        await until(() => !tool.running, 'the summary');
        expect((tool.summary!.sent, tool.summary!.received, tool.summary!.errors), (3, 1, 1));
        await run.end();
        await until(() => trace.any((line) => line.endsWith('ping: done')), 'the stream\'s end');
        expect(run.cancelled, isFalse);
        expect(controller.drops, 0);
      },
    );

    test('Ping: Stop cancels the call, which the daemon sees closed; what came stays', () async {
      final tool = PingTool(controller);
      addTearDown(tool.dispose);
      await coreRuns(tool);
      tool.start('example.com');
      await until(() => server.pings.length == 1, 'the call');
      final run = server.pings.single;
      run.say(nk.PingReply(start: nk.PingStart(address: '198.51.100.7')));
      run.say(probe(1, nk.PingProbe_Outcome.REPLY, from: '198.51.100.7', rttUs: 20000));
      await until(() => tool.answers.length == 1, 'the reply');
      tool.stop();
      expect(tool.running, isFalse);
      expect(tool.cancelled, isTrue);
      await until(() => run.cancelled, 'the daemon\'s side closed');
      expect((tool.summary!.sent, tool.summary!.received), (1, 1));
      // the link is not dropped by it
      tool.start('example.com');
      await until(() => server.pings.length == 2, 'a second call');
      expect(controller.drops, 0);
    });

    test('Ping: the core stopped during the run: nothing of it shown, the daemon\'s late ABORTED not read', () async {
      final tool = PingTool(controller);
      addTearDown(tool.dispose);
      await coreRuns(tool);
      tool.start('example.com');
      await until(() => server.pings.length == 1, 'the call');
      final run = server.pings.single;
      run.say(nk.PingReply(start: nk.PingStart(address: '198.51.100.7')));
      await until(() => tool.started != null, 'the start');
      await controller.toggle();
      await until(() => !tool.available, 'the core down');
      expect(tool.stopped, isTrue);
      expect(tool.started, isNull);
      run.fail(GrpcError.aborted('the core stopped during the ping'));
      // the call ends with the daemon's ABORTED, which arrives and is not read
      await until(() => trace.any((line) => line.endsWith('ping: error the core stopped during the ping')), 'the end');
      expect(tool.failure, isNull);
    });

    for (final (code, sentence) in [
      (StatusCode.invalidArgument, 'Niko sends no probes to 192.0.2.1 through the raycontrol node'),
      (StatusCode.failedPrecondition, 'no ICMP through this profile'),
      (StatusCode.notFound, 'example.org: the core\'s DNS has no address for it'),
      (StatusCode.deadlineExceeded, 'example.org: the core\'s DNS did not answer'),
      (StatusCode.aborted, 'a trace runs already'),
      (StatusCode.permissionDenied, 'the service is owned by another user'),
    ]) {
      test(
        'a refusal with ${StatusCode.name(code)} reaches the tool with its code and the daemon\'s sentence',
        () async {
          final ping = PingTool(controller);
          final traceTool = TraceTool(controller);
          addTearDown(ping.dispose);
          addTearDown(traceTool.dispose);
          await coreRuns(ping);
          server.echoRefusal = GrpcError.custom(code, sentence);
          ping.start('192.0.2.1');
          traceTool.run('192.0.2.1');
          await until(() => !ping.running && !traceTool.running, 'the refusals');
          for (final tool in <EchoTool>[ping, traceTool]) {
            expect((tool.failure!.code, tool.failure!.message), (code, sentence));
          }
          expect(server.pings, isEmpty);
          expect(server.traces, isEmpty);
          // refused, so not running: it can be asked again
          server.echoRefusal = null;
          ping.start('192.0.2.1');
          await until(() => server.pings.length == 1, 'the call again');
          expect(ping.failure, isNull);
        },
      );
    }

    test('Ping with no core on the daemon\'s side is refused FAILED_PRECONDITION, as the daemon says it', () async {
      final tool = PingTool(controller);
      addTearDown(tool.dispose);
      await coreRuns(tool);
      // the window believes the core runs; the daemon's is down (a stop it has not told yet)
      server.coreDown();
      tool.start('example.com');
      await until(() => !tool.running, 'the refusal');
      expect(tool.failure!.code, StatusCode.failedPrecondition);
    });

    test('Trace: the start with its node, probes as they come, the daemon\'s table at the end', () async {
      final tool = TraceTool(controller);
      addTearDown(tool.dispose);
      await controller.toggle();
      await until(() => tool.available, 'the core');
      tool.run('example.com');
      await until(() => server.traces.length == 1, 'the call');
      final run = server.traces.single;
      expect(run.request.host, 'example.com');
      run.say(
        nk.TraceReply(
          start: nk.TraceStart(
            address: '203.0.113.20',
            outbound: 'proxy',
            outboundType: 'naive',
            size: 56,
            maxHops: 30,
            cycles: 10,
            node: nk.TraceStart_Node.NODE_SENDS,
          ),
        ),
      );
      await until(() => tool.started != null, 'the start');
      expect(tool.started!.node, TraceNode.sends);
      run.say(
        nk.TraceReply(
          probe: nk.TraceProbe(
            hop: 1,
            cycle: 1,
            outcome: nk.PingProbe_Outcome.TIME_EXCEEDED,
            from: '198.51.100.11',
            rttUs: Int64(46000),
          ),
        ),
      );
      await until(() => tool.hops.isNotEmpty, 'the first row');
      expect(
        (tool.hops.single.hop, tool.hops.single.routers.single.address, tool.hops.single.answered),
        (1, '198.51.100.11', 1),
      );
      run.say(
        nk.TraceReply(
          probe: nk.TraceProbe(
            hop: 1,
            cycle: 2,
            outcome: nk.PingProbe_Outcome.TIME_EXCEEDED,
            from: '198.51.100.11',
            rttUs: Int64(48000),
          ),
        ),
      );
      await until(() => tool.hops.single.sent == 2, 'the same row, updated');
      expect((tool.hops.single.lastUs, tool.hops.single.avgUs, tool.hops.single.bestUs), (48000, 47000, 46000));
      run.say(
        nk.TraceReply(
          summary: nk.TraceSummary(
            hops: [
              nk.TraceHop(
                hop: 1,
                routers: [
                  nk.TraceRouter(address: '198.51.100.11', answers: 2, outcome: nk.PingProbe_Outcome.TIME_EXCEEDED),
                ],
                sent: 2,
                answered: 2,
                lastUs: Int64(48000),
                avgUs: Int64(47000),
                bestUs: Int64(46000),
                worstUs: Int64(48000),
              ),
            ],
            end: nk.TraceSummary_End.END_NONE,
            sent: 3,
          ),
        ),
      );
      await until(() => !tool.running, 'the table');
      expect(tool.complete, isTrue);
      expect((tool.hops.length, tool.end), (1, TraceEnd.none));
      await run.end();
      expect(run.cancelled, isFalse);
    });

    test('Trace: Stop cancels the call', () async {
      final tool = TraceTool(controller);
      addTearDown(tool.dispose);
      await controller.toggle();
      await until(() => tool.available, 'the core');
      tool.run('example.com');
      await until(() => server.traces.length == 1, 'the call');
      tool.stop();
      await until(() => server.traces.single.cancelled, 'the daemon\'s side closed');
      expect(tool.cancelled, isTrue);
      expect(controller.drops, 0);
    });
  });

  group('the connections', () {
    test('nothing is asked while the core is not running', () async {
      final feed = ConnectionsFeed(controller, interval: const Duration(milliseconds: 50));
      addTearDown(feed.dispose);
      feed.show();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(feed.open, isEmpty);
      expect(feed.error, isEmpty);
    });

    test('the open ones, then what opens, moves bytes and closes; closing one and all', () async {
      server.connections['a'] = connection('a', '93.184.216.34:443', domain: 'www.example.com', at: 1);
      final feed = ConnectionsFeed(controller, interval: const Duration(milliseconds: 50));
      addTearDown(feed.dispose);
      feed.show();
      await controller.toggle();
      await until(() => feed.open.length == 1, 'the open connection');
      final first = feed.open.single;
      expect(first.destination, '93.184.216.34:443');
      expect(first.domain, 'www.example.com');
      expect(first.process, r'C:\Program Files\Browser\browser.exe');
      expect((first.network, first.protocol, first.outbound, first.outboundType), ('tcp', 'tls', 'proxy', 'naive'));
      expect((first.up, first.down), (100, 1000));
      expect(first.createdAt.toUtc(), DateTime.utc(2026, 11, 17, 1, 0, 1));

      server.open(connection('b', '10.0.0.7:22', at: 2));
      await until(() => feed.open.length == 2, 'the new connection');
      // newest first
      expect(feed.open.map((c) => c.id), ['b', 'a']);

      server.move('a', 50, 4000);
      await until(() => feed.open.last.down == 5000, 'the bytes');
      expect(feed.open.last.up, 150);
      // a change of a connection this does not know is nothing
      server.move('nobody', 1, 1);

      await feed.close('b');
      expect(server.closed, ['b']);
      await until(() => feed.open.length == 1, 'the closing');
      expect(feed.open.single.id, 'a');

      await feed.closeAll();
      expect(server.closedAll, 1);
      await until(() => feed.open.isEmpty, 'all closed');
    });

    test('the core stopped: the list is empty; started again: read again', () async {
      server.connections['a'] = connection('a', '93.184.216.34:443');
      final feed = ConnectionsFeed(controller, interval: const Duration(milliseconds: 50));
      addTearDown(feed.dispose);
      feed.show();
      await controller.toggle();
      await until(() => feed.open.length == 1, 'the open connection');
      await controller.toggle();
      await until(() => controller.service.phase == ServicePhase.idle, 'the core down');
      await until(() => feed.open.isEmpty, 'the empty list');
      // On Windows the gRPC package of the fake daemon and of the window can close the whole connection when the feed
      // lets go of the stream as the daemon ends it; retry toggle until the second start lands on the server
      server.connections['c'] = connection('c', '10.0.0.9:80');
      await until(() {
        if (server.configs.length < 2 && controller.link == LinkPhase.ready && !controller.busy) {
          unawaited(controller.toggle());
        }
        return server.configs.length == 2;
      }, 'the second start');
      await until(() => feed.open.length == 2, 'the connections of the new run');
    });

    test('hidden: forgotten and not read', () async {
      server.connections['a'] = connection('a', '93.184.216.34:443');
      final feed = ConnectionsFeed(controller, interval: const Duration(milliseconds: 50));
      addTearDown(feed.dispose);
      feed.show();
      await controller.toggle();
      await until(() => feed.open.length == 1, 'the open connection');
      feed.hide();
      expect(feed.open, isEmpty);
      server.open(connection('b', '10.0.0.7:22'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(feed.open, isEmpty);
    });
  });

  group('the profile editor\'s calls (D-PROFILE-01)', () {
    test('a stored profile\'s bean read and saved where it is; a new one into its group, id 0 on the wire', () async {
      server.profiles[7] = nikopb.Profile(
        id: Int64(7),
        groupId: Int64(3),
        type: 'trojan',
        beanJson: '{"serverAddress":"192.0.2.7","password":"test-password"}',
      );
      final feed = ProfilesFeed(controller);
      addTearDown(feed.dispose);
      final saved = await feed.open(7);
      expect(saved?.row.type, 'trojan');
      expect(saved?.beanJson, contains('test-password'));
      await feed.save(id: 7, type: 'trojan', beanJson: '{"serverAddress":"192.0.2.8","password":"test-password"}');
      await feed.save(id: 0, groupId: 3, type: 'socks', beanJson: '{"serverAddress":"192.0.2.9"}');
      expect(server.saves.map((p) => (p.id.toInt(), p.groupId.toInt(), p.type, p.beanJson)), [
        (7, 0, 'trojan', '{"serverAddress":"192.0.2.8","password":"test-password"}'),
        (0, 3, 'socks', '{"serverAddress":"192.0.2.9"}'),
      ]);
      expect(server.profiles[7]!.groupId.toInt(), 3, reason: 'a stored profile stays in its group');
    });

    test('a refusal comes with its code and the daemon\'s words; a profile not read says why', () async {
      server.saveRefusal = GrpcError.invalidArgument('the bean of type "vmess": json: unknown field "uuidd"');
      final feed = ProfilesFeed(controller);
      addTearDown(feed.dispose);
      await expectLater(
        feed.save(id: 0, type: 'vmess', beanJson: '{"uuidd":""}'),
        throwsA(
          isA<GrpcError>()
              .having((e) => e.code, 'code', StatusCode.invalidArgument)
              .having((e) => e.message, 'message', contains('unknown field "uuidd"')),
        ),
      );
      expect(await feed.open(9), isNull);
      expect(feed.error, 'no such profile');
    });
  });

  group('the rule-sets (D-RULES-03)', () {
    nikopb.RuleSet list(String item, {bool waiting = false, bool pending = false, bool downloaded = false}) =>
        nikopb.RuleSet(
          item: item,
          url: item.substring(item.indexOf(':') + 1),
          fetchable: true,
          enabled: true,
          downloaded: downloaded,
          size: Int64(downloaded ? 812000 : 0),
          updated: Int64(downloaded ? 1790000000 : 0),
          kinds: downloaded ? 1 : 0,
          pending: pending,
          waiting: waiting,
        );

    Future<RulesFeed> shown() async {
      final feed = RulesFeed(controller);
      addTearDown(feed.dispose);
      feed.show();
      await until(() => feed.loaded, 'the lists read');
      return feed;
    }

    test('what the daemon says of a list: its form, and what waits and what is pending', () async {
      server.ruleSets.addAll([
        list('srs:https://lists.example.com/a.srs', downloaded: true, pending: true),
        list('rule-set:https://lists.example.com/b.srs', waiting: true),
        list('srs:https://lists.example.com/c.srs', downloaded: true),
      ]);
      final feed = await shown();
      final sets = feed.ruleSets.ruleSets;
      expect(sets.map((r) => r.item), [
        'srs:https://lists.example.com/a.srs',
        'rule-set:https://lists.example.com/b.srs',
        'srs:https://lists.example.com/c.srs',
      ]);
      expect(sets.map((r) => (r.pending, r.waiting, r.downloaded)), [
        (true, false, true),
        (false, true, false),
        (false, false, true),
      ]);
      expect(sets[1].url, 'https://lists.example.com/b.srs');
    });

    test('no core runs: the update is not asked, the lists wait for a connection', () async {
      server.ruleSets.add(list('srs:https://lists.example.com/a.srs', waiting: true));
      final feed = await shown();
      expect(feed.coreRuns, isFalse);
      expect(feed.canUpdate, isFalse);
      await feed.updateAll();
      expect(
        server.ruleSetsAsked,
        0,
        reason: 'the daemon refuses it before anything is asked: the window does not ask',
      );
      expect(feed.noticeKind, RuleSetsNotice.waits);
      expect(feed.noticeFailed, isFalse);
    });

    test('a core runs: the update is asked, forced; the daemon\'s line is the notice', () async {
      server.ruleSets.add(list('rule-set:https://lists.example.com/a.srs'));
      final feed = await shown();
      server.push(pb.ServiceStatus_Type.STARTED);
      await until(() => feed.coreRuns, 'the core');
      expect(feed.canUpdate, isTrue);
      await feed.updateAll();
      expect(server.ruleSetRequests.single.force, isTrue);
      expect(server.ruleSetRequests.single.items, isEmpty);
      expect(feed.noticeKind, RuleSetsNotice.done);
      expect(feed.notice, 'rule-sets: 0 fetched');
    });

    test('a list the running core was started without has come: the core is started again with it', () async {
      server.connection = nikopb.Connection(running: true, profileId: Int64(7), name: 'p', mode: 'vpn');
      server.push(pb.ServiceStatus_Type.STARTED);
      server.niko = true;
      server.ruleSets.add(list('srs:https://lists.example.com/a.srs'));
      final link = ConnectionController(
        daemon: GrpcDaemon.dev(DevEndpoint.parse('127.0.0.1:${server.port}')!),
        loadConfig: null,
      )..attach();
      addTearDown(link.dispose);
      await until(() => link.connection?.named == true, 'the connection');
      final feed = RulesFeed(link);
      addTearDown(feed.dispose);
      feed.show();
      await until(() => feed.loaded && feed.coreRuns, 'the lists and the core');
      final before = server.connects.length;
      server.ruleSets[0] = list('srs:https://lists.example.com/a.srs', downloaded: true);
      await feed.updateAll();
      server.storeChanged(nikopb.Change_Kind.RULE_SETS);
      await until(() => server.connects.length > before, 'the start with the list');
      expect(server.connects.last.profileId, Int64(7));
      // it is no news the second time
      server.storeChanged(nikopb.Change_Kind.RULE_SETS);
      await Future<void>.delayed(ConnectionController.settle * 1.5);
      expect(server.connects, hasLength(before + 1));
    });

    test('a refusal that still arrives is the lists waiting, not a failure; a running update is said', () async {
      server.ruleSets.add(list('srs:https://lists.example.com/a.srs', waiting: true));
      final feed = await shown();
      server.push(pb.ServiceStatus_Type.STARTED);
      await until(() => feed.coreRuns, 'the core');
      // the daemon's: the running core is another user's, or it stopped between the status and the call
      server.ruleSetsRefusal = GrpcError.failedPrecondition(
        'the service\'s VPN is another user\'s: your rule-sets are downloaded once you connect',
      );
      await feed.updateAll();
      expect(server.ruleSetsAsked, 1);
      expect(feed.noticeKind, RuleSetsNotice.waits);
      expect(feed.noticeFailed, isFalse);

      server.ruleSetsRefusal = GrpcError.aborted('an update of the rule-sets runs already');
      await feed.updateAll();
      expect(feed.noticeKind, RuleSetsNotice.running);

      // a task that ends with FAILED_PRECONDITION: the core stopped during it, and the lists not fetched wait
      server
        ..ruleSetsRefusal = null
        ..ruleSetsResult = nikopb.TaskProgress(
          done: true,
          code: StatusCode.failedPrecondition,
          error: 'rule-sets are downloaded through the connection: they wait until you connect',
          line: 'rule-sets: 1 fetched, 2 wait for a connection',
        );
      await feed.updateAll();
      expect(feed.noticeKind, RuleSetsNotice.waits);

      // a list that failed is a failure, in the daemon's words
      server.ruleSetsResult = nikopb.TaskProgress(
        done: true,
        code: StatusCode.unavailable,
        error: 'lists.example.com: no answer',
      );
      await feed.updateAll();
      expect(feed.noticeKind, RuleSetsNotice.failed);
      expect(feed.notice, 'lists.example.com: no answer');
    });

    test('the core starts or stops: the lists are read again, with what waits', () async {
      server.ruleSets.add(list('srs:https://lists.example.com/a.srs', waiting: true));
      final feed = await shown();
      expect(feed.ruleSets.ruleSets.single.waiting, isTrue);
      // the daemon fetches the list through the core that started, and says nothing of RULE_SETS here
      server.ruleSets
        ..clear()
        ..add(list('srs:https://lists.example.com/a.srs', downloaded: true));
      server.push(pb.ServiceStatus_Type.STARTED);
      await until(() => !feed.ruleSets.ruleSets.single.waiting, 'the list read again');
      expect(feed.ruleSets.ruleSets.single.downloaded, isTrue);
      expect(feed.coreRuns, isTrue);

      server.ruleSets
        ..clear()
        ..add(list('srs:https://lists.example.com/a.srs', waiting: true));
      server.push(pb.ServiceStatus_Type.IDLE);
      await until(() => feed.ruleSets.ruleSets.single.waiting, 'the list read again at the stop');
      expect(feed.coreRuns, isFalse);
    });
  });
}
