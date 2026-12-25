import 'dart:async';

import 'package:flutter/foundation.dart';

import '../daemon/daemon.dart';
import 'connection_controller.dart';

/// The profiles the tray's menu offers: those of the selected one's group, in the list's order, [limit] at most and the
/// selected one always among them. It follows the daemon's store of its own: the window's screens read theirs only
/// while they are shown, and the tray is there without them.
class TrayProfiles extends ChangeNotifier {
  TrayProfiles(this._link, {this.retryAfter = const Duration(seconds: 5)}) {
    _link.addListener(_sync);
    _sync();
  }

  final ConnectionController _link;
  final Duration retryAfter;

  /// A menu longer than this is no menu.
  static const limit = 20;

  List<ProfileRow> rows = const [];
  int selected = 0;

  StreamSubscription<StoreChange>? _changes;
  Daemon? _daemon;
  Timer? _retry;
  Future<void> _reading = Future.value();
  bool _disposed = false;

  void _sync() {
    if (_disposed) return;
    final daemon = _link.link == LinkPhase.ready && _link.connectsProfile ? _link.daemon : null;
    if (daemon == _daemon) return;
    _stop();
    _daemon = daemon;
    if (daemon == null) {
      if (rows.isEmpty) return;
      rows = const [];
      selected = 0;
      notifyListeners();
      return;
    }
    _follow(daemon);
  }

  void _follow(Daemon daemon) {
    _changes = daemon.storeChanges().listen(
          (change) {
            if (change.reset ||
                const {StoreKind.selected, StoreKind.profiles, StoreKind.groups}.contains(change.kind)) {
              _reading = _reading.then((_) => _read(daemon));
            }
          },
          onError: (Object _) => _again(daemon),
          onDone: () => _again(daemon),
          cancelOnError: true,
        );
  }

  // the stream ended with the link still up
  void _again(Daemon daemon) {
    _changes = null;
    if (_disposed || daemon != _daemon) return;
    _retry = Timer(retryAfter, () => _follow(daemon));
  }

  Future<void> _read(Daemon daemon) async {
    var read = const <ProfileRow>[];
    var id = 0;
    try {
      id = await daemon.selected();
      if (id != 0) {
        final all = await daemon.profiles(groupId: (await daemon.profile(id)).row.groupId);
        read = all.length <= limit
            ? all
            : [
                ...all.where((p) => p.id != id).take(limit - 1),
                ...all.where((p) => p.id == id),
              ];
      }
    } catch (_) {
      // unread: the menu goes without its profiles
      read = const [];
    }
    if (_disposed || daemon != _daemon) return;
    rows = read;
    selected = id;
    notifyListeners();
  }

  /// Selects a profile of the menu; a running connection goes over to it.
  Future<void> choose(int id) async {
    final daemon = _daemon;
    if (daemon == null || !rows.any((p) => p.id == id)) return;
    try {
      // asked always: another window may have selected since the menu was read
      await daemon.select(id);
    } catch (_) {
      // gone meanwhile: the menu is read again with the change that says so
      return;
    }
    await _link.switchProfile(id);
  }

  void _stop() {
    unawaited(_changes?.cancel());
    _changes = null;
    _retry?.cancel();
    _retry = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _link.removeListener(_sync);
    _stop();
    super.dispose();
  }
}
