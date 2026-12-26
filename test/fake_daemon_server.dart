import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:grpc/grpc.dart';
import 'package:niko_desktop/gen/daemon/managed_service.pbgrpc.dart';
import 'package:niko_desktop/gen/daemon/started_service.pbgrpc.dart';
import 'package:niko_desktop/gen/experimental/boxdd/desktop_service.pbgrpc.dart';
import 'package:niko_desktop/gen/niko/v1/niko_service.pbgrpc.dart' as nk;
import 'package:protobuf/well_known_types/google/protobuf/empty.pb.dart';

/// A daemon for tests: the three services over gRPC on 127.0.0.1, answering the calls the window makes as boxdd
/// does (the first status at once, then every change; the traffic every interval) and refusing the rest.
class FakeDaemonServer {
  ServiceStatus_Type _phase = ServiceStatus_Type.IDLE;
  String _error = '';
  final _changes = StreamController<void>.broadcast();

  /// The configs the window started, and how many times it stopped.
  final configs = <String>[];
  int stops = 0;

  /// Set: StartService fails with these words, as for a config the core refuses.
  String? startError;

  /// Whose the service is; a new installation's is nobody's.
  DaemonOwnership ownership = DaemonOwnership.DAEMON_OWNERSHIP_AVAILABLE;

  /// Set: NikoService answers GetInfo (API 15, with Info.connection) and Connect, as nikod 1.69.4 does; otherwise
  /// UNIMPLEMENTED, as boxdd's own daemon.
  bool niko = false;

  /// What GetInfo says the core runs (Info.connection); null: it says nothing, as a daemon before 1.69.2.
  nk.Connection? connection = nk.Connection(running: false);

  /// The Connects the window made, and the deadline each came with.
  final connects = <nk.ConnectRequest>[];
  final connectDeadlines = <Duration?>[];

  /// The deadlines of the stops that came while a Connect was on its way.
  final stopDeadlines = <Duration?>[];

  /// What NodeAdminCall answers; null: UNIMPLEMENTED.
  Future<nk.NodeAdminReply> Function(nk.NodeAdminRequest request)? onNodeAdmin;

  /// What a Connect does, and says: sets the core's state and [connection] as the daemon's start leaves them and
  /// returns, or throws the error the daemon would answer with. Null: connects the profile (the selected one, id 7).
  Future<void> Function(nk.ConnectRequest request)? onConnect;

  /// Set while a Connect is on its way: the daemon's lifecycle lock, which a stop waits for.
  Completer<void>? _lifecycle;

  /// The reports the daemon kept: crashes and memory run out, with their archives' bytes.
  final crashes = <CrashReportEntry>[];
  final outOfMemory = <OOMReportEntry>[];
  final exported = <String>[];

  /// The log the daemon keeps, and what it tells its readers: a batch of lines, or null for a clearing.
  final savedLog = <Log_Message>[];
  final _logChanges = StreamController<Log?>.broadcast();
  int logClears = 0;

  /// The connections of the running core, and their changes for the readers.
  final connections = <String, Connection>{};
  final _connectionChanges = StreamController<ConnectionEvents>.broadcast();
  final closed = <String>[];
  int closedAll = 0;

  /// The STUN servers the window tested, and the steps the daemon answers each test with (the core's numbers: the
  /// mapping keeps 1 reserved); a failed test is a final step with its error.
  final stunServers = <String>[];
  List<STUNTestProgress> stunSteps = [
    STUNTestProgress(phase: 0, externalAddr: '203.0.113.7:40312', latencyMs: 31),
    STUNTestProgress(
      phase: 3,
      externalAddr: '203.0.113.7:40312',
      latencyMs: 31,
      natMapping: 2,
      natFiltering: 3,
      natTypeSupported: true,
      isFinal: true,
    ),
  ];

  /// The Pings and Traces the window asked, each with the stream the test says its messages on: a run of the
  /// daemon, which the test ends (or fails) when the daemon would. A call the window ended by cancelling is
  /// [FakeEchoRun.cancelled].
  final pings = <FakeEchoRun<nk.PingRequest, nk.PingReply>>[];
  final traces = <FakeEchoRun<nk.TraceRequest, nk.TraceReply>>[];

