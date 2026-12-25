import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:grpc/grpc.dart' show GrpcError, StatusCode;

import '../daemon/daemon.dart';
import '../platform/places.dart' show safeFileName, saveDirectory;
import '../platform/updates.dart' show installerError;
import 'connection_controller.dart';
import 'window_settings.dart';

enum UpdatePhase {
  /// Not asked yet.
  idle,
  checking,

  /// Asked: none is newer.
  none,
  found,
  fetching,

  /// Its file is here, checked by the daemon against the release's signature.
  saved,

  /// The service's installer runs: it closes this window.
  installing,
}

/// Why a check, a download or an installation failed; its words are the window's (NikoStrings.updateProblem).
enum UpdateProblem {
  unreached,

  /// The release is not signed as it must be, or the installer is another publisher's.
  signature,
  anotherUser,

  /// Another download of the user's runs, or a newer version came out meanwhile.
  busy,

  /// GitHub takes no more questions from the address for now.
  limited,
  noFolder,
  notWritten,
  notInstalled,
  other,
}

/// The window's own updates: asked of the daemon (NikoService.CheckUpdate), downloaded and checked by it, installed by
/// the service on Windows, elsewhere a file the user installs. By itself it only asks, once a day, and only while the
/// core runs: the question then goes to GitHub through it and not from this computer's own address.
class UpdateController extends ChangeNotifier {
  UpdateController(
    this._link,
    this._settings, {
    required this.kind,
    required this.installed,
    this.saveTo = saveDirectory,
    this.temporary,
    this.now = DateTime.now,
    this.installerBound = const Duration(minutes: 3),
    this.installerSaid = installerError,
  }) {
    _link.addListener(_auto);
    _settings.addListener(_auto);
    _timer = Timer.periodic(const Duration(hours: 1), (_) => _auto());
    unawaited(_tell());
    _auto();
  }

  /// NikoService's first version with the updates.
  static const api = 20;

  /// Between two checks the window makes itself, and before one that failed is tried again.
  static const every = Duration(hours: 24);
  static const again = Duration(hours: 1);

  static const _folder = 'niko-update-';

  final ConnectionController _link;
  final WindowSettings _settings;

  /// Which file updates this copy; null: none does, and nothing is offered.
  final UpdateKind? kind;
  final String installed;
  final Directory? Function() saveTo;

  /// Where an installer the service starts is kept; null: the system's temporary folder.
  final Directory? temporary;
  final DateTime Function() now;

  /// How long an installer may take to close this window.
  final Duration installerBound;

  /// Why the installer did not install, in its own words; empty where it left none.
  final Future<String> Function() installerSaid;

  /// What came of the installation the window before this one asked for: the version, and whether it is this one.
  ({String version, bool installed})? outcome;

  UpdatePhase phase = UpdatePhase.idle;
  UpdateFound? found;
  UpdateProblem? problem;

  /// The daemon's own words where [problem] is [UpdateProblem.other].
  String detail = '';

  /// Of the file: how much has come.
  int done = 0;

  /// The file, once [phase] is [UpdatePhase.saved].
  File? file;

  late final Timer _timer;
  Timer? _installer;
  DateTime? _tried;

  /// The last answer's time; [WindowSettings.updateChecked] for the windows after this one.
  DateTime? _asked;
  StreamIterator<UpdatePart>? _parts;
  bool _cancelled = false;
  bool _disposed = false;

  bool get available => kind != null && _link.link == LinkPhase.ready && _link.nikoApi >= api;

  /// The service installs it. A daemon without a service has no right to, and the user runs the installer.
  bool get installs => kind == UpdateKind.setup && !_link.private;

  bool get _idle =>
      phase == UpdatePhase.idle ||
      phase == UpdatePhase.none ||
      phase == UpdatePhase.saved ||
      phase == UpdatePhase.found;

  // the window closed under the installer, which opened this one
  Future<void> _tell() async {
    final tried = _settings.updateTried;
    if (tried.isEmpty) return;
    _settings.updateTried = '';
    unawaited(_settings.save());
    if (tried != installed) detail = await installerSaid();
    if (_disposed) return;
    outcome = (version: tried, installed: tried == installed);
    if (tried != installed) problem = UpdateProblem.notInstalled;
    _changed();
  }

  void outcomeRead() {
    outcome = null;
    _changed();
  }

  /// A newer version the user was not told of on the main screen yet.
  UpdateFound? get news => switch (found) {
    final found? when phase == UpdatePhase.found && _settings.updateSeen != found.version => found,
    _ => null,
  };

