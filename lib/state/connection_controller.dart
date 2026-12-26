import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:grpc/grpc.dart' show GrpcError, StatusCode;

import '../daemon/daemon.dart';
import '../daemon/release.dart' show WithoutService;

/// The link to the daemon itself.
enum LinkPhase {
  /// No daemon to talk to: this build has no development link and the service is not installed.
  none,
  connecting,
  ready,

  /// It was asked and did not answer, or went away: asked again every few seconds.
  lost,
}

/// Why an action of the button failed: the daemon's code and its own sentence, for the screen to put in its own words.
class ActionFailure {
  const ActionFailure({required this.message, this.code, this.connect = false, this.kept = false});

  /// The daemon's sentence (the failure's own text for a call the window made itself).
  final String message;

  /// The gRPC code; null for what is not the daemon's answer.
  final int? code;

  /// It was a Connect (NikoService.Connect): its sentence ends with what runs now, which [ConnectionController.connection]
  /// says without the sentence being read.
  final bool connect;

  /// It was the start again with a changed setting or rule ([ConnectionController.configChanged]), and the connection
  /// goes on as it was before the change.
  final bool kept;
}

/// What the connection looks like to the user: the main screen's button and status, and the tray's icon, say the same.
enum ConnectionLook { off, connecting, disconnecting, on, error }

/// The connection as the main screen shows it: the link to the daemon, the core's state, the traffic. D-MAIN-02,
/// D-MAIN-04, D-MAIN-06.
class ConnectionController extends ChangeNotifier {
  ConnectionController({
    required Daemon? daemon,
    required this._loadConfig,
    this.withoutService,
    this.retry = const Duration(seconds: 2),
    this.trafficInterval = const Duration(seconds: 1),
  })  : _daemon = daemon,
        link = daemon == null ? LinkPhase.none : LinkPhase.connecting;

  final Daemon? _daemon;
  final Future<String> Function()? _loadConfig;

  /// The switch to a daemon of the window's own (D-STATE-SVC); null: there is none to start.
  final WithoutService? withoutService;

  /// The daemon that answers runs without a service: proxy mode alone.
  bool private = false;
  final Duration retry;
  final Duration trafficInterval;

  LinkPhase link;

  /// Why the link is [LinkPhase.lost].
  String linkError = '';

  /// The link is [LinkPhase.lost] because the service is another user's: [takeOver] makes it this one's.
  bool ownedByOther = false;

  /// How many times a working link dropped: each is asked again at once, and said only if that fails too.
  int drops = 0;

  // an immediate relink was spent and the status stream has not answered since: the next drop waits [retry]
  bool _quickSpent = false;
  // the daemon has said what its core does since the link came up: until then [service] is a guess
  bool _statusSeen = false;
  String daemonVersion = '';

  /// Versions reported by the connected daemon (for Settings -> About).
  String coreVersion = '';
  String nikoVersion = '';

  /// The version of the daemon's NikoService (its API); 0 for a daemon without it, or not asked yet.
  int nikoApi = 0;

  /// NikoService's first version that has what the button connects with without a config: Connect in a mode, the
  /// computer's settings with the mode chosen (D-NAV-02).
  static const connectApi = 7;

  ServiceState service = const ServiceState(ServicePhase.idle);
  Traffic? traffic;
  DateTime? startedAt;

  /// A press is being carried out: the daemon has not answered the start or the stop yet.
  bool busy = false;

  /// Why the last press failed (the config could not be read, the daemon refused it).
  String actionError = '';

  /// The same, with the daemon's code; null where [actionError] is empty.
  ActionFailure? failure;

  /// What the core runs for the user, as the daemon last said (Info.connection): which profile and in which mode, or
  /// that none, whatever the selection is. After a failed Connect it is what runs now, not the sentence's tail. Null
  /// while not asked, and for a daemon that does not tell (before 1.69.2).
  Connected? connection;

  /// A Connect of NikoService is on its way: the button then cancels it (see [toggle]).
  bool get connecting => _connecting;
  bool _connecting = false;

