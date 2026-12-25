import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:grpc/grpc.dart' show GrpcError;
import 'package:flutter/widgets.dart';

import '../app_info.dart';
import '../daemon/daemon.dart' show daemonError;
import '../l10n/strings.dart';
import '../platform/autostart.dart';
import '../platform/config_backup.dart';
import '../platform/desktop_integration.dart';
import '../platform/link_handler.dart';
import '../state/updates.dart';
import '../state/window_settings.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/controls.dart';
import '../ui/dialog.dart';
import '../ui/fields.dart';
import '../ui/icons.dart';
import '../ui/list.dart';
import '../ui/pressable.dart';
import '../screens/programs_picker.dart';
import 'lan_password.dart';
import 'setting_values.dart';
import 'updates_rows.dart';

/// Настройки (B-Settings), made by hand on the settings components: the window's own choices (theme, language —
/// always available) and the computer's settings the daemon's build takes (NikoService.GetSettings), each kept as it is
/// changed. A value row opens a dialog; the dialog keeps what the daemon took, or says why not.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.values,
    required this.strings,
    this.window,
    this.onLanguage,
    this.proxyOnly = false,
    this.withoutService,
    this.onWithoutService,
    this.coreVersion = '',
    this.nikoVersion = '',
    this.notice,
    this.onFaq,
    this.backup,
    this.newPassword = newLanPassword,
    this.autostart,
    this.links,
    this.pickers,
    this.trayAvailable,
    this.honestOff,
    this.switchesWays = false,
    this.countsTraffic = false,
    this.hasMesh = false,
    this.updates,
    this.openAbout = false,
  });

  /// The daemon moves from a node's profile that stopped working to another of it (API 19).
  final bool switchesWays;

  /// The daemon counts the profiles' traffic.
  final bool countsTraffic;

  /// The daemon has the settings of the user's own mesh node (API 27).
  final bool hasMesh;

  /// The window's own updates (О программе); null: this copy has none.
  final UpdateController? updates;

  /// The screen opens at О программе (the main screen's note of a new version).
  final bool openAbout;

  /// Honest connect in the config that runs (Connected.honestOff).
  final String? honestOff;

  /// «Запускать вместе с системой» (D-SET-04): the window's own start with the session; null: no such row.
  final Autostart? autostart;

  /// «Открывать ссылки Niko в этом окне»: the window as this user's handler of Niko's links; null: no such row.
  final LinkHandler? links;

  /// The runner's file pickers: the backup's file to load and its folder to save into; null: a path is pasted, and
  /// the backup goes into Downloads.
  final DesktopIntegration? pickers;

  /// Whether a tray is there to close the window to; null: no rows of the tray's (no runner of the window's).
  final bool? trayAvailable;
  /// The configuration's backup (Резервная копия): saved to a file, loaded from one after a preview; null: no section
  /// for it.
  final ConfigBackup? backup;

  /// Makes the password of the local proxy's login where «Пускать из локальной сети» is on and none is set (D-SET-27):
  /// the secure generator's; a test gives its own.
  final String Function() newPassword;

  /// The settings by the app's names (SettingsFeed: the daemon's).
  final SettingValues values;
  final NikoStrings strings;

  /// The window's own remembered choices (theme, language); null: kept in memory.
  final WindowSettings? window;

  /// Called after the user saves a language choice, so the shell can inform the daemon.
  final ValueChanged<String>? onLanguage;

  /// The daemon has no VPN mode (it runs without a service): the mode is not offered.
  final bool proxyOnly;

  /// Whether the window runs a daemon of its own in place of the service; null: it cannot, and it is not offered.
  final bool? withoutService;

  /// Null: not now, something runs at the daemon asked.
  final ValueChanged<bool>? onWithoutService;

  /// Connected daemon's core and nikod versions (shown under About when non-empty).
  final String coreVersion;
  final String nikoVersion;

  /// What is shown in place of the daemon's sections, a title and what to know under it: no link to the daemon, the
  /// settings not read; an empty title: nothing yet (they are being read); null: the daemon's sections are shown.
  final (String, String)? notice;

  /// Opens the help (FaqScreen) from About; null: no row for it.
  final VoidCallback? onFaq;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// The sections, in the canvas's order.
enum _Section { general, connection, dns, programs, inbound, experiments, dpi, log, backup, about }

/// A dialog of a settings row: a daemon value row (fields or domain strategies) or the window's language choice.
class _Dialog {
  const _Dialog(this.title, this.fields, {this.hint = '', this.strategies = false, this.language = false});

  final String title;
  final List<(String, String, FieldInput)> fields;
  final String hint;
  final bool strategies;
  final bool language;
}

const _strategyKeys = ['domainStrategyForRemote', 'domainStrategyForDirect', 'domainStrategyForServer'];
const _strategies = ['auto', 'prefer_ipv4', 'prefer_ipv6', 'ipv4_only', 'ipv6_only'];

class _SettingsScreenState extends State<SettingsScreen> {
  final _scroll = ScrollController();
  final _keys = {for (final s in _Section.values) s: GlobalKey()};
  WindowSettings? _ownedWindow;
  FocusNode? _returnFocus;
  _Section _current = _Section.general;
  // once the daemon's sections are there: they stand above it
  late bool _toAbout = widget.openAbout;
  _Dialog? _dialog;

  // «Пускать из локальной сети» (D-SET-27): the port open beyond 127.0.0.1 always asks for a login, and with no
  // password the only user is the daemon's own, which no other device knows: a password is made as the switch goes on
  // (written in the same UpdateSettings), and for the settings that come with the access on and none set
  bool _lanMaking = false;
  // the daemon refused the one made: not tried again until the state changes (the access off, a password set)
  bool _lanRefused = false;
  String _lanError = '';
  // the password shows in the clear after it was made here, so it can be given to the other devices; else dots
  bool _lanShown = false;
  // which row was copied last, for a moment
  String _lanCopied = '';
  Timer? _lanCopiedTimer;

  // the autostart as the system has it, read when the screen opens; a change that failed says so under the switch
  bool _autostartOn = false;
  bool _autostartBusy = false;
  bool _autostartFailed = false;

