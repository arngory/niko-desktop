import 'dart:io';

import 'autostart.dart';
import 'links.dart';

/// The window as this user's handler of Niko's links ([linkSchemes]): «Открывать ссылки Niko в этом окне». Written
/// only when the user turns the setting on, for this user alone; off removes what on wrote and nothing else. The
/// system then starts the window with the link as its argument (lib/platform/links.dart), or hands it to the window
/// that runs.
abstract class LinkHandlerBackend {
  Future<bool> isEnabled();

  /// Opens the links in [executable]; it is checked first ([AutostartPathError]).
  Future<void> enable(String executable);
  Future<void> disable();
}

/// Linux: a desktop entry of its own, `$XDG_DATA_HOME/applications/<app-id>-links.desktop` (`~/.local/share` where
/// XDG_DATA_HOME is not an absolute path), mode 0644, hidden from the menus, with `MimeType=x-scheme-handler/<scheme>;`
/// for each scheme; then `xdg-mime default` (by its absolute path) makes it the default for them, which writes
/// `$XDG_CONFIG_HOME/mimeapps.list`. Off removes the entry, and the entry's name from the lines of those schemes in
/// mimeapps.list; the handler that was the default before is not put back (xdg-mime does not keep it).
class LinuxLinkHandler implements LinkHandlerBackend {
  LinuxLinkHandler({
    required this.environment,
    this.appId = LinuxAutostart.defaultAppId,
    ProcessRunner? run,
    String? Function()? xdgMime,
  }) : _run = run ?? Process.run,
       _xdgMime = xdgMime ?? xdgMimePath;

  final Map<String, String> environment;
  final String appId;
  final ProcessRunner _run;
  final String? Function() _xdgMime;

  /// The entry's name, as xdg-mime and mimeapps.list know it.
  String get desktopId => '$appId-links.desktop';

  String? get _home {
    final home = environment['HOME'];
    return home != null && home.startsWith('/') ? home : null;
  }

  /// The entry; null where neither XDG_DATA_HOME nor HOME says where the user's data is.
  File? get entry {
    final data = environment['XDG_DATA_HOME'];
    if (data != null && data.startsWith('/')) return File('$data/applications/$desktopId');
    final home = _home;
    return home == null ? null : File('$home/.local/share/applications/$desktopId');
  }

  /// The user's mimeapps.list, as xdg-mime writes it.
  File? get mimeapps {
    final config = environment['XDG_CONFIG_HOME'];
    if (config != null && config.startsWith('/')) return File('$config/mimeapps.list');
    final home = _home;
    return home == null ? null : File('$home/.config/mimeapps.list');
  }

  /// The system's xdg-mime: /usr/bin's, or /bin's; null where there is none.
  static String? xdgMimePath() {
    for (final path in const ['/usr/bin/xdg-mime', '/bin/xdg-mime']) {
      if (File(path).existsSync()) return path;
    }
    return null;
  }

  /// The entry's text for [executable].
  static String entryText(String executable) => [
    '[Desktop Entry]',
    'Type=Application',
    'Name=Niko',
    'Comment=Niko links',
    // the link as one argument, after the path: `%u` is the specification's field code for a URL
    'Exec=${LinuxAutostart.desktopExec(executable)} %u',
    'Terminal=false',
    'NoDisplay=true',
    'MimeType=${[for (final scheme in linkSchemes) 'x-scheme-handler/$scheme;'].join()}',
    '',
  ].join('\n');

  @override
  Future<bool> isEnabled() async {
    final file = entry;
    return file != null && FileSystemEntity.typeSync(file.path, followLinks: false) == FileSystemEntityType.file;
  }

  @override
  Future<void> enable(String executable) async {
    final file = entry;
    if (file == null) throw const FileSystemException('no HOME or XDG_DATA_HOME for the desktop entry');
    final text = entryText(executable);
    await file.parent.create(recursive: true);
    final beside = File('${file.path}.new');
    // a leftover beside, a link included, is removed rather than written through
    await _remove(beside.path);
    await beside.writeAsString(text, flush: true);
    final chmod = await _run(LinuxAutostart.chmodPath(), ['0644', '--', beside.path]);
    if (chmod.exitCode != 0) {
      await beside.delete();
      throw FileSystemException('chmod: ${chmod.stderr}'.trim(), beside.path);
    }
    await beside.rename(file.path);
    // without xdg-mime the entry alone: the desktop may then offer it among the handlers, not as the default
    final xdgMime = _xdgMime();
    if (xdgMime == null) return;
    final result = await _run(xdgMime, [
      'default',
      desktopId,
      for (final scheme in linkSchemes) 'x-scheme-handler/$scheme',
    ]);
    if (result.exitCode != 0) {
      throw ProcessException(xdgMime, const ['default'], '${result.stderr}'.trim(), result.exitCode);
    }
  }

  @override
  Future<void> disable() async {
    final file = entry;
    if (file != null) await _remove(file.path);
    final list = mimeapps;
    if (list == null || FileSystemEntity.typeSync(list.path) != FileSystemEntityType.file) return;
    final before = await list.readAsString();
    final after = withoutHandler(before, desktopId);
    if (after != before) await list.writeAsString(after, flush: true);
  }