  /// The cancel of that Connect is on its way: the stop waits for the daemon's start to end.
  bool cancelling = false;
  bool _cancelled = false;
  bool _connectFailed = false;
  int _connectionRead = 0;

  bool get hasConfig => _loadConfig != null;

  /// The button connects the selected profile through NikoService (Connect), with no config of the window's.
  bool get connectsProfile => _loadConfig == null && nikoApi >= connectApi;

  /// The button has something to start: a config, or the daemon's selected profile.
  bool get canStart => hasConfig || connectsProfile;

  /// The mode the core was last started in by [connectsProfile] (D-NAV-02); null while none was.
  ConnectMode? startedMode;

  /// What the connection looks like now (D-MAIN-02, D-MAIN-04): a press the daemon has not answered yet already shows
  /// where it leads.
  ConnectionLook get look {
    final phase = service.phase;
    final ready = link == LinkPhase.ready;
    final starting = phase == ServicePhase.starting || (busy && phase != ServicePhase.started);
    if (ready && (phase == ServicePhase.stopping || cancelling)) return ConnectionLook.disconnecting;
    if (ready && phase == ServicePhase.started) return ConnectionLook.on;
    if (ready && starting) return ConnectionLook.connecting;
    if (failed) return ConnectionLook.error;
    return ConnectionLook.off;
  }

  /// The last start or press failed, and nothing is on its way.
  bool get failed =>
      link == LinkPhase.ready && !busy && (service.phase == ServicePhase.fatal || actionError.isNotEmpty);

  /// The connect button can be pressed: a Connect on its way is cancelled by it, a stop on its way is waited for.
  bool get canPress =>
      link == LinkPhase.ready &&
      (!busy || (connecting && !cancelling)) &&
      service.phase != ServicePhase.stopping &&
      (canStart || service.phase == ServicePhase.started);

  /// The daemon, for what reads it beside this (the log, the connections); they ask only while [link] is ready.
  Daemon? get daemon => _daemon;

  StreamSubscription<ServiceState>? _statusSubscription;
  StreamSubscription<Traffic>? _trafficSubscription;
  Timer? _retryTimer;
  bool _disposed = false;
  int _generation = 0;

  /// Starts asking the daemon; nothing to do without one.
  void attach() {
    if (_daemon == null || _disposed) return;
    unawaited(_connect());
  }

  Future<void> _connect() async {
    final daemon = _daemon!;
    final generation = ++_generation;
    try {
      final version = await daemon.version();
      if (_stale(generation)) return;
      // always ask NikoService for versions and API level; connectsProfile still checks _loadConfig == null
      NikoInfo? info;
      try {
        info = await daemon.nikoInfo();
      } on GrpcError catch (e) {
        if (e.code != StatusCode.unimplemented && _loadConfig == null) rethrow;
      }
      if (_stale(generation)) return;
      // the status, the start and the stop are the owner's alone, and a service just installed has no owner
      var owner = await daemon.owner();
      if (_stale(generation)) return;
      if (owner == ServiceOwner.nobody) {
        try {
          await daemon.claim();
        } on GrpcError catch (e) {
          // another user's window was first
          if (e.code != StatusCode.aborted) rethrow;
          owner = ServiceOwner.other;
        }
        if (_stale(generation)) return;
      }
      if (owner == ServiceOwner.other) {
        _quickSpent = true;
        ownedByOther = true;
        _lost(generation, '');
        return;
      }
      ownedByOther = false;
      daemonVersion = version;
      nikoApi = info?.api ?? 0;
      nikoVersion = info?.nikoVersion ?? '';
      private = info?.private ?? false;
      coreVersion = (info != null && info.coreVersion.isNotEmpty) ? info.coreVersion : version;
      connection = info?.connection;
      link = LinkPhase.ready;
      linkError = '';
      notifyListeners();
      _statusSubscription = daemon.serviceStatus().listen(
            _onService,
            onError: (Object error) => _lost(generation, daemonError(error)),
            onDone: () => _lost(generation, 'the daemon closed the connection'),
            cancelOnError: true,
          );
    } catch (error) {
      if (!_stale(generation)) ownedByOther = false;
      _lost(generation, daemonError(error));
    }
  }

