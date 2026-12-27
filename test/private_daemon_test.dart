// The daemon without a service (D-STATE-SVC, slice 16 of Niko's docs/design/desktop-stage3.md): where it lies and how it
// is started; then, where NIKO_DAEMON names nikod's executable (CI: on Windows and on Linux), the real one: started by
// the window's switch, reached over its socket, a profile connected in proxy mode and a request through it, VPN mode
// refused, and all of it gone when the window goes back to the service. With NIKO_PROXY_TEST=1 (CI's Windows) the user's
// system proxy is the local one meanwhile, and as it was after.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/daemon/release.dart';
import 'package:niko_desktop/state/connection_controller.dart';

import 'real_daemon_test.dart' show listening, proxyValues, restoreProxyValues, until;

void main() {
  test('the daemon beside the window, its files and socket in the user\'s folders', () {
    final linux = PrivateDaemon.beside('/opt/niko/niko', const {
      'HOME': '/home/u',
      'XDG_RUNTIME_DIR': '/run/user/1000',
    }, windows: false)!;
    expect(linux.executable, '/opt/niko/nikod');
    expect(linux.socketFolder, '/run/user/1000/niko');
    expect(linux.arguments('/s'), [
      'private', '--socket', '/s', '--working-directory', '/home/u/.local/share/niko/daemon', //
      '--parent-pid', '$pid',
    ]);
    final bare = PrivateDaemon.beside('/opt/niko/niko', const {
      'HOME': '/home/u',
      'XDG_DATA_HOME': '/data',
      'XDG_RUNTIME_DIR': 'relative',
    }, windows: false)!;
    expect((bare.socketFolder, bare.workingDirectory), ('/data/niko/run', '/data/niko/daemon'));
    expect(PrivateDaemon.beside('/opt/niko/niko', const {}, windows: false), isNull);
    final windows = PrivateDaemon.beside(r'D:\Niko\niko.exe', const {
      'LOCALAPPDATA': r'C:\Users\u\AppData\Local',
    }, windows: true)!;
    expect(windows.executable, r'D:\Niko\resources\daemon\niko-daemon.exe');
    expect(windows.workingDirectory, r'C:\Users\u\AppData\Local\Niko\daemon');
    expect(windows.separator, r'\');
    expect(PrivateDaemon.beside(r'D:\Niko\niko.exe', const {}, windows: true), isNull);
  });

  test('one stopped is waited for: the next finds the folder free; one stopped before it started does not start', () async {
    final work = await Directory.systemTemp.createTemp('niko-private');
    addTearDown(() => work.delete(recursive: true));
    // as nikod does: the folder is held until the process ends, a while after its stdin
    final script = File('${work.path}/nikod')
      ..writeAsStringSync('''
#!/bin/sh
echo start >> "${work.path}/starts"
mkdir "${work.path}/held" 2> /dev/null || { echo "in use by another daemon" >&2; exit 1; }
echo "READY \$3"
cat > /dev/null
sleep 0.5
rmdir "${work.path}/held"
''');
    await Process.run('chmod', ['+x', script.path]);
    final own = PrivateDaemon(script.path, '${work.path}/run', '${work.path}/data', windows: false);
    final held = Directory('${work.path}/held');
    int starts() => File('${work.path}/starts').readAsLinesSync().length;
    final first = await own.ensure();
    own.stop();
    final second = await own.ensure();
    expect(second.path, isNot(first.path));
    expect(starts(), 2);
    own.stop();
    final third = own.ensure();
    own.stop();
    await expectLater(third, throwsStateError);
    await until(() => !held.existsSync(), 'the second to end');
    expect(starts(), 2);
    // and none of it is in the way of the next
    await own.ensure();
    own.stop();
    await until(() => !held.existsSync(), 'the last to end');
  }, skip: Platform.isWindows ? 'the daemon is a script' : false);

  final nikod = Platform.environment['NIKO_DAEMON'] ?? '';
  final systemProxy = Platform.isWindows && Platform.environment['NIKO_PROXY_TEST'] == '1';
  test(
    'the real daemon without a service',
    () async {
      final work = await Directory.systemTemp.createTemp('niko-private');
      final own = PrivateDaemon(nikod, '${work.path}${Platform.pathSeparator}run',
          '${work.path}${Platform.pathSeparator}data', windows: Platform.isWindows);
      // the service: nothing listens there
      final none = ClientChannel(
        InternetAddress(Platform.isWindows ? '127.0.0.1' : '${work.path}/none.sock',
            type: Platform.isWindows ? InternetAddressType.IPv4 : InternetAddressType.unix),
        port: 9,
        options: const ChannelOptions(
            credentials: ChannelCredentials.insecure(), connectTimeout: Duration(seconds: 1)),
      );
      final way = WithoutService(
        none,
        ClientTransportConnectorChannel(
          WorkerConnector(own.ensure),
          options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
        ),
        stopOwn: own.stop,
      );
      final daemon = GrpcDaemon(way.channel);
      final controller = ConnectionController(daemon: daemon, loadConfig: null, withoutService: way)..attach();
      final origin = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      origin.listen((request) => request.response
        ..write('through')
        ..close());
      addTearDown(() async {
        controller.dispose();
        own.stop();
        await daemon.close().timeout(const Duration(seconds: 5), onTimeout: () {});
        await origin.close(force: true);
        try {
          await work.delete(recursive: true);
        } catch (_) {
          // Windows may still hold a file of the daemon's
        }
      });
      await until(() => controller.link == LinkPhase.lost, 'no service');

      controller.setWithoutService(true);
      await until(() => controller.link == LinkPhase.ready, 'the window\'s own daemon');
      expect(controller.private, isTrue);
      final free = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = free.port;
      await free.close();
      // the system's proxy stays as it is unless asked: the test's machine may be someone's
      final before = systemProxy ? await proxyValues() : null;
      if (before != null) addTearDown(() => restoreProxyValues(before));
      await daemon.updateSettings({'mixedPort': port, 'systemProxy': systemProxy});
      // a proxy of the test's: HTTP CONNECT and plain requests answered by the origin itself
      final upstream = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(upstream.close);
      upstream.listen((client) {
        final head = <int>[];
        late final StreamSubscription<List<int>> reading;
        reading = client.listen((chunk) async {
          head.addAll(chunk);
          if (!latin1.decode(head).contains('\r\n\r\n')) return;
          reading.pause();
          final server = await Socket.connect(InternetAddress.loopbackIPv4, origin.port);
          client.write('HTTP/1.1 200 OK\r\n\r\n');
          server.listen(client.add, onDone: client.destroy, onError: (Object _) => client.destroy());
          reading
            ..onData(server.add)
            ..onDone(server.destroy)
            ..resume();
        }, onError: (Object _) {});
      });
      final added = await daemon.importLinks('http://127.0.0.1:${upstream.port}#own');
      await daemon.select(added.single);
      await controller.toggle(mode: ConnectMode.proxy);
      expect(controller.actionError, '');
      await until(() => controller.look == ConnectionLook.on, 'the connection');
      final client = HttpClient()..findProxy = (_) => 'PROXY 127.0.0.1:$port';
      addTearDown(() => client.close(force: true));
      final response = await (await client.getUrl(Uri.parse('http://example.test/'))).close();
      expect(await utf8.decodeStream(response), 'through');
      if (before != null) expect((await proxyValues())['ProxyServer']?.$2, contains('127.0.0.1:$port'));

      await expectLater(
        daemon.connect(0, mode: ConnectMode.vpn),
        throwsA(isA<GrpcError>().having((e) => e.code, 'code', StatusCode.failedPrecondition)),
      );
      expect(await listening(port), isTrue, reason: 'the refusal touched the running core');

      // not from under a running core; the window's end (its stdin) stops it with the daemon
      expect(controller.setWithoutService(false), isFalse);
      own.stop();
      await until(() async => !await listening(port), 'the core to end with its daemon');
      if (before != null) {
        await until(() async => mapEquals(await proxyValues(), before), 'the system proxy as it was');
      }
      // another one, as the next window's: its profile is there, and nothing runs by itself
      await until(() => controller.canLeaveDaemon, 'the window\'s own daemon again');
      expect(controller.private, isTrue);
      expect((await daemon.nikoInfo()).connection!.running, isFalse);
      expect(await daemon.selected(), added.single);
      expect(controller.setWithoutService(false), isTrue);
      await until(() => controller.link == LinkPhase.lost, 'the service again, which is not there');
    },
    skip: nikod.isEmpty ? 'NIKO_DAEMON names no daemon' : false,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
