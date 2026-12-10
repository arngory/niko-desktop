import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'places.dart' show safeFileName;

/// Writes [data] as a new file named [name] in [directory], made so that nobody but its owner may read it: what a
/// file of the user's keys needs (a configuration backup). Never over a file already there: `name (2).ext` and on,
/// as [saveNew] names them.
///
/// On Linux the file is made by libc's open(2) with O_CREAT|O_EXCL and the mode 0600, so it is the user's alone
/// before any byte is in it (Dart's File.create takes no mode, and a file made by the umask is 0644 for a while,
/// however soon a chmod comes). It is written as a temporary file beside the target, synced, and renamed into place:
/// the target holds the whole file or is not there at all. On Windows the file is made in the user's own folder,
/// whose access list is the user's; the window says the file holds keys. Elsewhere it is refused.
///
/// What fails is said in its own words and the path, never with any of [data] in it. [onTemp] is the tests': called
/// with the temporary file's path once it is made and before anything is written into it.
Future<File> saveSecretNew(
  Directory directory,
  String name,
  List<int> data, {
  @visibleForTesting void Function(String tempPath)? onTemp,
}) async {
  if (Platform.isLinux) return _saveLinux(directory, name, data, onTemp);
  if (Platform.isWindows) return _saveWindows(directory, name, data, onTemp);
  throw UnsupportedError('a file of keys is written on Linux and Windows alone');
}

/// The first of `name.ext`, `name (2).ext`... that names nothing in [directory] now.
String _freeName(Directory directory, String name) {
  final safe = safeFileName(name);
  final dot = safe.indexOf('.', 1);
  final stem = dot < 0 ? safe : safe.substring(0, dot);
  final extension = dot < 0 ? '' : safe.substring(dot);
  for (var n = 1; n < 1000; n++) {
    final path = '${directory.path}${Platform.pathSeparator}${n == 1 ? stem : '$stem ($n)'}$extension';
    if (FileSystemEntity.typeSync(path, followLinks: false) == FileSystemEntityType.notFound) return path;
  }
  throw FileSystemException('no free name for $safe', directory.path);
}

/// A hidden name beside the target that nobody can guess ahead: the temporary file's.
String _tempName(Directory directory) {
  final random = Random.secure();
  final tag = List.generate(12, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  return '${directory.path}${Platform.pathSeparator}.niko-$tag.part';
}

void _deleteQuietly(String path) {
  try {
    File(path).deleteSync();
  } catch (_) {
    // gone already, or not made
  }
}

Future<File> _saveWindows(Directory directory, String name, List<int> data, void Function(String)? onTemp) async {
  for (var attempt = 0; attempt < 5; attempt++) {
    final temp = File(_tempName(directory));
    try {
      await temp.create(exclusive: true);
    } on FileSystemException {
      continue;
    }
    try {
      onTemp?.call(temp.path);
      await temp.writeAsBytes(data, flush: true);
      return await temp.rename(_freeName(directory, name));
    } catch (_) {
      _deleteQuietly(temp.path);
      throw FileSystemException('the file was not written', directory.path);
    }
  }
  throw FileSystemException('no temporary file could be made', directory.path);
}

// Linux's open(2) flags, the same on x86-64 and arm64 (asm-generic/fcntl.h).
const _oWronly = 0x1;
const _oCreat = 0x40;
const _oExcl = 0x80;
const _oCloexec = 0x80000;
const _secretMode = 0x180; // 0600

/// libc as the writing needs it: open, write, fsync, close; malloc and free for the bytes handed to write.
final class _Libc {
  _Libc() : _lib = DynamicLibrary.process();

  final DynamicLibrary _lib;

  late final open = _lib
      .lookupFunction<
        Int32 Function(Pointer<Uint8>, Int32, VarArgs<(Uint32,)>),
        int Function(Pointer<Uint8>, int, int)
      >('open');
  late final write = _lib
      .lookupFunction<IntPtr Function(Int32, Pointer<Uint8>, Size), int Function(int, Pointer<Uint8>, int)>('write');
  late final fsync = _lib.lookupFunction<Int32 Function(Int32), int Function(int)>('fsync');
  late final close = _lib.lookupFunction<Int32 Function(Int32), int Function(int)>('close');
  late final malloc = _lib.lookupFunction<Pointer<Uint8> Function(Size), Pointer<Uint8> Function(int)>('malloc');
  late final free = _lib.lookupFunction<Void Function(Pointer<Uint8>), void Function(Pointer<Uint8>)>('free');

  /// [bytes] in memory of libc's, which the caller frees; [nul] ends them with a 0 (a path).
  Pointer<Uint8> copy(List<int> bytes, {bool nul = false}) {
    final size = bytes.length + (nul ? 1 : 0);
    final buffer = malloc(size == 0 ? 1 : size);
    if (buffer == nullptr) throw const FileSystemException('out of memory');
    buffer.asTypedList(size == 0 ? 1 : size).setAll(0, bytes);
    if (nul) buffer[bytes.length] = 0;
    return buffer;
  }

  /// Opens [path] as open(2) does with [flags] and [mode]: the descriptor, or -1.
  int openPath(String path, int flags, int mode) {
    final name = copy(utf8.encode(path), nul: true);
    try {
      return open(name, flags, mode);
    } finally {
      free(name);
    }
  }

  /// Writes all of [data] to [fd]: false where write(2) failed.
  bool writeAll(int fd, List<int> data) {
    if (data.isEmpty) return true;
    final buffer = copy(data);
    try {
      var done = 0;
      while (done < data.length) {
        final n = write(fd, buffer + done, data.length - done);
        if (n <= 0) return false;
        done += n;
      }
      return true;
    } finally {
      // the bytes are the user's keys: not left in freed memory
      buffer.asTypedList(data.length).fillRange(0, data.length, 0);
      free(buffer);
    }
  }
}

Future<File> _saveLinux(Directory directory, String name, List<int> data, void Function(String)? onTemp) async {
  final libc = _Libc();
  for (var attempt = 0; attempt < 5; attempt++) {
    final temp = _tempName(directory);
    final fd = libc.openPath(temp, _oWronly | _oCreat | _oExcl | _oCloexec, _secretMode);
    if (fd < 0) {
      // a name taken meanwhile is tried again; a folder that takes no file fails each time
      continue;
    }
    var open = true;
    try {
      onTemp?.call(temp);
      if (!libc.writeAll(fd, data) || libc.fsync(fd) != 0) {
        throw FileSystemException('the file was not written', directory.path);
      }
      open = false;
      if (libc.close(fd) != 0) throw FileSystemException('the file was not written', directory.path);
      final target = File(temp).renameSync(_freeName(directory, name));
      _syncDirectory(libc, directory);
      return target;
    } catch (error) {
      if (open) libc.close(fd);
      _deleteQuietly(temp);
      throw error is FileSystemException ? error : FileSystemException('the file was not written', directory.path);
    }
  }
  throw FileSystemException('no file could be made', directory.path);
}

/// The rename kept on the disk too: the folder synced (best effort; a folder that cannot be opened keeps the file).
void _syncDirectory(_Libc libc, Directory directory) {
  final fd = libc.openPath(directory.path, _oCloexec, 0);
  if (fd < 0) return;
  libc.fsync(fd);
  libc.close(fd);
}
