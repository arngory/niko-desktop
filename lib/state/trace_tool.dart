import '../daemon/daemon.dart';
import 'echo_tool.dart';
import 'trace_table.dart';

/// The Trace tool beside the log (D-LOG-03; the spec has no row of its own for it yet): the way beyond the node, hop
/// by hop, as mtr's report (NikoService.Trace). The hops' rows are counted from the probes as they come and update in
/// place; the daemon's summary then replaces them with its own table and says how the way ended. Refusals as
/// [PingTool]'s; the daemon runs one trace at a time.
class TraceTool extends EchoTool<TraceStep> {
  TraceTool(super.link);

  /// What is traced, and how the profile shows its node (hop 0), once the daemon said it.
  TraceStarted? started;

  /// The hops' rows as of now: the table of the probes that came, the daemon's own once the run is over.
  List<TraceHopRow> hops = const [];

  /// How the way ended; [TraceEnd.none] while it is not known and for a destination that never answered.
  TraceEnd end = TraceEnd.none;

  /// The destination answered the smallest hop limit there is (see [TraceSummary.firstLimitReached]).
  bool firstLimitReached = false;

  /// The daemon's table came: the run is complete, not cut short.
  bool complete = false;

  TraceTable? _table;

  @override
  Stream<TraceStep> open(Daemon daemon, String host) => daemon.trace(host);

  @override
  bool take(TraceStep step) {
    switch (step) {
      case TraceStarted():
        started = step;
        _table = TraceTable(step);
      case TraceAnswer():
        final table = _table;
        if (table != null && table.add(step)) {
          hops = table.hops;
          end = table.end;
        }
      case TraceSummary():
        hops = step.hops;
        end = step.end;
        firstLimitReached = step.firstLimitReached;
        complete = true;
        return true;
    }
    return false;
  }

  @override
  void clear() {
    started = null;
    hops = const [];
    end = TraceEnd.none;
    firstLimitReached = false;
    complete = false;
    _table = null;
  }

  // the table of the probes that came is what there is
  @override
  void conclude() {}
}
