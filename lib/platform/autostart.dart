import 'dart:io';

/// Runs a program by its absolute path with its arguments as they are, no shell between: System32's `reg.exe` on
/// Windows, `chmod` of /bin or /usr/bin on Linux. Never a name to look up: Windows looks in the application's folder
/// and the current one before System32.
typedef ProcessRunner = Future<ProcessResult> Function(String executable, List<String> arguments);

Future<ProcessResult> _runProcess(String executable, List<String> arguments) => Process.run(executable, arguments);

/// The window started with the user's session («Запускать вместе с системой», D-SET-04): the window only, for this
/// user, never the daemon, which is a service of the system's and starts on its own. Off removes what on wrote and
/// nothing else.
abstract class AutostartBackend {
  Future<bool> isEnabled();

  /// Starts [executable] with the session; it is checked first ([AutostartPathError]).
  Future<void> enable(String executable);
  Future<void> disable();
}

/// A path that cannot be written where the system reads a command line: not absolute, or with a character that would
/// end the line or the quotes around it.
class AutostartPathError implements Exception {
  const AutostartPathError(this.path, this.why);

  final String path;
  final String why;

  @override
  String toString() => 'AutostartPathError: $why';
}

final _control = RegExp(r'[\x00-\x1f\x7f]');

/// Linux: an XDG autostart entry, `$XDG_CONFIG_HOME/autostart/<app-id>.desktop` (`~/.config` where XDG_CONFIG_HOME is
/// not an absolute path), mode 0644. Written beside and renamed over, so a link at its place is replaced, not
/// followed; [disable] removes that file only.
class LinuxAutostart implements AutostartBackend {
  LinuxAutostart({required this.environment, this.appId = defaultAppId, ProcessRunner? run})
    : _run = run ?? _runProcess;

  /// The window's application ID (linux/CMakeLists.txt, APPLICATION_ID): the entry is named by it.
  static const defaultAppId = 'io.niko.niko_desktop';

  final Map<String, String> environment;
  final String appId;
  final ProcessRunner _run;

  /// The entry; null where neither XDG_CONFIG_HOME nor HOME says where the user's configuration is.
  File? get entry {
    final config = environment['XDG_CONFIG_HOME'];
    if (config != null && config.startsWith('/')) return File('$config/autostart/$appId.desktop');
    final home = environment['HOME'];
    if (home == null || !home.startsWith('/')) return null;
    return File('$home/.config/autostart/$appId.desktop');
  }

