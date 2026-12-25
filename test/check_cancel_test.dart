import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/daemon/endpoint.dart';
import 'package:niko_desktop/gen/niko/v1/niko_service.pbgrpc.dart' as niko;

/// The calls that measure profiles, over gRPC as the window makes them: a window that stops one ends it at once, not
/// with the next step, which a silent node may be a minute away from.
void main() {
  late Server server;
  late _Niko niko_;
  late GrpcDaemon daemon;

  setUp(() async {
    niko_ = _Niko();
    server = Server.create(services: [niko_]);
    await server.serve(address: '127.0.0.1', port: 0);
    daemon = GrpcDaemon.dev(DevEndpoint.parse('127.0.0.1:${server.port}')!);
  });

  tearDown(() async {
    await daemon.close();
    await server.shutdown();
  });

  // past the step that came: the call waits for the next one
  Future<void> between() => Future.delayed(const Duration(milliseconds: 200));

  test('a stopped check of a node ends in the daemon between two steps', () async {
    final first = Completer<NodeCheckStep>();
    final running = daemon.checkNode('n1').listen(first.complete);
    niko_.check.add(niko.NodeCheck(way: niko.NodeWay(carrier: 'udp')));
    expect((await first.future as NodeWay).carrier, 'udp');
    await between();
    await running.cancel().timeout(const Duration(seconds: 3));
    await niko_.checkEnded.future.timeout(const Duration(seconds: 3));
  });

  test('a stopped test of the profiles ends in the daemon between two profiles', () async {
    final first = Completer<ProfileTest>();
    final running = daemon.testProfiles(groupId: 1).listen(first.complete);
    niko_.tests.add(niko.TaskProgress(test: niko.ProfileTest(id: Int64(7))));
    await first.future;
    await between();
    await running.cancel().timeout(const Duration(seconds: 3));
    await niko_.testsEnded.future.timeout(const Duration(seconds: 3));
  });

  test('a test of the profiles that failed as a whole is an error after the results it had', () async {
    niko_.tests
      ..add(niko.TaskProgress(test: niko.ProfileTest(id: Int64(7))))
      ..add(niko.TaskProgress(done: true, code: StatusCode.unavailable, error: 'the daemon stops'));
    await expectLater(
      daemon.testProfiles(groupId: 1),
      emitsInOrder([isA<ProfileTest>(), emitsError(isA<GrpcError>()), emitsDone]),
    );
  });
}

class _Niko extends niko.NikoServiceBase {
  final checkEnded = Completer<void>();
  final testsEnded = Completer<void>();
  late final check = StreamController<niko.NodeCheck>(onCancel: checkEnded.complete);
  late final tests = StreamController<niko.TaskProgress>(onCancel: testsEnded.complete);

  @override
  Stream<niko.NodeCheck> checkNode(ServiceCall call, niko.NodeId request) => check.stream;

  @override
  Stream<niko.TaskProgress> testProfiles(ServiceCall call, niko.TestRequest request) => tests.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw GrpcError.unimplemented();
}
