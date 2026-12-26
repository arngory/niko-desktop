import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'links.dart';

/// The tray icon's state: the connection as the window shows it, in four.
enum TrayState { off, connecting, on, error }

/// A profile in the tray's menu.
@immutable
class TrayItem {
  const TrayItem(this.id, this.name, {this.checked = false});

  final int id;
  final String name;

  /// The selected one.
  final bool checked;

  @override
  bool operator ==(Object other) =>
      other is TrayItem && other.id == id && other.name == name && other.checked == checked;

  @override
  int get hashCode => Object.hash(id, name, checked);
}

/// What the tray shows: its icon by [state], its tooltip, and the compact menu's words. The menu, from the top:
/// [header] (the status, not pressable), [mode] (the current mode, not pressable; empty: no line), [toggle] (Connect
/// or Disconnect, pressable where [toggleEnabled]), [profiles] (a submenu of [items]; none: no line), [show] and
/// [quit].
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
    this.profiles = '',
    this.items = const [],
  });

  final TrayState state;
  final String tooltip;
  final String header;
  final String mode;
  final String toggle;
  final bool toggleEnabled;
  final String show;
  final String quit;
  final String profiles;
  final List<TrayItem> items;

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
    'profiles': profiles,
    'items': [
      for (final item in items) {'id': item.id, 'name': item.name, 'checked': item.checked},
    ],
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
      other.quit == quit &&
      other.profiles == profiles &&
      listEquals(other.items, items);

  @override
  int get hashCode => Object.hash(state, tooltip, header, mode, toggle, toggleEnabled, show, quit, profiles, Object.hashAll(items));
}

/// The window's side of what its runner does beside the Flutter view, over the `niko/window` channel
/// (windows/runner/flutter_window.cpp, linux/runner/my_application.cc): the tray icon and its menu, the close button
/// that hides to the tray, and the system's notifications.
///
/// From the window to the runner: `updateTray` (a [TrayView]; answers whether the tray is there), `setCloseToTray`
/// (bool), `notify` ({title, body}), `showWindow`, and the system's file pickers: `pickFile` ({title, filter, all,
/// extensions}) and `pickFolder` ({title, initial}), each answering the path chosen or null. From the runner:
/// `trayAction` with `toggle` (the menu's Connect or Disconnect; Show window and Quit the runner does itself),
/// `trayProfile` (int: the id of the profile chosen in the menu),
/// `trayAvailable` (bool: a tray host came or went; on Linux the StatusNotifierWatcher) and `openLink` (a link the
/// system handed to a second launch of the window, forwarded to this one; taken only as [acceptLink] says). A runner
/// without these (a test, another system) answers nothing, and the window behaves as without a tray and pickers.
class DesktopIntegration {
  DesktopIntegration({this._channel = const MethodChannel('niko/window')}) {
    _channel.setMethodCallHandler(_onCall);
  }

  final MethodChannel _channel;

  /// The menu's Connect or Disconnect was pressed.
  VoidCallback? onToggle;

  /// A profile was chosen in the menu.
  ValueChanged<int>? onProfile;

  /// A link of Niko's came from the system ([acceptLink] took it); one that came before anybody listened waits here
  /// and is given as this is set.
  ValueChanged<String>? get onLink => _onLink;
  set onLink(ValueChanged<String>? listener) {
    _onLink = listener;
    final waiting = _waitingLink;
    if (listener != null && waiting != null) {
      _waitingLink = null;
      // after the one who set it is done (a State's initState)
      scheduleMicrotask(() => _onLink?.call(waiting));
    }
  }

  ValueChanged<String>? _onLink;
  String? _waitingLink;

  /// Whether the runner has the file pickers: true until one was asked for and the runner had none.
  bool get hasPickers => _hasPickers;
  bool _hasPickers = true;

  /// Whether there is a tray to hide the window to: false until the runner says so.
  ValueListenable<bool> get trayAvailable => _trayAvailable;
  final _trayAvailable = ValueNotifier<bool>(false);

  Future<Object?> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'trayAction':
        if (call.arguments == 'toggle') onToggle?.call();
      case 'trayProfile':
        if (call.arguments case final int id) onProfile?.call(id);
      case 'trayAvailable':
        final available = call.arguments;
        if (available is bool) _trayAvailable.value = available;
      case 'openLink':
        // untrusted: any program of the user's can start the window with an argument; never logged
        final link = acceptLink(call.arguments);
        if (link == null) return null;
        final listener = _onLink;
        if (listener == null) {
          _waitingLink = link;
        } else {
          listener(link);
        }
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

  /// The system's dialog to open a file: GtkFileChooserNative on Linux (the portal's where GTK uses it),
  /// IFileOpenDialog on Windows. [filter] names the files of [extensions] (letters and digits, without the dot), [all]
  /// every file. The path chosen; null: none chosen. [NoPicker] where the runner has no picker.
  Future<String?> pickFile({
    required String title,
    required String filter,
    required String all,
    required List<String> extensions,
  }) => _pick('pickFile', {'title': title, 'filter': filter, 'all': all, 'extensions': extensions});

  /// The system's dialog to choose a folder to save into, opened at [initial] where it is given. The folder chosen;
  /// null: none chosen. [NoPicker] where the runner has no picker.
  Future<String?> pickFolder({required String title, String initial = ''}) =>
      _pick('pickFolder', {'title': title, 'initial': initial});

  Future<String?> _pick(String method, Map<String, Object> arguments) async {
    if (!_hasPickers) throw const NoPicker();
    try {
      final path = await _channel.invokeMethod<String>(method, arguments);
      return path == null || path.isEmpty ? null : path;
    } on MissingPluginException {
      _hasPickers = false;
      throw const NoPicker();
    } on PlatformException catch (error) {
      // another dialog is open: nothing chosen in this one
      if (error.code == 'busy') return null;
      // the runner refused it: the path is asked for in the window, and the press does not end in silence
      _hasPickers = false;
      throw const NoPicker();
    }
  }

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
    onProfile = null;
    _onLink = null;
    _waitingLink = null;
    _trayAvailable.dispose();
  }
}

/// The runner has no file picker: the window asks for a path instead.
class NoPicker implements Exception {
  const NoPicker();

  @override
  String toString() => 'NoPicker';
}