  @override
  Future<bool> isEnabled() async {
    final file = entry;
    if (file == null) return false;
    try {
      if (FileSystemEntity.typeSync(file.path, followLinks: false) != FileSystemEntityType.file) return false;
      final lines = (await file.readAsString()).split('\n');
      return lines.any((line) => line.startsWith('Exec=')) &&
          !lines.contains('Hidden=true') &&
          !lines.contains('X-GNOME-Autostart-enabled=false');
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<void> enable(String executable) async {
    final file = entry;
    if (file == null) throw const FileSystemException('no HOME or XDG_CONFIG_HOME for the autostart entry');
    final exec = desktopExec(executable);
    await file.parent.create(recursive: true);
    final beside = File('${file.path}.new');
    // a leftover beside, a link included, is removed rather than written through
    await _remove(beside.path);
    await beside.writeAsString(
      [
        '[Desktop Entry]',
        'Type=Application',
        'Name=Niko',
        'Comment=Niko window',
        'Exec=$exec',
        'Terminal=false',
        'X-GNOME-Autostart-enabled=true',
        '',
      ].join('\n'),
      flush: true,
    );
    // 0644 whatever the umask; the system's chmod by its path, with its arguments as they are, the path after `--`
    final chmod = await _run(chmodPath(), ['0644', '--', beside.path]);
    if (chmod.exitCode != 0) {
      await beside.delete();
      throw FileSystemException('chmod: ${chmod.stderr}'.trim(), beside.path);
    }
    await beside.rename(file.path);
  }

  @override
  Future<void> disable() async {
    final file = entry;
    if (file != null) await _remove(file.path);
  }

  // the entry itself, a link included, never what a link points to; a folder in its place is not the window's
  static Future<void> _remove(String path) async {
    switch (FileSystemEntity.typeSync(path, followLinks: false)) {
      case FileSystemEntityType.link:
        await Link(path).delete();
      case FileSystemEntityType.file:
        await File(path).delete();
      default:
        break;
    }
  }

  /// The system's chmod: /bin's, or /usr/bin's where /bin has none.
  static String chmodPath() => File('/bin/chmod').existsSync() ? '/bin/chmod' : '/usr/bin/chmod';

  /// The `Exec` value that runs [path] with no arguments: the path in double quotes, `"`, `` ` ``, `$` and `\` escaped
  /// in them by a backslash (the Desktop Entry Specification's quoting), that backslash and `\` escaped once more as a
  /// string value is, and `%` doubled, which is not a field code. No shell reads it: the desktop splits it as the
  /// specification says.
  static String desktopExec(String path) {
    if (!path.startsWith('/')) throw AutostartPathError(path, 'not an absolute path');
    if (_control.hasMatch(path)) throw AutostartPathError(path, 'a control character in the path');
    final quoted = StringBuffer('"');
    for (final rune in path.runes) {
      final char = String.fromCharCode(rune);
      switch (char) {
        case r'\':
          quoted.write(r'\\\\');
        case '"' || '`' || r'$':
          quoted.write('\\\\$char');
        case '%':
          quoted.write('%%');
        default:
          quoted.write(char);
      }
    }
    quoted.write('"');
    return quoted.toString();
  }
}

/// Windows: the value `Niko` of `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`, this user's, which needs no
/// administrator; never HKLM. Written and removed by `<SystemRoot>\System32\reg.exe` with its arguments as they are (no
/// shell); the value is the executable's path in double quotes.
class WindowsAutostart implements AutostartBackend {
  WindowsAutostart({Map<String, String>? environment, ProcessRunner? run})
    : reg = regPath(environment ?? Platform.environment),
      _run = run ?? _runProcess;

  /// System32's reg.exe, by its full path.
  final String reg;

  static const runKey = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
  static const valueName = 'Niko';

  final ProcessRunner _run;

  /// `<SystemRoot>\System32\reg.exe`; SystemRoot that is not a drive's absolute path, or has a quote, `%` or a control
  /// character, is not taken: `C:\Windows` then.
  static String regPath(Map<String, String> environment) {
    var root = environment['SystemRoot'] ?? '';
    final valid =
        RegExp(r'^[A-Za-z]:\\').hasMatch(root) &&
        !root.contains('"') &&
        !root.contains('%') &&
        !_control.hasMatch(root);
    if (!valid) root = r'C:\Windows';
    while (root.endsWith(r'\')) {
      root = root.substring(0, root.length - 1);
    }
    return '$root\\System32\\reg.exe';
  }

  @override
  Future<bool> isEnabled() async {
    try {
      final result = await _run(reg, ['query', runKey, '/v', valueName]);
      return result.exitCode == 0;
    } on ProcessException {
      return false;
    }
  }

  @override
  Future<void> enable(String executable) async {
    final value = runValue(executable);
    final result = await _run(reg, ['add', runKey, '/v', valueName, '/t', 'REG_SZ', '/d', value, '/f']);
    if (result.exitCode != 0) throw ProcessException('reg', const ['add'], '${result.stderr}'.trim(), result.exitCode);
  }

  @override
  Future<void> disable() async {
    if (!await isEnabled()) return;
    final result = await _run(reg, ['delete', runKey, '/v', valueName, '/f']);
    if (result.exitCode != 0) {
      throw ProcessException('reg', const ['delete'], '${result.stderr}'.trim(), result.exitCode);
    }
  }

  /// The Run value for [path]: the path in double quotes. A path that is not a drive's or a share's, or that has a
  /// quote (which Windows does not allow in a name and would end the quotes), `%` (an environment variable to expand)
  /// or a control character, is refused.
  static String runValue(String path) {
    final absolute = RegExp(r'^[A-Za-z]:\\').hasMatch(path) || path.startsWith(r'\\');
    if (!absolute) throw AutostartPathError(path, 'not an absolute path');
    if (path.contains('"')) throw AutostartPathError(path, 'a quote in the path');
    if (path.contains('%')) throw AutostartPathError(path, 'a percent sign in the path');
    if (_control.hasMatch(path)) throw AutostartPathError(path, 'a control character in the path');
    if (!path.toLowerCase().endsWith('.exe')) throw AutostartPathError(path, 'not an .exe');
    return '"$path"';
  }
}

/// The setting's side: this system's backend, and the window's executable it starts.
class Autostart {
  Autostart({required this.backend, required this.executable});

  /// This system's, for the running window; null where the window has none (another system, no home).
  static Autostart? forPlatform({Map<String, String>? environment}) {
    final env = environment ?? Platform.environment;
    if (Platform.isWindows) return Autostart(backend: WindowsAutostart(), executable: Platform.resolvedExecutable);
    if (Platform.isLinux) {
      final backend = LinuxAutostart(environment: env);
      if (backend.entry == null) return null;
      // an AppImage runs from a mount of its own that is gone at the next login: the image itself is started
      final image = env['APPIMAGE'];
      return Autostart(
        backend: backend,
        executable: image != null && image.startsWith('/') ? image : Platform.resolvedExecutable,
      );
    }
    return null;
  }

  final AutostartBackend backend;
  final String executable;

  Future<bool> isEnabled() => backend.isEnabled();

  Future<void> setEnabled(bool enabled) => enabled ? backend.enable(executable) : backend.disable();
}
