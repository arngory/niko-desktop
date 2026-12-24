import 'dart:async';
import 'dart:convert' show utf8;

import 'package:flutter/widgets.dart' show StringCharacters;

import '../daemon/daemon.dart' show ConnectMode;
import '../l10n/strings.dart';
import '../platform/desktop_integration.dart';
import 'connection_controller.dart';
import 'tray_profiles.dart';
import 'window_settings.dart';

/// A profile's name for a line of a menu: a subscription may put anything in it, one character of hundreds of marks
/// too. The runners refuse a view with a text over 1024 bytes whole, and the tray would go on showing the state before.
String trayName(String name) {
  final line = name.replaceAll(RegExp(r'[\x00-\x1f\x7f\u2028\u2029]+'), ' ').trim();
  final out = StringBuffer();
  var count = 0, bytes = 0;
  for (final character in line.characters) {
    bytes += utf8.encode(character).length;
    if (++count > 60 || bytes > 400) return '$out…';
    out.write(character);
  }
  return '$out';
}

/// The tray beside the window (D-TRAY): its icon and menu follow the [controller] as the main screen does, its Connect
/// or Disconnect is the main screen's button ([ConnectionController.toggle] in the mode the button would take), the
/// close button hides to it where the window's settings say so and a tray is there, and the system's notifications say
/// when the connection comes up, goes down or fails.
///
/// The notifications carry the window's own short words and a profile's name at most: never the daemon's sentence of
/// a failure, which may name a server, and nothing of a profile but its name.
class TrayController {
  TrayController({
    required this.controller,
    required this.settings,
    required this.platform,
    required this.strings,
    required this.mode,
    this.nameWait = const Duration(seconds: 2),
  });

  final ConnectionController controller;
  final WindowSettings settings;
  final DesktopIntegration platform;

  /// The window's words in its language now.
  final NikoStrings Function() strings;

  /// The mode the main screen's button connects in (the settings'); null where it is not known or the button starts a
  /// config of the window's.
  final ConnectMode? Function() mode;

  /// How long Connected waits for the daemon to name the profile.
  final Duration nameWait;

  late final TrayProfiles _profiles = TrayProfiles(controller);

  TrayView? _shown;
  bool? _closeToTray;
  bool _started = false;
  bool _disposed = false;

  // the connection as the notifications last saw it, with the link to the daemon up; null: not seen yet
  ConnectionLook? _seen;
  bool _wasOn = false;

  // the core came up and the daemon has not named what it runs yet (Info.connection is read after the status): the
  // notification waits for the name, [nameWait] at most
  Timer? _onPending;

