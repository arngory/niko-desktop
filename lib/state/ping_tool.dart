import 'dart:math' as math;

import '../daemon/daemon.dart';
import 'echo_tool.dart';

/// The Ping tool beside the log (D-LOG-03; the spec has no row of its own for it yet): ICMP echo through the connected
/// profile (NikoService.Ping), its probes as they come, then the summary. The daemon refuses what it may not do
/// (a target the node does not ping, a profile with no ICMP, another user's core, a core that is not running) and the
/// refusal is kept as it came ([EchoTool.failure]); the window checks nothing of the target but that it is there.
class PingTool extends EchoTool<PingStep> {
  PingTool(super.link);

  /// What is pinged, once the daemon said it.
  PingStarted? started;

  /// The probes' outcomes, in the order they came.
  final answers = <PingAnswer>[];

  /// The summary: the daemon's, or, for a run the user ended, counted from the probes that came.
  PingSummary? summary;

  /// How many echo requests the run was asked for; 0: the daemon's own.
  int count = 0;

  /// The last press had a count that is not a whole number (the daemon says what it may be).
  bool badCount = false;

  /// Runs a ping of [host] with [countText] requests: empty, the daemon's own (4); the daemon refuses more than it
  /// takes (1000), which is its to say.
  void start(String host, {String countText = ''}) {
    if (running) return;
    final text = countText.trim();
    final parsed = text.isEmpty ? 0 : int.tryParse(text);
    badCount = parsed == null || parsed < 0 || (text.isNotEmpty && parsed == 0);
    if (badCount) {
      notifyListeners();
      return;
    }
    // a uint32 on the wire
    count = math.min(parsed!, 0xFFFFFFFF);
    run(host);
  }

  @override
  Stream<PingStep> open(Daemon daemon, String host) => daemon.ping(host, count: count);

  @override
  bool take(PingStep step) {
    switch (step) {
      case PingStarted():
        started = step;
      case PingAnswer():
        answers.add(step);
      case PingSummary():
        summary = step;
        return true;
    }
    return false;
  }

  @override
  void clear() {
    started = null;
    answers.clear();
    summary = null;
  }

  // what the probes that came say, as ping does when interrupted: one sent and not yet answered is not among them
  @override
  void conclude() {
    if (summary != null || started == null) return;
    var received = 0;
    var errors = 0;
    final rtts = <int>[];
    for (final answer in answers) {
      switch (answer.outcome) {
        case EchoOutcome.reply:
          received++;
          rtts.add(answer.rttUs);
        case EchoOutcome.timeout:
          break;
        default:
          errors++;
      }
    }
    var low = 0, high = 0, mean = 0.0, squares = 0.0;
    if (rtts.isNotEmpty) {
      low = rtts.reduce(math.min);
      high = rtts.reduce(math.max);
      mean = rtts.fold(0, (sum, rtt) => sum + rtt) / rtts.length;
      squares = rtts.fold(0.0, (sum, rtt) => sum + rtt * rtt) / rtts.length;
    }
    summary = PingSummary(
      sent: answers.length,
      received: received,
      errors: errors,
      minUs: low,
      avgUs: mean.round(),
      maxUs: high,
      mdevUs: math.sqrt(math.max(squares - mean * mean, 0)).round(),
    );
  }
}