  /// Set: Ping and Trace are refused at once with this status, as for a target the daemon does not probe, a profile
  /// with no ICMP, another user's core or a trace that runs already; the run is not recorded.
  GrpcError? echoRefusal;

  /// The core is down on the daemon's side, as a stop the window has not been told yet.
  void coreDown() => _phase = ServiceStatus_Type.IDLE;

  void log(LogLevel level, String message) {
    final line = Log_Message(level: level, message: message);
    savedLog.add(line);
    _logChanges.add(Log(messages: [line]));
  }

  void open(Connection connection) {
    connections[connection.id] = connection;
    _connectionChanges.add(ConnectionEvents(events: [
      ConnectionEvent(type: ConnectionEventType.CONNECTION_EVENT_NEW, id: connection.id, connection: connection),
    ]));
  }

  void move(String id, int up, int down) => _connectionChanges.add(ConnectionEvents(events: [
        ConnectionEvent(
          type: ConnectionEventType.CONNECTION_EVENT_UPDATE,
          id: id,
          uplinkDelta: Int64(up),
          downlinkDelta: Int64(down),
        ),
      ]));

  void drop(String id) {
    if (connections.remove(id) == null) return;
    _connectionChanges.add(ConnectionEvents(events: [
      ConnectionEvent(type: ConnectionEventType.CONNECTION_EVENT_CLOSED, id: id),
    ]));
  }

  /// NikoService's rule-sets (ListRuleSets, UpdateRuleSets, Watch): the lists the daemon says, the requests it was
  /// asked, and what an update answers: refused with [ruleSetsRefusal] before anything is asked (as with no core
  /// running: FAILED_PRECONDITION), else the task's result [ruleSetsResult] (a done one with a line, or its code).
  final ruleSets = <nk.RuleSet>[];
  final ruleSetRequests = <nk.RuleSetRequest>[];
  GrpcError? ruleSetsRefusal;
  nk.TaskProgress? ruleSetsResult;
  int ruleSetsAsked = 0;
  final _storeChanges = StreamController<nk.Change>.broadcast();

  /// NikoService's profiles as GetProfile and SaveProfile see them: the stored ones by id, each save the window made,
  /// and where set the refusal SaveProfile answers with (nikod's strict reading of a bean: INVALID_ARGUMENT).
  final profiles = <int, nk.Profile>{};
  final saves = <nk.Profile>[];
  GrpcError? saveRefusal;

  /// NikoService's groups as ListGroups and SaveGroup see them: the stored ones, and each save the window made.
  final groups = <nk.Group>[];
  final groupSaves = <nk.Group>[];

  /// The store says RULE_SETS (or another kind) changed, to the windows watching it.
  void storeChanged(nk.Change_Kind kind) => _storeChanges.add(nk.Change(kind: kind));

  final startedAt = DateTime.utc(2026, 11, 16, 20, 0, 0);

  // a Ping or a Trace of the window: refused as the daemon does where it may not run, else a run to say messages on
  FakeEchoRun<Request, Reply> _echoRun<Request, Reply>(Request request, List<FakeEchoRun<Request, Reply>> runs) {
    if (!niko) throw GrpcError.unimplemented();
    final refusal = echoRefusal;
    if (refusal != null) throw refusal;
    if (_phase != ServiceStatus_Type.STARTED) throw GrpcError.failedPrecondition('the core does not run');
    final run = FakeEchoRun<Request, Reply>(request);
    runs.add(run);
    return run;
  }

  Server? _server;
  bool _closing = false;
  int _open = 0;
  int port = 0;

  /// How many times the package's own late-data error was put down; see [serve].
  int lateData = 0;

