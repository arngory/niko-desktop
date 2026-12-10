import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart' show StatusCode;

import '../daemon/daemon.dart';
import '../l10n/strings.dart';
import '../state/echo_tool.dart';
import '../state/ping_tool.dart';
import '../state/stun_tool.dart';
import '../state/trace_tool.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/list.dart';

/// The tools beside the log (B · Log on the canvas, D-LOG-03): the NAT behaviour, by a STUN test through the core's
/// default way out; Ping and Trace, ICMP echo through the connected profile. Each runs only while the user's core
/// does, and says why it does not when it cannot.
class ToolsPanel extends StatefulWidget {
  const ToolsPanel({super.key, required this.stun, required this.ping, required this.trace});

  final StunTool stun;
  final PingTool ping;
  final TraceTool trace;

  @override
  State<ToolsPanel> createState() => _ToolsPanelState();
}

class _ToolsPanelState extends State<ToolsPanel> {
  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = NikoStrings.of(Localizations.localeOf(context));
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.surface1, borderRadius: BorderRadius.circular(NikoRadius.md)),
      child: Padding(
        padding: const EdgeInsets.all(NikoSpace.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(header: true, child: Text(strings.tools, style: NikoType.headline.style(colors.ink))),
            const SizedBox(height: NikoSpace.s4),
            _NatTool(tool: widget.stun),
            const SizedBox(height: NikoSpace.s6),
            _PingSection(tool: widget.ping),
            const SizedBox(height: NikoSpace.s6),
            _TraceSection(tool: widget.trace),
          ],
        ),
      ),
    );
  }
}

/// The title of a tool of the panel.
class _ToolTitle extends StatelessWidget {
  const _ToolTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    return Semantics(
      header: true,
      child: Text(text, style: NikoType.body.style(colors.ink, weight: FontWeight.w600)),
    );
  }
}

/// A tool that follows a [ChangeNotifier] and keeps the fields it was typed in.
abstract class _ToolState<T extends StatefulWidget, N extends ChangeNotifier> extends State<T> {
  N get notifier;

  @override
  void initState() {
    super.initState();
    notifier.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    notifier.removeListener(_changed);
    super.dispose();
  }
}

class _NatTool extends StatefulWidget {
  const _NatTool({required this.tool});

  final StunTool tool;

  @override
  State<_NatTool> createState() => _NatToolState();
}

class _NatToolState extends _ToolState<_NatTool, StunTool> {
  final _server = TextEditingController();

  @override
  StunTool get notifier => widget.tool;

  @override
  void didUpdateWidget(_NatTool oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tool != widget.tool) {
      oldWidget.tool.removeListener(_changed);
      widget.tool.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _server.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = NikoStrings.of(Localizations.localeOf(context));
    final stun = widget.tool;
    final result = stun.progress;
    final rows = <Widget>[
      if (result != null && result.externalAddress.isNotEmpty)
        NikoTextRow(title: strings.natAddress, sub: result.externalAddress, mono: true),
      if (result != null && result.isFinal && result.error.isEmpty) ...[
        NikoTextRow(
          title: strings.natMapping,
          sub: result.natTypeSupported ? strings.nat(result.mapping) : strings.natUnsupported,
        ),
        if (result.natTypeSupported) NikoTextRow(title: strings.natFiltering, sub: strings.nat(result.filtering)),
      ],
      if (result != null && result.latencyMs > 0)
        NikoInfoRow(title: strings.natLatency, value: '${result.latencyMs} ms'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolTitle(strings.natTitle),
        const SizedBox(height: NikoSpace.s3),
        NikoTextField(
          label: strings.stunServer,
          placeholder: 'host:3478',
          controller: _server,
          onSubmit: stun.available ? stun.run : null,
        ),
        const SizedBox(height: NikoSpace.s3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: NikoTonalButton(
            label: strings.stunDetect,
            onPressed: stun.available && !stun.running ? () => stun.run(_server.text) : null,
          ),
        ),
        if (!stun.available) ...[
          const SizedBox(height: NikoSpace.s3),
          Text(stun.stopped ? strings.stunStopped : strings.stunNeedsCore, style: NikoType.bodySm.style(colors.ink2)),
        ],
        if (stun.error.isNotEmpty) ...[
          const SizedBox(height: NikoSpace.s3),
          NikoBanner(icon: NikoIcons.alert, title: strings.stunFailed, text: stun.error, danger: true),
        ],
        if (rows.isNotEmpty) ...[const SizedBox(height: NikoSpace.s3), _Rows(rows)],
      ],
    );
  }
}

/// Rows of what a tool found, on the panel's lower surface.
class _Rows extends StatelessWidget {
  const _Rows(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(NikoRadius.md),
    child: ColoredBox(
      color: NikoTheme.of(context).surface0,
      child: Column(children: rows),
    ),
  );
}

