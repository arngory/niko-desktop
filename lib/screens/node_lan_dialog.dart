import 'dart:async';

import 'package:flutter/widgets.dart';

import '../daemon/daemon.dart';
import '../l10n/strings.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/dialog.dart';
import '../ui/fields.dart';
import '../ui/icons.dart';
import '../ui/list.dart';

/// The user's devices on a node (the phone's LanScreen): this computer shown to them or not, what the network waits for,
/// the others by their names, and the ports they reach here. The ports are one setting for every node.
class NodeLanDialog extends StatefulWidget {
  const NodeLanDialog({
    super.key,
    required this.node,
    required this.strings,
    required this.onShow,
    required this.ports,
    required this.savePorts,
    required this.copy,
    required this.onClose,
    this.running = false,
    this.home,
    this.direct = false,
    this.onDirect,
    this.onTrust,
    this.onForget,
  });

  final NodeRow node;

  /// A core runs: what it keeps of the network before is said.
  final bool running;
  final NikoStrings strings;

  /// Shows this computer or hides it: null once the daemon has the choice, else its reason.
  final Future<String?> Function(bool show) onShow;

  /// The ports the daemon has, and their change: null once it has them, else its reason.
  final Future<String> Function() ports;
  final Future<String?> Function(String ports) savePorts;

  /// The direct link in a trusted network, one setting and one list for every node: null where the daemon has none.
  final HomeNetworks? home;
  final bool direct;
  final Future<String?> Function(bool on)? onDirect;
  final Future<String?> Function(HomeNetwork network)? onTrust;
  final Future<String?> Function(String key)? onForget;
  final Future<void> Function(String text) copy;
  final VoidCallback onClose;

  @override
  State<NodeLanDialog> createState() => _NodeLanDialogState();
}

class _NodeLanDialogState extends State<NodeLanDialog> {
  // null until the daemon has said them: an empty field saved would close what is open
  String? _kept;
  var _typed = '';
  var _busy = false;
  var _error = '';
  String? _copied;

  // the name typed for the network now; null: the one offered
  String? _name;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  @override
  void didUpdateWidget(NodeLanDialog old) {
    super.didUpdateWidget(old);
    // a name typed for the network before is not this one's
    if (old.home?.key != widget.home?.key) _name = null;
  }

  Future<void> _read() async {
    try {
      final ports = await widget.ports();
      if (mounted) setState(() => _kept = _typed = ports);
    } catch (e) {
      if (mounted) setState(() => _error = daemonError(e));
    }
  }

