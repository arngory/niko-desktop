import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/widgets.dart';

import '../admin/admin_model.dart';
import '../app_info.dart';
import '../daemon/daemon.dart';
import '../l10n/admin_strings.dart';
import '../l10n/strings.dart';
import '../platform/autostart.dart';
import '../platform/config_backup.dart';
import '../platform/desktop_integration.dart';
import '../platform/link_handler.dart';
import '../platform/places.dart' as places;
import '../state/connection_controller.dart';
import '../state/connections_feed.dart';
import '../state/log_feed.dart';
import '../state/profiles_feed.dart';
import '../state/route_check.dart';
import '../state/rules_feed.dart';
import '../state/settings_feed.dart';
import '../state/ping_tool.dart';
import '../state/stun_tool.dart';
import '../state/trace_tool.dart';
import '../state/tray_controller.dart';
import '../state/updates.dart';
import '../state/window_settings.dart';
import '../theme/niko_theme.dart';
import '../settings/settings_screen.dart';
import '../ui/banner.dart';
import '../ui/header.dart';
import '../ui/icons.dart';
import '../ui/snackbar.dart';
import 'add_screen.dart';
import 'check_screen.dart';
import 'connections_screen.dart';
import 'faq_screen.dart';
import 'log_screen.dart';
import 'main_screen.dart';
import 'node_admin_screen.dart';
import 'node_rules.dart';
import 'nodes_screen.dart';
import 'profile_editor.dart';
import 'rules_screen.dart';

/// The sections the window has, in the canvas's order.
enum AppSection { home, nodes, check, connections, rules, log, settings }

/// The window under its header: the section shown, in the view chosen. D-NAV-01, D-NAV-03.
///
/// Простой shows the main screen and the log; Расширенный adds the rules and the connections. Changing the view
/// changes what is shown and nothing about the connection.
class NikoShell extends StatefulWidget {
  const NikoShell({
    super.key,
    required this.controller,
    required this.settings,
    this.saveTo,
    this.daemonAddress = '',
    this.configName = '',
    this.now = DateTime.now,
    this.desktop,
    this.autostart,
    this.links,
    this.initialLink,
    this.updateKind,
  });

  final ConnectionController controller;

  /// «Открывать ссылки Niko в этом окне»; null: not offered.
  final LinkHandler? links;

  /// The link the window was started with (lib/platform/links.dart, checked): Добавление opens with it.
  final String? initialLink;

  /// Which of a release's files updates this copy; null: no updates are offered.
  final UpdateKind? updateKind;

  /// The tray, the close button and the notifications of the window's runner; null: none.
  final DesktopIntegration? desktop;

  /// «Запускать вместе с системой»; null: not offered.
  final Autostart? autostart;

  /// The view chosen is kept in it, for the next launch.
  final WindowSettings settings;

  /// Where the log and the reports are saved; null: the user's Downloads.
  final Directory? Function()? saveTo;
  final String daemonAddress;
  final String configName;
  final DateTime Function() now;

  @override
  State<NikoShell> createState() => _NikoShellState();
}

class _NikoShellState extends State<NikoShell> {
  late AppLifecycleListener _lifecycle;
  late LogFeed _log;
  late ConnectionsFeed _connections;
  late StunTool _stun;
  late PingTool _ping;
  late TraceTool _trace;
  late ProfilesFeed _profiles;
  late RulesFeed _rules;
  late SettingsFeed _settings;
  late RouteCheckController _routeCheck;
  UpdateController? _updates;
  // the settings open at О программе
  bool _about = false;
  TrayController? _tray;
  // the window's words for the tray, as of the last build's locale
  NikoStrings? _strings;
  late ConfigBackup _backup;
  bool _adding = false;
  // the link Добавление was opened with; a new one makes a new screen
  String? _link;
  int _addKey = 0;
  // the help shown in the place of the settings
  bool _faq = false;

  /// The profile in the editor, in the section Узлы; null: none.
  ProfileDraft? _editing;

