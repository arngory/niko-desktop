import 'dart:io';

import '../daemon/daemon.dart' show UpdateKind;
import '../daemon/release.dart' show portable;

/// Which of a release's files updates the window at [executable]; null for one the user built or put there otherwise.
UpdateKind? updateKind(String executable, {bool? windows, bool? linux}) {
  if (windows ?? Platform.isWindows) {
    if (portable(executable)) return UpdateKind.portable;
    // laid out as the installer lays it out (packaging/windows/niko.nsi)
    final separator = Platform.pathSeparator;
    final daemon = [File(executable).parent.path, 'resources', 'daemon', 'niko-daemon.exe'].join(separator);
    return File(daemon).existsSync() ? UpdateKind.setup : null;
  }
  // the Debian package's place (packaging/linux/build_deb.sh)
  return (linux ?? Platform.isLinux) && executable == '/usr/lib/niko/niko' ? UpdateKind.deb : null;
}

/// The page of the release [version] (X.Y.Z), its address made here and not taken from an answer; null for no version.
Uri? releasePage(String version) => RegExp(r'^\d{1,4}\.\d{1,4}\.\d{1,4}$').hasMatch(version)
    ? Uri.https('github.com', '/arngory/niko-desktop/releases/tag/v$version')
    : null;

/// Opens [page] in the user's browser; false where nothing opened it.
Future<bool> openPage(Uri page) async {
  try {
    if (Platform.isWindows) {
      final system = Platform.environment['SystemRoot'] ?? r'C:\Windows';
      await Process.start('$system\\System32\\rundll32.exe', ['url.dll,FileProtocolHandler', '$page'],
          mode: ProcessStartMode.detached);
      return true;
    }
    if (Platform.isLinux) {
      final result = await Process.run('xdg-open', ['$page']).timeout(const Duration(seconds: 10));
      return result.exitCode == 0;
    }
  } catch (_) {
    // no such program, or it did not answer
  }
  return false;
}

/// [path] as one word of a shell's command.
String shellWord(String path) => "'${path.replaceAll("'", r"'\''")}'";