  Future<void> _do(Future<String?> Function() change, [VoidCallback? done]) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    final error = await change();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error ?? '';
      if (error == null) done?.call();
    });
  }

  void _save() {
    final typed = _typed;
    final ports = typed.trim();
    unawaited(_do(() => widget.savePorts(ports), () {
      _kept = ports;
      // what was typed meanwhile stays, still to be saved
      if (_typed == typed) _typed = ports;
    }));
  }

  Future<void> _copy(String host) async {
    await widget.copy(host);
    if (mounted) setState(() => _copied = host);
  }

  Widget _note(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(NikoSpace.s4, 0, NikoSpace.s4, NikoSpace.s2),
        child: Text(text, style: NikoType.bodySm.style(NikoTheme.of(context).ink2)),
      );

  /// The direct link: its switch, the network now with what trusts it, and the trusted ones.
  List<Widget> _direct(HomeNetworks home) {
    final strings = widget.strings;
    final trusted = home.key.isNotEmpty && home.trusted.any((n) => n.key == home.key);
    final name = _name ?? strings.lanNetworkN(home.trusted.length + 1);
    return [
      const SizedBox(height: NikoSpace.s4),
      NikoSection(
        overline: strings.lanDirectTitle,
        rows: [
          NikoSwitchRow(
            title: strings.lanDirect,
            sub: strings.lanDirectSub,
            lines: 2,
            on: widget.direct,
            enabled: !_busy,
            onChanged: (on) => unawaited(_do(() => widget.onDirect!(on))),
          ),
          for (final network in home.trusted)
            NikoLinkRow(
              title: '\u2068${network.name}\u2069',
              sub: network.key == home.key ? strings.lanTrustedNow : null,
              value: strings.lanForget,
              divider: true,
              onPressed: () => unawaited(_do(() => widget.onForget!(network.key))),
            ),
          if (widget.direct && home.key.isNotEmpty && !trusted)
            NikoLinkRow(
              title: strings.lanTrust,
              sub: strings.lanTrustSub,
              lines: 2,
              divider: true,
              onPressed: () => unawaited(_do(
                () => widget.onTrust!(HomeNetwork(key: home.key, name: name.trim())),
                () => _name = null,
              )),
            ),
        ],
      ),
      const SizedBox(height: NikoSpace.s2),
      if (widget.direct) ...[
        if (home.interface.isEmpty)
          _note(strings.lanNoNetwork)
        else if (home.key.isEmpty)
          _note(strings.lanUnknownNetwork)
        else if (trusted)
          _note(home.active && widget.running ? strings.lanDirectActive : strings.lanDirectIdle)
        else ...[
          _note(strings.lanNetworkNow(home.router)),
          NikoField(label: strings.lanNetworkName, value: name, onChanged: (value) => setState(() => _name = value)),
        ],
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = widget.strings;
    final lan = widget.node.lan ?? const NodeLan();
    final kept = _kept;
    final notes = [
      strings.lanHelp,
      if (lan.restartNeeded && widget.running) strings.lanRestart,
      // the node's last word, or why it gave none
      if (widget.node.error.isNotEmpty) strings.lanNodeError(widget.node.error),
      if (!lan.offered)
        switch (widget.node) {
          NodeRow(refused: true) => strings.lanRefused,
          NodeRow(:final traffic?) when traffic.exhausted => strings.lanExhausted,
          _ => strings.lanNotOffered,
        }
      else ...[
        if (!lan.ready)
          strings.lanNoProfile
        else if (lan.show && !lan.listed && widget.node.error.isEmpty)
          strings.lanWaiting,
        lan.relayMbps > 0 ? strings.lanRelay(lan.relayMbps) : strings.lanRelayOff,
      ],
    ];
    return NikoDialog(
      title: strings.lanTitle('\u2068${widget.node.name}\u2069'),
      cancelLabel: strings.close,
      saveLabel: kept != null && _typed.trim() != kept ? strings.lanPortsSave : null,
      onSave: _busy || kept == null ? null : _save,
      onClose: widget.onClose,
      errorTitle: strings.lanFailed,
      error: _error,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          NikoGroup(
            rows: [
              NikoSwitchRow(
                title: strings.lanShow,
                sub: strings.lanShowSub,
                on: lan.show,
                // hidden can be asked for though the node offers it no more
                enabled: !_busy && (lan.show || lan.offered),
                onChanged: (on) => unawaited(_do(() => widget.onShow(on))),
              ),
            ],
          ),
          const SizedBox(height: NikoSpace.s2),
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.fromLTRB(NikoSpace.s4, 0, NikoSpace.s4, NikoSpace.s2),
              child: Text(note, style: NikoType.bodySm.style(colors.ink2)),
            ),
          if (lan.listed) ...[
            const SizedBox(height: NikoSpace.s3),
            NikoSection(
              overline: strings.lanDevices(lan.devices.length),
              rows: [
                if (lan.devices.isEmpty) NikoTextRow(title: strings.lanNone, sub: ''),
                for (final (i, device) in lan.devices.indexed)
                  NikoLinkRow(
                    title: '\u2068${device.name}\u2069',
                    sub: device.host.isEmpty ? device.address : device.host,
                    value: strings.copy,
                    divider: i > 0,
                    onPressed: () => unawaited(_copy(device.host.isEmpty ? device.address : device.host)),
                  ),
              ],
            ),
            if (_copied case final host?) ...[
              const SizedBox(height: NikoSpace.s2),
              NikoBanner(icon: NikoIcons.copy, title: strings.lanCopied(host)),
            ],
          ],
          if (widget.home case final home?) ..._direct(home),
          if (kept != null) ...[
            const SizedBox(height: NikoSpace.s4),
            NikoField(
              label: strings.lanPorts,
              value: _typed,
              mono: true,
              onChanged: (value) => setState(() => _typed = value),
              onSubmit: _typed.trim() == kept || _busy ? null : _save,
            ),
            const SizedBox(height: NikoSpace.s2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4),
              child: Text(strings.lanPortsHelp, style: NikoType.bodySm.style(colors.ink2)),
            ),
          ],
          const SizedBox(height: NikoSpace.s5),
        ],
      ),
    );
  }
}
