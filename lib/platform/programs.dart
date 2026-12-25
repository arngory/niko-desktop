import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

/// The programs that run now for this user, their files' full paths, each once, by their names' order: what a rule or
/// the settings may name. The system's own services are left out. Read by the window, so with the user's rights alone.
Future<List<String>> runningPrograms() async {
  final own = Platform.resolvedExecutable;
  final paths = await Isolate.run(() => Platform.isWindows ? _windows() : _linux());
  final seen = <String>{};
  return [
    for (final path in paths)
      if (path != own && !_service(path) && seen.add(Platform.isWindows ? path.toLowerCase() : path)) path,
  ]..sort((a, b) {
      final byName = programName(a).toLowerCase().compareTo(programName(b).toLowerCase());
      return byName != 0 ? byName : a.compareTo(b);
    });
}

// Niko's own daemon: its connections are the core's, which no rule may send back into the core
bool _service(String path) => const {'niko-daemon.exe', 'nikod'}.contains(programName(path).toLowerCase());

/// A program's name as the core holds it against a process: its path's last part.
String programName(String path) => path.substring(path.lastIndexOf(RegExp(r'[/\\]')) + 1);

/// Every process whose file this user may know: the user's own.
List<String> _linux() {
  final paths = <String>[];
  for (final entry in Directory('/proc').listSync(followLinks: false)) {
    if (int.tryParse(programName(entry.path)) == null) continue;
    try {
      // a program updated while it runs: the core sees its path so too, but the next start is of the new file
      paths.add(Link('${entry.path}/exe').targetSync().replaceFirst(RegExp(r' \(deleted\)$'), ''));
    } on FileSystemException {
      // another user's, a thread of the kernel's, or gone meanwhile
    }
  }
  return paths;
}

/// Every process whose file this user may know, but those of Windows' own folder.
List<String> _windows() {
  final kernel = DynamicLibrary.open('kernel32.dll');
  final alloc = kernel.lookupFunction<Pointer<Void> Function(Uint32, Size), Pointer<Void> Function(int, int)>('LocalAlloc');
  final free = kernel.lookupFunction<Pointer<Void> Function(Pointer<Void>), Pointer<Void> Function(Pointer<Void>)>('LocalFree');
  final processes = kernel.lookupFunction<Int32 Function(Pointer<Uint32>, Uint32, Pointer<Uint32>),
      int Function(Pointer<Uint32>, int, Pointer<Uint32>)>('K32EnumProcesses');
  final open = kernel.lookupFunction<IntPtr Function(Uint32, Int32, Uint32), int Function(int, int, int)>('OpenProcess');
  final close = kernel.lookupFunction<Int32 Function(IntPtr), int Function(int)>('CloseHandle');
  final image = kernel.lookupFunction<Int32 Function(IntPtr, Uint32, Pointer<Uint16>, Pointer<Uint32>),
      int Function(int, int, Pointer<Uint16>, Pointer<Uint32>)>('QueryFullProcessImageNameW');

  const mostProcesses = 16384, mostName = 32768, limitedInformation = 0x1000;
  final ids = alloc(0, mostProcesses * 4).cast<Uint32>();
  final name = alloc(0, mostName * 2).cast<Uint16>();
  final size = alloc(0, 4).cast<Uint32>();
  try {
    if (ids == nullptr || name == nullptr || size == nullptr || processes(ids, mostProcesses * 4, size) == 0) return const [];
    final system = '${(Platform.environment['SystemRoot'] ?? r'C:\Windows').toLowerCase()}\\';
    final paths = <String>[];
    for (final id in ids.asTypedList(size.value ~/ 4).toList()) {
      final process = id == 0 ? 0 : open(limitedInformation, 0, id);
      if (process == 0) continue;
      size.value = mostName;
      if (image(process, 0, name, size) != 0) {
        final path = String.fromCharCodes(name.asTypedList(size.value));
        if (!path.toLowerCase().startsWith(system)) paths.add(path);
      }
      close(process);
    }
    return paths;
  } finally {
    for (final Pointer<NativeType> buffer in [ids, name, size]) {
      if (buffer != nullptr) free(buffer.cast());
    }
  }
}