  /// Makes the service this user's: the other user's connection ends. Why it did not, or null.
  Future<String?> takeOver() async {
    final daemon = _daemon;
    if (daemon == null || !ownedByOther) return null;
    try {
      await daemon.takeOver();
    } catch (error) {
      return daemonError(error);
    }
    if (_disposed) return null;
    _retryTimer?.cancel();
    unawaited(_connect());
    return null;
  }

  bool _stale(int generation) => _disposed || generation != _generation;

  /// Goes over to the window's own daemon, or back to the service, and asks it at once. The core of the one left ends
  /// with it where that is the window's own.
  /// Not while something runs or is on its way at the daemon left ([canLeaveDaemon]): its core, a TUN of the service's
  /// too, would go on with no window to stop it. Whether it went over.
  bool setWithoutService(bool on) {
    final way = withoutService;
    if (way == null || way.only || way.on == on || _disposed || !canLeaveDaemon) return false;
    way.on = on;
    _unlink();
    _quickSpent = false;
    link = LinkPhase.connecting;
    linkError = '';
    failure = null;
    actionError = '';
    notifyListeners();
    unawaited(_connect());
    return true;
  }

  /// The daemon asked now is known to run nothing for the user, or does not answer, and no press is on its way.
  bool get canLeaveDaemon =>
      !busy &&
      !_connecting &&
      !cancelling &&
      (link == LinkPhase.lost ||
          (link == LinkPhase.ready &&
              _statusSeen &&
              (service.phase == ServicePhase.idle || service.phase == ServicePhase.fatal)));

  void _lost(int generation, String why) {
    if (_stale(generation)) return;
    _unlink();
    if (link == LinkPhase.ready && !_quickSpent) {
      // A link that worked and dropped is asked again at once, and the window says it is connecting: the gRPC
      // package closes the whole connection when the window lets go of a stream at the moment the daemon ends it
      // (seen on Windows), and the daemon is there all the same. Once a drop: a link that answers its version and then
      // fails its status stream at once (an older daemon, a refusal) waits [retry] like any loss, not a loop.
      drops++;
      _quickSpent = true;
      link = LinkPhase.connecting;
      linkError = why;
      notifyListeners();
      unawaited(_connect());
      return;
    }
    link = LinkPhase.lost;
    linkError = why;
    notifyListeners();
    _retryTimer = Timer(retry, () {
      if (!_disposed) unawaited(_connect());
    });
  }

  void _unlink() {
    _generation++;
    _statusSeen = false;
    unawaited(_statusSubscription?.cancel());
    _statusSubscription = null;
    _dropTraffic();
    // what the core does is not known any more: nothing is claimed about it
    service = const ServiceState(ServicePhase.idle);
    connection = null;
    _connectionRead++;
    _retryTimer?.cancel();
  }

  void _onService(ServiceState state) {
    if (_disposed) return;
    _statusSeen = true;
    // the link works end to end again: a later drop may be asked again at once
    _quickSpent = false;
    final before = service.phase;
    service = state;
    if (state.phase != before) {
      // what the core runs may have changed with it (another caller's Connect, the daemon's own start)
      if (!busy && state.phase == ServicePhase.starting) {
        failure = null;
        actionError = '';
      }
      unawaited(readConnection());
    }
    if (state.phase == ServicePhase.started) {
      if (_trafficSubscription == null) {
        final generation = _generation;
        _trafficSubscription = _daemon!.traffic(trafficInterval).listen(
          (value) {
            traffic = value;
            notifyListeners();
          },
          // the status stream says when the daemon is gone; the traffic's own failure only stops the numbers
          onError: (Object _) {},
          cancelOnError: true,
        );
        unawaited(_daemon.startedAt().then((value) {
          if (_stale(generation) || service.phase != ServicePhase.started) return;
          startedAt = value;
          notifyListeners();
        }, onError: (Object _) {}));
      }
    } else {
      _dropTraffic();
    }
    notifyListeners();
  }

