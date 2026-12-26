// The release's way to the daemon (lib/daemon/release.dart) against a worker played here: an AF_UNIX socket that
// does the worker's side of the handshake (the core's fork, experimental/boxdd/worker_unix_relay.go) and then serves
// gRPC itself. The real worker and daemon are in CI's test of the release window against nikod as a service.
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:http2/transport.dart' as http2;
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/daemon/release.dart';
import 'package:niko_desktop/gen/daemon/started_service.pbgrpc.dart';
import 'package:niko_desktop/gen/experimental/boxdd/desktop_service.pbgrpc.dart';
import 'package:niko_desktop/gen/niko/v1/niko_service.pbgrpc.dart' as niko;
import 'package:protobuf/well_known_types/google/protobuf/empty.pb.dart';

Uint8List _bytes(int length) {
  final random = Random.secure();
  return Uint8List.fromList(List<int>.generate(length, (_) => random.nextInt(256)));
}

class _Desktop extends DesktopServiceBase {
  @override
  Future<DaemonInfo> getDaemonInfo(ServiceCall call, Empty request) async => DaemonInfo(version: '1.14.4-worker', ownership: _ownership);

  // a new installation's service has no owner until the window claims it
  var _ownership = DaemonOwnership.DAEMON_OWNERSHIP_AVAILABLE;

  @override
  Future<Empty> claimService(ServiceCall call, Empty request) async {
    _ownership = DaemonOwnership.DAEMON_OWNERSHIP_CALLER;
    return Empty();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw GrpcError.unimplemented();
}

class _Started extends StartedServiceBase {
  _Started(this._desktop);

  final _Desktop _desktop;

  @override
  Stream<ServiceStatus> subscribeServiceStatus(ServiceCall call, Empty request) async* {
    if (_desktop._ownership != DaemonOwnership.DAEMON_OWNERSHIP_CALLER) {
      throw GrpcError.permissionDenied('the service has no owner');
    }
    yield ServiceStatus(status: ServiceStatus_Type.IDLE);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw GrpcError.unimplemented();
}

class _Niko extends niko.NikoServiceBase {
  @override
  Future<niko.Info> getInfo(ServiceCall call, niko.GetInfoRequest request) async =>
      niko.Info(nikoVersion: '1.69.0-test', api: 14, storeSchema: 4);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw GrpcError.unimplemented();
}

/// The worker's side: its handshake with [secret] (or a MAC of another, [lying]), then gRPC on what follows.
class _FakeWorker {
  _FakeWorker(this.path, this.secret, {this.lying = false});

  final String path;
  final Uint8List secret;
  final bool lying;
  static List<Service> _services() {
    final desktop = _Desktop();
    return [desktop, _Started(desktop), _Niko()];
  }

  final grpc = Server.create(services: _services());
  late final ServerSocket _listener;

  /// Connections that passed the worker's check of the window's MAC, and those that did not.
  var taken = 0;
  var refused = 0;

  /// The worker's end of each connection, in their order.
  final sockets = <Socket>[];

  Future<void> start() async {
    _listener = await ServerSocket.bind(InternetAddress(path, type: InternetAddressType.unix), 0);
    _listener.listen(_serve);
  }

