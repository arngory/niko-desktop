import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// A recent successful route check remembered in `window.json` (D-CHECK-07).
class RecentRouteCheck {
  const RecentRouteCheck({
    required this.target,
    required this.network,
    required this.outcome,
    required this.label,
  });

  final String target;
  final String network;
  final String outcome;
  final String label;

  Map<String, Object?> toJson() => {
        'target': target,
        'network': network,
        'outcome': outcome,
        'label': label,
      };

  static RecentRouteCheck? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final target = raw['target'];
    final network = raw['network'];
    final outcome = raw['outcome'];
    final label = raw['label'];
    if (target is! String || target.isEmpty) return null;
    if (network != 'tcp' && network != 'udp') return null;
    if (outcome != 'proxy' && outcome != 'direct' && outcome != 'block') return null;
    if (label is! String || label.isEmpty) return null;
    return RecentRouteCheck(target: target, network: network as String, outcome: outcome as String, label: label);
  }
}

/// What the window remembers between its launches: the view (Простой or Расширенный), the theme, the language, recent
/// route checks, and how it lives beside the tray (the close button, the notifications). Kept in a file of the user's
/// ([settingsFile]); a file that is not there or does not read gives the defaults, never a failure. Unknown keys in the
/// JSON file are kept intact across saves.
class WindowSettings extends ChangeNotifier {
  WindowSettings._(
    this._file,
    this._advanced, {
    String theme = 'system',
    String language = 'system',
    List<RecentRouteCheck> recentChecks = const [],
    this._closeToTray = false,
    this._notifications = true,
    this._withoutService = false,
    this._checkUpdates = true,
    this.updateChecked,
    this.updateSeen = '',
    this.updateTried = '',
    Map<String, int> rulesSeen = const {},
    Map<String, Object?> extra = const {},
  })  : _rulesSeen = Map<String, int>.of(rulesSeen),
        _theme = normalizeTheme(theme),
        _language = normalizeLanguage(language),
        _recentChecks = List<RecentRouteCheck>.of(recentChecks.take(maxRecentChecks)),
        _extra = Map<String, Object?>.of(extra);

  static const maxRecentChecks = 10;

  final File? _file;
  final Map<String, Object?> _extra;

  bool _advanced;
  String _theme;
  String _language;
  final List<RecentRouteCheck> _recentChecks;
  bool _closeToTray;
  bool _notifications;
  bool _withoutService;
  bool _checkUpdates;

  /// When the window last learnt whether there is a newer version, and the version the user was told of (lib/state/
  /// updates.dart); written with the next [save].
  DateTime? updateChecked;
  String updateSeen;

  /// The version the service was asked to install; the window it opens after that tells by it what came of it.
  String updateTried;
  final Map<String, int> _rulesSeen;

  /// The view Расширенный.
  bool get advanced => _advanced;
  set advanced(bool value) {
    if (_advanced == value) return;
    _advanced = value;
    notifyListeners();
  }

  /// Window theme: `system`, `light` or `dark`.
  String get theme => _theme;
  set theme(String value) {
    final normalized = normalizeTheme(value);
    if (_theme == normalized) return;
    _theme = normalized;
    notifyListeners();
  }

  /// Window language: `system`, `ru` or `en`.
  String get language => _language;
  set language(String value) {
    final normalized = normalizeLanguage(value);
    if (_language == normalized) return;
    _language = normalized;
    notifyListeners();
  }

  /// The close button hides the window to the tray instead of closing it; off by default. Only where the tray is
  /// there: without a tray host the close button closes the window whatever this says.
  bool get closeToTray => _closeToTray;
  set closeToTray(bool value) {
    if (_closeToTray == value) return;
    _closeToTray = value;
    notifyListeners();
  }

  /// The system's notifications when the connection comes up, goes down or fails; on by default.
  bool get notifications => _notifications;
  set notifications(bool value) {
    if (_notifications == value) return;
    _notifications = value;
    notifyListeners();
  }

  /// The window runs a daemon of its own in place of the service (D-STATE-SVC); off by default.
  bool get withoutService => _withoutService;
  set withoutService(bool value) {
    if (_withoutService == value) return;
    _withoutService = value;
    notifyListeners();
  }

  /// The window asks for its updates by itself, once a day; on by default.
  bool get checkUpdates => _checkUpdates;
  set checkUpdates(bool value) {
    if (_checkUpdates == value) return;
    _checkUpdates = value;
    notifyListeners();
  }

  /// Whether the note of a node's new rules ([NodeRulesNote.id]) was read: another number is another note.
  bool rulesRead(String nodeId, int noteId) => _rulesSeen[nodeId] == noteId;

  void readRules(String nodeId, int noteId) {
    if (rulesRead(nodeId, noteId)) return;
    _rulesSeen[nodeId] = noteId;
    notifyListeners();
  }

  static Map<String, int> _parseRulesSeen(Object? raw) => {
        if (raw is Map)
          for (final entry in raw.entries)
            if (entry.key is String && entry.value is int) entry.key as String: entry.value as int,
      };