  /// The server runs in a zone of its own for one error of package:grpc (5.2.0): each connection has a sink that
  /// its handlers tell of every frame they read, and the package closes it as soon as the connection takes no new
  /// streams (a GOAWAY from the client, a closed socket), while a call's frames read before may still be on their way
  /// to their handler, so ServerHandler adds to the closed sink and the StateError lands in the zone the server was
  /// started in: the test's, failing it. The window's channel does just that when it shuts down or gives up a
  /// connection in the middle of a call (a test's tearDown during a relink; seen on Windows). That call is left
  /// unanswered, as the link it was for is let go already. Only that error is put down: a StateError "Cannot add
  /// event after closing" thrown from package:grpc/src/server/handler.dart; anything else goes on to the test.
  Future<void> serve([int onPort = 0]) {
    final served = Completer<void>();
    Zone.current.fork(specification: ZoneSpecification(handleUncaughtError: (self, parent, zone, error, stack) {
      if (_lateData(error, stack)) {
        lateData++;
        return;
      }
      parent.handleUncaughtError(zone, error, stack);
    })).run(() {
      final server = Server.create(services: [_Desktop(this), _Started(this), _Managed(this), _Niko(this)]);
      server.serve(address: '127.0.0.1', port: onPort).then((_) {
        _server = server;
        port = server.port!;
        served.complete();
      }, onError: served.completeError);
    });
    // the completer is the test's: the server's zone is an error zone of its own, its futures' errors never cross
    return served.future;
  }

  static bool _lateData(Object error, StackTrace stack) {
    if (error is! StateError || error.message != 'Cannot add event after closing') return false;
    // the frames where it was thrown: the first trace of a chain, before the async gaps the test's zone records
    final thrown = stack.toString().split('===== asynchronous gap').first;
    return thrown.contains('package:grpc/src/server/handler.dart');
  }

  /// The daemon gone. Its streams end first and their ends reach the clients: the package's Server.shutdown cuts
  /// the handlers of open streams without a word to the client and then waits for those streams forever.
  Future<void> shutdown() async {
    _closing = true;
    if (!_changes.isClosed) await _changes.close();
    if (!_storeChanges.isClosed) await _storeChanges.close();
    if (!_logChanges.isClosed) await _logChanges.close();
    if (!_connectionChanges.isClosed) await _connectionChanges.close();
    while (_open > 0) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await _server?.shutdown();
    _server = null;
  }

  /// Set: the status stream is refused at once, as an older daemon or a refusal would.
  bool refuseStatus = false;
  int statusAsked = 0;

  /// What the server saw, for a test's trace.
  void Function(String what) onEvent = (_) {};

  void push(ServiceStatus_Type phase, [String error = '']) {
    onEvent('server: ${phase.name}');
    _phase = phase;
    _error = error;
    if (!_changes.isClosed) _changes.add(null);
  }

  ServiceStatus get _status => ServiceStatus(status: _phase, errorMessage: _error);
}

class _Desktop extends DesktopServiceBase {
  _Desktop(this.daemon);

  final FakeDaemonServer daemon;

  @override
  Future<DaemonInfo> getDaemonInfo(ServiceCall call, Empty request) async =>
      DaemonInfo(version: '1.14.0-fake', ownership: daemon.ownership);

  @override
  Future<Empty> claimService(ServiceCall call, Empty request) async {
    if (daemon.ownership == DaemonOwnership.DAEMON_OWNERSHIP_OTHER) {
      throw GrpcError.aborted('the service was claimed by another user');
    }
    daemon.ownership = DaemonOwnership.DAEMON_OWNERSHIP_CALLER;
    return Empty();
  }

  @override
  Future<Empty> takeOverService(ServiceCall call, Empty request) async {
    daemon.ownership = DaemonOwnership.DAEMON_OWNERSHIP_CALLER;
    return Empty();
  }

  @override
  Future<CrashReportList> listCrashReports(ServiceCall call, Empty request) async =>
      CrashReportList(reports: daemon.crashes);

  @override
  Future<OOMReportList> listOOMReports(ServiceCall call, Empty request) async =>
      OOMReportList(reports: daemon.outOfMemory);

  // as boxdd: a zip named after the report; the config only when asked for, never here
  @override
  Future<CrashReportArchive> exportCrashReport(ServiceCall call, CrashReportExportRequest request) async {
    if (request.withConfiguration) throw GrpcError.invalidArgument('the window never asks for the config');
    daemon.exported.add('crash ${request.name}${request.withLog ? ' with the log' : ''}');
    return CrashReportArchive(fileName: '${request.name}.zip', data: 'PK crash ${request.name}'.codeUnits);
  }

  @override
  Future<CrashReportArchive> exportOOMReport(ServiceCall call, OOMReportExportRequest request) async {
    if (request.withConfiguration) throw GrpcError.invalidArgument('the window never asks for the config');
    daemon.exported.add('memory ${request.name}${request.withLog ? ' with the log' : ''}');
    return CrashReportArchive(fileName: '${request.name}.zip', data: 'PK memory ${request.name}'.codeUnits);
  }

