import 'dart:ffi';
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

/// Why Niko's installer did not install its version, as it left it in the list of programs (packaging/windows/niko.nsi);
/// empty where it said nothing. Asked of the registry itself: `reg.exe` answers in another code page than Dart reads.
Future<String> installerError() async {
  if (!Platform.isWindows) return '';
  final kernel = DynamicLibrary.open('kernel32.dll');
  final alloc = kernel.lookupFunction<Pointer<Void> Function(Uint32, Size), Pointer<Void> Function(int, int)>('LocalAlloc');
  final free = kernel.lookupFunction<Pointer<Void> Function(Pointer<Void>), Pointer<Void> Function(Pointer<Void>)>('LocalFree');
  final read = DynamicLibrary.open('advapi32.dll').lookupFunction<
      Int32 Function(IntPtr, Pointer<Uint16>, Pointer<Uint16>, Uint32, Pointer<Void>, Pointer<Void>, Pointer<Uint32>),
      int Function(int, Pointer<Uint16>, Pointer<Uint16>, int, Pointer<Void>, Pointer<Void>, Pointer<Uint32>)>('RegGetValueW');
  const zeroed = 0x40, localMachine = 0x80000002, string = 0x2, of64 = 0x10000, most = 8192;
  Pointer<Uint16> text(String value) {
    final units = value.codeUnits;
    final made = alloc(zeroed, (units.length + 1) * 2).cast<Uint16>();
    if (made != nullptr) made.asTypedList(units.length).setAll(0, units);
    return made;
  }

  final key = text(r'Software\Microsoft\Windows\CurrentVersion\Uninstall\Niko'), name = text('LastError');
  final value = alloc(zeroed, most).cast<Uint16>();
  final size = alloc(zeroed, 4).cast<Uint32>();
  try {
    if ([key, name, value].contains(nullptr) || size == nullptr) return '';
    size.value = most;
    if (read(localMachine.toSigned(32), key, name, string | of64, nullptr, value.cast(), size) != 0) return '';
    // with its closing zero
    final length = size.value ~/ 2 - 1;
    return length <= 0 ? '' : String.fromCharCodes(value.asTypedList(length)).trim();
  } finally {
    for (final Pointer<NativeType> buffer in [key, name, value, size]) {
      if (buffer != nullptr) free(buffer.cast());
    }
  }
}

/// [path] as one word of a shell's command.
String shellWord(String path) => "'${path.replaceAll("'", r"'\''")}'";
