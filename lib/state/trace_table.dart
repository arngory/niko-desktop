import 'dart:math' as math;

import '../daemon/daemon.dart';

/// How many hops in a row may keep silent behind the last one that answered before the table stops showing them
/// (the daemon stops probing there: a destination that answers no echo is not asked at every hop).
const traceSilentTail = 5;

// The codes a raycontrol node refuses an echo with (icmp-v1 §2): communication administratively prohibited.
const _prohibited4 = 13;
const _prohibited6 = 1;

/// The table of a trace as its probes come (D-LOG-03): the hops with who answered, the loss and the round trips, and
/// where the way ends. It counts what the daemon's own table of the run counts (libcore/nikotrace), so that the rows
/// shown while the run goes are the rows its summary then confirms: hop 0 of a node that sends the echoes itself is
/// its refusal of an echo to loopback and no address, and what a router that ends the way says to the probes behind
/// it is shown at its own hop. Not a second opinion of the daemon's: the summary replaces it when it comes.
class TraceTable {
  TraceTable(TraceStarted start) : _node = start.node, _destination = start.address;

  final TraceNode _node;
  final String _destination;
  final _rows = <_Row>[];
  // counts the answers, to tell a hop's last
  int _answers = 0;

  /// The probes counted: those past the hop that ends the way are not.
  int probes = 0;

  /// The hop of the smallest hop limit: 0 where the tunnel's far end routes (it answers the limit 1 itself).
  int get _first => _node == TraceNode.routes ? 0 : 1;

  /// Counts a probe's outcome. False for one the table does not show: a hop no trace has (above 255, or 0 where there
  /// is no node), and a probe past the hop that ends the way, sent before that hop was known (what the router that
  /// ends the way said to it is shown, at that router's hop).
  bool add(TraceAnswer p) {
    final hop = p.hop;
    if (hop > 255 || (hop == 0 && _node == TraceNode.none)) return false;
    while (_rows.length <= hop) {
      _rows.add(_Row());
    }
    final row = _rows[hop];
    row.sent++;
    var answered = p.outcome != EchoOutcome.timeout;
    final nodesHop = hop == 0 && _node == TraceNode.sends;
    // hop 0 of a node that sends the echoes itself is its refusal of the echo to loopback and nothing else: an answer
    // of another kind came from somewhere else and did not go through the tunnel
    if (nodesHop && !_nodeRefusal(p)) answered = false;
    if (!answered) {
      row.timeouts++;
    } else {
      _answers++;
      final rtt = math.max(p.rttUs, 0);
      if (nodesHop) {
        row.own.add(rtt, _answers);
        probes++;
        return true;
      }
      _Answerer? who;
      for (final known in row.answerers) {
        if (known.address == p.from && known.outcome == p.outcome && known.code == p.code && known.mtu == p.mtu) {
          who = known;
        }
      }
      if (who == null) {
        who = _Answerer(p.from, p.outcome, p.code, p.mtu);
        row.answerers.add(who);
      }
      who.times.add(rtt, _answers);
    }
    final end = _end();
    final counted =
        end == null ||
        hop <= end.hop ||
        (answered && end.by != null && p.from == end.by!.address && p.outcome == end.by!.outcome);
    if (counted) probes++;
    return counted;
  }

  /// A node that sends the echoes itself answers for the address asked, as for any hop limit: no router's answer, so
  /// no hop's. The same answer at the smallest limit is what tells it from the destination's own.
  bool _nodesOwn(_Answerer who) {
    if (_node != TraceNode.sends || who.address != _destination || _first >= _rows.length) return false;
    if (who.outcome == EchoOutcome.unreachable && !_prohibited(who.code)) return false;
    for (final same in _rows[_first].answerers) {
      if (same.address == who.address && same.outcome == who.outcome && same.code == who.code && same.mtu == who.mtu) {
        return true;
      }
    }
    return false;
  }

  bool _prohibited(int code) {
    final v6 = _destination.contains(':') && !_destination.toLowerCase().startsWith('::ffff:');
    return code == (v6 ? _prohibited6 : _prohibited4);
  }

  // p is a node's refusal of an echo to loopback ("prohibited"), which is the answer hop 0 stands for
  bool _nodeRefusal(TraceAnswer p) {
    final loopback = p.from == '::1' || p.from.startsWith('127.');
    if (!loopback || p.outcome != EchoOutcome.unreachable) return false;
    return p.code == (p.from.contains(':') ? _prohibited6 : _prohibited4);
  }