  void _dropTraffic() {
    unawaited(_trafficSubscription?.cancel());
    _trafficSubscription = null;
    traffic = null;
    startedAt = null;
  }

  /// The connect button: starts the core with the config, or with the selected profile in [mode] (null: the
  /// settings') where the window has no config of its own; or stops it. While a Connect of the profile is on its way
  /// the press cancels it. D-MAIN-04, D-NAV-02.
  Future<void> toggle({ConnectMode? mode}) {
    if (_connecting) return _cancelConnect();
    return _act(() async {
      final daemon = _daemon!;
      switch (service.phase) {
        case ServicePhase.idle || ServicePhase.fatal:
          final load = _loadConfig;
          if (load != null) {
            await daemon.start(await load());
          } else if (connectsProfile) {
            await _connectProfile(mode);
          } else {
            throw StateError('no config to start with');
          }
        case ServicePhase.starting || ServicePhase.started:
          await daemon.stop();
        case ServicePhase.stopping:
          break;
      }
    });
  }

  // The daemon ends a Connect on its own terms: its start is not bound to the call (the core is made in the daemon's
  // own context) and takes the daemon's lifecycle lock, so a call given up leaves the start going. The window waits
  // for the answer (GrpcDaemon.connectDeadline is above all the daemon takes) and has Disconnect to cancel with.
  // [profile]: 0 for the selected one
  Future<void> _connectProfile(ConnectMode? mode, {int profile = 0}) async {
    // the core reads the settings and the rules as it starts: what has changed until now needs no start of its own
    _applyTimer?.cancel();
    _applyTimer = null;
    _connecting = true;
    _startingMode = mode;
    _connectFailed = false;
    try {
      await _daemon!.connect(profile, mode: mode);
      startedMode = mode;
    } catch (_) {
      _connectFailed = true;
      rethrow;
    } finally {
      _connecting = false;
    }
  }

  /// Cancels the Connect on its way as the daemon can be asked to: stops the core. The stop waits for the daemon's
  /// lifecycle lock, which the Connect holds until its start has ended, and then wins over the profile that would be
  /// connected again after a failed start (NikoService.Connect), so the Connect ends with nothing running.
  Future<void> _cancelConnect() async {
    final daemon = _daemon;
    if (daemon == null || link != LinkPhase.ready || cancelling) return;
    cancelling = true;
    _cancelled = true;
    notifyListeners();
    try {
      await daemon.stop(whileConnecting: true);
    } catch (error) {
      if (!_disposed) {
        actionError = error is StateError ? error.message : daemonError(error);
        failure = ActionFailure(message: actionError, code: error is GrpcError ? error.code : null);
      }
    }
    if (_disposed) return;
    cancelling = false;
    await readConnection();
    notifyListeners();
  }

  /// What the core runs, asked of the daemon again (Info.connection); the answer of the last ask stands.
  Future<void> readConnection() async {
    final daemon = _daemon;
    if (daemon == null || link != LinkPhase.ready || nikoApi == 0) return;
    final generation = _generation;
    final read = ++_connectionRead;
    try {
      final info = await daemon.nikoInfo();
      if (_stale(generation) || read != _connectionRead) return;
      connection = info.connection;
    } catch (_) {
      // the status stream says when the daemon is gone; what runs stays as it was said
      return;
    }
    notifyListeners();
  }

  /// The mode chosen while the core runs with the selected profile: started again in it, as Connect reloads the core
  /// (D-NAV-02); nothing otherwise, the next press takes it. One chosen while a Connect is on its way is taken after it.
  Future<void> switchMode(ConnectMode mode) async {
    if (busy) {
      // the settings' feed says the same mode once more: the one it starts in is no other
      if (connectsProfile && _connecting && !cancelling) _nextMode = mode == _startingMode ? null : mode;
      return;
    }
    final running = service.phase == ServicePhase.starting || service.phase == ServicePhase.started;
    if (!connectsProfile || !running || mode == startedMode) return;
    await _act(() => _connectProfile(mode));
  }