  @override
  Future<Empty> markCrashReportRead(ServiceCall call, CrashReportRequest request) async {
    for (final report in daemon.crashes) {
      if (report.name == request.name) report.isRead = true;
    }
    return Empty();
  }

  @override
  Future<Empty> markOOMReportRead(ServiceCall call, OOMReportRequest request) async {
    for (final report in daemon.outOfMemory) {
      if (report.name == request.name) report.isRead = true;
    }
    return Empty();
  }

  @override
  Future<Empty> startService(ServiceCall call, StartServiceRequest request) async {
    final error = daemon.startError;
    if (error != null) throw GrpcError.unknown(error);
    daemon.configs.add(request.configContent);
    daemon.push(ServiceStatus_Type.STARTING);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    daemon.push(ServiceStatus_Type.STARTED);
    return Empty();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw GrpcError.unimplemented();
}

class _Started extends StartedServiceBase {
  _Started(this.daemon);

  final FakeDaemonServer daemon;

  @override
  Stream<ServiceStatus> subscribeServiceStatus(ServiceCall call, Empty request) async* {
    daemon.statusAsked++;
    // as the daemon's authorizer (server.go, authorizeOwnerLocked): a new installation's service has no owner yet
    if (daemon.ownership == DaemonOwnership.DAEMON_OWNERSHIP_AVAILABLE) {
      throw GrpcError.permissionDenied('the service has no owner');
    }
    if (daemon.ownership == DaemonOwnership.DAEMON_OWNERSHIP_OTHER) {
      throw GrpcError.permissionDenied('the service is owned by another user');
    }
    if (daemon.refuseStatus) throw GrpcError.unimplemented('no status here');
    daemon._open++;
    try {
      yield daemon._status;
      await for (final _ in daemon._changes.stream) {
        yield daemon._status;
      }
    } finally {
      daemon._open--;
    }
  }

  @override
  Stream<Status> subscribeStatus(ServiceCall call, SubscribeStatusRequest request) async* {
    // nanoseconds, as a Go duration
    final interval = Duration(microseconds: request.interval.toInt() ~/ 1000);
    var up = Int64(0), down = Int64(0);
    daemon._open++;
    try {
      yield Status(trafficAvailable: true);
      while (!call.isCanceled && !daemon._closing) {
        await Future<void>.delayed(interval);
        if (daemon._closing) return;
        // 4096 and 1024 bytes an interval
        up += 1024;
        down += 4096;
        yield Status(
          trafficAvailable: true,
          uplink: Int64(1024),
          downlink: Int64(4096),
          uplinkTotal: up,
          downlinkTotal: down,
        );
      }
    } finally {
      daemon._open--;
    }
  }

  @override
  Future<StartedAt> getStartedAt(ServiceCall call, Empty request) async =>
      StartedAt(startedAt: Int64(daemon.startedAt.millisecondsSinceEpoch));

  // as boxdd: what is kept first, marked as a reset; then each batch; a clearing is a reset with nothing
  @override
  Stream<Log> subscribeLog(ServiceCall call, Empty request) async* {
    daemon._open++;
    try {
      yield Log(messages: daemon.savedLog, reset: true);
      await for (final batch in daemon._logChanges.stream) {
        yield batch ?? Log(reset: true);
      }
    } finally {
      daemon._open--;
    }
  }

  @override
  Future<Empty> clearLogs(ServiceCall call, Empty request) async {
    daemon.logClears++;
    daemon.savedLog.clear();
    daemon._logChanges.add(null);
    return Empty();
  }