  /// [mimeapps] (a mimeapps.list's text) with [desktopId] taken out of the values of `x-scheme-handler/<scheme>` for
  /// [linkSchemes] in its [Default Applications] and [Added Associations]; a line left with no value goes. Every
  /// other line stays as it is.
  static String withoutHandler(String mimeapps, String desktopId) {
    final keys = {for (final scheme in linkSchemes) 'x-scheme-handler/$scheme'};
    var section = '';
    final out = <String>[];
    for (final line in mimeapps.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.startsWith('[')) section = trimmed;
      final equals = line.indexOf('=');
      if ((section == '[Default Applications]' || section == '[Added Associations]') &&
          equals > 0 &&
          keys.contains(line.substring(0, equals).trim())) {
        final values = line.substring(equals + 1).split(';').map((value) => value.trim());
        final kept = [
          for (final value in values)
            if (value.isNotEmpty && value != desktopId) value,
        ];
        if (kept.isEmpty) continue;
        if (kept.length != values.where((value) => value.isNotEmpty).length) {
          out.add('${line.substring(0, equals)}=${kept.join(';')};');
          continue;
        }
      }
      out.add(line);
    }
    return out.join('\n');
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
}

/// Windows: for each scheme, `HKCU\Software\Classes\<scheme>` (this user's, no administrator; never HKLM) with its
/// default value `URL:Niko`, `URL Protocol`, and `shell\open\command` = `"<exe>" "%1"`; and a value `NikoLinks` that
/// marks the key as written by the window. Written and removed by `<SystemRoot>\System32\reg.exe` with its arguments
/// as they are (no shell). Off deletes only the keys that carry the mark.
class WindowsLinkHandler implements LinkHandlerBackend {
  WindowsLinkHandler({Map<String, String>? environment, ProcessRunner? run})
    : reg = WindowsAutostart.regPath(environment ?? Platform.environment),
      _run = run ?? Process.run;

  /// System32's reg.exe, by its full path.
  final String reg;
  final ProcessRunner _run;

  static const markName = 'NikoLinks';

  static String key(String scheme) => 'HKCU\\Software\\Classes\\$scheme';

  /// The command a link opens with: the path in quotes ([WindowsAutostart.runValue]'s checks), then the link in
  /// quotes as one argument.
  static String command(String executable) => '${WindowsAutostart.runValue(executable)} "%1"';

  Future<bool> _marked(String scheme) async {
    try {
      final result = await _run(reg, ['query', key(scheme), '/v', markName]);
      return result.exitCode == 0;
    } on ProcessException {
      return false;
    }
  }

  Future<void> _reg(List<String> arguments) async {
    final result = await _run(reg, arguments);
    if (result.exitCode != 0) {
      throw ProcessException('reg', [arguments.first], '${result.stderr}'.trim(), result.exitCode);
    }
  }

  @override
  Future<bool> isEnabled() async {
    for (final scheme in linkSchemes) {
      if (!await _marked(scheme)) return false;
    }
    return true;
  }

  @override
  Future<void> enable(String executable) async {
    final open = command(executable);
    try {
      for (final scheme in linkSchemes) {
        final k = key(scheme);
        // the mark first: whatever follows it, off can find and remove
        await _reg(['add', k, '/v', markName, '/t', 'REG_SZ', '/d', '1', '/f']);
        await _reg(['add', k, '/ve', '/t', 'REG_SZ', '/d', 'URL:Niko', '/f']);
        await _reg(['add', k, '/v', 'URL Protocol', '/t', 'REG_SZ', '/d', '', '/f']);
        await _reg(['add', '$k\\shell\\open\\command', '/ve', '/t', 'REG_SZ', '/d', open, '/f']);
      }
    } catch (_) {
      // half written: what was written goes
      await disable();
      rethrow;
    }
  }

  @override
  Future<void> disable() async {
    for (final scheme in linkSchemes) {
      if (await _marked(scheme)) await _reg(['delete', key(scheme), '/f']);
    }
  }
}

/// The setting's side: this system's backend, and the window's executable the links start.
class LinkHandler {
  LinkHandler({required this.backend, required this.executable});

  /// This system's, for the running window; null where the window has none (another system, no home).
  static LinkHandler? forPlatform({Map<String, String>? environment}) {
    final env = environment ?? Platform.environment;
    if (Platform.isWindows) {
      return LinkHandler(
        backend: WindowsLinkHandler(environment: env),
        executable: Platform.resolvedExecutable,
      );
    }
    if (Platform.isLinux) {
      final backend = LinuxLinkHandler(environment: env);
      if (backend.entry == null) return null;
      // an AppImage runs from a mount of its own that is gone once it exits: the image itself is started
      final image = env['APPIMAGE'];
      return LinkHandler(
        backend: backend,
        executable: image != null && image.startsWith('/') ? image : Platform.resolvedExecutable,
      );
    }
    return null;
  }

  final LinkHandlerBackend backend;
  final String executable;

  Future<bool> isEnabled() => backend.isEnabled();

  Future<void> setEnabled(bool enabled) => enabled ? backend.enable(executable) : backend.disable();
}
