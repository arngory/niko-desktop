// How a build without NIKO_DEV reaches the daemon (Niko's docs/design/desktop-stage3.md §6, «Транспорт окна в
// релизе»): never over TCP.
//
// - Linux: the service's socket, nikod's own (/run/niko/niko.sock, every user's): the daemon names the caller by the
//   socket's credentials (SO_PEERCRED).
// - Windows: the service's pipe through the worker (the owner's decision 8, AF_UNIX between the window and the worker).
//   The window starts `<its folder>\resources\daemon\niko-daemon.exe worker --daemon-relay-unix-socket <path>
//   --parent-pid <its PID>`, writes it a secret on stdin and reaches it over AF_UNIX in a folder of the user's. Every
//   connection begins with a handshake in which both sides show they know the secret, before any byte of HTTP/2: a
//   socket some other process put where the window looks learns nothing, and the window learns it is not its worker's.
//   The worker takes connections from the window's PID alone and relays them to the daemon's pipe; the daemon checks
//   the worker and the window by their signature and the installed layout (the core's fork:
//   experimental/boxdd/worker_unix_relay_windows.go, peer_windows.go).
// - Without a service, on both (the owner's decision 9): the window starts the daemon itself, `<nikod> private --socket
//   <path> --working-directory <the user's> --parent-pid <its PID>`, with the same secret on stdin and the same
//   handshake (experimental/boxdd/private.go). It has the user's rights alone: the proxy, no TUN; and it ends with the
//   window. The user chooses it ([WithoutService]); the profiles it keeps are its own, not the service's.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:grpc/grpc.dart';
import 'package:grpc/service_api.dart' as api;
import 'package:http2/transport.dart' as http2;

import 'daemon.dart';

/// nikod's socket on Linux (its Names.Socket; nikoctl's defaultSocket).
const linuxSocket = '/run/niko/niko.sock';

/// A release's daemon, and the switch to one of the window's own; [withoutService] null: there is no such daemon here.
class ReleaseLink {
  const ReleaseLink(this.daemon, this.withoutService);

  final GrpcDaemon daemon;
  final WithoutService? withoutService;
}

/// Whether [application], the window's executable, is of the portable archive (packaging/windows/build_portable.sh): a
/// file `portable` lies beside it. There is no service for it, so it starts a daemon of its own every time.
bool portable(String application) => File('${File(application).parent.path}${Platform.pathSeparator}portable').existsSync();

/// The daemon of a release, by this system's way to it, or, [withoutService], the window's own from the start, or,
/// [portable], the window's own alone; null where there is none.
ReleaseLink? releaseLink({bool withoutService = false, bool portable = false}) {
  final api.ClientChannel service;
  if (Platform.isLinux) {
    service = GrpcDaemon.socketChannel(linuxSocket);
  } else if (Platform.isWindows) {
    final worker = WindowsWorker.installed(Platform.resolvedExecutable, Platform.environment);
    if (worker == null) return null;
    service = _workerChannel(worker);
  } else {
    return null;
  }
  final own = PrivateDaemon.beside(Platform.resolvedExecutable, Platform.environment, windows: Platform.isWindows);
  if (own == null || !File(own.executable).existsSync()) return ReleaseLink(GrpcDaemon(service), null);
  final way = WithoutService(service, _workerChannel(own), stopOwn: own.stop, on: withoutService, only: portable);
  return ReleaseLink(GrpcDaemon(way.channel), way);
}

api.ClientChannel _workerChannel(WindowsWorker worker) => ClientTransportConnectorChannel(
  WorkerConnector(worker.ensure, refused: worker.stop),
  options: const ChannelOptions(credentials: ChannelCredentials.insecure(), connectTimeout: Duration(seconds: 10)),
);

/// Which daemon the calls go to: the service's, or the window's own while [on].
class WithoutService {
  WithoutService(this._service, this._own, {required this._stopOwn, bool on = false, this.only = false})
    : _on = on || only;

  final api.ClientChannel _service;
  final api.ClientChannel _own;
  final void Function() _stopOwn;

  /// There is no service to go to (the portable archive): always [on], and the window offers no switch.
  final bool only;

  bool _on;
  bool get on => _on;

  /// The next calls go to the other daemon; the window's own ends when it is left, its core with it.
  set on(bool value) {
    if (only || _on == value) return;
    _on = value;
    if (!value) _stopOwn();
  }

  late final api.ClientChannel channel = _SwitchChannel(this);
}

class _SwitchChannel implements api.ClientChannel {
  _SwitchChannel(this._way);

  final WithoutService _way;

  @override
  ClientCall<Q, R> createCall<Q, R>(ClientMethod<Q, R> method, Stream<Q> requests, CallOptions options) =>
      (_way.on ? _way._own : _way._service).createCall(method, requests, options);

