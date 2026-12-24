import 'dart:io';

import 'package:flutter/widgets.dart';

import 'app.dart';
import 'daemon/daemon.dart';
import 'daemon/endpoint.dart';
import 'daemon/release.dart';
import 'platform/autostart.dart';
import 'platform/desktop_integration.dart';
import 'platform/link_handler.dart';
import 'platform/links.dart';
import 'platform/places.dart';
import 'platform/updates.dart';
import 'state/connection_controller.dart';
import 'state/window_settings.dart';

/// The development link is compiled in only when asked for: `--dart-define=NIKO_DEV=true`. A build without it has
/// no way to reach a daemon over TCP at all, whatever its arguments say; a release is built without it.
const _dev = bool.fromEnvironment('NIKO_DEV');

/// `niko --daemon 127.0.0.1:<port> --config <file.json>` (development builds): the daemon started as
/// `nikod run --listen 127.0.0.1:<port>`, and the ready config the connect button starts. Without `--daemon`, and in
/// a release, the daemon installed as a service, by this system's way to it (lib/daemon/release.dart).
///
/// `niko --check-daemon`: whether the window reaches the daemon, said on stdout or stderr and by the exit code, with no
/// window shown. With `--without-service`, a daemon of the window's own (lib/daemon/release.dart), started for it.
///
/// `niko --install-update <setup.exe>`: the service installs that newer version, as the settings' button has it do, with
/// no window shown.
///
/// `niko <link>`: a link of Niko's (`sn://…`, an invite), as the system starts the window where the user made it the
/// links' handler; Добавление opens with it, and nothing is added until the user presses Add.
Future<void> main(List<String> arguments) async {
  Daemon? daemon;
  var address = '';
  File? config;
  // all of the development link stands in this branch: without NIKO_DEV the compiler drops it whole, and the gRPC
  // client over TCP with it
  if (_dev) {
    for (var i = 0; i + 1 < arguments.length; i++) {
      if (arguments[i] == '--daemon') {
        final endpoint = DevEndpoint.parse(arguments[i + 1]);
        if (endpoint == null) {
          stderr.writeln('--daemon takes 127.0.0.1:<port> and nothing else');
          exit(2);
        }
        daemon = GrpcDaemon.dev(endpoint);
        address = endpoint.toString();
      } else if (arguments[i] == '--config') {
        config = File(arguments[i + 1]);
      }
    }
  }
  // the view chosen last time, before the first frame: the window does not open in one view and turn to the other; and
  // whether it runs a daemon of its own in place of the service
  final settings = await WindowSettings.load(settingsFile());
  WithoutService? withoutService;
  if (daemon == null) {
    final link = releaseLink(
      withoutService: settings.withoutService || arguments.contains('--without-service'),
      portable: portable(Platform.resolvedExecutable),
    );
    daemon = link?.daemon;
    withoutService = link?.withoutService;
  }
  if (arguments.contains('--check-daemon')) {
    final code = await checkDaemon(daemon, stdout, stderr);
    await Future.wait([stdout.flush(), stderr.flush()]).timeout(const Duration(seconds: 2), onTimeout: () => []);
    exit(code);
  }
  if (arguments case ['--install-update', final path]) {
    final code = await installUpdate(daemon, path, stdout, stderr);
    await Future.wait([stdout.flush(), stderr.flush()]).timeout(const Duration(seconds: 2), onTimeout: () => []);
    exit(code);
  }
  final file = config;
  final controller = ConnectionController(
    daemon: daemon,
    // read at each press: the file may be edited between two starts
    loadConfig: file?.readAsString,
    withoutService: withoutService,
  )..attach();
  // the runner's channel is listened to before the first frame: the binding is there first
  WidgetsFlutterBinding.ensureInitialized();
  runApp(NikoApp(
    controller: controller,
    settings: settings,
    daemonAddress: address,
    configName: file == null ? '' : file.uri.pathSegments.last,
    desktop: DesktopIntegration(),
    autostart: Autostart.forPlatform(),
    links: LinkHandler.forPlatform(),
    initialLink: linkFromArguments(arguments),
    updateKind: updateKind(Platform.resolvedExecutable),
  ));
}