  void read() {
    final version = found?.version;
    if (version == null || _settings.updateSeen == version) return;
    _settings.updateSeen = version;
    _settings.updateChecked = _asked;
    unawaited(_settings.save());
    _changed();
  }

  void _auto() {
    if (_disposed || !_settings.checkUpdates || !available || !_idle) return;
    if (_link.service.phase != ServicePhase.started) return;
    final at = now();
    // a clock set back is no reason to wait for the day it showed
    bool passed(DateTime since, Duration wait) => at.isBefore(since) || at.difference(since) >= wait;
    final asked = _asked ?? _settings.updateChecked;
    if (asked != null && !passed(asked, every)) return;
    if (_tried case final tried? when !passed(tried, again)) return;
    unawaited(check(quiet: true));
  }

  /// Asks for a newer version. [quiet]: the window's own question, whose failure is not said and which goes through the
  /// core or not at all.
  Future<void> check({bool quiet = false}) async {
    final daemon = _link.daemon, kind = this.kind;
    if (daemon == null || kind == null || !available) return;
    if (phase == UpdatePhase.checking || phase == UpdatePhase.fetching || phase == UpdatePhase.installing) return;
    final before = phase;
    _tried = now();
    _set(UpdatePhase.checking);
    try {
      final newer = await daemon.checkUpdate(kind, installed, throughCore: quiet);
      if (_disposed) return;
      final same = newer != null && newer.version == found?.version;
      found = newer;
      _asked = now();
      // one the user was not told of yet is asked for again by the next window: the news is not kept
      if (newer == null || newer.version == _settings.updateSeen) {
        _settings.updateChecked = _asked;
        unawaited(_settings.save());
      }
      _set(newer == null
          ? UpdatePhase.none
          : same && before == UpdatePhase.saved
              ? UpdatePhase.saved
              : UpdatePhase.found);
    } catch (error) {
      if (_disposed) return;
      _set(before, quiet ? null : error);
    }
  }

  /// Downloads the version found: for the service's installer into a folder of its own, else into Downloads.
  Future<void> fetch() async {
    final daemon = _link.daemon, kind = this.kind, update = found;
    if (daemon == null || kind == null || update == null || !available || phase != UpdatePhase.found) return;
    _cancelled = false;
    done = 0;
    _set(UpdatePhase.fetching);
    File? part;
    RandomAccessFile? out;
    Object? failure;
    try {
      final Directory folder;
      if (installs) {
        final base = temporary ?? Directory.systemTemp;
        await _sweep(base);
        folder = await base.createTemp(_folder);
      } else {
        folder = saveTo() ?? (throw const _NoFolder());
      }
      final name = safeFileName(update.file);
      part = await _reserve(folder, '$name.part');
      out = await part.open(mode: FileMode.writeOnly);
      // before the call is made there is none to cancel
      if (_cancelled) throw const _Cancelled();
      final parts = _parts = StreamIterator(daemon.fetchUpdate(kind, installed, update.version));
      var written = 0;
      while (!_cancelled && await parts.moveNext()) {
        final next = parts.current;
        if (next.data.isEmpty) {
          _progress(next.done);
        } else {
          await out.writeFrom(next.data);
          written += next.data.length;
        }
      }
      if (_cancelled) throw const _Cancelled();
      // a stream that ended early has no error of its own
      if (written != update.size) throw const FileSystemException('the file is not whole');
      await out.flush();
      await out.close();
      out = null;
      file = await part.rename((await _reserve(folder, name)).path);
      part = null;
    } catch (error) {
      failure = error;
    }
    unawaited(_parts?.cancel());
    _parts = null;
    try {
      await out?.close();
      await part?.delete();
    } catch (_) {
      // a piece left in the folder harms nothing
    }
    if (_disposed) return;
    if (failure == null) {
      _set(UpdatePhase.saved);
    } else {
      // the daemon's own disk
      if (failure case GrpcError(code: StatusCode.internal)) failure = const FileSystemException();
      _set(UpdatePhase.found, failure is _Cancelled ? null : failure);
    }
  }

  void cancel() {
    if (phase != UpdatePhase.fetching) return;
    _cancelled = true;
    unawaited(_parts?.cancel());
  }