  void _serve(Socket socket) {
    sockets.add(socket);
    final incoming = StreamController<List<int>>();
    final buffer = BytesBuilder(copy: false);
    var phase = 0;
    late Uint8List clientNonce, serverNonce;
    socket.listen(
      (chunk) {
        if (phase == 2) {
          incoming.add(chunk);
          return;
        }
        buffer.add(chunk);
        if (phase == 0 && buffer.length >= 32) {
          final all = buffer.takeBytes();
          clientNonce = Uint8List.sublistView(all, 0, 32);
          buffer.add(Uint8List.sublistView(all, 32));
          serverNonce = _bytes(32);
          socket
            ..add(serverNonce)
            ..add(workerMac(lying ? _bytes(32) : secret, 'niko-worker-v1:s2c:', clientNonce, serverNonce));
          phase = 1;
        }
        if (phase == 1 && buffer.length >= 32) {
          final all = buffer.takeBytes();
          final mac = Uint8List.sublistView(all, 0, 32);
          final want = workerMac(secret, 'niko-worker-v1:c2s:', clientNonce, serverNonce);
          if (!_equal(mac, want)) {
            refused++;
            socket.destroy();
            return;
          }
          taken++;
          phase = 2;
          if (all.length > 32) incoming.add(Uint8List.sublistView(all, 32));
          grpc.serveConnection(connection: http2.ServerTransportConnection.viaStreams(incoming.stream, socket));
        }
      },
      onDone: () => incoming.close(),
      onError: (Object _) => incoming.close(),
    );
  }

  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> close() async {
    await grpc.shutdown();
    await _listener.close();
  }
}

/// Waits for [condition] with real time.
Future<void> until(bool Function() condition, String what) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('timed out waiting for $what');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

GrpcDaemon _daemon(String path, Uint8List secret) => GrpcDaemon(
  ClientTransportConnectorChannel(
    WorkerConnector(() async => RunningWorker(path, secret)),
    options: const ChannelOptions(credentials: ChannelCredentials.insecure(), connectTimeout: Duration(seconds: 5)),
  ),
);

void main() {
  late Directory folder;
  setUp(() async => folder = await Directory.systemTemp.createTemp('niko-release-'));
  tearDown(() async => folder.delete(recursive: true));

  test('the worker that knows the secret: the window\'s calls go through it', () async {
    final secret = _bytes(32);
    final worker = _FakeWorker('${folder.path}${Platform.pathSeparator}w.sock', secret);
    await worker.start();
    final daemon = _daemon(worker.path, secret);
    try {
      expect(await daemon.version(), '1.14.4-worker');
      final info = await daemon.nikoInfo();
      expect(info.nikoVersion, '1.69.0-test');
      expect(info.api, 14);
      expect(worker.taken, greaterThanOrEqualTo(1));
      expect(worker.refused, 0);
    } finally {
      await daemon.close();
      await worker.close();
    }
  });

  test('a socket that does not know the secret: the window sends it nothing more and fails', () async {
    final secret = _bytes(32);
    final worker = _FakeWorker('${folder.path}${Platform.pathSeparator}w.sock', secret, lying: true);
    await worker.start();
    final daemon = _daemon(worker.path, secret);
    try {
      await expectLater(daemon.version(), throwsA(isA<GrpcError>()));
      // the window found it out by the worker's MAC: it never sent its own
      expect(worker.taken, 0);
      expect(worker.refused, 0);
    } finally {
      await daemon.close();
      await worker.close();
    }
  });

  test('each connection ends its own: an old one closing leaves the newer one standing', () async {
    // package:grpc opens a new connection while an old one lives on and reads done after each connect
    final secret = _bytes(32);
    final worker = _FakeWorker('${folder.path}${Platform.pathSeparator}w.sock', secret);
    await worker.start();
    final connector = WorkerConnector(() async => RunningWorker(worker.path, secret));
    try {
      await connector.connect();
      final firstDone = connector.done;
      await connector.connect();
      final secondDone = connector.done;
      var secondEnded = false;
      unawaited(secondDone.then((_) => secondEnded = true));
      await until(() => worker.sockets.length == 2, 'two connections at the worker');
      worker.sockets.first.destroy();
      await firstDone.timeout(const Duration(seconds: 5));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(secondEnded, isFalse, reason: 'the old connection ended the newer one\'s done');
      worker.sockets.last.destroy();
      await secondDone.timeout(const Duration(seconds: 5));
    } finally {
      await connector.shutdown();
      await worker.close();
    }
  });

  test('checkDaemon: the daemon\'s words and 0, or the failure and 1', () async {
    final secret = _bytes(32);
    final worker = _FakeWorker('${folder.path}${Platform.pathSeparator}w.sock', secret);
    await worker.start();
    final out = _Lines(), err = _Lines();
    try {
      expect(await checkDaemon(_daemon(worker.path, secret), out.sink, err.sink), 0);
      await out.sink.flush();
      expect(out.text, contains('daemon 1.14.4-worker, Niko 1.69.0-test, API 14, store schema 4'));
      expect(
        await checkDaemon(_daemon('${folder.path}${Platform.pathSeparator}none.sock', secret), out.sink, err.sink),
        1,
      );
      await err.sink.flush();
      expect(err.text, contains('the daemon cannot be reached'));
      expect(await checkDaemon(null, out.sink, err.sink), 1);
    } finally {
      await worker.close();
    }
  });

  test('the installed worker: beside the window, its socket in the user\'s local data, its command line', () {
    final worker = WindowsWorker.installed(r'C:\Program Files\Niko\niko.exe', {
      'LOCALAPPDATA': r'C:\Users\u\AppData\Local',
    })!;
    expect(worker.executable, r'C:\Program Files\Niko\resources\daemon\niko-daemon.exe');
    expect(worker.socketFolder, r'C:\Users\u\AppData\Local\Niko\run');
    expect(worker.arguments(r'C:\Users\u\AppData\Local\Niko\run\7-0.sock'), [
      'worker',
      '--daemon-relay-unix-socket',
      r'C:\Users\u\AppData\Local\Niko\run\7-0.sock',
      '--parent-pid',
      '$pid',
    ]);
    expect(WindowsWorker.installed(r'C:\Niko\niko.exe', const {}), isNull);
  });

  test('nobody listens at the worker\'s socket: it is started anew for the next connection', () async {
    final path = '${folder.path}/left.sock';
    final listener = await ServerSocket.bind(InternetAddress(path, type: InternetAddressType.unix), 0);
    await listener.close();
    var restarts = 0;
    final connector = WorkerConnector(() async => RunningWorker(path, _bytes(32)), refused: () => restarts++);
    await expectLater(connector.connect(), throwsA(isA<SocketException>()));
    expect(restarts, 1);
  });

  test('the worker is started with the secret on stdin, says where it listens, and again once gone', () async {
    // a worker played by a shell script: it reads the secret, says READY, and keeps stdin open as the real one does
    final script = File('${folder.path}/worker.sh')
      ..writeAsStringSync(
        '#!/bin/sh\nhead -c 32 > "\$0.secret"\nprintf "READY %s.bound\\n" "\$3"\nexec cat > /dev/null\n',
      );
    await Process.run('chmod', ['+x', script.path]);
    final worker = WindowsWorker(script.path, folder.path);
    final first = await worker.ensure();
    final numbers = RegExp('$pid-(\\d+)\\.sock\\.bound\$');
    final number = int.parse(numbers.firstMatch(first.path)![1]!);
    expect(File('${script.path}.secret').readAsBytesSync(), first.secret);
    expect(identical(await worker.ensure(), first), isTrue);
    worker.stop();
    final second = await worker.ensure();
    expect(second.path, endsWith('$pid-${number + 1}.sock.bound'));
    expect(second.secret, isNot(first.secret));
    // the window's own daemon beside it: never the same socket, which the later one would take from the first
    final other = PrivateDaemon(script.path, folder.path, folder.path, windows: false);
    final third = await other.ensure();
    expect(third.path, endsWith('$pid-${number + 2}.sock.bound'));
    other.stop();
    worker.stop();
  }, skip: Platform.isWindows ? 'a shell script plays the worker' : false);
}

class _Lines {
  final _controller = StreamController<List<int>>();
  late final sink = IOSink(_controller.sink);
  final _buffer = StringBuffer();

  _Lines() {
    _controller.stream.listen((bytes) => _buffer.write(String.fromCharCodes(bytes)));
  }

  String get text => _buffer.toString();
}