/// What a tool of ICMP says of itself and its refusals, under its buttons: why it cannot run, the one check the window
/// makes (a target typed), the daemon's refusal in the window's words by its code with the daemon's sentence under
/// them, and, for a profile that carries no ICMP, what makes one carry it.
List<Widget> _echoNotes(BuildContext context, EchoTool tool, {required bool trace, String? extra}) {
  final colors = NikoTheme.of(context);
  final strings = NikoStrings.of(Localizations.localeOf(context));
  final failure = tool.failure;
  return [
    if (!tool.available) ...[
      const SizedBox(height: NikoSpace.s3),
      Text(tool.stopped ? strings.echoStopped : strings.echoNeedsCore, style: NikoType.bodySm.style(colors.ink2)),
    ],
    if (tool.noTarget) ...[
      const SizedBox(height: NikoSpace.s3),
      NikoBanner(icon: NikoIcons.alert, title: strings.echoNoTarget, danger: true),
    ],
    if (extra != null) ...[
      const SizedBox(height: NikoSpace.s3),
      NikoBanner(icon: NikoIcons.alert, title: extra, danger: true),
    ],
    if (failure != null) ...[
      const SizedBox(height: NikoSpace.s3),
      NikoBanner(
        icon: NikoIcons.alert,
        title: strings.echoFailure(failure.code, trace: trace),
        text: failure.message,
        danger: true,
      ),
      if (failure.code == StatusCode.failedPrecondition) ...[
        const SizedBox(height: NikoSpace.s2),
        Text(strings.echoNoWayHint, style: NikoType.bodySm.style(colors.ink2)),
      ],
    ],
  ];
}

/// A round trip in milliseconds, as ping writes it: three significant digits under 100 ms.
String _ms(int us) {
  final ms = us / 1000;
  if (ms < 1) return ms.toStringAsFixed(3);
  if (ms < 10) return ms.toStringAsFixed(2);
  if (ms < 100) return ms.toStringAsFixed(1);
  return ms.toStringAsFixed(0);
}

/// The run's button: «Запустить», or «Остановить» while it runs.
Widget _runButton(NikoStrings strings, EchoTool tool, VoidCallback run) => Align(
  alignment: AlignmentDirectional.centerStart,
  child: tool.running
      ? NikoTonalButton(label: strings.echoStop, onPressed: tool.stop)
      : NikoTonalButton(label: strings.echoRun, onPressed: tool.available ? run : null),
);

class _PingSection extends StatefulWidget {
  const _PingSection({required this.tool});

  final PingTool tool;

  @override
  State<_PingSection> createState() => _PingSectionState();
}

class _PingSectionState extends _ToolState<_PingSection, PingTool> {
  // the probes shown: the last ones, as a long run would make a list no one reads
  static const _shown = 12;

  final _host = TextEditingController();
  final _count = TextEditingController();

  @override
  PingTool get notifier => widget.tool;

  @override
  void dispose() {
    _host.dispose();
    _count.dispose();
    super.dispose();
  }

  void _run() => widget.tool.start(_host.text, countText: _count.text);

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = NikoStrings.of(Localizations.localeOf(context));
    final tool = widget.tool;
    final started = tool.started;
    final summary = tool.summary;
    final answers = tool.answers;
    final from = answers.length > _shown ? answers.length - _shown : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolTitle(strings.pingTitle),
        const SizedBox(height: NikoSpace.s3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: NikoTextField(
                label: strings.echoHost,
                placeholder: 'example.com',
                controller: _host,
                onSubmit: tool.available ? (_) => _run() : null,
              ),
            ),
            const SizedBox(width: NikoSpace.s3),
            SizedBox(
              width: 88,
              child: NikoTextField(
                label: strings.pingCount,
                placeholder: '4',
                controller: _count,
                onSubmit: tool.available ? (_) => _run() : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: NikoSpace.s3),
        _runButton(strings, tool, _run),
        ..._echoNotes(context, tool, trace: false, extra: tool.badCount ? strings.pingBadCount : null),
        if (started != null) ...[
          const SizedBox(height: NikoSpace.s3),
          _Rows([
            NikoTextRow(
              title: started.address,
              sub: strings.pingStart(started.outbound, started.outboundType, started.size, started.ttl),
            ),
            if (answers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4, vertical: NikoSpace.s3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (from > 0) Text(strings.pingEarlier(from), style: NikoType.bodySm.style(colors.ink2)),
                    for (final answer in answers.skip(from))
                      Text(
                        _line(strings, answer),
                        style: NikoType.code.style(answer.outcome == EchoOutcome.reply ? colors.ink : colors.danger),
                      ),
                  ],
                ),
              ),
            if (summary != null) ..._summaryRows(strings, summary),
          ]),
        ],
        if (tool.cancelled && summary != null) ...[
          const SizedBox(height: NikoSpace.s3),
          Text(strings.pingCut, style: NikoType.bodySm.style(colors.ink2)),
        ],
      ],
    );
  }

  // `#1  198.51.100.7  23.4 ms`: the probe, who answered and how long it took, or what the answer was
  String _line(NikoStrings strings, PingAnswer answer) => answer.outcome == EchoOutcome.reply
      ? '#${answer.seq}  ${answer.from}  ${_ms(answer.rttUs)} ${strings.ms}'
      : [
          '#${answer.seq}',
          if (answer.from.isNotEmpty) answer.from,
          strings.echoProblem(answer.outcome, code: answer.code, mtu: answer.mtu),
        ].join('  ');

  List<Widget> _summaryRows(NikoStrings strings, PingSummary summary) => [
    NikoInfoRow(title: strings.pingSentReceived, value: '${summary.sent} / ${summary.received}'),
    NikoInfoRow(title: strings.pingLoss, value: strings.percent(summary.loss)),
    if (summary.errors > 0) NikoInfoRow(title: strings.pingErrors, value: '${summary.errors}'),
    if (summary.received > 0)
      NikoInfoRow(
        title: strings.pingTimes,
        value: '${_ms(summary.minUs)} / ${_ms(summary.avgUs)} / ${_ms(summary.maxUs)} ${strings.ms}',
      ),
  ];
}

