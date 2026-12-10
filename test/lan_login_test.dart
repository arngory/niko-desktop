import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/daemon/endpoint.dart';
import 'package:niko_desktop/gen/niko/v1/niko_service.pbgrpc.dart' as niko;

/// What the window sends of the LAN's access and its login (D-SET-27, arngory/niko#247): the daemon's NikoService as
/// a server that keeps the requests it was asked, UpdateSettings over gRPC as the window's client makes it.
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

  test('the switch and the password go in one UpdateSettings, each field named', () async {
    const password = 'test-password-16';
    final kept = await daemon.updateSettings({'allowAccess': true, 'mixedPassword': password});
    expect(niko_.updates, hasLength(1), reason: 'one request: no moment with the access on and no login of the user\'s');
    final update = niko_.updates.single;
    expect(update.fields, unorderedEquals(['allow_access', 'mixed_password']));
    expect(update.settings.allowAccess, isTrue);
    expect(update.settings.mixedPassword, password);
    expect((kept['allowAccess'], kept['mixedPassword']), (true, password));
  });

  test('a switch alone names only itself', () async {
    await daemon.updateSettings({'allowAccess': false});
    expect(niko_.updates.single.fields, ['allow_access']);
    expect(niko_.updates.single.settings.mixedPassword, isEmpty);
  });
}

class _Niko extends niko.NikoServiceBase {
  final updates = <niko.SettingsUpdate>[];

  @override
  Future<niko.Settings> updateSettings(ServiceCall call, niko.SettingsUpdate request) async {
    updates.add(request);
    return request.settings;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw GrpcError.unimplemented();
}
