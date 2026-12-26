import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show GrpcError;
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/daemon/endpoint.dart';
import 'package:niko_desktop/gen/daemon/started_service.pb.dart';
import 'package:niko_desktop/gen/experimental/boxdd/desktop_service.pbenum.dart';
import 'package:niko_desktop/gen/niko/v1/niko_service.pb.dart' as nk;
import 'package:niko_desktop/state/connection_controller.dart';

import 'fake_daemon_server.dart';

/// Waits for [condition] with real time: these tests talk gRPC over a socket of 127.0.0.1.
Future<void> until(bool Function() condition, String what) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('timed out waiting for $what');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  late FakeDaemonServer server;
  late ConnectionController controller;

  ConnectionController link(int port, {Future<String> Function()? config}) => ConnectionController(
        daemon: GrpcDaemon.dev(DevEndpoint.parse('127.0.0.1:$port')!),
        loadConfig: config ?? () async => '{"log": {}}',
        retry: const Duration(milliseconds: 100),
        trafficInterval: const Duration(milliseconds: 50),
      );

  setUp(() async {
    server = FakeDaemonServer();
    await server.serve();
  });

  tearDown(() async {
    controller.dispose();
    await server.shutdown();
  });

  test('a new installation: the service that has no owner is claimed and answers', () async {
    controller = link(server.port)..attach();
    await until(() => controller.link == LinkPhase.ready, 'the daemon');
    expect(server.ownership, DaemonOwnership.DAEMON_OWNERSHIP_CALLER);
    await until(() => server.statusAsked > 0, 'the status asked');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect((controller.link, controller.drops), (LinkPhase.ready, 0));
  });

  test('the button starts the config, the status and the rates follow, a second press stops', () async {
    controller = link(server.port)..attach();
    expect(controller.link, LinkPhase.connecting);
    await until(() => controller.link == LinkPhase.ready, 'the daemon');
    expect(controller.daemonVersion, '1.14.0-fake');
    expect(controller.service.phase, ServicePhase.idle);

    final seen = <ServicePhase>[];
    controller.addListener(() {
      if (seen.isEmpty || seen.last != controller.service.phase) seen.add(controller.service.phase);
    });
    await controller.toggle();
    expect(server.configs, ['{"log": {}}']);
    await until(() => controller.service.phase == ServicePhase.started, 'the core up');
    await until(() => controller.startedAt != null, 'the start time');
    expect(controller.startedAt!.toUtc(), server.startedAt);
    // 4096 bytes down and 1024 up every 50 ms: as bytes a second
    await until(() => (controller.traffic?.down ?? 0) > 0, 'traffic');
    expect(controller.traffic!.down, 4096 * 20);
    expect(controller.traffic!.up, 1024 * 20);
    expect(controller.traffic!.downTotal, greaterThanOrEqualTo(4096));

    await controller.toggle();
    expect(server.stops, 1);
    await until(() => controller.service.phase == ServicePhase.idle, 'the core down');
    expect(controller.traffic, isNull);
    expect(controller.startedAt, isNull);
    // idle first: the press itself is told before the daemon answers it
    expect(seen, [
      ServicePhase.idle,
      ServicePhase.starting,
      ServicePhase.started,
      ServicePhase.stopping,
      ServicePhase.idle,
    ]);
  });

  test('a config the daemon refuses: its words, and nothing started', () async {
    server.startError = 'decode config at line 1: unknown field "outbound"';
    controller = link(server.port)..attach();
    await until(() => controller.link == LinkPhase.ready, 'the daemon');
    await controller.toggle();
    expect(controller.actionError, 'decode config at line 1: unknown field "outbound"');
    expect(controller.busy, isFalse);
    expect(controller.service.phase, ServicePhase.idle);
    // the next press tries again and clears the error
    server.startError = null;
    await controller.toggle();
    expect(controller.actionError, isEmpty);
    await until(() => controller.service.phase == ServicePhase.started, 'the core up');
  });

  test('a config that cannot be read is said, and the daemon is not asked', () async {
    controller = link(server.port, config: () async => throw const FormatException('no such file'))..attach();
    await until(() => controller.link == LinkPhase.ready, 'the daemon');
    await controller.toggle();
    expect(controller.actionError, contains('no such file'));
    expect(server.configs, isEmpty);
  });

  test('a start that fails in the core is the status FATAL with its reason', () async {
    controller = link(server.port)..attach();
    await until(() => controller.link == LinkPhase.ready, 'the daemon');
    server.push(ServiceStatus_Type.FATAL, 'start service: listen tcp 127.0.0.1:2080: bind: address already in use');
    await until(() => controller.service.phase == ServicePhase.fatal, 'the failure');
    expect(controller.service.error, contains('address already in use'));
  });

  test('a daemon that goes away is asked again, and found when it is back', () async {
    controller = link(server.port)..attach();
    await until(() => controller.link == LinkPhase.ready, 'the daemon');
    await controller.toggle();
    await until(() => controller.service.phase == ServicePhase.started, 'the core up');
    final port = server.port;
    await server.shutdown();
    await until(() => controller.link == LinkPhase.lost, 'the loss');
    expect(controller.linkError, isNotEmpty);
    // nothing is claimed about a core that cannot be asked
    expect(controller.service.phase, ServicePhase.idle);
    expect(controller.traffic, isNull);
    // a press does nothing meanwhile
    await controller.toggle();
    expect(controller.busy, isFalse);

    server = FakeDaemonServer();
    await server.serve(port);
    await until(() => controller.link == LinkPhase.ready, 'the daemon again');
    expect(controller.service.phase, ServicePhase.idle);
  });

  test('a daemon that answers its version and refuses the status: one quick try, then the usual pause', () async {
    server.refuseStatus = true;
    controller = link(server.port);
    final phases = <LinkPhase>[];
    controller.addListener(() {
      if (phases.isEmpty || phases.last != controller.link) phases.add(controller.link);
    });
    controller.attach();
    await Future<void>.delayed(const Duration(milliseconds: 400));
    // a loop would have asked hundreds of times by now; the pause of 100 ms lets four or five through
    expect(server.statusAsked, lessThan(10));
    // the status never answered: the quick relink stays spent, exactly one
    expect(controller.drops, 1);
    // after the first loss every try waits the pause: never `connecting` (the quick path) again
    final firstLost = phases.indexOf(LinkPhase.lost);
    expect(firstLost, greaterThan(0), reason: '$phases');
    expect(phases.sublist(firstLost), isNot(contains(LinkPhase.connecting)), reason: '$phases');
    // `ready` is passed through between nikoInfo and the refusal; the link always comes to rest on `lost`
    await until(() => controller.link == LinkPhase.lost, 'the pause');
  });

  test('no daemon at the address: lost, with a reason', () async {
    final port = server.port;
    await server.shutdown();
    controller = link(port)..attach();
    await until(() => controller.link == LinkPhase.lost, 'the refusal');
    expect(controller.linkError, isNotEmpty);
  });

  test('without a daemon there is nothing to ask', () async {
    controller = ConnectionController(daemon: null, loadConfig: null)..attach();
    expect(controller.link, LinkPhase.none);
    await controller.toggle();
    expect(controller.busy, isFalse);
  });

  // NikoService's Connect (D-MAIN-04): the window connects the daemon's selected profile and asks what runs after
  group('Connect through NikoService', () {
    ConnectionController niko() => ConnectionController(
          daemon: GrpcDaemon.dev(DevEndpoint.parse('127.0.0.1:${server.port}')!),
          loadConfig: null,
          retry: const Duration(milliseconds: 100),
          trafficInterval: const Duration(milliseconds: 50),
        );

    nk.Connection ran(int id, String name, String mode) =>
        nk.Connection(running: true, profileId: Int64(id), name: name, mode: mode);

    setUp(() => server.niko = true);

    test('its own deadline is above what the daemon takes: 90 s, then 2 minutes, then its builds', () async {
      // nikod: startTime 90 s and restoreTime 2 minutes (connected.go), nikoctl's whole call 4 minutes
      expect(GrpcDaemon.connectDeadline, greaterThan(const Duration(minutes: 4)));
      controller = niko()..attach();
      await until(() => controller.link == LinkPhase.ready, 'the daemon');
      expect(controller.connectsProfile, isTrue);
      await controller.toggle();
      expect(server.connects, hasLength(1));
      // the deadline the daemon saw, as the time that was left of it when the call came
      final left = server.connectDeadlines.single!;
      expect(left, greaterThan(const Duration(minutes: 4, seconds: 30)));
      expect(left, lessThanOrEqualTo(GrpcDaemon.connectDeadline));
      expect(controller.failure, isNull);
      expect(controller.connection!.profileId, 7);
    });

    test('a Connect that fails and brings the earlier profile back: the failure, and what runs from Info.connection',
        () async {
      controller = niko()..attach();
      await until(() => controller.link == LinkPhase.ready, 'the daemon');
      server.onConnect = (request) async {
        // the core stopped the profile that ran and refused the config; nikod started the profile again
        server.push(ServiceStatus_Type.STARTING);
        server.push(ServiceStatus_Type.STARTED);
        server.connection = ran(5, 'Старый', 'vpn');
        throw GrpcError.unknown('start service: unknown field "x"; connected again through Старый (id 5)');
      };
      await controller.toggle();
      expect(controller.failure!.connect, isTrue);
      expect(controller.failure!.code, 2);
      expect(controller.failure!.message, contains('unknown field "x"'));
      // what runs is the daemon's word, not the sentence's tail
      expect(controller.connection!.running, isTrue);
      expect(controller.connection!.named, isTrue);
      expect((controller.connection!.profileId, controller.connection!.name, controller.connection!.connectMode),
          (5, 'Старый', ConnectMode.vpn));
      await until(() => controller.service.phase == ServicePhase.started, 'the core up');
    });

    test('a Connect that fails and leaves nothing: not connected', () async {
      controller = niko()..attach();
      await until(() => controller.link == LinkPhase.ready, 'the daemon');
      server.onConnect = (request) async {
        server.push(ServiceStatus_Type.FATAL, 'start service: bind: address already in use');
        server.connection = nk.Connection(running: false);
        throw GrpcError.unknown('start service: bind: address already in use; not connected');
      };
      await controller.toggle();
      expect(controller.failure!.connect, isTrue);
      expect(controller.connection!.running, isFalse);
      expect(controller.connection!.profileId, 0);
      expect(controller.busy, isFalse);
    });

    test('a daemon that does not say what runs (before 1.69.2): nothing is claimed', () async {
      server.connection = null;
      server.onConnect = (request) async => server.push(ServiceStatus_Type.STARTED);
      controller = niko()..attach();
      await until(() => controller.link == LinkPhase.ready, 'the daemon');
      expect(controller.connection, isNull);
      await controller.toggle();
      expect(controller.connection, isNull);
    });

    test('the press during a Connect cancels it: the stop waits for the start, which ends with nothing running',
        () async {
      controller = niko()..attach();
      await until(() => controller.link == LinkPhase.ready, 'the daemon');
      final held = Completer<void>();
      server.onConnect = (request) async {
        server.push(ServiceStatus_Type.STARTING);
        await held.future;
        // the start failed; the stop that came meanwhile won over the profile that would be brought back
        server.push(ServiceStatus_Type.FATAL, 'start service: refused');
        throw GrpcError.unknown('start service: refused; not connected: Старый (id 5) was stopped and did not start '
            'again (the service was stopped meanwhile)');
      };
      final first = controller.toggle();
      await until(() => server.connects.isNotEmpty && controller.connecting, 'the Connect on its way');
      expect(controller.busy, isTrue);
      final cancel = controller.toggle();
      await until(() => controller.cancelling, 'the cancel');
      // the stop is on its way with the Connect's own time, and waits for the daemon's lock
      await until(() => server.stopDeadlines.isNotEmpty, 'the stop at the daemon');
      expect(server.stopDeadlines.single!, greaterThan(const Duration(minutes: 4, seconds: 30)));
      expect(server.stops, 0);
      held.complete();
      await first;
      await cancel;
      expect(server.stops, 1);
      // the press asked for this end: not a failure of the Connect
      expect(controller.failure, isNull);
      expect(controller.actionError, isEmpty);
      expect(controller.cancelling, isFalse);
      expect(controller.busy, isFalse);
      expect(controller.connection!.running, isFalse);
    });

    group('a change of the settings while connected', () {
      Future<void> connected({int profile = 7, String mode = 'proxy'}) async {
        server.connection = ran(profile, 'p$profile', mode);
        server.push(ServiceStatus_Type.STARTED);
        controller = niko()..attach();
        await until(() => controller.connection?.named == true && controller.service.phase == ServicePhase.started, 'it runs');
      }

      Future<void> settled() => Future<void>.delayed(ConnectionController.settle + const Duration(milliseconds: 400));

      test('started again once: the profile that runs, in its mode, not the selected one', () async {
        await connected(profile: 5, mode: 'vpn');
        controller.configChanged();
        controller.configChanged();
        await settled();
        expect(server.connects, hasLength(1));
        expect((server.connects.single.profileId, server.connects.single.mode), (Int64(5), nk.ConnectRequest_Mode.VPN));
      });

      test('stopped meanwhile by another client: not started again', () async {
        await connected();
        controller.configChanged();
        server.push(ServiceStatus_Type.IDLE);
        await until(() => controller.service.phase == ServicePhase.idle, 'the stop');
        await settled();
        expect(server.connects, isEmpty);
      });

      test('the mode chosen while it starts again is taken after it, and the change with it', () async {
        await connected();
        final held = Completer<void>();
        server.onConnect = (request) async {
          if (server.connects.length == 1) await held.future;
          server.connection = ran(7, 'p7', request.mode == nk.ConnectRequest_Mode.VPN ? 'vpn' : 'proxy');
        };
        controller.configChanged();
        await until(() => controller.connecting, 'the start');
        controller.configChanged();
        await controller.switchMode(ConnectMode.vpn);
        held.complete();
        await until(() => server.connects.length == 2 && !controller.busy, 'the second start');
        expect(server.connects.last.mode, nk.ConnectRequest_Mode.VPN);
        expect(controller.connection!.connectMode, ConnectMode.vpn);
        await settled();
        expect(server.connects, hasLength(2));
      });
    });
  });
}
