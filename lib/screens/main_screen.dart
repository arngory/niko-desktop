import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart' show StatusCode;

import '../daemon/daemon.dart';
import '../l10n/strings.dart';
import '../state/connection_controller.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/connect_button.dart';
import '../ui/controls.dart';
import '../ui/fields.dart';
import '../ui/format.dart';
import '../ui/icons.dart';
import '../ui/list.dart';
import '../ui/status_block.dart';
import 'nodes_screen.dart' show nodeUsage, nodeUpdates;

/// The main screen in the view Простой (B · Simple on the canvas), as far as stage 2b goes: the connect button, the
/// status with the time and the rates, the reason of a failure. Without a config of the window's the button connects
/// the daemon's selected profile (NikoService.Connect) in the mode chosen under the status (D-NAV-02). The node and the
/// other tiles come with NikoService (stage 3); what stands in their place is the development group, marked as such.
/// The header is the shell's.
class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.controller,
    this.daemonAddress = '',
    this.configName = '',
    this.now = DateTime.now,
    this.mode,
    this.onMode,
    this.onWithoutService,
    this.node,
    this.selectedId = 0,
    this.selectedName = '',
    this.note,
    this.onAdd,
    this.onPick,
  });

  /// There is no profile to connect yet: the button opens Добавление instead, and a word under it says so. Null: there
  /// is one, or the store is not read yet.
  final VoidCallback? onAdd;

  /// There are profiles, and none is selected: the button opens their list. Null: one is, or there are none.
  final VoidCallback? onPick;

  /// Something the user should read once, above all else (a node's new rules); null: nothing.
  final Widget? note;

  final ConnectionController controller;

  /// The raycontrol node of the profile traffic goes through (the connected one where the daemon names it, else the
  /// selected), for its term, traffic and last update (D-MAIN-13); null for none.
  final NodeRow? node;

  /// The selected profile (the daemon's NikoService.Select, 0 and empty for none): what the next Connect takes, which
  /// is not always what is connected (D-MAIN-01).
  final int selectedId;
  final String selectedName;

  /// The mode the button connects the selected profile in (D-NAV-02): the settings'; null where the button starts a
  /// config of the window's, or the settings are not read yet, and nothing is chosen here.
  final ConnectMode? mode;
  final ValueChanged<ConnectMode>? onMode;

  /// Goes over to a daemon of the window's own (D-STATE-SVC); null: there is none, or it is the one asked already.
  final VoidCallback? onWithoutService;

  /// For the development group: where the daemon was asked for, and the config's file.
  final String daemonAddress;
  final String configName;

  /// The clock the time in the status is counted by (a test's own).
  final DateTime Function() now;

  /// The daemon's API from which it tests the running core's connection and asks for its exit address (NikoService.
  /// TestConnection, ExitAddress).
  static const checkApi = 16;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  Timer? _clock;

  // D-MAIN-18: the connection test's answer (ms) or why it failed, while it runs
  bool _checking = false;
  int? _checkMs;
  String _checkError = '';

  // D-MAIN-03/14: the exit lookup: the notice with the service's choice before anything is sent, the service, the
  // answer or why there is none
  bool _exitNotice = false;
  String _exitProvider = exitProviders.first.$1;
  bool _exitAsking = false;
  ExitAddress? _exit;
  String _exitError = '';

  // the service taken over from another user, or why it was not
  bool _takingOver = false;
  String _takeOverError = '';

  Future<void> _takeOver() async {
    setState(() {
      _takingOver = true;
      _takeOverError = '';
    });
    final error = await widget.controller.takeOver();
    if (!mounted) return;
    setState(() {
      _takingOver = false;
      _takeOverError = error ?? '';
    });
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _syncClock();
  }

  @override
  void didUpdateWidget(MainScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _clock?.cancel();
    super.dispose();
  }

  void _changed() {
    _syncClock();
    // what was measured belongs to the core that ran: a stop or another start forgets it
    if (widget.controller.service.phase != ServicePhase.started) _forgetChecks();
    setState(() {});
  }

  void _forgetChecks() {
    _checkMs = null;
    _checkError = '';
    _exitNotice = false;
    _exit = null;
    _exitError = '';
  }

  String _serviceName(String id) =>
      exitProviders.firstWhere((p) => p.$1 == id, orElse: () => (id, id)).$2;

  Future<void> _check() async {
    final daemon = widget.controller.daemon;
    if (daemon == null || _checking) return;
    setState(() {
      _checking = true;
      _checkMs = null;
      _checkError = '';
    });
    try {
      final ms = await daemon.testConnection();
      if (mounted) setState(() => _checkMs = ms);
    } catch (e) {
      if (mounted) setState(() => _checkError = daemonError(e));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _askExit() async {
    final daemon = widget.controller.daemon;
    if (daemon == null || _exitAsking) return;
    final provider = _exitProvider;
    setState(() {
      _exitNotice = false;
      _exitAsking = true;
      _exit = null;
      _exitError = '';
    });
    try {
      final answer = await daemon.exitAddress(provider);
      if (mounted) setState(() => _exit = answer);
    } catch (e) {
      if (mounted) setState(() => _exitError = daemonError(e));
    } finally {
      if (mounted) setState(() => _exitAsking = false);
    }
  }

  // the time in the status ticks by itself while connected, and nothing ticks otherwise
  void _syncClock() {
    final ticking = widget.controller.startedAt != null;
    if (ticking && _clock == null) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    } else if (!ticking && _clock != null) {
      _clock!.cancel();
      _clock = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = NikoStrings.of(Localizations.localeOf(context));
    final state = widget.controller;
    final phase = state.service.phase;
    final ready = state.link == LinkPhase.ready;

    // a press that the daemon has not answered yet already shows where it leads (ConnectionController.look, which the
    // tray shows too)
    final failed = state.failed;
    final (look, label, status, tone) = switch (state.look) {
      ConnectionLook.disconnecting =>
        (ConnectLook.connecting, strings.disconnect, strings.statusStopping, StatusTone.quiet),
      ConnectionLook.on => (ConnectLook.on, strings.disconnect, strings.statusOn, StatusTone.on),
      ConnectionLook.connecting =>
        (ConnectLook.connecting, strings.disconnect, strings.statusConnecting, StatusTone.quiet),
      ConnectionLook.error => (ConnectLook.error, strings.retry, strings.statusError, StatusTone.error),
      ConnectionLook.off => (ConnectLook.off, strings.connect, strings.statusOff, StatusTone.quiet),
    };

    // the failure of a Connect in the window's words by its code, the daemon's sentence under it; what runs now is
    // not read out of that sentence: Info.connection says it (below)
    final failure = state.failure;
    final connectFailed = failure != null && failure.connect;
    final errorHead = connectFailed
        ? failure.kept
            ? strings.changeNotTaken
            : strings.connectFailure(failure.code)
        : strings.errorTitle;
    final error = connectFailed
        ? (failure.message.isEmpty ? (failure.code == null ? '' : StatusCode.name(failure.code!) ?? '') : failure.message)
        : phase == ServicePhase.fatal && state.service.error.isNotEmpty
            ? state.service.error
            : state.actionError;
    final connection = state.connection;
    final notConnected = ready && failed && connection != null && !connection.running;
    // connected through another profile than the selected one: both are said (D-MAIN-01)
    final through = ready && phase == ServicePhase.started && (connection?.named ?? false) ? connection : null;
    final selectedApart = through != null && widget.selectedId != 0 && widget.selectedId != through.profileId && widget.selectedName.isNotEmpty;
    // a Connect on its way is cancelled by the button (the daemon answers it when its start has ended)
    final canPress = state.canPress;
    final traffic = state.traffic;
    final startedAt = state.startedAt;
    final detail = notConnected
        ? strings.statusNotConnected
        : phase == ServicePhase.started && ready
        ? [
            if (startedAt != null) formatElapsed(widget.now().difference(startedAt)),
            if (traffic != null) '↓ ${formatRate(traffic.down)}',
            if (traffic != null) '↑ ${formatRate(traffic.up)}',
          ].join(' · ')
        : '';

    final mode = widget.mode;
    final first = widget.onAdd ?? widget.onPick;
    final off = ready && phase != ServicePhase.started && phase != ServicePhase.starting && phase != ServicePhase.stopping;

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(NikoSpace.s8, NikoSpace.s8, NikoSpace.s8, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.note case final note?) ...[note, const SizedBox(height: NikoSpace.s6)],
                // D-MAIN-04
                Center(
                  child: ConnectButton(
                    look: look,
                    label: label,
                    onPressed: canPress ? off && first != null ? first : () => state.toggle(mode: mode) : null,
                  ),
                ),
                const SizedBox(height: NikoSpace.s4),
                // D-MAIN-02, D-MAIN-06
                StatusBlock(label: status, detail: detail, tone: tone),
                // D-MAIN-16: under the status, where it is seen with no scrolling
                if (failed && error.isNotEmpty) ...[
                  const SizedBox(height: NikoSpace.s6),
                  NikoBanner(icon: NikoIcons.alert, title: errorHead, text: error, danger: true),
                ],
                if (off && first != null) ...[
                  const SizedBox(height: NikoSpace.s6),
                  NikoBanner(
                    icon: NikoIcons.plus,
                    title: widget.onAdd != null ? strings.mainNothingYet : strings.mainNoneSelected,
                    text: widget.onAdd != null ? strings.mainNothingYetText : strings.mainNoneSelectedText,
                    action: widget.onAdd != null ? strings.add : strings.mainPick,
                    onAction: first,
                  ),
                ],
                // D-NAV-02: the mode, chosen here as in the settings; a running core is started again in it
                if (state.private && ready) ...[
                  const SizedBox(height: NikoSpace.s6),
                  Center(
                    child: Text(
                      strings.withoutServiceNow,
                      textAlign: TextAlign.center,
                      style: NikoType.bodySm.style(NikoTheme.of(context).ink2),
                    ),
                  ),
                ] else if (state.connectsProfile && mode != null) ...[
                  const SizedBox(height: NikoSpace.s6),
                  Center(
                    child: NikoSegmented<ConnectMode>(
                      label: strings.setMode,
                      choices: [(ConnectMode.proxy, strings.setModeProxy), (ConnectMode.vpn, strings.setModeVpn)],
                      value: mode,
                      onChanged: ready && !state.busy ? (m) => widget.onMode?.call(m) : (_) {},
                    ),
                  ),
                ],
                // D-MAIN-18, D-MAIN-03/14: the running core's connection test and exit address; the lookup only
                // after the notice that the service learns the node's address, and the user's Ask
                if (ready && phase == ServicePhase.started && state.nikoApi >= MainScreen.checkApi) ...[
                  const SizedBox(height: NikoSpace.s6),
                  Center(
                    child: Wrap(
                      spacing: NikoSpace.s3,
                      runSpacing: NikoSpace.s2,
                      alignment: WrapAlignment.center,
                      children: [
                        NikoTonalButton(
                          label: _checking ? strings.mainChecking : strings.mainCheck,
                          onPressed: _checking ? null : () => unawaited(_check()),
                        ),
                        NikoTonalButton(
                          label: _exitAsking ? strings.mainChecking : strings.mainExitAddress,
                          onPressed: _exitAsking || _exitNotice ? null : () => setState(() => _exitNotice = true),
                        ),
                      ],
                    ),
                  ),
                  if (_exitNotice) ...[
                    const SizedBox(height: NikoSpace.s4),
                    NikoBanner(icon: NikoIcons.alert, title: strings.mainExitNotice, text: strings.mainExitMessage),
                    const SizedBox(height: NikoSpace.s3),
                    NikoSection(
                      overline: strings.mainExitAddress,
                      rows: [
                        NikoChoiceRow<String>(
                          title: strings.mainExitService,
                          choices: exitProviders,
                          value: _exitProvider,
                          onChanged: (id) => setState(() => _exitProvider = id),
                        ),
                      ],
                    ),
                    const SizedBox(height: NikoSpace.s3),
                    Center(
                      child: Wrap(
                        spacing: NikoSpace.s3,
                        alignment: WrapAlignment.center,
                        children: [
                          NikoGhostButton(label: strings.cancel, onPressed: () => setState(() => _exitNotice = false)),
                          NikoPrimaryButton(label: strings.mainExitAsk, onPressed: () => unawaited(_askExit())),
                        ],
                      ),
                    ),
                  ],
                  if (_checkMs != null || _checkError.isNotEmpty || _exit != null || _exitError.isNotEmpty) ...[
                    const SizedBox(height: NikoSpace.s4),
                    NikoSection(
                      overline: strings.mainResults,
                      rows: [
                        if (_checkMs case final ms?)
                          NikoInfoRow(title: strings.mainConnection, value: '$ms ms')
                        else if (_checkError.isNotEmpty)
                          NikoTextRow(title: strings.mainConnection, sub: _checkError),
                        if (_exit case final exit?)
                          NikoTextRow(
                            title: strings.mainExitAddress,
                            sub: [
                              [
                                exit.ip,
                                if (exit.country.isNotEmpty) exit.country else if (exit.countryCode.isNotEmpty) exit.countryCode,
                                if (exit.city.isNotEmpty) exit.city,
                              ].join(' · '),
                              strings.mainExitAnswered(_serviceName(exit.provider)),
                            ].join('\n'),
                          )
                        else if (_exitError.isNotEmpty)
                          NikoTextRow(
                            title: strings.mainExitAddress,
                            sub: strings.mainExitFailed(_serviceName(_exitProvider), _exitError),
                          ),
                      ],
                    ),
                  ],
                ],
                // D-MAIN-01: the profile the core runs and in which mode, from Info.connection; where the selection is
                // another, it is said beside: the next Connect takes it
                if (through != null) ...[
                  const SizedBox(height: NikoSpace.s6),
                  NikoSection(
                    overline: strings.mainThrough,
                    rows: [
                      NikoInfoRow(
                        title: through.name.isEmpty ? '#${through.profileId}' : through.name,
                        value: switch (through.connectMode) {
                          ConnectMode.proxy => strings.setModeProxy,
                          ConnectMode.vpn => strings.setModeVpn,
                          null => '',
                        },
                      ),
                      if (through.autoSelect && through.throughId != 0)
                        NikoInfoRow(
                          title: strings.mainBestNow,
                          value: through.throughName.isEmpty ? '#${through.throughId}' : through.throughName,
                        ),
                    ],
                  ),
                  if (selectedApart) ...[
                    const SizedBox(height: NikoSpace.s4),
                    NikoSection(
                      overline: strings.mainSelected,
                      rows: [NikoInfoRow(title: widget.selectedName, value: strings.mainSelectedNotConnected)],
                    ),
                  ],
                ],
                // nothing runs: the profile the button connects
                if (through == null && widget.selectedName.isNotEmpty && const {ServicePhase.idle, ServicePhase.fatal}.contains(state.service.phase)) ...[
                  const SizedBox(height: NikoSpace.s6),
                  NikoSection(overline: strings.mainSelected, rows: [NikoInfoRow(title: widget.selectedName, value: '')]),
                ],
                // D-MAIN-13: the node of the profile traffic goes through, its term and traffic, when it was updated
                if (widget.node case final node? when ready) ...[
                  const SizedBox(height: NikoSpace.s6),
                  NikoSection(
                    overline: strings.mainNode,
                    rows: [
                      NikoInfoRow(
                        title: node.name,
                        value: [nodeUsage(node, strings), nodeUpdates(node, strings)].where((p) => p.isNotEmpty).join(' · '),
                      ),
                    ],
                  ),
                ],
                if (state.link == LinkPhase.none) ...[
                  const SizedBox(height: NikoSpace.s6),
                  NikoBanner(icon: NikoIcons.alert, title: strings.noServiceTitle),
                ],
                if (state.link == LinkPhase.lost && state.ownedByOther) ...[
                  const SizedBox(height: NikoSpace.s6),
                  NikoBanner(
                    icon: NikoIcons.alert,
                    title: strings.serviceOfOther,
                    text: _takeOverError.isEmpty ? strings.serviceOfOtherText : _takeOverError,
                    action: strings.takeOver,
                    onAction: _takingOver ? null : _takeOver,
                  ),
                ] else if (state.link == LinkPhase.lost) ...[
                  const SizedBox(height: NikoSpace.s6),
                  NikoBanner(
                    icon: NikoIcons.alert,
                    title: (state.withoutService?.on ?? false) ? strings.withoutServiceFailed : strings.serviceSilentTitle,
                    text: state.linkError,
                    danger: true,
                  ),
                ],
                // D-STATE-SVC: a computer with no service, or no right to install one
                if (state.link == LinkPhase.lost && widget.onWithoutService != null) ...[
                  const SizedBox(height: NikoSpace.s3),
                  NikoBanner(
                    icon: NikoIcons.alert,
                    title: strings.withoutServiceOffer,
                    action: strings.withoutService,
                    onAction: widget.onWithoutService,
                  ),
                ],
                if (ready && !state.canStart) ...[
                  const SizedBox(height: NikoSpace.s6),
                  if (widget.daemonAddress.isNotEmpty)
                    NikoBanner(icon: NikoIcons.alert, title: strings.noConfigTitle, text: '--config <file.json>')
                  else
                    NikoBanner(
                      icon: NikoIcons.alert,
                      title: strings.oldServiceTitle,
                      text: strings.oldServiceText(ConnectionController.connectApi, state.nikoApi),
                    ),
                ],
                if (widget.daemonAddress.isNotEmpty) ...[
                  const SizedBox(height: NikoSpace.s8),
                  NikoSection(
                    overline: strings.development,
                    rows: [
                      NikoInfoRow(
                        title: strings.service,
                        value: [widget.daemonAddress, if (state.daemonVersion.isNotEmpty) state.daemonVersion]
                            .join(' · '),
                      ),
                      if (widget.configName.isNotEmpty)
                        NikoInfoRow(title: strings.config, value: widget.configName),
                      if (traffic != null)
                        NikoInfoRow(
                          title: strings.session,
                          value: '↓ ${formatBytes(traffic.downTotal)} · ↑ ${formatBytes(traffic.upTotal)}',
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