  // as boxdd: refused while the core is not running, ended when it stops
  @override
  Stream<ConnectionEvents> subscribeConnections(ServiceCall call, SubscribeConnectionsRequest request) async* {
    if (daemon._phase != ServiceStatus_Type.STARTED) {
      daemon.onEvent('server: connections refused at ${daemon._phase.name}');
      throw GrpcError.unknown('invalid argument');
    }
    daemon.onEvent('server: connections open');
    daemon._open++;
    final stopped = daemon._changes.stream.firstWhere((_) => daemon._phase != ServiceStatus_Type.STARTED).then(
          (_) => null,
          onError: (Object _) => null,
        );
    try {
      yield ConnectionEvents(
        events: [
          for (final connection in daemon.connections.values)
            ConnectionEvent(type: ConnectionEventType.CONNECTION_EVENT_NEW, id: connection.id, connection: connection),
        ],
        reset: true,
      );
      final changes = StreamIterator(daemon._connectionChanges.stream);
      try {
        while (true) {
          final next = await Future.any<Object?>([changes.moveNext(), stopped]);
          if (next != true) {
            daemon.onEvent('server: connections ended');
            return;
          }
          yield changes.current;
        }
      } finally {
        await changes.cancel();
      }
    } finally {
      daemon._open--;
    }
  }

  @override
  Stream<STUNTestProgress> startSTUNTest(ServiceCall call, STUNTestRequest request) async* {
    // as the daemon's waitForStarted: os.ErrInvalid while the core is not running
    if (daemon._phase != ServiceStatus_Type.STARTED) throw GrpcError.unknown('invalid argument');
    daemon.stunServers.add(request.server);
    for (final step in daemon.stunSteps) {
      yield step;
    }
  }

  @override
  Future<Empty> closeConnection(ServiceCall call, CloseConnectionRequest request) async {
    daemon.closed.add(request.id);
    daemon.drop(request.id);
    return Empty();
  }

  @override
  Future<Empty> closeAllConnections(ServiceCall call, Empty request) async {
    daemon.closedAll++;
    for (final id in daemon.connections.keys.toList()) {
      daemon.drop(id);
    }
    return Empty();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw GrpcError.unimplemented();
}

class _Managed extends ManagedServiceBase {
  _Managed(this.daemon);

  final FakeDaemonServer daemon;

  @override
  Future<Empty> stopService(ServiceCall call, Empty request) async {
    final lock = daemon._lifecycle;
    if (lock != null) {
      daemon.stopDeadlines.add(call.deadline?.difference(DateTime.now()));
      await lock.future;
    }
    daemon.stops++;
    daemon.connection = nk.Connection(running: false);
    daemon.push(ServiceStatus_Type.STOPPING);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    daemon.push(ServiceStatus_Type.IDLE);
    return Empty();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw GrpcError.unimplemented();
}

/// One Ping or Trace of the window as the fake daemon runs it: what the test says on [say] goes to the window as the
/// daemon's messages, [end] ends the stream as the daemon does after its summary, [fail] ends it with a status.
class FakeEchoRun<Request, Reply> {
  FakeEchoRun(this.request) {
    _messages = StreamController<Reply>(onCancel: () => _released = true);
  }

  final Request request;
  late final StreamController<Reply> _messages;

  Stream<Reply> get messages => _messages.stream;

  // the stream was let go: by the window's cancel, or by the end the daemon gave it (which the server also lets go of)
  bool _released = false;
  bool _ended = false;

  /// The window cancelled the call before the daemon ended it: the daemon's side of it is closed.
  bool get cancelled => _released && !_ended;

  void say(Reply message) => _messages.add(message);

  Future<void> end() {
    _ended = true;
    return _messages.close();
  }

  void fail(GrpcError error) {
    _ended = true;
    _messages.addError(error);
    unawaited(_messages.close());
  }
}

/// NikoService of the fake: the rule-sets, the store's changes, Ping and Trace as the daemon answers them; for a boxdd-only daemon
/// GetInfo and Connect stand in with UNIMPLEMENTED, and with [FakeDaemonServer.niko] they answer. Everything else is
/// refused as a boxdd-only daemon does, UNIMPLEMENTED, but through a registered service, so package:grpc drains unary
/// requests cleanly (an unregistered service leaves the HTTP/2 stream open and blocks Server.shutdown).
class _Niko extends nk.NikoServiceBase {
  _Niko(this.daemon);

  final FakeDaemonServer daemon;

  @override
  Stream<nk.Change> watch(ServiceCall call, nk.WatchRequest request) async* {
    daemon._open++;
    try {
      yield nk.Change(revision: Int64(1), reset: true);
      await for (final change in daemon._storeChanges.stream) {
        yield change;
      }
    } finally {
      daemon._open--;
    }
  }