  /// Puts the icon in the tray and follows the controller and the settings from now on.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    platform.onToggle = _toggle;
    platform.onProfile = _choose;
    _profiles.addListener(refresh);
    controller.addListener(_changed);
    settings.addListener(_settingsChanged);
    platform.trayAvailable.addListener(_settingsChanged);
    _seeConnection(notify: false);
    refresh();
    _settingsChanged();
  }

  /// Shows what the tray should show now: called by the controller and the settings, and by the window when the mode
  /// or the language changed.
  void refresh() {
    if (!_started || _disposed) return;
    final view = viewOf();
    if (view == _shown) return;
    _shown = view;
    unawaited(platform.updateTray(view));
  }

  /// What the tray shows for the controller as it is.
  TrayView viewOf() {
    final s = strings();
    final look = controller.look;
    final (state, status, toggle) = switch (look) {
      ConnectionLook.off => (TrayState.off, s.statusOff, s.connect),
      ConnectionLook.connecting => (TrayState.connecting, s.statusConnecting, s.disconnect),
      ConnectionLook.disconnecting => (TrayState.connecting, s.statusStopping, s.disconnect),
      ConnectionLook.on => (TrayState.on, s.statusOn, s.disconnect),
      ConnectionLook.error => (TrayState.error, s.statusError, s.retry),
    };
    final profile = _profileName();
    final header = look == ConnectionLook.on && profile.isNotEmpty ? '$status · $profile' : status;
    final current = _currentMode();
    return TrayView(
      state: state,
      tooltip: 'Niko · $header',
      header: header,
      mode: current == null ? '' : s.trayMode(current == ConnectMode.vpn ? s.setModeVpn : s.setModeProxy),
      toggle: toggle,
      toggleEnabled: controller.canPress,
      show: s.trayShow,
      quit: s.trayQuit,
      profiles: _profiles.rows.isEmpty ? '' : s.trayProfiles,
      items: [
        for (final p in _profiles.rows)
          TrayItem(p.id, trayName(p.name.isEmpty ? p.address : p.name), checked: p.id == _profiles.selected),
      ],
    );
  }

  // the profile the core runs where the daemon names it: its name only
  String _profileName() {
    final connection = controller.connection;
    return connection != null && connection.named ? trayName(connection.name) : '';
  }

  // the mode the core runs in where the daemon says it, else the one the button would connect in
  ConnectMode? _currentMode() {
    if (!controller.connectsProfile) return null;
    final connection = controller.connection;
    if (controller.look == ConnectionLook.on && connection != null && connection.named) {
      return connection.connectMode ?? mode();
    }
    return mode();
  }

  void _toggle() {
    if (_disposed || !controller.canPress) return;
    unawaited(controller.toggle(mode: mode()));
  }

  void _choose(int id) {
    if (!_disposed) unawaited(_profiles.choose(id));
  }

  void _changed() {
    _seeConnection(notify: true);
    if (_onPending != null && (controller.connection?.running ?? false)) _sayOn();
    refresh();
  }

  void _sayOn() {
    _onPending?.cancel();
    _onPending = null;
    if (_disposed || controller.look != ConnectionLook.on) return;
    _notify(strings().noticeOn(_profileName()));
  }

  void _notify(String body) {
    if (settings.notifications) unawaited(platform.notify(title: 'Niko', body: body));
  }

  void _settingsChanged() {
    if (_disposed) return;
    // only where a tray is there: the runner checks it too, and the close button closes the window otherwise
    final closeToTray = settings.closeToTray && platform.trayAvailable.value;
    if (closeToTray != _closeToTray) {
      _closeToTray = closeToTray;
      unawaited(platform.setCloseToTray(closeToTray));
    }
    refresh();
  }

  // Connected when the core comes up, Disconnected when it went down after it was up, the failure in the window's
  // words: seen only while the link to the daemon is up, so a lost link says nothing of the core
  void _seeConnection({required bool notify}) {
    if (controller.link != LinkPhase.ready) return;
    final look = controller.look;
    final before = _seen;
    _seen = look;
    if (before == null || !notify) {
      _wasOn = look == ConnectionLook.on;
      return;
    }
    if (look == before) return;
    final s = strings();
    if (look != ConnectionLook.on) {
      _onPending?.cancel();
      _onPending = null;
    }
    if (look == ConnectionLook.on && !_wasOn) {
      _wasOn = true;
      if (controller.connection?.running ?? false) {
        _notify(s.noticeOn(_profileName()));
      } else {
        _onPending = Timer(nameWait, _sayOn);
      }
    } else if (look == ConnectionLook.off && _wasOn) {
      _wasOn = false;
      _notify(s.noticeOff);
    } else if (look == ConnectionLook.error) {
      _wasOn = false;
      final failure = controller.failure;
      _notify(failure != null && failure.connect ? s.connectFailure(failure.code) : s.errorTitle);
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _onPending?.cancel();
    _onPending = null;
    if (!_started) return;
    controller.removeListener(_changed);
    settings.removeListener(_settingsChanged);
    platform.trayAvailable.removeListener(_settingsChanged);
    _profiles.dispose();
    if (platform.onToggle == _toggle) platform.onToggle = null;
    if (platform.onProfile == _choose) platform.onProfile = null;
  }
}
