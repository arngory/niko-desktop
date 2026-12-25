import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart' show GrpcError, StatusCode;

import '../daemon/daemon.dart';
import '../l10n/strings.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/controls.dart';
import '../ui/dialog.dart';
import '../ui/icons.dart';

/// The check of the channel to a node: what it asks and whom, then each step's result as it comes. It runs while the
/// dialog is open, and nothing of it is kept.
class NodeCheckDialog extends StatefulWidget {
  const NodeCheckDialog({
    super.key,
    required this.name,
    required this.host,
    required this.profiles,
    required this.strings,
    required this.check,
    required this.copy,
    required this.onClose,
  });

  final String name;

  /// The node's address, which a node without a name is called by: not for the copied result.
  final String host;

  /// The names of the node's profiles, by their ids.
  final Map<int, String> profiles;
  final NikoStrings strings;
  final Stream<NodeCheckStep> Function() check;
  final Future<void> Function(String text) copy;
  final VoidCallback onClose;

  @override
  State<NodeCheckDialog> createState() => _NodeCheckDialogState();
}

class _NodeCheckDialogState extends State<NodeCheckDialog> {
  StreamSubscription<NodeCheckStep>? _running;
  final _steps = <NodeCheckStep>[];
  bool _asked = false;
  bool _copied = false;
  Object? _error;

  void _start() {
    setState(() {
      _steps.clear();
      _asked = true;
      _copied = false;
      _error = null;
      _running = widget.check().listen(
            (step) => setState(() => _steps.add(step)),
            onError: (Object error) => setState(() {
              _error = error;
              _running = null;
            }),
            onDone: () => setState(() => _running = null),
            cancelOnError: true,
          );
    });
  }

  @override
  void dispose() {
    unawaited(_running?.cancel());
    super.dispose();
  }

  String _name(NodeChannel channel) => '\u2068${widget.profiles[channel.profileId] ?? '${channel.profileId}'}\u2069';

  /// A step's title, its words and whether something in it does not work.
  (String, String, bool) _words(NodeCheckStep step) {
    final strings = widget.strings;
    return switch (step) {
      NodeWay() => (strings.nodeCheckWay, strings.nodeCheckWayResult(step), step.carrier.isEmpty),
      NodeChannel() => (
          _name(step),
          strings.nodeCheckChannelResult(step),
          step.skipped == ChannelSkip.none && (!step.tcpOk || step.stalledAt >= 0 || step.udp && !step.udpOk),
        ),
    };
  }

  // without the marks of the names' direction and the node's address, which its name and its profiles' may hold
  String get _report {
    final text = [
      widget.strings.nodeCheckTitle(widget.name),
      for (final (title, text, _) in _steps.map(_words)) '$title: $text',
    ].join('\n').replaceAll(RegExp('[\u2068\u2069]'), '');
    return widget.host.isEmpty ? text : text.replaceAll(widget.host, '…');
  }

  Future<void> _copy() async {
    await widget.copy(_report);
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = widget.strings;
    final running = _running != null;
    return NikoDialog(
      title: strings.nodeCheckTitle('\u2068${widget.name}\u2069'),
      cancelLabel: running ? strings.nodeCheckStop : strings.close,
      saveLabel: running ? null : (_asked ? strings.nodeCheckAgain : strings.nodeCheckStart),
      onSave: _start,
      onClose: widget.onClose,
      maxWidth: 560,
      errorTitle: strings.nodeCheckFailed,
      error: switch (_error) {
        null => '',
        GrpcError(code: StatusCode.permissionDenied) => strings.nodeCheckNotOwner,
        GrpcError(code: StatusCode.aborted) => strings.nodeCheckBusy,
        final error => daemonError(error),
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_asked) Text(strings.nodeCheckAbout, style: NikoType.body.style(colors.ink)),
          for (final (title, text, bad) in _steps.map(_words)) ...[
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NikoType.body.style(colors.ink)),
            Text(text, style: NikoType.bodySm.style(bad ? colors.danger : colors.ink2)),
            const SizedBox(height: NikoSpace.s3),
          ],
          if (running)
            Semantics(
              liveRegion: true,
              child: Text(
                strings.nodeCheckRunning(_steps.whereType<NodeChannel>().length, widget.profiles.length),
                style: NikoType.bodySm.style(colors.ink2),
              ),
            )
          else if (_steps.isNotEmpty) ...[
            if (_copied)
              NikoBanner(icon: NikoIcons.copy, title: strings.nodeCheckCopied)
            else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: NikoTonalButton(label: strings.nodeCheckCopy, onPressed: () => unawaited(_copy())),
              ),
          ],
          const SizedBox(height: NikoSpace.s5),
        ],
      ),
    );
  }
}