  @override
  Future<nk.NodeAdminReply> nodeAdminCall(ServiceCall call, nk.NodeAdminRequest request) =>
      daemon.onNodeAdmin?.call(request) ?? (throw GrpcError.unimplemented('no nodes'));

  @override
  Future<nk.RuleList> listRules(ServiceCall call, nk.Empty request) async => nk.RuleList();

  @override
  Future<nk.RuleSetList> listRuleSets(ServiceCall call, nk.Empty request) async =>
      nk.RuleSetList(ruleSets: daemon.ruleSets, updateHours: 24);

  @override
  Stream<nk.TaskProgress> updateRuleSets(ServiceCall call, nk.RuleSetRequest request) async* {
    daemon.ruleSetsAsked++;
    daemon.ruleSetRequests.add(request);
    if (daemon.ruleSetsRefusal case final refusal?) throw refusal;
    yield daemon.ruleSetsResult ?? nk.TaskProgress(done: true, line: 'rule-sets: ${request.items.length} fetched');
  }

  @override
  Future<nk.GroupList> listGroups(ServiceCall call, nk.Empty request) async => nk.GroupList(groups: daemon.groups);

  // a new group (id 0) at the end, or the one of its id where it is
  @override
  Future<nk.Group> saveGroup(ServiceCall call, nk.Group request) async {
    daemon.groupSaves.add(request);
    final saved = request.deepCopy()..id = request.id != 0 ? request.id : Int64(50 + daemon.groups.length);
    final at = daemon.groups.indexWhere((g) => g.id == saved.id);
    if (at < 0) {
      daemon.groups.add(saved);
    } else {
      daemon.groups[at] = saved;
    }
    return saved;
  }

  @override
  Future<nk.Profile> getProfile(ServiceCall call, nk.ProfileId request) async =>
      daemon.profiles[request.id.toInt()] ?? (throw GrpcError.notFound('no such profile'));

  // a new profile (id 0) at the end of its group, or the one of its id with its new bean, where it is
  @override
  Future<nk.Profile> saveProfile(ServiceCall call, nk.Profile request) async {
    daemon.saves.add(request);
    if (daemon.saveRefusal case final refusal?) throw refusal;
    final old = daemon.profiles[request.id.toInt()];
    if (request.id != 0 && old == null) throw GrpcError.notFound('no such profile');
    final id = request.id != 0 ? request.id.toInt() : 100 + daemon.profiles.length;
    final saved = nk.Profile(
      id: Int64(id),
      groupId: old?.groupId ?? request.groupId,
      type: request.type,
      beanJson: request.beanJson,
    );
    daemon.profiles[id] = saved;
    return saved;
  }

  @override
  Future<nk.Info> getInfo(ServiceCall call, nk.GetInfoRequest request) async {
    if (!daemon.niko) throw GrpcError.unimplemented();
    return nk.Info(
      nikoVersion: '1.69.4',
      coreVersion: '1.14.0-fake',
      storeSchema: 1,
      api: 15,
      connection: daemon.connection,
    );
  }

  @override
  Future<nk.Empty> connect(ServiceCall call, nk.ConnectRequest request) async {
    if (!daemon.niko) throw GrpcError.unimplemented();
    daemon.connects.add(request);
    daemon.connectDeadlines.add(call.deadline?.difference(DateTime.now()));
    // nikod's Connect holds the daemon's lifecycle lock while its start runs
    final lock = daemon._lifecycle = Completer<void>();
    try {
      final handler = daemon.onConnect;
      if (handler != null) {
        await handler(request);
      } else {
        daemon.push(ServiceStatus_Type.STARTING);
        daemon.push(ServiceStatus_Type.STARTED);
        daemon.connection = nk.Connection(running: true, profileId: Int64(7), name: 'Хельсинки', mode: 'proxy');
      }
    } finally {
      daemon._lifecycle = null;
      lock.complete();
    }
    return nk.Empty();
  }

  @override
  Stream<nk.PingReply> ping(ServiceCall call, nk.PingRequest request) async* {
    final run = daemon._echoRun(request, daemon.pings);
    yield* run.messages;
  }

  @override
  Stream<nk.TraceReply> trace(ServiceCall call, nk.TraceRequest request) async* {
    final run = daemon._echoRun(request, daemon.traces);
    yield* run.messages;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw GrpcError.unimplemented();
}
