import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The tray icon's state: the connection as the window shows it, in four.
enum TrayState { off, connecting, on, error }

/// What the tray shows: its icon by [state], its tooltip, and the compact menu's words. The menu, from the top:
/// [header] (the status, not pressable), [mode] (the current mode, not pressable; empty: no line), [toggle] (Connect
/// or Disconnect, pressable where [toggleEnabled]), [show] and [quit].
@immutable
class TrayView {
  const TrayView({
    required this.state,
    required this.tooltip,
    required this.header,
    required this.mode,
    required this.toggle,
    required this.toggleEnabled,
    required this.show,
    required this.quit,
  });

  final TrayState state;
  final String tooltip;
  final String header;
  final String mode;
  final String toggle;
  final bool toggleEnabled;
  final String show;
  final String quit;

  /// The arguments of `updateTray` on the channel: every key there, of its one type, as the runners check them.
  Map<String, Object> toArguments() => {
    'state': state.name,
    'tooltip': tooltip,
    'header': header,
    'mode': mode,
    'toggle': toggle,
    'toggleEnabled': toggleEnabled,
    'show': show,
    'quit': quit,
  };

  @override
  bool operator ==(Object other) =>
      other is TrayView &&
      other.state == state &&
      other.tooltip == tooltip &&
      other.header == header &&
      other.mode == mode &&
      other.toggle == toggle &&
      other.toggleEnabled == toggleEnabled &&
      other.show == show &&
      other.quit == quit;

  @override
  int get hashCode => Object.hash(state, tooltip, header, mode, toggle, toggleEnabled, show, quit);
}

/// The window's side of what its runner does beside the Flutter view, over the `niko/window` channel
/// (windows/runner/flutter_window.cpp, linux/runner/my_application.cc): the tray icon and its menu, the close button
/// that hides to the tray, and the system's notifications.
///
/// From the window to the runner: `updateTray` (a [TrayView]; answers whether the tray is there), `setCloseToTray`
/// (bool), `notify` ({title, body}), `showWindow`. From the runner: `trayAction` with `toggle` (the menu's Connect or
/// Disconnect; Show window and Quit the runner does itself) and `trayAvailable` (bool: a tray host came or went; on
/// Linux the StatusNotifierWatcher). A runner without these (a test, another system) answers nothing, and the window
/// behaves as without a tray.
class DesktopIntegration {
  DesktopIntegration({this._channel = const MethodChannel('niko/window')}) {
    _channel.setMethodCallHandler(_onCall);
  }

  final MethodChannel _channel;

  /// The menu's Connect or Disconnect was pressed.
  VoidCallback? onToggle;

  /// Whether there is a tray to hide the window to: false until the runner says so.
  ValueListenable<bool> get trayAvailable => _trayAvailable;
  final _trayAvailable = ValueNotifier<bool>(false);

  Future<Object?> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'trayAction':
        if (call.arguments == 'toggle') onToggle?.call();
      case 'trayAvailable':
        final available = call.arguments;
        if (available is bool) _trayAvailable.value = available;
    }
    return null;
  }

  /// Shows [view] in the tray, the icon put there the first time.
  Future<void> updateTray(TrayView view) async {
    try {
      final available = await _channel.invokeMethod<bool>('updateTray', view.toArguments());
      if (available != null) _trayAvailable.value = available;
    } on MissingPluginException {
      _trayAvailable.value = false;
    } on PlatformException {
      _trayAvailable.value = false;
    }
  }

  /// Whether the close button hides the window to the tray. The runner hides it only while the tray is there.
  Future<void> setCloseToTray(bool enabled) => _invoke('setCloseToTray', enabled);

  /// A notification of the system's, by the tray's icon on Windows and by org.freedesktop.Notifications on Linux.
  Future<void> notify({required String title, required String body}) =>
      _invoke('notify', {'title': title, 'body': body});

  Future<void> showWindow() => _invoke('showWindow');

  Future<void> _invoke(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // no runner of ours: nothing to do
    } on PlatformException {
      // the runner refused it: nothing the window can do better
    }
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    onToggle = null;
    _trayAvailable.dispose();
  }
}