  /// [profileId] was selected: the user's running connection goes over to it, in the mode it runs in. Nothing where none
  /// runs (the next press takes the selection), where it runs through that profile already, or where the core runs what
  /// the daemon does not name: another user's profile. One selected while a Connect is on its way is connected after it,
  /// the last one of several. [mode]: another one than it runs in.
  Future<void> switchProfile(int profileId, {ConnectMode? mode}) async {
    if (!connectsProfile) return;
    if (busy) {
      if (_connecting && !cancelling) _next = profileId;
      return;
    }
    final now = connection;
    if (now == null || !now.named || now.profileId == profileId) return;
    await _act(() => _connectProfile(mode ?? now.connectMode));
  }

  // the profile selected and the mode chosen while a Connect was on its way
  int? _next;
  ConnectMode? _nextMode;
  // the mode of the Connect on its way
  ConnectMode? _startingMode;

  /// The settings or the rules the core was started with have changed: the core reads them when it starts alone, so the
  /// user's running connection is started again with them, in its mode, once [settle] has passed without another change.
  /// Nothing where none runs: the next press takes them.
  void configChanged() {
    _applyTimer?.cancel();
    _applyTimer = null;
    if (_disposed || !connectsProfile) return;
    final now = connection;
    if (!_connecting && (now == null || !now.named)) return;
    _applyTimer = Timer(settle, () {
      _applyTimer = null;
      // a Connect or a stop on its way: after it, if a connection still runs
      if (busy) return configChanged();
      final now = connection;
      // the core's own state as well: what ran may have been stopped by another client a moment ago
      final running = service.phase == ServicePhase.starting || service.phase == ServicePhase.started;
      if (now == null || !now.named || !running) return;
      // the profile that runs, which is not the selected one after a Connect to that has failed
      unawaited(_act(() => _connectProfile(now.connectMode, profile: now.profileId), change: true));
    });
  }

  /// How long [configChanged] waits for the next change: several switches pressed in a row are one start.
  static const settle = Duration(milliseconds: 1200);
  Timer? _applyTimer;

  // [change]: the user pressed nothing, a setting did it (ActionFailure.kept)
  Future<void> _act(Future<void> Function() action, {bool change = false}) async {
    final daemon = _daemon;
    if (daemon == null || link != LinkPhase.ready || busy) return;
    busy = true;
    _cancelled = false;
    actionError = '';
    failure = null;
    notifyListeners();
    _connectFailed = false;
    try {
      await action();
    } catch (error) {
      // a Connect that the press cancelled ends as the cancel left things: not a failure of the press
      if (!_disposed && !_cancelled) {
        actionError = error is StateError ? error.message : daemonError(error);
        failure = ActionFailure(
          message: actionError,
          code: error is GrpcError ? error.code : null,
          connect: _connectFailed,
        );
      }
    }
    if (_disposed) return;
    // what runs now, from the daemon: after a failed Connect the old profile may run again, or none
    await readConnection();
    if (_disposed) return;
    // no answer in time: what runs may be the change's own start
    if (failure case final f?
        when change && f.connect && f.code != StatusCode.deadlineExceeded && (connection?.running ?? false)) {
      failure = ActionFailure(message: f.message, code: f.code, connect: f.connect, kept: true);
    }
    busy = false;
    final next = _cancelled ? null : _next;
    final nextMode = _cancelled ? null : _nextMode;
    _next = null;
    _nextMode = null;
    _cancelled = false;
    notifyListeners();
    if (next != null && next != connection?.profileId) {
      unawaited(switchProfile(next, mode: nextMode));
    } else if (nextMode != null) {
      unawaited(switchMode(nextMode));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    _applyTimer?.cancel();
    unawaited(_statusSubscription?.cancel());
    unawaited(_trafficSubscription?.cancel());
    // the link is this controller's: its channel goes with it
    unawaited(_daemon?.close());
    super.dispose();
  }
}