  @override
  Future<void> shutdown() async {
    await Future.wait([_way._own.shutdown(), _way._service.shutdown()]);
  }

  @override
  Future<void> terminate() async {
    await Future.wait([_way._own.terminate(), _way._service.terminate()]);
  }

  @override
  Stream<ConnectionState> get onConnectionStateChanged =>
      (_way.on ? _way._own : _way._service).onConnectionStateChanged;
}

/// `niko --check-daemon`: whether this build reaches the daemon, and as whom it is taken (NikoService answers only a
/// caller the daemon named). 0 when it does; the daemon's words on [out], the failure on [err].
Future<int> checkDaemon(Daemon? daemon, IOSink out, IOSink err) async {
  if (daemon == null) {
    err.writeln('no way to the daemon on this system');
    return 1;
  }
  try {
    final version = await daemon.version().timeout(const Duration(seconds: 30));
    final info = await daemon.nikoInfo().timeout(const Duration(seconds: 30));
    out.writeln('daemon $version, Niko ${info.nikoVersion}, API ${info.api}, store schema ${info.storeSchema}');
    // NikoService has a store only for a caller the daemon named
    if (info.storeSchema == 0) {
      err.writeln('the daemon did not name this caller: it has no store for it');
      return 1;
    }
    // what the window asks next, for the owner alone
    if (await daemon.owner() == ServiceOwner.nobody) await daemon.claim();
    await daemon.serviceStatus().first.timeout(const Duration(seconds: 30));
    return 0;
  } catch (error) {
    err.writeln('the daemon cannot be reached: ${daemonError(error)}');
    return 1;
  } finally {
    await daemon.close().timeout(const Duration(seconds: 5), onTimeout: () {});
  }
}

/// `--install-update`: the service asked to install the window's update at [path]; 0 once it began. The daemon's checks
/// are the ones the settings' button gets: the publisher's certificate, the product, a version over this one's.
Future<int> installUpdate(Daemon? daemon, String path, IOSink out, IOSink err) async {
  if (daemon == null) {
    err.writeln('no way to the daemon on this system');
    return 1;
  }
  try {
    final outcome = await daemon.installUpdate(path);
    out.writeln('the update: ${outcome.name}');
    return outcome == InstallOutcome.started ? 0 : 1;
  } catch (error) {
    err.writeln('the update was not installed: ${daemonError(error)}');
    return 1;
  } finally {
    await daemon.close().timeout(const Duration(seconds: 5), onTimeout: () {});
  }
}

const _secretSize = 32;
const _nonceSize = 32;
const _macSize = 32;
const _domainS2C = 'niko-worker-v1:s2c:';
const _domainC2S = 'niko-worker-v1:c2s:';

Uint8List _randomBytes(int length) {
  final random = Random.secure();
  return Uint8List.fromList(List<int>.generate(length, (_) => random.nextInt(256)));
}

Uint8List workerMac(List<int> secret, String domain, List<int> clientNonce, List<int> serverNonce) {
  final input = BytesBuilder(copy: false)
    ..add(utf8.encode(domain))
    ..add(clientNonce)
    ..add(serverNonce);
  return Uint8List.fromList(Hmac(sha256, secret).convert(input.takeBytes()).bytes);
}

bool _constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a[i] ^ b[i];
  }
  return difference == 0;
}

/// A worker running: where it listens, and the secret it was given.
class RunningWorker {
  const RunningWorker(this.path, this.secret);

  final String path;
  final Uint8List secret;
}

/// The window's worker on Windows: started when first needed and again when it has gone.
class WindowsWorker {
  WindowsWorker(this.executable, this.socketFolder, {int? parentPid}) : parentPid = parentPid ?? pid;

  /// The installed worker beside the window ([application]: the window's executable): its daemon's file, and a
  /// folder for its socket in the user's local application data. Null without that folder.
  static WindowsWorker? installed(String application, Map<String, String> environment) {
    final local = environment['LOCALAPPDATA'] ?? '';
    if (local.isEmpty) return null;
    // the window's folder, by Windows' separator whatever system reads it
    final cut = application.lastIndexOf('\\');
    if (cut <= 0) return null;
    final folder = application.substring(0, cut);
    return WindowsWorker('$folder\\resources\\daemon\\niko-daemon.exe', '$local\\Niko\\run');
  }

  final String executable;
  final String socketFolder;
  final int parentPid;

  Future<RunningWorker>? _running;
  Process? _process;
  // of every worker and daemon this window starts, each with a socket of its own: one started later in another's place
  // would remove the socket of the first, which runs on and is never reached again
  static var _started = 0;

  String get separator => '\\';

  /// The arguments of the worker's command line, as the daemon checks them: these and nothing more.
  List<String> arguments(String socket) => [
    'worker',
    '--daemon-relay-unix-socket',
    socket,
    '--parent-pid',
    '$parentPid',
  ];