  // the links' handler as the system has it, as the autostart's
  bool _linksOn = false;
  bool _linksBusy = false;
  bool _linksFailed = false;
  // the schemes another program handles, left to it by the last turn on
  List<String> _linksTaken = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_readAutostart());
    unawaited(_readLinks());
  }

  Future<void> _readLinks() async {
    final links = widget.links;
    if (links == null) return;
    final on = await links.isEnabled();
    if (mounted) setState(() => _linksOn = on);
  }

  Future<void> _setLinks(bool on) async {
    final links = widget.links;
    if (links == null || _linksBusy) return;
    setState(() => _linksBusy = true);
    var failed = false;
    var taken = const <String>[];
    try {
      taken = await links.setEnabled(on);
    } catch (_) {
      failed = true;
    }
    final now = await links.isEnabled();
    if (!mounted) return;
    setState(() {
      _linksBusy = false;
      _linksOn = now;
      _linksTaken = taken;
      // every scheme another program's: nothing turned on, and said why instead
      _linksFailed = failed || (now != on && taken.isEmpty);
    });
  }

  Future<void> _readAutostart() async {
    final autostart = widget.autostart;
    if (autostart == null) return;
    final on = await autostart.isEnabled();
    if (mounted) setState(() => _autostartOn = on);
  }

  Future<void> _setAutostart(bool on) async {
    final autostart = widget.autostart;
    if (autostart == null || _autostartBusy) return;
    setState(() => _autostartBusy = true);
    var failed = false;
    try {
      await autostart.setEnabled(on);
    } catch (_) {
      failed = true;
    }
    final now = await autostart.isEnabled();
    if (!mounted) return;
    setState(() {
      _autostartBusy = false;
      _autostartOn = now;
      _autostartFailed = failed || now != on;
    });
  }

  List<Widget> _windowRows() {
    final tray = widget.trayAvailable;
    return [
      if (widget.autostart != null)
        NikoSwitchRow(
          title: _s.setAutostart,
          sub: _autostartFailed ? _s.setAutostartFailed : _s.setAutostartSub,
          on: _autostartOn,
          enabled: !_autostartBusy,
          divider: true,
          onChanged: (on) => unawaited(_setAutostart(on)),
        ),
      if (widget.links != null)
        NikoSwitchRow(
          title: _s.setLinks,
          sub: _linksFailed
              ? _s.setLinksFailed
              : _linksTaken.isNotEmpty
                  ? _s.setLinksTaken(_linksTaken)
                  : _s.setLinksSub,
          on: _linksOn,
          enabled: !_linksBusy,
          divider: true,
          onChanged: (on) => unawaited(_setLinks(on)),
        ),
      if (tray != null) ...[
        NikoSwitchRow(
          title: _s.setCloseToTray,
          sub: tray ? _s.setCloseToTraySub : _s.setCloseToTrayNone,
          on: tray && _window.closeToTray,
          enabled: tray,
          divider: true,
          onChanged: (on) {
            setState(() => _window.closeToTray = on);
            unawaited(_window.save());
          },
        ),
        NikoSwitchRow(
          title: _s.setNotifications,
          on: _window.notifications,
          divider: true,
          onChanged: (on) {
            setState(() => _window.notifications = on);
            unawaited(_window.save());
          },
        ),
      ],
    ];
  }

  // the backup: a save under way; what the last save or load came to (its title, its lines, whether it failed); the
  // dialog of a load open
  bool _backupBusy = false;
  (String, String, bool)? _backupNotice;
  bool _backupLoading = false;
  // the file the system's dialog chose for the load; empty: the path is asked for
  String _backupPath = '';

  bool get _modal => _dialog != null || _backupLoading;

  WindowSettings get _window => widget.window ?? (_ownedWindow ??= WindowSettings.memory());

  @override
  void didUpdateWidget(SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.window != null && _ownedWindow != null) {
      _ownedWindow!.dispose();
      _ownedWindow = null;
    }
  }

  @override
  void dispose() {
    _lanCopiedTimer?.cancel();
    _ownedWindow?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  NikoStrings get _s => widget.strings;
  SettingValues get _v => widget.values;

  void _openDialog(_Dialog dialog) {
    _returnFocus = FocusManager.instance.primaryFocus;
    setState(() => _dialog = dialog);
  }

  void _closeDialog() {
    final target = _returnFocus;
    _returnFocus = null;
    setState(() => _dialog = null);
    if (target != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && target.context != null && target.canRequestFocus) target.requestFocus();
      });
    }
  }

  String _languageName(String code) => switch (code) {
        'ru' => 'Русский',
        'en' => 'English',
        _ => _s.langSystem,
      };

  String _name(_Section section) => switch (section) {
        _Section.general => _s.setGeneral,
        _Section.connection => _s.setConnection,
        _Section.dns => _s.setDns,
        _Section.programs => _s.setPrograms,
        _Section.inbound => _s.setInboundMenu,
        _Section.experiments => _s.setExperiments,
        _Section.dpi => _s.dpiTitle,
        _Section.log => _s.setLog,
        _Section.backup => _s.backupSection,
        _Section.about => _s.setAboutMenu,
      };

  void _jump(_Section section) {
    setState(() => _current = section);
    final target = _keys[section]!.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  // an unset strategy is the app's "auto" as its menu shows it
  String _strategy(String key) => _v.text(key).isEmpty ? 'auto' : _v.text(key);

  String _strategySummary() {
    final values = {for (final key in _strategyKeys) _strategy(key)};
    return values.length == 1 ? _s.strategy(values.single) : _s.setStrategyMixed;
  }

  // a DNS setting's servers, a line each ("#" a comment), as the phone's list shows them: the first one's host
  // (https://cloudflare-dns.com/dns-query as cloudflare-dns.com), and +1, +2 for the ones the core asks after it
  String _dnsServers(String key) {
    final lines = [
      for (final line in _v.text(key).split('\n'))
        if (line.trim().isNotEmpty && !line.trim().startsWith('#')) line.trim(),
    ];
    if (lines.isEmpty) return _v.text(key).split('\n').first;
    final first = lines.first;
    final address = first.contains('://') ? first.substring(first.indexOf('://') + 3) : first;
    final slash = address.indexOf('/');
    final host = slash < 0 ? address : address.substring(0, slash);
    final shown = host.isEmpty ? first : host;
    return lines.length == 1 ? shown : '$shown +${lines.length - 1}';
  }

  // the programs chosen: each line that names one, once
  String _programs() {
    final count = {for (final line in _v.text('programs').split('\n')) if (line.trim().isNotEmpty) line.trim()}.length;
    return count == 0 ? _s.setProgramsNone : _s.programsCount(count);
  }

  String _forwards() {
    final count = _v.text('forwards').split('\n').where((line) => line.trim().isNotEmpty).length;
    return count == 0 ? _s.setForwardsNone : _s.forwardsCount(count);
  }

  String _login() {
    if (_v.text('mixedPassword').isEmpty) return _s.setLoginNone;
    final user = _v.text('mixedUsername');
    return user.isEmpty ? _s.setLoginSet : user;
  }

  bool get _lanNeedsPassword => _v.text('mixedPassword').trim().isEmpty;

  /// The switch of the LAN's access: on with no password set makes one and writes both at once, so there is no
  /// moment of access with no login of the user's (the daemon builds a port open to the network with the daemon's own
  /// user alone otherwise).
  void _lanAccess(bool on) {
    _lanError = '';
    if (on && _lanNeedsPassword) {
      unawaited(_makeLanPassword(withAccess: true));
    } else {
      _v.setFlag('allowAccess', on);
    }
  }

  Future<void> _makeLanPassword({required bool withAccess}) async {
    if (_lanMaking) return;
    _lanMaking = true;
    _lanError = '';
    final password = widget.newPassword();
    final error = await _v.save(
      flags: withAccess ? const {'allowAccess': true} : const {},
      texts: {'mixedPassword': password},
    );
    _lanMaking = false;
    if (!mounted) return;
    setState(() {
      if (error == null) {
        _lanError = '';
        _lanShown = true;
      } else {
        // the daemon's words, never with the password in them
        _lanError = error.replaceAll(password, '…');
        // access already on and no password: not tried again at every frame
        _lanRefused = !withAccess;
      }
    });
  }

  // Settings that come with the access on and no password (restored, or from before the daemon asked for one): the
  // password is made as the screen shows them, as the phone does (StoreSettingValues.ensureLanPassword)
  void _ensureLanPassword() {
    if (!(_v.flag('allowAccess') && _lanNeedsPassword)) {
      if (_lanRefused) {
        setState(() {
          _lanRefused = false;
          _lanError = '';
        });
      }
      return;
    }
    if (_lanMaking || _lanRefused) return;
    unawaited(_makeLanPassword(withAccess: false));
  }

  List<Widget> _lanLogin() {
    final user = _v.text('mixedUsername').trim();
    final password = _v.text('mixedPassword').trim();
    return [
      _CopyRow(
        title: _s.inboundUser,
        value: _lanCopied == 'user' ? _s.copied : (user.isEmpty ? 'user' : user),
        copyLabel: _s.copy,
        onPressed: () => _copyLan('user', user.isEmpty ? 'user' : user),
      ),
      if (password.isNotEmpty)
        _CopyRow(
          title: _s.inboundPassword,
          value: _lanCopied == 'password' ? _s.copied : (_lanShown ? password : '••••••••'),
          copyLabel: _s.copy,
          onPressed: () => _copyLan('password', password),
        ),
    ];
  }

  Future<void> _copyLan(String what, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _lanCopiedTimer?.cancel();
    setState(() => _lanCopied = what);
    _lanCopiedTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _lanCopied = '');
    });
  }

  // the phone's Yggdrasil page: the user's own node in the mesh, its rows with it on. The ports stay closed until they
  // are named, where the phone opens every one
  List<Widget> _mesh() {
    final address = _v.text('yggdrasilAddress');
    final ports = _v.text('yggdrasilInboundPorts').trim();
    final peers = _v
        .text('yggdrasilPeers')
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && !line.startsWith('#'))
        .length;
    return [
      _switch('yggdrasilEnabled', _s.setMesh, sub: _s.setMeshSub),
      if (_v.flag('yggdrasilEnabled')) ...[
        _value(
          _s.setMeshPeers,
          peers == 0 ? _s.setMeshNone : _s.forwardsCount(peers),
          _Dialog(_s.setMeshPeers, [('yggdrasilPeers', _s.setMeshPeers, FieldInput.lines)], hint: _s.setMeshPeersHint),
          mono: false,
        ),
        _switch('yggdrasilPeersViaProxy', _s.setMeshViaProxy, sub: _s.setMeshViaProxySub),
        _switch('yggdrasilTlsChrome', _s.setMeshChrome),
        _value(
          _s.setMeshPorts,
          ports.isEmpty ? _s.setMeshNone : ports,
          _Dialog(_s.setMeshPorts, [('yggdrasilInboundPorts', _s.setMeshPorts, FieldInput.text)],
              hint: _s.setMeshPortsHint),
          mono: ports.isNotEmpty,
        ),
        if (address.isNotEmpty)
          _CopyRow(
            title: _s.setMeshAddress,
            value: _lanCopied == 'mesh' ? _s.copied : address,
            copyLabel: _s.copy,
            onPressed: () => _copyLan('mesh', address),
          ),
      ],
    ];
  }

  bool get _since18 => _v.text('connectionTestURL').isNotEmpty;

  Widget _switch(String key, String title, {String? sub, bool divider = true}) => NikoSwitchRow(
        title: title,
        sub: sub,
        on: _v.flag(key),
        onChanged: (on) => _v.setFlag(key, on),
        divider: divider,
      );

  Widget _choice(String key, String title, List<(String, String)> choices, {double cell = 104, bool divider = true}) =>
      NikoChoiceRow<String>(
        title: title,
        choices: choices,
        value: _v.text(key),
        onChanged: (value) => _v.setText(key, value),
        cell: cell,
        divider: divider,
      );

  Widget _value(String title, String value, _Dialog dialog, {bool mono = true, bool divider = true}) => NikoLinkRow(
        title: title,
        value: value,
        mono: mono,
        divider: divider,
        onPressed: () => _openDialog(dialog),
      );

  Widget _section(_Section section, String overline, List<Widget> rows) =>
      KeyedSubtree(key: _keys[section], child: NikoSection(overline: overline, rows: rows));

  Widget _generalSection({required bool withDaemon}) => _section(_Section.general, _s.setGeneral, [
        // D-SET-03
        NikoChoiceRow<String>(
          title: _s.setTheme,
          choices: [('system', _s.themeSystem), ('light', _s.themeLight), ('dark', _s.themeDark)],
          value: _window.theme,
          onChanged: (value) {
            _window.theme = value;
            unawaited(_window.save());
          },
          cell: 136,
          divider: false,
        ),
        // D-SET-13
        NikoLinkRow(
          title: _s.setLanguage,
          value: _languageName(_window.language),
          divider: true,
          onPressed: () => _openDialog(_Dialog(_s.setLanguage, const [], language: true)),
        ),
        // the window's own: its start with the system, the tray (D-SET-04, D-TRAY)
        ..._windowRows(),
        // D-STATE-SVC
        if (widget.withoutService case final on?)
          NikoSwitchRow(
            title: _s.withoutService,
            sub: widget.onWithoutService == null ? _s.setWithoutServiceBusy : _s.setWithoutServiceSub,
            on: on,
            enabled: widget.onWithoutService != null,
            divider: true,
            onChanged: (on) => widget.onWithoutService?.call(on),
          ),
        if (withDaemon) ...[
          if (!widget.proxyOnly) _choice('serviceMode', _s.setMode, [('vpn', _s.setModeVpn), ('proxy', _s.setModeProxy)], cell: 96),
          _switch('systemProxy', _s.setSystemProxy, sub: _s.setSystemProxySub),
        ],
      ]);

  List<Widget> _daemonSections() => [
        _section(_Section.connection, _s.setConnection, [
          _choice('tunImplementation', _s.setTun, [('0', 'gVisor'), ('1', 'System'), ('2', 'Mixed')], cell: 88,
              divider: false),
          _value(_s.setMtu, _v.text('mtu'), _Dialog(_s.setMtu, [('mtu', _s.setMtu, FieldInput.port)], hint: _s.setMtuHint)),
          _choice('ipv6Mode', _s.setIpv6,
              [('0', _s.setIpv6Off), ('1', _s.setIpv6On), ('2', _s.setIpv6Prefer), ('3', _s.setIpv6Only)], cell: 84),
          if (widget.switchesWays) _switch('raycontrolAutoSwitch', _s.setAutoSwitch, sub: _s.setAutoSwitchSub),
          if (widget.countsTraffic)
            _switch('profileTrafficStatistics', _s.setProfileTraffic, sub: _s.setProfileTrafficSub),
          _switch('globalAllowInsecure', _s.setInsecure, sub: _s.setDangerous),
          // a daemon before API 18 has no such setting, nor honest connect and the tunnels' resolvers
          if (_since18)
            _value(_s.setTestUrl, _v.text('connectionTestURL'),
                _Dialog(_s.setTestUrl, [('connectionTestURL', _s.setTestUrl, FieldInput.text)], hint: _s.setTestUrlHint)),
        ]),
        _section(_Section.dns, _s.setDns, [
          _value(_s.setRemoteDns, _dnsServers('remoteDns'),
              _Dialog(_s.setRemoteDns, [('remoteDns', _s.setRemoteDns, FieldInput.lines)], hint: _s.setRemoteDnsHint),
              divider: false),
          _value(_s.setDirectDns, _v.text('directDns').split('\n').first,
              _Dialog(_s.setDirectDns, [('directDns', _s.setDirectDns, FieldInput.text)], hint: _s.setDnsHint)),
          _switch('enableFakeDns', _s.setFakeIp, sub: _s.setInVpn),
          _value(_s.setStrategy, _strategySummary(), _Dialog(_s.setStrategy, const [], strategies: true), mono: false),
          _switch('dnsOptimisticCache', _s.setOptimisticCache),
          _switch('enableDnsRouting', _s.setDnsRouting, sub: _s.setDnsRoutingSub),
          _switch('bypassLanInCore', _s.setLanDirect),
          _value(
            _s.setRuleSetsUpdate,
            _s.hoursEvery(_v.text('ruleSetUpdateHours')),
            _Dialog(_s.setRuleSetsUpdate, [('ruleSetUpdateHours', _s.setRuleSetsUpdate, FieldInput.port)],
                hint: _s.setRuleSetsUpdateHint),
            mono: false,
          ),
          if (_since18) ...[
            _value(
                _s.setDnsttResolver,
                _dnsServers('raycontrolDnsttResolver'),
                _Dialog(_s.setDnsttResolver, [('raycontrolDnsttResolver', _s.setDnsttResolver, FieldInput.text)],
                    hint: _s.setDnsttResolverHint)),
            _value(
                _s.setMasterDnsResolvers,
                _dnsServers('raycontrolMasterDnsResolvers'),
                _Dialog(_s.setMasterDnsResolvers,
                    [('raycontrolMasterDnsResolvers', _s.setMasterDnsResolvers, FieldInput.lines)],
                    hint: _s.setMasterDnsResolversHint)),
          ],
        ]),
        // D-RULES-06: as the phone's apps through the VPN, a rule by program ahead of the rules (D-RULES-02)
        _section(_Section.programs, _s.setPrograms, [
          _choice('programsMode', _s.setProgramsThrough,
              [('0', _s.setProgramsAll), ('1', _s.setProgramsOnly), ('2', _s.setProgramsExcept)], cell: 148,
              divider: false),
          _value(
            _s.setProgramsList,
            _programs(),
            _Dialog(_s.setProgramsList, [('programs', _s.setProgramsList, FieldInput.lines)], hint: _s.setProgramsHint),
            mono: false,
          ),
        ]),
        _section(_Section.inbound, _s.setInbound, [
          _value(_s.inboundPort, _v.text('mixedPort'),
              _Dialog(_s.inboundPort, [('mixedPort', _s.inboundPort, FieldInput.port)]), divider: false),
          _value(
            _s.setLogin,
            _login(),
            _Dialog(_s.setLogin, [
              ('mixedUsername', _s.inboundUser, FieldInput.text),
              ('mixedPassword', _s.inboundPassword, FieldInput.secret),
            ], hint: _s.setLoginHint),
            mono: false,
          ),
          NikoSwitchRow(
            title: _s.setLanAccess,
            sub: _v.flag('allowAccess') ? _s.setLanAccessSub : null,
            on: _v.flag('allowAccess'),
            onChanged: _lanAccess,
            divider: true,
          ),
          if (_v.flag('allowAccess')) ..._lanLogin(),
          _value(
            _s.setForwards,
            _forwards(),
            _Dialog(_s.setForwards, [('forwards', _s.setForwards, FieldInput.lines)], hint: _s.setForwardsHint),
            mono: false,
          ),
        ]),
        _section(_Section.experiments, _s.setExperiments, [
          _switch('refuseQuicOverStreams', _s.setRefuseQuic, divider: false),
          _switch('icmpNoLocalReply', _s.setNoPingReply),
          _switch('trafficSniffing', _s.setSniffing),
          _switch('resolveDestination', _s.setResolveDestination),
          _switch('icmpThroughNode', _s.setIcmpNode, sub: _s.setIcmpNodeSub),
          if (_since18)
            _switch('honestConnect', _s.setHonest,
                sub: _v.flag('honestConnect') ? _s.honestSub(widget.honestOff) : _s.setHonestSub),
          if (widget.hasMesh) ..._mesh(),
        ]),
        // as the phone's DpiScreen: off, a ready-made strategy, or a ByeDPI string of the user's
        _section(_Section.dpi, _s.setDpiDirect, [
          NikoTextRow(title: _s.dpiTitle, sub: _s.setDpiAbout),
          _choice('dpiDirect', _s.dpiMode, [('0', _s.dpiOff), ('1', _s.dpiPreset), ('2', _s.dpiCustom)], cell: 96),
          if (_v.text('dpiDirect') == '1')
            _choice(
              'dpiDirectPreset',
              _s.dpiStrategy,
              [for (final p in const ['tlsrec_sni', 'split_sni', 'disoob_sld', 'disorder_1']) (p, _s.dpiPresetName(p))],
              cell: 168,
            ),
          if (_v.text('dpiDirect') == '2')
            _value(
              _s.dpiCustomLabel,
              _v.text('dpiDirectCustom').isEmpty ? _s.dpiCustomNone : _v.text('dpiDirectCustom'),
              _Dialog(_s.dpiCustomLabel, [('dpiDirectCustom', _s.dpiCustomLabel, FieldInput.text)], hint: _s.dpiCustomHelp),
            ),
        ]),
        _section(_Section.log, _s.setLog, [
          _choice('logLevel', _s.setLogLevel,
              [('0', 'none'), ('1', 'warn'), ('2', 'info'), ('3', 'debug'), ('4', 'trace')], cell: 64, divider: false),
        ]),
      ];

  String _backupProblem(Object error) => switch (error) {
        BackupException(:final problem) => _s.backupProblem(problem),
        // the file's own words never: the system's, of the folder or the path
        FileSystemException(:final message, :final path) => path == null ? message : '$message: $path',
        UnsupportedError() => _s.backupProblem(BackupProblem.noFolder),
        // the daemon's words of a list it did not give
        GrpcError() => daemonError(error),
        _ => _s.backupFailed,
      };

  bool get _pickers => widget.pickers?.hasPickers ?? false;

  // whether to save, and into which folder: the one chosen in the system's dialog, which opens in Downloads (none
  // chosen: no save); the backup's own (Downloads) where the runner has no picker
  Future<(bool, Directory?)> _backupFolder() async {
    final pickers = widget.pickers;
    if (pickers == null || !pickers.hasPickers) return (true, null);
    try {
      final folder = await pickers.pickFolder(
        title: _s.backupFolderTitle,
        initial: widget.backup?.saveTo()?.path ?? '',
      );
      return (folder != null, folder == null ? null : Directory(folder));
    } on NoPicker {
      return (true, null);
    }
  }

  Future<void> _saveBackup() async {
    final backup = widget.backup;
    if (backup == null || _backupBusy) return;
    setState(() {
      _backupBusy = true;
      _backupNotice = null;
    });
    final (go, folder) = await _backupFolder();
    if (!mounted) return;
    if (!go) {
      setState(() => _backupBusy = false);
      return;
    }
    (String, String, bool) notice;
    try {
      final w = await backup.save(into: folder);
      final counts = _s.backupCounts(
        groups: w.groups,
        subscriptions: w.subscriptions,
        profiles: w.profiles,
        rules: w.rules,
        settings: w.settings,
      );
      notice = (_s.backupSaved, _s.backupSavedText(w.path, counts, w.nodes, w.other), false);
    } catch (error) {
      notice = (_s.backupNotSaved, _backupProblem(error), true);
    }
    if (!mounted) return;
    setState(() {
      _backupBusy = false;
      _backupNotice = notice;
    });
  }

  // the file chosen in the system's dialog, checked at once in the dialog of the load; where the runner has no
  // picker, the dialog asks for its path
  Future<void> _openBackupLoad() async {
    if (widget.backup == null || _backupBusy) return;
    final focus = FocusManager.instance.primaryFocus;
    var path = '';
    final pickers = widget.pickers;
    if (pickers != null && pickers.hasPickers) {
      try {
        final chosen = await pickers.pickFile(
          title: _s.backupFileTitle,
          filter: _s.backupFileFilter,
          all: _s.allFiles,
          extensions: const ['json'],
        );
        if (chosen == null || !mounted) return;
        path = chosen;
      } on NoPicker {
        // the path asked for instead
      }
    }
    if (!mounted) return;
    _returnFocus = focus;
    setState(() {
      _backupLoading = true;
      _backupPath = path;
      _backupNotice = null;
    });
  }

  void _closeBackupLoad([BackupApplied? applied]) {
    if (applied != null) {
      final counts = _s.backupCounts(
        groups: applied.groups,
        subscriptions: applied.subscriptions,
        profiles: applied.profiles,
        rules: applied.rules,
        settings: applied.settings,
      );
      // which kinds the daemon refused and how many, the settings by name: never what they held
      final refused = [
        for (final MapEntry(:key, :value) in applied.refused.entries)
          key == BackupItem.setting && applied.refusedSettings.isNotEmpty
              ? '${_s.backupItem(key)} $value (${applied.refusedSettings.join(', ')})'
              : '${_s.backupItem(key)} $value',
      ].join(', ');
      _backupNotice = (_s.backupLoaded, _s.backupLoadedText(counts, applied.existing, refused), refused.isNotEmpty);
    }
    final target = _returnFocus;
    _returnFocus = null;
    setState(() => _backupLoading = false);
    if (target != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && target.context != null && target.canRequestFocus) target.requestFocus();
      });
    }
  }

  List<Widget> _backupSection() => [
        _section(_Section.backup, _s.backupSection, [
          NikoLinkRow(
            title: _s.backupSave,
            sub: _pickers ? _s.backupSaveSubPick : _s.backupSaveSub,
            onPressed: _saveBackup,
          ),
          NikoLinkRow(
            title: _s.backupLoad,
            sub: _s.backupLoadSub,
            divider: true,
            onPressed: () => unawaited(_openBackupLoad()),
          ),
        ]),
        if (_backupNotice case (final title, final text, final failed)) ...[
          const SizedBox(height: NikoSpace.s4),
          NikoBanner(icon: failed ? NikoIcons.alert : NikoIcons.export, title: title, text: text, danger: failed),
        ],
      ];

  // D-SET-12: window version, connected core/nikod versions, and update signing key; always shown
  Widget _aboutSection(NikoColors colors) => _section(_Section.about, _s.setAbout, [
        MergeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4, vertical: NikoSpace.s3),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Niko $windowVersion', style: NikoType.body.style(colors.ink, weight: FontWeight.w600)),
                    if (widget.coreVersion.isNotEmpty)
                      Text('sing-box ${widget.coreVersion}', style: NikoType.code.style(colors.ink2)),
                    if (widget.nikoVersion.isNotEmpty && widget.nikoVersion != windowVersion)
                      Text('nikod ${widget.nikoVersion}', style: NikoType.code.style(colors.ink2)),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (widget.updates case final updates?) UpdateRows(updates: updates, settings: _window, strings: _s),
        CustomPaint(
          foregroundPainter: _AboutHairline(colors.line),
          child: NikoInfoRow(title: _s.setUpdateKey, value: updateSigningKey),
        ),
        if (widget.onFaq case final open?) NikoLinkRow(title: _s.faqOpen, divider: true, onPressed: open),
      ]);

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final hasDaemon = widget.notice == null;
    final menuSections = hasDaemon
        ? [for (final s in _Section.values) if (s != _Section.backup || widget.backup != null) s]
        : const [_Section.general, _Section.about];
    return ColoredBox(
      color: colors.surface0,
      child: ListenableBuilder(
        listenable: Listenable.merge([_v, _window]),
        builder: (context, _) {
          // after each change of the values: the access on with no password has one made (D-SET-27)
          if (hasDaemon) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _ensureLanPassword() : null);
          if (hasDaemon && _toAbout) {
            _toAbout = false;
            WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _jump(_Section.about) : null);
          }
          return Stack(
          children: [
            ExcludeSemantics(
              excluding: _modal,
              child: ExcludeFocus(
                excluding: _modal,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 840;
                    final content = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(header: true, child: Text(_s.sectionSettings, style: NikoType.title.style(colors.ink))),
                        if (hasDaemon && _v.error.isNotEmpty) ...[
                          const SizedBox(height: NikoSpace.s6),
                          NikoBanner(icon: NikoIcons.alert, title: _s.settingsNotKept, text: _v.error, danger: true),
                        ],
                        if (hasDaemon && _lanError.isNotEmpty && _v.error != _lanError) ...[
                          const SizedBox(height: NikoSpace.s6),
                          NikoBanner(icon: NikoIcons.alert, title: _s.settingsNotKept, text: _lanError, danger: true),
                        ],
                        const SizedBox(height: NikoSpace.s8),
                        _generalSection(withDaemon: hasDaemon),
                        if (widget.notice case (final title, final text)) ...[
                          if (title.isNotEmpty) ...[
                            const SizedBox(height: NikoSpace.s6),
                            NikoBanner(icon: NikoIcons.alert, title: title, text: text),
                          ],
                        ] else ...[
                          for (final section in _daemonSections()) ...[const SizedBox(height: NikoSpace.s8), section],
                          if (widget.backup != null) ...[const SizedBox(height: NikoSpace.s8), ..._backupSection()],
                        ],
                        const SizedBox(height: NikoSpace.s8),
                        _aboutSection(colors),
                      ],
                    );
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (wide)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(start: NikoSpace.s8, top: NikoSpace.s4),
                            child: SizedBox(
                              width: 220,
                              child: Semantics(
                                container: true,
                                explicitChildNodes: true,
                                label: _s.settingsMenu,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    for (final section in menuSections)
                                      _MenuItem(
                                        name: _name(section),
                                        active: section == _current || !menuSections.contains(_current) && section == _Section.general,
                                        onPressed: () => _jump(section),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        Expanded(
                          child: SingleChildScrollView(
                            controller: _scroll,
                            padding: EdgeInsets.fromLTRB(wide ? NikoSpace.s8 : NikoSpace.s5, NikoSpace.s4,
                                wide ? NikoSpace.s8 : NikoSpace.s5, 48),
                            child: Align(
                              alignment: AlignmentDirectional.topStart,
                              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: content),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            if (_backupLoading && widget.backup != null)
              _BackupDialog(
                key: const ValueKey('backup'),
                backup: widget.backup!,
                path: _backupPath,
                strings: _s,
                problem: _backupProblem,
                onClose: _closeBackupLoad,
                onApplied: _closeBackupLoad,
              ),
            if (_dialog case final dialog?)
              if (dialog.language)
                _LanguageDialog(
                  key: const ValueKey('language'),
                  initial: _window.language,
                  strings: _s,
                  onSave: (lang) {
                    _window.language = lang;
                    unawaited(_window.save());
                    widget.onLanguage?.call(lang);
                    _closeDialog();
                  },
                  onClose: _closeDialog,
                )
              else
                _ValueDialog(
                  key: ValueKey(dialog.title),
                  dialog: dialog,
                  values: _v,
                  strings: _s,
                  strategy: _strategy,
                  onClose: _closeDialog,
                ),
          ],
          );
        },
      ),
    );
  }
}

/// A section's name in the settings' menu (n-menu > n-nav__item): quiet, in ink and heavier for the one chosen.
class _MenuItem extends StatelessWidget {
  const _MenuItem({required this.name, required this.active, required this.onPressed});

  final String name;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    return Semantics(
      container: true,
      button: true,
      selected: active,
      child: NikoPressable(
        onPressed: onPressed,
        radius: NikoRadius.sm,
        builder: (context, state) => DecoratedBox(
          decoration: BoxDecoration(
            color: state.pressed ? colors.surface2 : null,
            borderRadius: BorderRadius.circular(NikoRadius.sm),
          ),
          child: SizedBox(
            height: NikoSize.tap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NikoType.body.style(
                    active || state.hovered ? colors.ink : colors.ink2,
                    weight: active ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The dialog of a value row (m-dialog): its fields with what the daemon has, Отмена and Сохранить; what the daemon
/// refused said under them, the dialog left open. Escape closes it.
class _ValueDialog extends StatefulWidget {
  const _ValueDialog({
    super.key,
    required this.dialog,
    required this.values,
    required this.strings,
    required this.strategy,
    required this.onClose,
  });

  final _Dialog dialog;
  final SettingValues values;
  final NikoStrings strings;
  final String Function(String key) strategy;
  final VoidCallback onClose;

  @override
  State<_ValueDialog> createState() => _ValueDialogState();
}

class _ValueDialogState extends State<_ValueDialog> {
  late final Map<String, String> _texts = {
    for (final (key, _, _) in widget.dialog.fields) key: widget.values.text(key),
    if (widget.dialog.strategies)
      for (final key in _strategyKeys) key: widget.strategy(key),
  };
  String _error = '';
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final error = await widget.values.save(texts: _texts);
    if (!mounted) return;
    if (error == null) {
      widget.onClose();
      return;
    }
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final s = widget.strings;
    final dialog = widget.dialog;
    return NikoDialog(
      title: dialog.title,
      maxWidth: dialog.strategies ? 640 : 480,
      cancelLabel: s.cancel,
      saveLabel: s.save,
      errorTitle: s.settingsNotKept,
      error: _error,
      onClose: widget.onClose,
      onSave: _saving ? null : _save,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (key, label, input) in dialog.fields) ...[
            NikoField(
              label: label,
              value: _texts[key]!,
              input: input,
              mono: true,
              onChanged: (v) => _texts[key] = v,
            ),
            const SizedBox(height: NikoSpace.s4),
            if (key == 'programs') ...[
              ProgramsPicker(text: _texts[key]!, strings: s, onChanged: (v) => setState(() => _texts[key] = v)),
              const SizedBox(height: NikoSpace.s4),
            ],
          ],
          if (dialog.strategies)
            for (final (key, label) in [
              (_strategyKeys[0], s.setStrategyRemote),
              (_strategyKeys[1], s.setStrategyDirect),
              (_strategyKeys[2], s.setStrategyServer),
            ]) ...[
              ExcludeSemantics(child: Text(label, style: NikoType.caption.style(colors.ink2))),
              const SizedBox(height: NikoSpace.s2),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: NikoSegmented<String>(
                  label: label,
                  choices: [for (final v in _strategies) (v, s.strategy(v))],
                  value: _texts[key]!,
                  onChanged: (v) => setState(() => _texts[key] = v),
                  cell: 96,
                ),
              ),
              const SizedBox(height: NikoSpace.s4),
            ],
          if (dialog.hint.isNotEmpty) ...[
            Text(dialog.hint, style: NikoType.bodySm.style(colors.ink2)),
            const SizedBox(height: NikoSpace.s4),
          ],
        ],
      ),
    );
  }
}

/// The dialog of a backup's load: the file's path pasted and checked, then what its import would add (the counts,
/// the settings by name, the settings skipped, whether it holds keys) and Добавить, which applies it. Nothing is
/// written before Добавить; Отмена and Escape close it.
class _BackupDialog extends StatefulWidget {
  const _BackupDialog({
    super.key,
    required this.backup,
    this.path = '',
    required this.strings,
    required this.problem,
    required this.onClose,
    required this.onApplied,
  });

  final ConfigBackup backup;

  /// The file the system's dialog chose: checked as the dialog opens; empty: its path is asked for.
  final String path;
  final NikoStrings strings;
  final String Function(Object error) problem;
  final VoidCallback onClose;
  final ValueChanged<BackupApplied> onApplied;

  @override
  State<_BackupDialog> createState() => _BackupDialogState();
}

/// A carried setting as the preview names it: the settings screen's own label where it has one, else its key.
String _settingLabel(NikoStrings s, String key) => switch (key) {
      'tunImplementation' => s.setTun,
      'mtu' => s.setMtu,
      'ipv6Mode' => s.setIpv6,
      'remoteDns' => s.setRemoteDns,
      'directDns' => s.setDirectDns,
      'enableFakeDns' => s.setFakeIp,
      'domainStrategyForRemote' => '${s.setStrategy} (${s.setStrategyRemote})',
      'domainStrategyForDirect' => '${s.setStrategy} (${s.setStrategyDirect})',
      'domainStrategyForServer' => '${s.setStrategy} (${s.setStrategyServer})',
      'dnsOptimisticCache' => s.setOptimisticCache,
      'bypassLanInCore' => s.setLanDirect,
      'trafficSniffing' => s.setSniffing,
      'resolveDestination' => s.setResolveDestination,
      'refuseQuicOverStreams' => s.setRefuseQuic,
      'icmpNoLocalReply' => s.setNoPingReply,
      'logLevel' => s.setLogLevel,
      'connectionTestURL' => s.setTestUrl,
      'raycontrolDnsttResolver' => s.setDnsttResolver,
      'raycontrolMasterDnsResolvers' => s.setMasterDnsResolvers,
      'honestConnect' => s.setHonest,
      'raycontrolAutoSwitch' => s.setAutoSwitch,
      'profileTrafficStatistics' => s.setProfileTraffic,
      _ => key,
    };

/// The longest value the preview shows whole; a longer one ends in an ellipsis.
const _previewValueLength = 80;

/// A carried setting's value from the file, as the preview shows it: a switch in words, a list (a line an item) joined,
/// an empty text said so, a long one cut.
String _settingValue(NikoStrings s, Object value) {
  final text = switch (value) {
    bool() => value ? s.backupOn : s.backupOff,
    String() => [
      for (final line in value.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ].join(', '),
    _ => '$value',
  };
  if (text.isEmpty) return s.backupEmpty;
  return text.length <= _previewValueLength ? text : '${text.substring(0, _previewValueLength - 1)}…';
}

class _BackupDialogState extends State<_BackupDialog> {
  late String _path = widget.path;
  BackupPlan? _plan;
  String _error = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (_path.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? unawaited(_check()) : null);
  }

  Future<void> _check() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final plan = await widget.backup.open(_path);
      if (mounted) setState(() => _plan = plan);
    } catch (error) {
      if (mounted) setState(() => _error = widget.problem(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _apply(BackupPlan plan) async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final applied = await widget.backup.apply(plan);
      if (mounted) widget.onApplied(applied);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = widget.problem(error);
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final s = widget.strings;
    final plan = _plan;
    return NikoDialog(
      title: s.backupLoadTitle,
      maxWidth: 560,
      cancelLabel: s.cancel,
      saveLabel: plan == null ? s.backupCheck : s.backupApply,
      errorTitle: plan == null ? s.backupNotRead : s.backupNotLoaded,
      error: _error,
      onClose: widget.onClose,
      onSave: _busy ? null : (plan == null ? _check : () => _apply(plan)),
      body: plan == null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NikoField(label: s.backupPath, value: _path, mono: true, onChanged: (v) => _path = v),
                const SizedBox(height: NikoSpace.s4),
                Text(s.backupPathHint, style: NikoType.bodySm.style(colors.ink2)),
                const SizedBox(height: NikoSpace.s4),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.backupPreview, style: NikoType.label.style(colors.ink2)),
                for (final (title, count) in [
                  (s.backupGroups, plan.groups),
                  (s.backupSubscriptions, plan.subscriptions),
                  (s.backupProfiles, plan.profiles),
                  (s.backupRules, plan.rules),
                ])
                  NikoInfoRow(title: title, value: '$count'),
                // each setting applied with its value from the file: a resolver of someone else's is seen
                if (plan.settings.isEmpty)
                  NikoInfoRow(title: s.backupSettings, value: s.backupSettingsNone)
                else ...[
                  const SizedBox(height: NikoSpace.s4),
                  Text(s.backupSettings, style: NikoType.label.style(colors.ink2)),
                  for (final MapEntry(:key, :value) in plan.settings.entries)
                    NikoInfoRow(title: _settingLabel(s, key), value: _settingValue(s, value)),
                ],
                if (plan.skippedSettings > 0) ...[
                  Text(s.backupSettingsSkipped(plan.skippedSettings), style: NikoType.bodySm.style(colors.ink2)),
                  const SizedBox(height: NikoSpace.s4),
                ],
                if (plan.containsSecrets) ...[
                  NikoBanner(icon: NikoIcons.alert, title: s.backupSecrets, text: s.backupSecretsText),
                  const SizedBox(height: NikoSpace.s4),
                ],
                Text(s.backupHowAdded, style: NikoType.bodySm.style(colors.ink2)),
                const SizedBox(height: NikoSpace.s4),
              ],
            ),
    );
  }
}