  // Where the way ends, as the answers so far show it; null while nothing shows it. The destination's reply ends it
  // at the nearest hop one came from. A router's "unreachable" or "too big" ends it at the hop of the probe it
  // answered so, but not farther than one hop behind that router's own: the router where the hop limit n ran out says
  // "time exceeded" for n and refuses whatever has a larger one, so its refusal belongs to n+1.
  _Ending? _end() {
    final exceeded = <String, int>{};
    for (var hop = 0; hop < _rows.length; hop++) {
      for (final who in _rows[hop].answerers) {
        if (who.outcome == EchoOutcome.timeExceeded) exceeded.putIfAbsent(who.address, () => hop);
      }
    }
    // the ends of one hop: reached, before a refusal
    int rank(TraceEnd kind) => kind == TraceEnd.destination ? 2 : 1;
    _Ending? found;
    for (var hop = 0; hop < _rows.length; hop++) {
      for (final who in _rows[hop].answerers) {
        var candidate = _Ending(hop, TraceEnd.destination, null);
        switch (who.outcome) {
          case EchoOutcome.reply:
            break;
          case EchoOutcome.unreachable || EchoOutcome.tooBig:
            candidate = _Ending(hop, who.outcome == EchoOutcome.tooBig ? TraceEnd.tooBig : TraceEnd.unreachable, who);
            final at = exceeded[who.address];
            if (at != null && at + 1 < hop) candidate = _Ending(at + 1, candidate.kind, who);
            if (_nodesOwn(who)) candidate = _Ending(0, candidate.kind, who);
          default:
            continue;
        }
        if (found == null ||
            candidate.hop < found.hop ||
            (candidate.hop == found.hop && rank(candidate.kind) > rank(found.kind))) {
          found = candidate;
        }
      }
    }
    return found;
  }

  // the last hop that ever answered
  int get _high {
    for (var hop = _rows.length - 1; hop > 0; hop--) {
      if (_rows[hop].answerers.isNotEmpty) return hop;
    }
    return 0;
  }

  /// The hops as the summary would show them now: up to the hop that ended the way, else up to the last that answered
  /// and the silent ones behind it, [traceSilentTail] at most.
  List<TraceHopRow> get hops {
    final end = _end();
    final last = end?.hop ?? math.min(_rows.length - 1, _high + traceSilentTail);
    final lines = <TraceHopRow>[];
    for (var hop = 0; hop <= last && hop < _rows.length; hop++) {
      if (hop == 0 && _node == TraceNode.none) continue;
      final row = _rows[hop];
      // a row nothing was sent for is only the room the hops behind it needed (hop 0, before its probe went)
      if (row.sent == 0 && row.answerers.isEmpty) continue;
      var sent = row.sent;
      final all = row.own.copy();
      final shown = <_Answerer, int>{};
      void show(_Answerer who, _Answerer as) {
        shown[as] = (shown[as] ?? 0) + who.times.count;
        all.merge(who.times);
      }

      for (final who in row.answerers) {
        show(who, who);
      }
      // the hop that ends the way with a router's refusal: what that router said so to the probes behind it
      final by = end?.by;
      if (end != null && by != null && hop == end.hop) {
        var as = by;
        for (final who in row.answerers) {
          if (who.address == by.address && who.outcome == by.outcome && who.code == by.code && who.mtu == by.mtu) {
            as = who;
          }
        }
        for (final behind in _rows.skip(hop + 1)) {
          for (final who in behind.answerers) {
            if (who.address == by.address && who.outcome == by.outcome) {
              show(who, as);
              sent += who.times.count;
            }
          }
        }
      }
      final count = all.count;
      final mean = count == 0 ? 0.0 : all.sum / count;
      lines.add(
        TraceHopRow(
          hop: hop,
          routers: [
            for (final MapEntry(key: who, value: answers) in shown.entries)
              TraceRouterRow(
                address: who.address,
                answers: answers,
                outcome: who.outcome,
                code: who.code,
                mtu: who.mtu,
              ),
          ],
          sent: sent,
          answered: count,
          lastUs: count == 0 ? 0 : all.last,
          avgUs: mean.round(),
          bestUs: count == 0 ? 0 : all.best,
          worstUs: count == 0 ? 0 : all.worst,
        ),
      );
    }
    return lines;
  }

  /// How the way ended so far.
  TraceEnd get end => _end()?.kind ?? TraceEnd.none;
}

class _Row {
  int sent = 0;
  int timeouts = 0;
  // the answers of a node that sends the echoes itself, at hop 0: it shows no address
  final own = _Times();
  // those who answered this hop's probes, in the order first seen: a router once for each thing it said
  final answerers = <_Answerer>[];
}

class _Answerer {
  _Answerer(this.address, this.outcome, this.code, this.mtu);

  final String address;
  final EchoOutcome outcome;
  final int code;
  final int mtu;
  final times = _Times();
}

class _Ending {
  const _Ending(this.hop, this.kind, this.by);

  final int hop;
  final TraceEnd kind;
  final _Answerer? by;
}

// the round trips of some answers, in microseconds
class _Times {
  int count = 0;
  int last = 0;
  int best = 0;
  int worst = 0;
  double sum = 0;
  // when the last one was counted (the table's number of answers then)
  int at = 0;

  void add(int rtt, int when) {
    if (count == 0 || rtt < best) best = rtt;
    worst = math.max(worst, rtt);
    count++;
    last = rtt;
    at = when;
    sum += rtt;
  }

  void merge(_Times other) {
    if (other.count == 0) return;
    if (count == 0 || other.best < best) best = other.best;
    worst = math.max(worst, other.worst);
    if (other.at >= at) {
      last = other.last;
      at = other.at;
    }
    count += other.count;
    sum += other.sum;
  }

  _Times copy() => _Times()
    ..count = count
    ..last = last
    ..best = best
    ..worst = worst
    ..sum = sum
    ..at = at;
}