class _TraceSection extends StatefulWidget {
  const _TraceSection({required this.tool});

  final TraceTool tool;

  @override
  State<_TraceSection> createState() => _TraceSectionState();
}

class _TraceSectionState extends _ToolState<_TraceSection, TraceTool> {
  final _host = TextEditingController();

  @override
  TraceTool get notifier => widget.tool;

  @override
  void dispose() {
    _host.dispose();
    super.dispose();
  }

  void _run() => widget.tool.run(_host.text);

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = NikoStrings.of(Localizations.localeOf(context));
    final tool = widget.tool;
    final started = tool.started;
    final hops = tool.hops;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolTitle(strings.traceTitle),
        const SizedBox(height: NikoSpace.s3),
        NikoTextField(
          label: strings.echoHost,
          placeholder: 'example.com',
          controller: _host,
          onSubmit: tool.available ? (_) => _run() : null,
        ),
        const SizedBox(height: NikoSpace.s3),
        _runButton(strings, tool, _run),
        ..._echoNotes(context, tool, trace: true),
        if (started != null) ...[
          const SizedBox(height: NikoSpace.s3),
          Text(strings.traceNode(started.node), style: NikoType.bodySm.style(colors.ink2)),
          const SizedBox(height: NikoSpace.s3),
          _Rows([
            NikoTextRow(
              title: started.address,
              sub: strings.traceStart(
                started.outbound,
                started.outboundType,
                started.cycles,
                started.maxHops,
                started.size,
              ),
            ),
            for (final hop in hops) _hopRow(strings, started.node, hop),
          ]),
          if (tool.complete) ...[
            const SizedBox(height: NikoSpace.s3),
            Text(
              strings.traceEnded(
                tool.end,
                hops.isEmpty ? 0 : hops.last.hop,
                answered: hops.any((hop) => hop.routers.isNotEmpty),
              ),
              style: NikoType.bodySm.style(colors.ink),
            ),
            if (tool.firstLimitReached && started.node != TraceNode.none)
              Text(strings.traceFirstLimit(started.node), style: NikoType.bodySm.style(colors.ink2)),
          ],
          if (tool.cancelled) ...[
            const SizedBox(height: NikoSpace.s3),
            Text(strings.traceCut, style: NikoType.bodySm.style(colors.ink2)),
          ],
        ],
      ],
    );
  }

  // a hop: its number and who answered (a line each where the way is balanced), then what the probes came to
  Widget _hopRow(NikoStrings strings, TraceNode node, TraceHopRow hop) {
    final nodesHop = hop.hop == 0 && node != TraceNode.none;
    final lines = <String>[
      for (var i = 0; i < hop.routers.length; i++)
        [
          if (i == 0) '${hop.hop}',
          hop.routers[i].address + (hop.routers.length > 1 ? ' (${hop.routers[i].answers})' : ''),
          if (hop.routers[i].outcome == EchoOutcome.unreachable || hop.routers[i].outcome == EchoOutcome.tooBig)
            '! ${strings.echoProblem(hop.routers[i].outcome, code: hop.routers[i].code, mtu: hop.routers[i].mtu)}',
          if (i == 0 && nodesHop) strings.traceNodeLabel,
        ].join(' · '),
    ];
    // a hop that kept silent, and the node's own hop 0, which shows no address
    if (lines.isEmpty) lines.add('${hop.hop} · ${nodesHop ? strings.traceNodeLabel : strings.traceSilent}');
    return NikoTextRow(
      title: lines.join('\n'),
      sub: hop.answered == 0
          ? strings.traceStatsSilent(hop.sent)
          : strings.traceStats(hop.sent, hop.loss, _ms(hop.lastUs), _ms(hop.avgUs), _ms(hop.bestUs)),
    );
  }
}