  /// Recent successful route checks, newest first (at most [maxRecentChecks]).
  List<RecentRouteCheck> get recentChecks => List<RecentRouteCheck>.unmodifiable(_recentChecks);

  void addRecentCheck(RecentRouteCheck entry) {
    final key = entry.target.toLowerCase();
    _recentChecks.removeWhere((e) => e.target.toLowerCase() == key && e.network == entry.network);
    _recentChecks.insert(0, entry);
    if (_recentChecks.length > maxRecentChecks) {
      _recentChecks.removeRange(maxRecentChecks, _recentChecks.length);
    }
    notifyListeners();
  }

  void clearRecentChecks() {
    if (_recentChecks.isEmpty) return;
    _recentChecks.clear();
    notifyListeners();
  }

  static List<RecentRouteCheck> _parseRecentChecks(Object? raw) {
    if (raw is! List) return const [];
    final out = <RecentRouteCheck>[];
    for (final item in raw) {
      final parsed = RecentRouteCheck.fromJson(item);
      if (parsed != null) out.add(parsed);
      if (out.length >= maxRecentChecks) break;
    }
    return out;
  }

  static String normalizeTheme(Object? value) => switch (value) {
        'light' || 'dark' || 'system' => value as String,
        _ => 'system',
      };

  static String normalizeLanguage(Object? value) => switch (value) {
        'ru' || 'en' || 'system' => value as String,
        _ => 'system',
      };

  /// Settings that are kept nowhere: tests, and a system with no home.
  factory WindowSettings.memory({
    bool advanced = false,
    String theme = 'system',
    String language = 'system',
    List<RecentRouteCheck> recentChecks = const [],
    bool closeToTray = false,
    bool notifications = true,
  }) =>
      WindowSettings._(
        null,
        advanced,
        theme: theme,
        language: language,
        recentChecks: recentChecks,
        closeToTray: closeToTray,
        notifications: notifications,
      );

  static Future<WindowSettings> load(File? file) async {
    if (file == null) return WindowSettings._(null, false);
    try {
      final json = jsonDecode(await file.readAsString());
      if (json is Map) {
        final extra = <String, Object?>{
          for (final entry in json.entries)
            if (entry.key is String) entry.key as String: entry.value,
        };
        return WindowSettings._(
          file,
          extra['view'] == 'advanced',
          theme: normalizeTheme(extra['theme']),
          language: normalizeLanguage(extra['language']),
          recentChecks: _parseRecentChecks(extra['recentChecks']),
          closeToTray: extra['closeToTray'] == true,
          notifications: extra['notifications'] != false,
          withoutService: extra['withoutService'] == true,
          checkUpdates: extra['checkUpdates'] != false,
          updateChecked: switch (extra['updateChecked']) {
            // as Dart's dates go; another number is no date
            final int ms when ms > 0 && ms < 8640000000000000 => DateTime.fromMillisecondsSinceEpoch(ms),
            _ => null,
          },
          updateSeen: switch (extra['updateSeen']) { final String seen => seen, _ => '' },
          updateTried: switch (extra['updateTried']) { final String tried => tried, _ => '' },
          rulesSeen: _parseRulesSeen(extra['nodeRulesRead']),
          extra: extra,
        );
      }
      return WindowSettings._(file, false);
    } catch (_) {
      return WindowSettings._(file, false);
    }
  }

  // the saves one after another: two at once would share the file beside, and one rename take the other's half
  Future<void> _saves = Future.value();

  /// Finishes when all queued saves have completed; writes nothing on its own.
  Future<void> flush() => _saves;

  /// Writes the settings as they are when its turn comes: a file beside, then renamed over the old one, so a crash
  /// midway leaves one of the two. Saves asked for quickly run one after another; the last writes the last choice.
  Future<void> save() => _saves = _saves.then((_) => _write());

  Future<void> _write() async {
    final file = _file;
    if (file == null) return;
    try {
      await file.parent.create(recursive: true);
      final temporary = File('${file.path}.new');
      final payload = <String, Object?>{
        ..._extra,
        'view': _advanced ? 'advanced' : 'simple',
        'theme': _theme,
        'language': _language,
        'closeToTray': _closeToTray,
        'notifications': _notifications,
        'withoutService': _withoutService,
        'checkUpdates': _checkUpdates,
        if (updateChecked case final at?) 'updateChecked': at.millisecondsSinceEpoch,
        if (updateSeen.isNotEmpty) 'updateSeen': updateSeen,
        'updateTried': updateTried,
        if (_rulesSeen.isNotEmpty) 'nodeRulesRead': _rulesSeen,
        if (_recentChecks.isNotEmpty)
          'recentChecks': [for (final item in _recentChecks) item.toJson()]
        else
          'recentChecks': const <Object>[],
      };
      await temporary.writeAsString(jsonEncode(payload), flush: true);
      await temporary.rename(file.path);
    } catch (_) {
      // a setting not remembered is no reason to stop the window
    }
  }
}