/// The language choice dialog (D-SET-13): system, Русский or English, each named in its own language.
class _LanguageDialog extends StatefulWidget {
  const _LanguageDialog({
    super.key,
    required this.initial,
    required this.strings,
    required this.onSave,
    required this.onClose,
  });

  final String initial;
  final NikoStrings strings;
  final ValueChanged<String> onSave;
  final VoidCallback onClose;

  @override
  State<_LanguageDialog> createState() => _LanguageDialogState();
}

class _LanguageDialogState extends State<_LanguageDialog> {
  late String _choice = widget.initial;

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return NikoDialog(
      title: s.setLanguage,
      maxWidth: 520,
      cancelLabel: s.cancel,
      saveLabel: s.save,
      onClose: widget.onClose,
      onSave: () => widget.onSave(_choice),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: NikoSegmented<String>(
              label: s.setLanguage,
              choices: [('system', s.langSystem), ('ru', 'Русский'), ('en', 'English')],
              value: _choice,
              onChanged: (value) => setState(() => _choice = value),
              cell: 136,
            ),
          ),
          const SizedBox(height: NikoSpace.s5),
        ],
      ),
    );
  }
}

/// A row of the login the local proxy asks the LAN for (D-SET-27): its title, its value and the copy icon at its end;
/// a press copies the value.
class _CopyRow extends StatelessWidget {
  const _CopyRow({required this.title, required this.value, required this.copyLabel, required this.onPressed});

  final String title;
  final String value;
  final String copyLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    return Semantics(
      button: true,
      label: '$title, $value, $copyLabel',
      excludeSemantics: true,
      child: NikoPressable(
        radius: 0,
        onPressed: onPressed,
        builder: (context, state) => CustomPaint(
          foregroundPainter: _AboutHairline(colors.line),
          child: ColoredBox(
            color: state.pressed ? colors.surface2 : const Color(0x00000000),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4, vertical: NikoSpace.s3),
                child: Row(
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NikoType.body.style(colors.ink)),
                    const SizedBox(width: NikoSpace.s3),
                    Expanded(
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: NikoType.code.style(colors.ink2),
                      ),
                    ),
                    const SizedBox(width: NikoSpace.s2),
                    NikoIcon(NikoIcons.copy, size: 20, color: colors.ink2),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AboutHairline extends CustomPainter {
  _AboutHairline(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Rect.fromLTWH(NikoSpace.s4, 0, size.width - NikoSpace.s4, NikoStroke.hairline), Paint()..color = color);

  @override
  bool shouldRepaint(_AboutHairline oldDelegate) => color != oldDelegate.color;
}