  /// Has the service install the file: the installer closes this window and opens the one it leaves here.
  Future<void> install() async {
    final daemon = _link.daemon, file = this.file;
    if (daemon == null || file == null || !installs || !available || phase != UpdatePhase.saved) return;
    // the system cleans its temporary folder
    if (!file.existsSync()) return _set(UpdatePhase.found, const _NotInstalled());
    _set(UpdatePhase.installing);
    _settings.updateTried = found?.version ?? '';
    await _settings.save();
    if (_disposed) return;
    try {
      final outcome = await daemon.installUpdate(file.path);
      if (_disposed) return;
      switch (outcome) {
        case InstallOutcome.started:
          _awaitInstaller();
        case InstallOutcome.anotherSigner:
          _set(UpdatePhase.found, const _AnotherSigner());
        case InstallOutcome.notNewer:
          _set(UpdatePhase.none);
      }
    } on GrpcError catch (error) {
      if (_disposed) return;
      switch (error.code) {
        // the installer stops the service, which then does not answer; or another one runs already
        case StatusCode.unavailable || StatusCode.deadlineExceeded || StatusCode.aborted:
          _awaitInstaller();
        // the file is good: once the other user is gone
        case StatusCode.failedPrecondition:
          _set(UpdatePhase.saved, error);
        case _:
          _set(UpdatePhase.found, error);
      }
    } catch (error) {
      if (!_disposed) _set(UpdatePhase.found, error);
    }
  }

  // it closes this window: one that is still open after a while was not updated
  void _awaitInstaller() =>
      _installer = Timer(installerBound, () => _set(UpdatePhase.found, const _NotInstalled()));

  // a new file of that name, or the first free `name (2).ext`: never over another
  static Future<File> _reserve(Directory folder, String name) async {
    final dot = name.lastIndexOf('.');
    final (stem, extension) = dot > 0 ? (name.substring(0, dot), name.substring(dot)) : (name, '');
    for (var n = 1; n < 1000; n++) {
      final made = File('${folder.path}${Platform.pathSeparator}$stem${n == 1 ? '' : ' ($n)'}$extension');
      try {
        return await made.create(exclusive: true);
      } on FileSystemException {
        if (!made.existsSync()) rethrow;
      }
    }
    throw FileSystemException('no free name for $name', folder.path);
  }

  // installers of the updates before: the service holds the one it runs, which then stays
  static Future<void> _sweep(Directory base) async {
    try {
      await for (final entry in base.list(followLinks: false)) {
        if (entry is! Directory || !entry.uri.pathSegments.lastWhere((s) => s.isNotEmpty).startsWith(_folder)) continue;
        try {
          await entry.delete(recursive: true);
        } catch (_) {
          // in use
        }
      }
    } catch (_) {
      // a folder that does not list is not cleaned
    }
  }

  void _progress(int bytes) {
    done = bytes;
    _changed();
  }

  void _set(UpdatePhase to, [Object? error]) {
    phase = to;
    // this window is still open: nothing was installed that the next one could tell of
    if (to != UpdatePhase.installing && _settings.updateTried.isNotEmpty) {
      _settings.updateTried = '';
      unawaited(_settings.save());
    }
    problem = error == null ? null : _problem(error);
    detail = problem == UpdateProblem.other ? daemonError(error!) : '';
    if (to == UpdatePhase.idle || to == UpdatePhase.none || to == UpdatePhase.found) file = null;
    _changed();
  }

  static UpdateProblem _problem(Object error) => switch (error) {
    GrpcError(code: StatusCode.dataLoss) => UpdateProblem.signature,
    GrpcError(code: StatusCode.failedPrecondition) => UpdateProblem.anotherUser,
    GrpcError(code: StatusCode.unavailable || StatusCode.deadlineExceeded || StatusCode.permissionDenied) =>
      UpdateProblem.unreached,
    GrpcError(code: StatusCode.aborted) => UpdateProblem.busy,
    GrpcError(code: StatusCode.resourceExhausted) => UpdateProblem.limited,
    _NoFolder() => UpdateProblem.noFolder,
    _AnotherSigner() => UpdateProblem.signature,
    _NotInstalled() => UpdateProblem.notInstalled,
    FileSystemException() => UpdateProblem.notWritten,
    _ => UpdateProblem.other,
  };

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _link.removeListener(_auto);
    _settings.removeListener(_auto);
    _timer.cancel();
    _installer?.cancel();
    _cancelled = true;
    unawaited(_parts?.cancel());
    super.dispose();
  }
}

class _NoFolder implements Exception {
  const _NoFolder();
}

class _Cancelled implements Exception {
  const _Cancelled();
}

class _AnotherSigner implements Exception {
  const _AnotherSigner();
}

class _NotInstalled implements Exception {
  const _NotInstalled();
}