  /// The worker that runs, started if none does; one that did not start is tried again at the next call.
  Future<RunningWorker> ensure() {
    final running = _running;
    if (running != null) return running;
    late final Future<RunningWorker> mine;
    mine = _start().then(
      (running) => running,
      onError: (Object error, StackTrace stackTrace) {
        // stopped meanwhile, another may be on its way
        if (identical(_running, mine)) _running = null;
        Error.throwWithStackTrace(error, stackTrace);
      },
    );
    return _running = mine;
  }

  // how often it was stopped: a start that was on its way then ends
  var _stops = 0;

  Future<RunningWorker> _start() async {
    final stops = _stops;
    final secret = _randomBytes(_secretSize);
    final socket = '$socketFolder$separator$parentPid-${_started++}.sock';
    final process = await Process.start(executable, arguments(socket));
    if (stops != _stops) {
      process.kill();
      throw StateError('stopped before it started');
    }
    _process = process;
    final errors = <String>[];
    process.stderr.transform(const Utf8Decoder(allowMalformed: true)).transform(const LineSplitter()).listen((line) {
      errors.add(line);
      if (errors.length > 20) errors.removeAt(0);
    });
    final ready = Completer<String>();
    process.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(
          (line) {
            if (line.startsWith('READY ') && !ready.isCompleted) ready.complete(line.substring('READY '.length).trim());
          },
          onDone: () async {
            if (ready.isCompleted) return;
            final code = await process.exitCode.timeout(const Duration(seconds: 2), onTimeout: () => -1);
            if (!ready.isCompleted) ready.completeError(StateError('the worker ended ($code): ${errors.join(' | ')}'));
          },
        );
    unawaited(
      process.exitCode.then((_) {
        // gone: the next connection starts another
        if (identical(_process, process)) {
          _process = null;
          _running = null;
        }
      }),
    );
    // the secret on stdin, which stays open: the worker stops when it closes, with the window
    process.stdin.add(secret);
    await process.stdin.flush();
    try {
      final path = await ready.future.timeout(const Duration(seconds: 15));
      return RunningWorker(path, secret);
    } catch (_) {
      process.kill();
      rethrow;
    }
  }

  /// Stops the worker, if it runs.
  void stop() {
    _stops++;
    _process?.kill();
    _process = null;
    _running = null;
  }
}

/// The window's own daemon, without a service: started and reached as the worker is.
class PrivateDaemon extends WindowsWorker {
  PrivateDaemon(super.executable, super.socketFolder, this.workingDirectory, {required this.windows, super.parentPid});

  /// The daemon laid out with the window ([application]: the window's executable): in resources\daemon on Windows,
  /// beside the window on Linux. Its files are in a folder of the user's; its socket, on Linux, in the session's
  /// (XDG_RUNTIME_DIR) where there is one. Null where the user's folder cannot be told.
  static PrivateDaemon? beside(String application, Map<String, String> environment, {required bool windows}) {
    if (windows) {
      final worker = WindowsWorker.installed(application, environment);
      if (worker == null) return null;
      return PrivateDaemon(
        worker.executable,
        worker.socketFolder,
        '${environment['LOCALAPPDATA']}\\Niko\\daemon',
        windows: true,
      );
    }
    String? absolute(String? value) => value != null && value.startsWith('/') ? value : null;
    final home = absolute(environment['HOME']);
    final data = absolute(environment['XDG_DATA_HOME']) ?? (home == null ? null : '$home/.local/share');
    if (data == null) return null;
    final runtime = absolute(environment['XDG_RUNTIME_DIR']);
    return PrivateDaemon(
      '${application.substring(0, application.lastIndexOf('/') + 1)}nikod',
      runtime == null ? '$data/niko/run' : '$runtime/niko',
      '$data/niko/daemon',
      windows: false,
    );
  }

  final String workingDirectory;
  final bool windows;

  @override
  String get separator => windows ? '\\' : '/';

  @override
  List<String> arguments(String socket) => [
    'private',
    '--socket',
    socket,
    '--working-directory',
    workingDirectory,
    '--parent-pid',
    '$parentPid',
  ];

  // the one stopped last, until it is gone
  Future<void>? _ending;

  /// One stopped holds the folder until its core is closed: another one started meanwhile would find it in use.
  @override
  Future<RunningWorker> _start() async {
    final stops = _stops;
    await _ending?.timeout(const Duration(seconds: 10), onTimeout: () {});
    if (stops != _stops) throw StateError('stopped before it started');
    return super._start();
  }

  /// Ends the daemon by its stdin, as the window's end does: it stops the core and puts the system proxy back itself.
  @override
  void stop() {
    _stops++;
    final process = _process;
    _process = null;
    _running = null;
    if (process == null) return;
    _ending = process.exitCode.then((_) {});
    unawaited(process.stdin.close().catchError((Object _) {}));
  }
}

