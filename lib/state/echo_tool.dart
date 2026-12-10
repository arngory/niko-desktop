import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:grpc/grpc.dart' show GrpcError;

import '../daemon/daemon.dart';
import 'connection_controller.dart';

/// Why a run of a tool failed: the daemon's code and its own sentence, for the panel to put in its own words (by
/// the code) with the sentence under them.
class ToolFailure {
  const ToolFailure(this.message, [this.code]);

  factory ToolFailure.of(Object error) => ToolFailure(daemonError(error), error is GrpcError ? error.code : null);

  /// The daemon's sentence, or the failure's own text for what is not the daemon's answer.
  final String message;

  /// The gRPC code; null for what is not the daemon's answer.
  final int? code;
}

/// A tool beside the log that runs one call of the daemon through the connected profile and shows what comes as it
/// comes (D-LOG-03): Ping and Trace. It is the NAT tool's ([StunTool]) pattern: available only while the user's core
/// runs, one run at a time, the core stopping while it runs ends it and shows nothing of it ([stopped]), and the
/// daemon's refusals are kept as they came ([failure]).
///
/// What differs from the NAT test is that these runs are long and the user may end one: [stop] cancels the call,
/// which closes it on the daemon's side (its run ends with its stream, and the daemon's own count of the runs with it).
abstract class EchoTool<Step> extends ChangeNotifier {
  EchoTool(this._link) : _available = false {
    _available = available;
    _link.addListener(_linkChanged);
  }

  final ConnectionController _link;

  /// Why the last run could not go on: the daemon's refusal or the call's failure; null: none.
  ToolFailure? failure;
  bool running = false;

  /// The core stopped while a run was on: what it said so far is not shown, and the panel says so.
  bool stopped = false;

  /// The user ended the run: what came before is shown, and the panel says it is not all.
  bool cancelled = false;

  /// The last press found no target typed: the one check the window makes of it (the daemon says the rest).
  bool noTarget = false;

  StreamSubscription<Step>? _subscription;
  bool _available;
  bool _disposed = false;

  /// The core runs: a run has a way out to go through.
  bool get available => _link.link == LinkPhase.ready && _link.service.phase == ServicePhase.started;

  /// The call to the daemon for a run of [host].
  Stream<Step> open(Daemon daemon, String host);

  /// What the run says: the start, a probe, the summary; true for the last message, after which the stream ends.
  bool take(Step step);

  /// The run starts anew: what the last one showed is gone.
  void clear();

  /// What a run that is ended by the user, or by a stream that ended without its summary, comes to by what was seen.
  void conclude();

  // the button follows the core; a run it stopped under is left to end unread (see [_finish])
  void _linkChanged() {
    final now = available;
    if (now == _available) return;
    _available = now;
    // the note is of the stop that just happened: the core back, it is gone
    if (now) stopped = false;
    if (!now && running) {
      _subscription = null;
      running = false;
      cancelled = false;
      clear();
      failure = null;
      stopped = true;
    }
    notifyListeners();
  }

  /// Starts a run of [host], unless one is on or the core does not run.
  void run(String host) {
    final daemon = _link.daemon;
    if (daemon == null || running || !available) return;
    noTarget = host.trim().isEmpty;
    if (noTarget) {
      notifyListeners();
      return;
    }
    running = true;
    clear();
    failure = null;
    stopped = false;
    cancelled = false;
    notifyListeners();
    late final StreamSubscription<Step> subscription;
    subscription = open(daemon, host.trim()).listen(
      (step) {
        if (_subscription != subscription) return;
        if (take(step)) {
          _finish(subscription);
        } else {
          notifyListeners();
        }
      },
      onError: (Object error) {
        if (_subscription != subscription) return;
        failure = ToolFailure.of(error);
        _finish(subscription);
      },
      onDone: () {
        if (_subscription != subscription) return;
        // the daemon ended the stream without its last message
        conclude();
        _finish(subscription);
      },
      cancelOnError: true,
    );
    _subscription = subscription;
  }

  /// The user ends the run: the call is cancelled, and what came before stays.
  void stop() {
    final subscription = _subscription;
    if (subscription == null || !running) return;
    _subscription = null;
    running = false;
    cancelled = true;
    conclude();
    unawaited(subscription.cancel());
    notifyListeners();
  }

  // The last message ends the run, and the daemon ends the stream right after it: the stream is let end, not
  // cancelled, as a cancel that crosses the daemon's end makes package:http2 close the whole connection (as with the
  // connections, see ConnectionsFeed._retire). What the stream still says is not read.
  void _finish(StreamSubscription<Step> subscription) {
    if (_subscription != subscription) return;
    _subscription = null;
    running = false;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _link.removeListener(_linkChanged);
    unawaited(_subscription?.cancel());
    _subscription = null;
    super.dispose();
  }
}