  /// The admin panel of a node, in the section Узлы; null: closed.
  AdminModel? _admin;
  AppSection _section = AppSection.home;
  late bool _advanced = widget.settings.advanced;
  bool _localeSynced = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onExitRequested: _onExitRequested);
    _attach();
    if (widget.initialLink case final link?) _takeLink(link);
    _read();
  }

  // a link of Niko's from the system: Добавление with it, in place of whatever the section Узлы showed
  void _takeLink(String link) {
    _link = link;
    _addKey++;
    _adding = true;
    _editing = null;
    _closeAdmin();
    _faq = false;
    if (_section != AppSection.nodes) {
      _section = AppSection.nodes;
      // read anew, as when the section is chosen
      _profiles.hide();
    }
  }

  void _openLink(String link) {
    if (!mounted) return;
    setState(() => _takeLink(link));
    _read();
  }

  // finish any queued settings write before closing; the service keeps the connection alive
  Future<AppExitResponse> _onExitRequested() async {
    try {
      await widget.settings.flush().timeout(const Duration(seconds: 1));
    } catch (_) {
      // a stalled or failed write never blocks closing the window
    }
    return AppExitResponse.exit;
  }

  void _attach() {
    _log = LogFeed(widget.controller, saveTo: widget.saveTo);
    _connections = ConnectionsFeed(widget.controller);
    _stun = StunTool(widget.controller);
    _ping = PingTool(widget.controller);
    _trace = TraceTool(widget.controller);
    _profiles = ProfilesFeed(widget.controller);
    _rules = RulesFeed(widget.controller);
    _settings = SettingsFeed(widget.controller);
    _routeCheck = RouteCheckController(widget.controller, widget.settings);
    final controller = widget.controller;
    _backup = ConfigBackup(
      () => controller.link == LinkPhase.ready ? controller.daemon : null,
      saveTo: widget.saveTo ?? places.saveDirectory,
    );
    if (widget.updateKind case final kind?) {
      _updates = UpdateController(
        controller,
        widget.settings,
        kind: kind,
        installed: windowVersion,
        saveTo: widget.saveTo ?? places.saveDirectory,
        now: widget.now,
      );
    }
    widget.controller.addListener(_changed);
    final desktop = widget.desktop;
    if (desktop != null) {
      _tray = TrayController(
        controller: widget.controller,
        settings: widget.settings,
        platform: desktop,
        strings: () => _strings ?? NikoStrings.of(const Locale('en')),
        mode: _mode,
      );
      // the mode the tray says is the settings' (read with the main screen's)
      _settings.addListener(_trayRefresh);
      // started once the locale is known (didChangeDependencies)
      if (_strings != null) _tray!.start();
      desktop.onLink = _openLink;
    }
  }

  void _trayRefresh() => _tray?.refresh();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _strings = NikoStrings.of(Localizations.localeOf(context));
    final tray = _tray;
    if (tray != null) {
      tray.start();
      tray.refresh();
    }
  }

  void _detach(ConnectionController controller) {
    _closeAdmin();
    controller.removeListener(_changed);
    _settings.removeListener(_trayRefresh);
    widget.desktop?.onLink = null;
    _tray?.dispose();
    _tray = null;
    _updates?.dispose();
    _updates = null;
    _log.dispose();
    _connections.dispose();
    _stun.dispose();
    _ping.dispose();
    _trace.dispose();
    _profiles.dispose();
    _rules.dispose();
    _settings.dispose();
    _routeCheck.dispose();
  }

  @override
  void didUpdateWidget(NikoShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _detach(oldWidget.controller);
      _attach();
      _read();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _lateTimer?.cancel();
    _detach(widget.controller);
    super.dispose();
  }

  // the connections screen says whether the core runs; the settings, whether the daemon is there
  void _changed() {
    if (widget.controller.link == LinkPhase.ready) {
      if (!_localeSynced) {
        _localeSynced = true;
        final lang = widget.settings.language;
        if (lang != 'system') {
          final daemon = widget.controller.daemon;
          if (daemon != null) unawaited(daemon.setLocale(lang).catchError((Object _) {}));
        }
      }
    } else {
      _localeSynced = false;
    }
    if (_section == AppSection.connections || _section == AppSection.settings) setState(() {});
    // the daemon found, or another one: whether the main screen reads the settings
    if (_section == AppSection.home) _read();
  }

  // each feed reads the daemon only while its screen is the one shown
  void _read() {
    _section == AppSection.log ? _log.open() : _log.close();
    _section == AppSection.connections ? _connections.show() : _connections.hide();
    // main screen (D-MAIN-13) and route check (selected profile/group label) read profiles too
    // and the rules' section, the node's rules above the user's
    const {AppSection.nodes, AppSection.home, AppSection.check, AppSection.rules}.contains(_section)
        ? _profiles.show()
        : _profiles.hide();
    _section == AppSection.rules || _section == AppSection.check ? _rules.show() : _rules.hide();
    // main screen (D-NAV-02) and route check (serviceMode -> inbound/resolve) read settings too
    _section == AppSection.settings ||
            _section == AppSection.check ||
            (_section == AppSection.home && widget.controller.connectsProfile)
        ? _settings.show()
        : _settings.hide();
  }

  void _openAdd() {
    _show(AppSection.nodes);
    setState(() {
      _adding = true;
      _link = null;
      _addKey++;
    });
  }

  void _show(AppSection section) {
    if (section == _section) return;
    setState(() {
      _section = section;
      _adding = false;
      _link = null;
      _faq = false;
      _about = false;
      _editing = null;
      _closeAdmin();
    });
    // the section Узлы reads the store anew, as when it was not followed on the main screen
    if (section == AppSection.nodes) _profiles.hide();
    _read();
  }

  void _setAdvanced(bool advanced) {
    if (advanced == _advanced) return;
    widget.settings.advanced = advanced;
    unawaited(widget.settings.save());
    setState(() {
      _advanced = advanced;
      // a section the simple view does not have gives way to the main screen
      if (!advanced && (_section == AppSection.connections || _section == AppSection.rules)) _section = AppSection.home;
    });
    _read();
  }

  /// The node the traffic goes through: the connected profile's where the daemon names it, else the selected one's.
  NodeRow? get _node =>
      (widget.controller.connection?.named ?? false) ? _profiles.connectedNode : _profiles.selectedNode;

  // that node's rules, where it sets any: they stand above the user's
  (NodeRow, NodeRulesInfo)? _rulesAbove() {
    final node = _node;
    final rules = _profiles.nodeRules[node?.id];
    return node == null || rules == null || rules.rules.isEmpty ? null : (node, rules);
  }

  // the first note of a node's new rules not read yet
  Widget? _rulesNote(NikoStrings strings) {
    for (final node in _profiles.nodes) {
      final news = _profiles.nodeRules[node.id]?.news;
      if (news == null || widget.settings.rulesRead(node.id, news.id)) continue;
      return NodeRulesBanner(
        name: node.name,
        news: news,
        strings: strings,
        onRead: () {
          widget.settings.readRules(node.id, news.id);
          unawaited(widget.settings.save());
        },
      );
    }
    return null;
  }

  // Settings and Rules, where a change is made: why the connection did not take it, above them
  Widget _withFailure(NikoStrings strings, Widget section) {
    final state = widget.controller, failure = state.failure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.failed && failure != null && failure.connect)
          Padding(
            padding: const EdgeInsets.fromLTRB(NikoSpace.s8, NikoSpace.s4, NikoSpace.s8, 0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 140),
              child: SingleChildScrollView(
                child: NikoBanner(
                  icon: NikoIcons.alert,
                  title: failure.kept ? strings.changeNotTaken : strings.connectFailure(failure.code),
                  text: failure.message,
                  danger: true,
                ),
              ),
            ),
          ),
        // the same element with the words above it and without: the page stays where it was scrolled to
        Expanded(key: const ValueKey('section'), child: section),
      ],
    );
  }

  // a newer version of the window, until its row in the settings was opened
  Widget? _updateNote(NikoStrings strings) {
    final updates = _updates, news = updates?.news;
    if (updates?.outcome case final outcome?) {
      return NikoBanner(
        icon: NikoIcons.export,
        title: strings.updateOutcome(outcome.version, outcome.installed),
        text: strings.updateOutcomeText(outcome.installed, outcome.why),
        action: strings.updateOutcomeRead,
        onAction: updates!.outcomeRead,
      );
    }
    if (updates == null || news == null) return null;
    return NikoBanner(
      icon: NikoIcons.export,
      title: strings.updateNews(news.version),
      text: strings.updateNewsText,
      action: strings.updateMore,
      onAction: () {
        updates.read();
        _show(AppSection.settings);
        setState(() => _about = true);
      },
    );
  }

  void _openNode(NodeRow node) {
    _show(AppSection.nodes);
    unawaited(_profiles.choose(node.groupId));
  }

  void _openAdmin(NodeRow node) {
    final controller = widget.controller, profiles = _profiles;
    setState(() {
      _closeAdmin();
      _admin = AdminModel(
        node: node,
        call: (method, body) => switch (controller.daemon) {
          final daemon? when controller.link == LinkPhase.ready => daemon.nodeAdmin(node.id, method, body),
          _ => throw AdminError(message: (_strings ?? NikoStrings.of(const Locale('en'))).storeNoLink),
        },
        refreshNode: () => profiles.refreshNode(node.id),
        strings: () => AdminStrings.of(mounted ? Localizations.localeOf(context) : const Locale('en')),
        now: widget.now,
        failedLate: (text) => _sayLate(node, text),
      );
    });
  }

  // over whatever section is open, for long enough to be seen
  String? _late;
  Timer? _lateTimer;

  void _sayLate(NodeRow node, String text) {
    if (!mounted) return;
    _lateTimer?.cancel();
    _lateTimer = Timer(const Duration(seconds: 20), () => setState(() => _late = null));
    setState(() => _late = '${node.name.isEmpty ? node.host : node.name}: $text');
  }

  // what the panel watches ends with it
  void _closeAdmin() {
    _admin?.dispose();
    _admin = null;
  }

  // a stored profile opens once its bean is read; where it is not, the list says why
  Future<void> _edit(ProfileRow row) async {
    final saved = await _profiles.open(row.id);
    if (!mounted || saved == null || _section != AppSection.nodes) return;
    setState(() => _editing = ProfileDraft(id: row.id, type: saved.row.type, beanJson: saved.beanJson));
  }

  // the settings' mode, once read
  ConnectMode? _mode() => !_settings.loaded
      ? null
      // a daemon without a service opens no TUN, whatever its settings say (a backup's)
      : widget.controller.private
      ? ConnectMode.proxy
      : _settings.text('serviceMode') == 'vpn'
          ? ConnectMode.vpn
          : ConnectMode.proxy;

  // kept as the settings' mode, and a running core started again in it
  void _setMode(ConnectMode mode) {
    _settings.setText('serviceMode', mode.name);
    unawaited(widget.controller.switchMode(mode));
  }

  // D-STATE-SVC: remembered for the next launch
  void _setWithoutService(bool on) {
    if (!widget.controller.setWithoutService(on)) return;
    widget.settings.withoutService = on;
    unawaited(widget.settings.save());
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = NikoStrings.of(Localizations.localeOf(context));
    final state = widget.controller;
    return ColoredBox(
      color: colors.surface0,
      child: Stack(children: [
        Positioned.fill(child: _page(strings, state)),
        if (_late case final late?)
          Positioned(
            left: NikoSpace.s4,
            right: NikoSpace.s4,
            bottom: NikoSpace.s4,
            child: Center(
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: NikoSnackbar(text: late, lines: 6)),
            ),
          ),
      ]),
    );
  }

  Widget _page(NikoStrings strings, ConnectionController state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NikoHeader<AppSection>(
            sectionsLabel: strings.sections,
            sections: [
              (AppSection.home, strings.sectionHome),
              (AppSection.nodes, strings.sectionNodes),
              (AppSection.check, strings.sectionCheck),
              if (_advanced) (AppSection.connections, strings.sectionConnections),
              if (_advanced) (AppSection.rules, strings.sectionRules),
              (AppSection.log, strings.sectionLog),
              (AppSection.settings, strings.sectionSettings),
            ],
            section: _section,
            onSection: _show,
            viewLabel: strings.view,
            views: (strings.viewSimple, strings.viewAdvanced),
            advanced: _advanced,
            onAdvanced: _setAdvanced,
          ),
          Expanded(
            child: switch (_section) {
              AppSection.home => ListenableBuilder(
                listenable: Listenable.merge([_settings, _profiles, state, widget.settings, _updates]),
                builder: (context, _) {
                  final noneSelected = state.connectsProfile && _profiles.loaded && _profiles.selected == 0;
                  final noProfiles = _profiles.groups.every((g) => g.profiles == 0);
                  return MainScreen(
                    controller: state,
                    // the node traffic goes through is the connected profile's where the daemon names it, else the selected
                    node: _node,
                    selectedId: _profiles.selected,
                    selectedName: _profiles.selectedProfile?.name ?? '',
                    daemonAddress: widget.daemonAddress,
                    configName: widget.configName,
                    now: widget.now,
                    mode: _mode(),
                    onMode: _setMode,
                    onWithoutService: state.withoutService == null || state.withoutService!.on
                        ? null
                        : () => _setWithoutService(true),
                    note: _rulesNote(strings) ?? _updateNote(strings),
                    onAdd: noneSelected && noProfiles ? _openAdd : null,
                    onPick: noneSelected && !noProfiles ? () => _show(AppSection.nodes) : null,
                  );
                },
              ),
              AppSection.check => ListenableBuilder(
                listenable: Listenable.merge([_routeCheck, _profiles, _rules, _settings, state, widget.settings]),
                builder: (context, _) {
                  final vpnMode = state.startedMode != null
                      ? state.startedMode == ConnectMode.vpn
                      : _mode() == ConnectMode.vpn;
                  return CheckScreen(
                    check: _routeCheck,
                    controller: state,
                    profiles: _profiles,
                    rules: _rules,
                    vpnMode: vpnMode,
                    advanced: _advanced,
                    now: widget.now,
                  );
                },
              ),
              AppSection.connections => ConnectionsScreen(
                feed: _connections,
                running: state.link == LinkPhase.ready && state.service.phase == ServicePhase.started,
                now: widget.now,
              ),
              AppSection.nodes => ListenableBuilder(
                listenable: Listenable.merge([_profiles, state, widget.settings]),
                builder: (context, _) => switch (_editing) {
                  final draft? => ProfileEditor(
                      key: ObjectKey(draft),
                      draft: draft,
                      chains: _profiles.chains,
                      profiles: _profiles.pickable,
                      onSave: (type, beanJson) =>
                          _profiles.save(id: draft.id, groupId: draft.groupId, type: type, beanJson: beanJson),
                      onDone: () => setState(() => _editing = null),
                    ),
                  _ when _admin != null => NodeAdminScreen(
                      key: ObjectKey(_admin),
                      model: _admin!,
                      onClose: () => setState(_closeAdmin),
                    ),
                  _ when _adding => AddScreen(
                      key: ValueKey(_addKey),
                      feed: _profiles,
                      pickers: widget.desktop,
                      link: _link,
                      onDone: (_) => setState(() {
                        _adding = false;
                        _link = null;
                      }),
                    ),
                  _ => NodesScreen(
                      feed: _profiles,
                      settings: widget.settings,
                      linked: state.link == LinkPhase.ready,
                      onAdd: _openAdd,
                      onEdit: (row) => unawaited(_edit(row)),
                      onAdmin: state.nikoApi >= AdminModel.api ? _openAdmin : null,
                      onNew: () => setState(() => _editing = ProfileDraft(groupId: _profiles.importGroup)),
                    ),
                },
              ),
              AppSection.rules => ListenableBuilder(
                listenable: Listenable.merge([_rules, _profiles, state]),
                builder: (context, _) => _withFailure(
                  strings,
                  RulesScreen(
                    feed: _rules,
                    linked: state.link == LinkPhase.ready,
                    above: _rulesAbove(),
                    onAbove: _openNode,
                  ),
                ),
              ),
              AppSection.log => LogScreen(feed: _log, stun: _stun, ping: _ping, trace: _trace),
              AppSection.settings when _faq => FaqScreen(onBack: () => setState(() => _faq = false)),
              AppSection.settings => ListenableBuilder(
                listenable: Listenable.merge([_settings, state, widget.desktop?.trayAvailable]),
                builder: (context, _) => _withFailure(strings, SettingsScreen(
                  proxyOnly: state.private,
                  // the portable archive has no service to switch to, and shares its settings with an installed window
                  withoutService: (state.withoutService?.only ?? true) ? null : state.withoutService!.on,
                  onWithoutService: state.canLeaveDaemon ? _setWithoutService : null,
                  values: _settings,
                  honestOff: state.connection?.honestOff,
                  switchesWays: _profiles.choosesBest,
                  countsTraffic: _profiles.countsTraffic,
                  hasMesh: _profiles.hasMesh,
                  updates: _updates,
                  openAbout: _about,
                  window: widget.settings,
                  strings: strings,
                  onFaq: () => setState(() => _faq = true),
                  autostart: widget.autostart,
                  links: widget.links,
                  pickers: widget.desktop,
                  trayAvailable: widget.desktop?.trayAvailable.value,
                  backup: _backup,
                  coreVersion: state.link == LinkPhase.ready ? state.coreVersion : '',
                  nikoVersion: state.link == LinkPhase.ready ? state.nikoVersion : '',
                  onLanguage: (lang) {
                    final daemon = state.daemon;
                    if (daemon != null && state.link == LinkPhase.ready) {
                      unawaited(daemon.setLocale(lang == 'system' ? '' : lang).catchError((Object _) {}));
                    }
                  },
                  notice: switch (state.link) {
                    LinkPhase.ready when _settings.loaded => null,
                    LinkPhase.ready when _settings.readError.isNotEmpty => (
                      strings.settingsUnread,
                      _settings.readError,
                    ),
                    // read in a moment: nothing to say yet
                    LinkPhase.ready => ('', ''),
                    _ => (strings.storeNoLink, ''),
                  },
                )),
              ),
            },
          ),
        ],
      );
}