/// gRPC over the worker's socket: each connection after the handshake (the core's fork, worker_unix_relay.go):
/// the window's nonce; the worker's nonce and MAC; the window's MAC. Both MACs are HMAC-SHA256 of the secret over
/// both nonces, each side's with a domain of its own.
class WorkerConnector implements ClientTransportConnector {
  WorkerConnector(this.worker, {this.refused, this.handshakeTimeout = const Duration(seconds: 5)});

  /// The worker to reach: [WindowsWorker.ensure].
  final Future<RunningWorker> Function() worker;

  /// Nobody listens where the worker said it does: [WindowsWorker.stop], so the next connection starts another.
  final void Function()? refused;
  final Duration handshakeTimeout;

  // the latest connection's: package:grpc opens a new connection while an old one lives on (its idle and connection
  // timeouts), and reads [done] right after [connect]; each socket ends its own, as SocketTransportConnector's does
  Completer<void> _done = Completer<void>()..complete();
  Socket? _socket;
  StreamSubscription<Uint8List>? _subscription;
  StreamController<List<int>>? _incoming;

  @override
  String get authority => 'localhost';

  @override
  Future<void> get done => _done.future;

  @override
  Future<http2.ClientTransportConnection> connect() async {
    final done = _done = Completer<void>();
    final running = await worker();
    final Socket socket;
    try {
      socket = await Socket.connect(
        InternetAddress(running.path, type: InternetAddressType.unix),
        0,
        timeout: handshakeTimeout,
      );
    } on SocketException catch (error) {
      // the system's answer; a timeout has none
      if (error.osError != null) refused?.call();
      rethrow;
    }
    return _handshake(socket, running.secret, done);
  }

  // the handshake on socket, then HTTP/2 over it
  Future<http2.ClientTransportConnection> _handshake(Socket socket, Uint8List secret, Completer<void> done) async {
    _socket = socket;
    final incoming = StreamController<List<int>>();
    _incoming = incoming;
    final reply = Completer<Uint8List>();
    reply.future.ignore();
    final buffer = BytesBuilder(copy: false);
    var shaken = false;
    final subscription = socket.listen(
      (chunk) {
        if (shaken) {
          if (!incoming.isClosed) incoming.add(chunk);
          return;
        }
        buffer.add(chunk);
        if (buffer.length >= _nonceSize + _macSize) {
          final all = buffer.takeBytes();
          shaken = true;
          reply.complete(Uint8List.sublistView(all, 0, _nonceSize + _macSize));
          // HTTP/2 the worker relays may follow the handshake in the same read
          if (all.length > _nonceSize + _macSize && !incoming.isClosed) {
            incoming.add(Uint8List.sublistView(all, _nonceSize + _macSize));
          }
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!reply.isCompleted) {
          reply.completeError(error, stackTrace);
        } else if (!incoming.isClosed) {
          incoming.addError(error, stackTrace);
        }
      },
      onDone: () {
        if (!reply.isCompleted) reply.completeError(const SocketException('the worker closed the connection'));
        if (!incoming.isClosed) unawaited(incoming.close());
        if (shaken && !done.isCompleted) done.complete();
      },
    );
    _subscription = subscription;
    incoming
      ..onCancel = subscription.cancel
      ..onPause = subscription.pause
      ..onResume = subscription.resume;
    try {
      final clientNonce = _randomBytes(_nonceSize);
      socket.add(clientNonce);
      await socket.flush();
      final answer = await reply.future.timeout(handshakeTimeout);
      final serverNonce = Uint8List.sublistView(answer, 0, _nonceSize);
      if (!_constantTimeEquals(
        Uint8List.sublistView(answer, _nonceSize),
        workerMac(secret, _domainS2C, clientNonce, serverNonce),
      )) {
        throw const SocketException('the socket is not the worker\'s: it does not know the secret');
      }
      socket.add(workerMac(secret, _domainC2S, clientNonce, serverNonce));
      await socket.flush();
    } catch (_) {
      await subscription.cancel();
      if (!incoming.isClosed) await incoming.close();
      socket.destroy();
      if (!done.isCompleted) done.complete();
      rethrow;
    }
    return http2.ClientTransportConnection.viaStreams(incoming.stream, socket);
  }

  @override
  Future<void> shutdown() async {
    final subscription = _subscription;
    final incoming = _incoming;
    _subscription = null;
    _incoming = null;
    if (subscription != null) unawaited(subscription.cancel());
    if (incoming != null && !incoming.isClosed) unawaited(incoming.close());
    _socket?.destroy();
    _socket = null;
    if (!_done.isCompleted) _done.complete();
  }
}
