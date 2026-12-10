import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show GrpcError, StatusCode;
import 'package:niko_desktop/app.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/state/connection_controller.dart';
import 'package:niko_desktop/state/ping_tool.dart';
import 'package:niko_desktop/state/trace_table.dart';

import 'fonts.dart';
import 'main_screen_test.dart' show MemoryDaemon;

/// The Ping and Trace tools beside the log (D-LOG-03): their panel on a daemon in memory, whose runs the test feeds
/// message by message and reads back what the window asked; time is the tester's, nothing waits. The same calls over
/// gRPC are feeds_test's.
void main() {
  setUpAll(loadFonts);

  late MemoryDaemon daemon;
  late ConnectionController controller;

  // a message of a run reaches the tool in a microtask of its own, and the frame it asks for is the next one
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  Future<void> show(WidgetTester tester, {Size size = const Size(960, 1600)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    daemon = MemoryDaemon();
    controller = ConnectionController(daemon: daemon, loadConfig: () async => '{}')..attach();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      NikoApp(
        controller: controller,
        saveTo: () => null,
        daemonAddress: '127.0.0.1:18080',
        configName: 'direct.json',
        locale: const Locale('ru'),
        brightness: Brightness.dark,
        now: () => daemon.at.add(const Duration(minutes: 42, seconds: 17)),
      ),
    );
    await settle(tester);
  }

  Future<void> core(WidgetTester tester, ServicePhase phase) async {
    daemon.status.add(ServiceState(phase));
    await settle(tester);
  }

  Future<void> openLog(WidgetTester tester, {bool running = true}) async {
    await show(tester);
    if (running) await core(tester, ServicePhase.started);
    await tester.tap(find.text('Журнал'));
    await settle(tester);
  }

  // the pictures are compared on Linux, where they were made: text is drawn a little differently elsewhere
  Future<void> picture(String name) async {
    if (Platform.isLinux) await expectLater(find.byType(NikoApp), matchesGoldenFile('goldens/$name.png'));
  }

  // the panel's three tools, in their order: the NAT's, Ping's (host and count), Trace's
  Finder field(int index) => find.byType(EditableText).at(index);
  Future<void> typeHost(WidgetTester tester, String text, {required bool trace}) =>
      tester.enterText(field(trace ? 3 : 1), text);
  Finder runButton(bool trace) => find.text('Запустить').at(trace ? 1 : 0);

  const started = PingStarted(address: '198.51.100.7', outbound: 'proxy', outboundType: 'naive', size: 56, ttl: 64);
  PingAnswer reply(int seq, int us) =>
      PingAnswer(seq: seq, outcome: EchoOutcome.reply, from: '198.51.100.7', rttUs: us, bytes: 64);

  group('Ping', () {
    testWidgets('with no core: the reason is said, twice (Ping and Trace), and nothing is asked', (tester) async {
      await openLog(tester, running: false);
      expect(find.text('Идёт через подключение: сначала подключитесь'), findsNWidgets(2));
      await typeHost(tester, 'example.com', trace: false);
      await tester.tap(runButton(false));
      await settle(tester);
      await tester.tap(runButton(true));
      await settle(tester);
      expect(daemon.pingRuns, isEmpty);
      expect(daemon.traceRuns, isEmpty);
      await core(tester, ServicePhase.started);
      expect(find.text('Идёт через подключение: сначала подключитесь'), findsNothing);
    });

    testWidgets('the replies one by one, then the summary; Stop gives way to Run', (tester) async {
      await openLog(tester);
      await typeHost(tester, '  example.com ', trace: false);
      await tester.tap(runButton(false));
      await settle(tester);
      final run = daemon.pingRuns.single;
      // the host trimmed; no count typed: the daemon's own
      expect((run.host, run.count), ('example.com', 0));
      expect(find.text('Остановить'), findsOneWidget);
      // one run at a time: Run is not there to press twice
      expect(find.text('Запустить'), findsOneWidget);

      run.steps.add(started);
      await settle(tester);
      expect(find.text('198.51.100.7'), findsOneWidget);
      expect(find.text('через proxy (naive) · 56 байт · TTL 64'), findsOneWidget);
      run.steps.add(reply(1, 23400));
      await settle(tester);
      expect(find.text('#1  198.51.100.7  23.4 мс'), findsOneWidget);
      expect(find.text('Отправлено / получено'), findsNothing);
      run.steps.add(reply(2, 25100));
      run.steps.add(reply(3, 21900));
      await settle(tester);
      expect(find.text('#2  198.51.100.7  25.1 мс'), findsOneWidget);
      expect(find.text('#3  198.51.100.7  21.9 мс'), findsOneWidget);

      run.steps.add(const PingSummary(sent: 3, received: 3, minUs: 21900, avgUs: 23466, maxUs: 25100, mdevUs: 1300));
      await settle(tester);
      expect(find.text('3 / 3'), findsOneWidget);
      expect(find.text('0 %'), findsOneWidget);
      expect(find.text('21.9 / 23.5 / 25.1 мс'), findsOneWidget);
      expect(find.text('Остановить'), findsNothing);
      expect(find.text('Запустить'), findsNWidgets(2));
      // the run ended with its stream: not cancelled
      expect(run.cancelled, isFalse);
      await picture('log_ping_dark');
    });

    testWidgets('the count typed goes to the daemon; one that is not a number is not sent', (tester) async {
      await openLog(tester);
      await typeHost(tester, 'example.com', trace: false);
      await tester.enterText(field(2), 'abc');
      await tester.tap(runButton(false));
      await settle(tester);
      expect(daemon.pingRuns, isEmpty);
      expect(find.text('Число проб — целое число'), findsOneWidget);
      await tester.enterText(field(2), '3');
      await tester.tap(runButton(false));
      await settle(tester);
      expect(daemon.pingRuns.single.count, 3);
      expect(find.text('Число проб — целое число'), findsNothing);
    });

    testWidgets('no host typed: said, nothing asked (the daemon says the rest of what a target may be)', (
      tester,
    ) async {
      await openLog(tester);
      await tester.tap(runButton(false));
      await settle(tester);
      expect(daemon.pingRuns, isEmpty);
      expect(find.text('Укажите адрес или имя'), findsOneWidget);
      await typeHost(tester, '10.0.0.1', trace: false);
      await tester.tap(runButton(false));
      await settle(tester);
      // a private address is the daemon's to refuse: the window sends it
      expect(daemon.pingRuns.single.host, '10.0.0.1');
      expect(find.text('Укажите адрес или имя'), findsNothing);
    });

    testWidgets('losses: a timeout and routers\' errors are lines in words, and count in the summary', (tester) async {
      await openLog(tester);
      await typeHost(tester, 'example.com', trace: false);
      await tester.tap(runButton(false));
      await settle(tester);
      final run = daemon.pingRuns.single;
      run.steps
        ..add(started)
        ..add(reply(1, 23400))
        ..add(const PingAnswer(seq: 2, outcome: EchoOutcome.timeout))
        ..add(const PingAnswer(seq: 3, outcome: EchoOutcome.timeExceeded, from: '192.0.2.1'))
        ..add(const PingAnswer(seq: 4, outcome: EchoOutcome.unreachable, from: '192.0.2.2', code: 13))
        ..add(const PingAnswer(seq: 5, outcome: EchoOutcome.tooBig, from: '192.0.2.3', mtu: 1400));
      await settle(tester);
      expect(find.text('#2  нет ответа'), findsOneWidget);
      expect(find.text('#3  192.0.2.1  время жизни пакета истекло'), findsOneWidget);
      expect(find.text('#4  192.0.2.2  недоступно (код 13)'), findsOneWidget);
      expect(find.text('#5  192.0.2.3  пакет слишком велик (MTU 1400)'), findsOneWidget);
      run.steps.add(const PingSummary(sent: 5, received: 1, errors: 3, minUs: 23400, avgUs: 23400, maxUs: 23400));
      await settle(tester);
      expect(find.text('5 / 1'), findsOneWidget);
      expect(find.text('80 %'), findsOneWidget);
      expect(find.text('Ответов с ошибкой'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('only the last lines of a long run are shown, and what is above them is counted', (tester) async {
      await openLog(tester);
      await typeHost(tester, 'example.com', trace: false);
      await tester.tap(runButton(false));
      await settle(tester);
      final run = daemon.pingRuns.single..steps.add(started);
      for (var seq = 1; seq <= 20; seq++) {
        run.steps.add(reply(seq, 20000 + seq));
      }
      await settle(tester);
      expect(find.text('Ещё 8 выше'), findsOneWidget);
      expect(find.textContaining('#8  '), findsNothing);
      expect(find.textContaining('#9  '), findsOneWidget);
      expect(find.textContaining('#20  '), findsOneWidget);
    });

    testWidgets('Stop closes the call; what came stays with its totals, said to be of what came', (tester) async {
      await openLog(tester);
      await typeHost(tester, 'example.com', trace: false);
      await tester.tap(runButton(false));
      await settle(tester);
      final run = daemon.pingRuns.single;
      run.steps
        ..add(started)
        ..add(reply(1, 20000))
        ..add(const PingAnswer(seq: 2, outcome: EchoOutcome.timeout))
        ..add(reply(3, 30000));
      await settle(tester);
      expect(run.cancelled, isFalse);
      await tester.tap(find.text('Остановить'));
      await settle(tester);
      expect(run.cancelled, isTrue, reason: 'the call is closed');
      expect(find.text('#3  198.51.100.7  30.0 мс'), findsOneWidget);
      expect(find.text('3 / 2'), findsOneWidget);
      expect(find.text('33.3 %'), findsOneWidget);
      expect(find.text('20.0 / 25.0 / 30.0 мс'), findsOneWidget);
      expect(find.text('Остановлено: итог по ответам, которые успели прийти'), findsOneWidget);
      expect(find.text('Запустить'), findsNWidgets(2));
      // and it can run again, from nothing
      await tester.tap(runButton(false));
      await settle(tester);
      expect(daemon.pingRuns, hasLength(2));
      expect(find.text('#1  198.51.100.7  20.0 мс'), findsNothing);
      expect(find.text('Остановлено: итог по ответам, которые успели прийти'), findsNothing);
    });

    testWidgets('the core stopped during a run: nothing of it shown, said; its late messages not read', (tester) async {
      await openLog(tester);
      await typeHost(tester, 'example.com', trace: false);
      await tester.tap(runButton(false));
      await settle(tester);
      final run = daemon.pingRuns.single;
      run.steps
        ..add(started)
        ..add(reply(1, 23400));
      await settle(tester);
      expect(find.text('#1  198.51.100.7  23.4 мс'), findsOneWidget);
      await core(tester, ServicePhase.stopping);
      expect(find.text('#1  198.51.100.7  23.4 мс'), findsNothing);
      expect(find.text('Подключение остановилось во время запуска: подключитесь и запустите снова'), findsNWidgets(1));
      // the daemon ends the call itself (ABORTED), and what it still says is not read
      run.steps
        ..add(reply(2, 25000))
        ..add(const PingSummary(sent: 2, received: 2));
      await settle(tester);
      expect(find.text('#2  198.51.100.7  25.0 мс'), findsNothing);
      expect(find.text('Отправлено / получено'), findsNothing);
      run.steps.addError(GrpcError.aborted('the core stopped during the ping'));
      await settle(tester);
      expect(find.text('Пинг прерван: ядро остановилось'), findsNothing, reason: 'the stop is said once, as the stop');
      await core(tester, ServicePhase.started);
      expect(find.text('Подключение остановилось во время запуска: подключитесь и запустите снова'), findsNothing);
      await tester.tap(runButton(false));
      await settle(tester);
      expect(daemon.pingRuns, hasLength(2));
    });

    final refusals = <(int, String, String)>[
      (StatusCode.invalidArgument, 'Запрос не принят', 'Niko sends no probes to 10.0.0.1 through the raycontrol node'),
      (StatusCode.failedPrecondition, 'Через это подключение ICMP не идёт', 'no ICMP through this profile'),
      (StatusCode.notFound, 'У имени нет адреса', 'example.org: the core\'s DNS has no address for it'),
      (StatusCode.deadlineExceeded, 'DNS ядра не ответил вовремя', 'example.org: the core\'s DNS did not answer'),
      (StatusCode.aborted, 'Пинг прерван: ядро остановилось', 'the core stopped during the ping'),
      (StatusCode.permissionDenied, 'Службой владеет другой пользователь', 'the service is owned by another user'),
      (StatusCode.unavailable, 'Служба не отвечает', 'daemon unavailable'),
      (StatusCode.unimplemented, 'Служба старее окна: этого вызова у неё нет', 'Method not implemented'),
      (StatusCode.unknown, 'Пинг не удался', 'something the daemon did not name'),
    ];
    for (final (code, title, sentence) in refusals) {
      testWidgets('refused with ${StatusCode.name(code)}: said in the window\'s words, the daemon\'s sentence under', (
        tester,
      ) async {
        await openLog(tester);
        daemon.echoRefusal = GrpcError.custom(code, sentence);
        await typeHost(tester, '10.0.0.1', trace: false);
        await tester.tap(runButton(false));
        await settle(tester);
        expect(find.text(title), findsOneWidget);
        expect(find.text(sentence), findsOneWidget);
        // what makes a profile carry ICMP is said with the one refusal that is about it
        expect(
          find.textContaining('«ICMP через узел»'),
          code == StatusCode.failedPrecondition ? findsOneWidget : findsNothing,
        );
        // not running any more: it can be asked again
        expect(find.text('Запустить'), findsNWidgets(2));
        daemon.echoRefusal = null;
        await tester.tap(runButton(false));
        await settle(tester);
        expect(daemon.pingRuns, hasLength(1));
        expect(find.text(title), findsNothing);
      });
    }
  });

  group('the counted summary of a stopped ping', () {
    test('is what ping says when interrupted: the probes that came, a lost one counted', () {
      final tool = PingTool(ConnectionController(daemon: null, loadConfig: null));
      addTearDown(tool.dispose);
      tool.started = started;
      tool.answers
        ..add(reply(1, 20000))
        ..add(const PingAnswer(seq: 2, outcome: EchoOutcome.timeout))
        ..add(const PingAnswer(seq: 3, outcome: EchoOutcome.timeExceeded, from: '192.0.2.1'))
        ..add(reply(4, 40000));
      tool.conclude();
      final summary = tool.summary!;
      expect((summary.sent, summary.received, summary.errors), (4, 2, 1));
      expect((summary.minUs, summary.avgUs, summary.maxUs, summary.mdevUs), (20000, 30000, 40000, 10000));
      expect(summary.loss, 50);
    });
  });

  group('Trace', () {
    const nodeSends = TraceStarted(
      address: '203.0.113.20',
      outbound: 'proxy',
      outboundType: 'naive',
      size: 56,
      maxHops: 30,
      cycles: 10,
      node: TraceNode.sends,
    );
    TraceAnswer probe(int hop, EchoOutcome outcome, {String from = '', int rttUs = 0, int cycle = 1, int code = 0}) =>
        TraceAnswer(hop: hop, cycle: cycle, outcome: outcome, from: from, rttUs: rttUs, code: code);
    // the node's refusal of the echo to loopback, which is what hop 0 of a node that sends the echoes is timed by
    TraceAnswer nodeHop(int rttUs, {int cycle = 1}) =>
        probe(0, EchoOutcome.unreachable, from: '127.0.0.1', rttUs: rttUs, code: 13, cycle: cycle);

    Future<TraceStep? Function()> startTrace(WidgetTester tester, {String host = 'example.com'}) async {
      await openLog(tester);
      await typeHost(tester, host, trace: true);
      await tester.tap(runButton(true));
      await settle(tester);
      return () => null;
    }

    testWidgets('the hop 0 hint by how the profile shows its node; rows update in place; the summary ends it', (
      tester,
    ) async {
      await startTrace(tester);
      final run = daemon.traceRuns.single;
      expect(run.host, 'example.com');
      run.steps.add(nodeSends);
      await settle(tester);
      expect(find.textContaining('Хоп 0 — сам узел: время до него по туннелю'), findsOneWidget);
      expect(find.text('через proxy (naive) · циклов 10 · хопов до 30 · 56 байт'), findsOneWidget);

      run.steps
        ..add(nodeHop(45000))
        ..add(probe(1, EchoOutcome.timeExceeded, from: '198.51.100.11', rttUs: 46000))
        ..add(probe(2, EchoOutcome.timeout));
      await settle(tester);
      // hop 0 is the node, with no address of its own; the loopback of its refusal is not shown
      expect(find.text('0 · узел'), findsOneWidget);
      expect(find.textContaining('127.0.0.1'), findsNothing);
      expect(find.text('1 · 198.51.100.11'), findsOneWidget);
      expect(find.text('2 · нет ответа'), findsOneWidget);
      expect(find.text('потери 0 % из 1 · посл. 46.0 · сред. 46.0 · лучш. 46.0 мс'), findsOneWidget);
      expect(find.text('потери 100 % из 1'), findsOneWidget);

      // the second round: the same rows, with more in them
      run.steps
        ..add(nodeHop(44000, cycle: 2))
        ..add(probe(1, EchoOutcome.timeExceeded, from: '198.51.100.11', rttUs: 48000, cycle: 2))
        ..add(probe(2, EchoOutcome.timeExceeded, from: '198.51.100.12', rttUs: 51000, cycle: 2));
      await settle(tester);
      expect(find.text('1 · 198.51.100.11'), findsOneWidget);
      expect(find.text('потери 0 % из 2 · посл. 48.0 · сред. 47.0 · лучш. 46.0 мс'), findsOneWidget);
      expect(find.text('2 · 198.51.100.12'), findsOneWidget);
      expect(find.text('потери 50 % из 2 · посл. 51.0 · сред. 51.0 · лучш. 51.0 мс'), findsOneWidget);
      expect(find.text('2 · нет ответа'), findsNothing);
      expect(find.textContaining('Назначение ответило'), findsNothing, reason: 'not over yet');
      expect(find.text('Остановить'), findsOneWidget);

      // the destination answers at hop 3: the way ends there, and the daemon's table is the one shown
      run.steps
        ..add(probe(3, EchoOutcome.reply, from: '203.0.113.20', rttUs: 60000))
        ..add(
          TraceSummary(
            hops: [
              const TraceHopRow(hop: 0, routers: [], sent: 2, answered: 2, lastUs: 44000, avgUs: 44500, bestUs: 44000),
              const TraceHopRow(
                hop: 1,
                routers: [TraceRouterRow(address: '198.51.100.11', answers: 2, outcome: EchoOutcome.timeExceeded)],
                sent: 2,
                answered: 2,
                lastUs: 48000,
                avgUs: 47000,
                bestUs: 46000,
              ),
              const TraceHopRow(
                hop: 2,
                routers: [
                  TraceRouterRow(address: '198.51.100.12', answers: 1, outcome: EchoOutcome.timeExceeded),
                  TraceRouterRow(address: '198.51.100.13', answers: 1, outcome: EchoOutcome.timeExceeded),
                ],
                sent: 2,
                answered: 2,
                lastUs: 53000,
                avgUs: 52000,
                bestUs: 51000,
              ),
              const TraceHopRow(
                hop: 3,
                routers: [TraceRouterRow(address: '203.0.113.20', answers: 1, outcome: EchoOutcome.reply)],
                sent: 1,
                answered: 1,
                lastUs: 60000,
                avgUs: 60000,
                bestUs: 60000,
              ),
            ],
            end: TraceEnd.destination,
            sent: 9,
          ),
        );
      await settle(tester);
      expect(find.text('Назначение ответило на хопе 3.'), findsOneWidget);
      expect(
        find.text('2 · 198.51.100.12 (1)\n198.51.100.13 (1)'),
        findsOneWidget,
        reason: 'a balanced hop: a line each',
      );
      expect(find.text('3 · 203.0.113.20'), findsOneWidget);
      expect(find.text('Остановить'), findsNothing);
      expect(run.cancelled, isFalse);
      await picture('log_trace_dark');
    });

    testWidgets('the hint for each way a profile shows its node, and a destination next to it is no path', (
      tester,
    ) async {
      await startTrace(tester);
      final run = daemon.traceRuns.single;
      run.steps.add(
        const TraceStarted(
          address: '203.0.113.20',
          outbound: 'proxy',
          outboundType: 'wireguard',
          size: 56,
          maxHops: 30,
          cycles: 10,
          node: TraceNode.routes,
        ),
      );
      run.steps.add(probe(0, EchoOutcome.timeExceeded, from: '192.0.2.254', rttUs: 12000));
      run.steps.add(probe(1, EchoOutcome.reply, from: '203.0.113.20', rttUs: 15000));
      await settle(tester);
      expect(find.textContaining('Хоп 0 — дальний конец туннеля'), findsOneWidget);
      // hop 0 answers with an address here: it is shown with the mark of the node
      expect(find.text('0 · 192.0.2.254 · узел'), findsOneWidget);
      run.steps.add(
        const TraceSummary(
          hops: [
            TraceHopRow(
              hop: 0,
              routers: [TraceRouterRow(address: '203.0.113.20', answers: 1, outcome: EchoOutcome.reply)],
              sent: 1,
              answered: 1,
              lastUs: 12000,
              avgUs: 12000,
              bestUs: 12000,
            ),
          ],
          end: TraceEnd.destination,
          sent: 1,
          firstLimitReached: true,
        ),
      );
      await settle(tester);
      expect(find.text('Назначение ответило на хопе 0.'), findsOneWidget);
      expect(find.textContaining('это сам дальний конец туннеля'), findsOneWidget);
    });

    testWidgets('no node on the way: said; hops of a router that refuses end the way where the daemon says', (
      tester,
    ) async {
      await startTrace(tester);
      final run = daemon.traceRuns.single;
      run.steps
        ..add(
          const TraceStarted(
            address: '203.0.113.20',
            outbound: 'direct',
            outboundType: 'direct',
            size: 56,
            maxHops: 30,
            cycles: 10,
            node: TraceNode.none,
          ),
        )
        ..add(probe(1, EchoOutcome.timeExceeded, from: '198.51.100.1', rttUs: 3000))
        ..add(probe(2, EchoOutcome.unreachable, from: '198.51.100.2', rttUs: 5000, code: 1));
      await settle(tester);
      expect(find.textContaining('Узла на пути нет'), findsOneWidget);
      expect(find.text('0 · узел'), findsNothing);
      expect(find.text('2 · 198.51.100.2 · ! недоступно (код 1)'), findsOneWidget);
    });

    testWidgets('Stop closes the call; the table of what came stays, said to be cut', (tester) async {
      await startTrace(tester);
      final run = daemon.traceRuns.single;
      run.steps
        ..add(nodeSends)
        ..add(nodeHop(45000))
        ..add(probe(1, EchoOutcome.timeExceeded, from: '198.51.100.11', rttUs: 46000));
      await settle(tester);
      expect(run.cancelled, isFalse);
      await tester.tap(find.text('Остановить'));
      await settle(tester);
      expect(run.cancelled, isTrue, reason: 'the call is closed');
      expect(find.text('1 · 198.51.100.11'), findsOneWidget);
      expect(find.text('Остановлено: таблица по пробам, исход которых успел прийти'), findsOneWidget);
      expect(find.textContaining('Назначение'), findsNothing);
      expect(find.text('Остановить'), findsNothing);
    });

    testWidgets('the core stopped during a trace: nothing of it shown, said; late rows not read', (tester) async {
      await startTrace(tester);
      final run = daemon.traceRuns.single;
      run.steps
        ..add(nodeSends)
        ..add(probe(1, EchoOutcome.timeExceeded, from: '198.51.100.11', rttUs: 46000));
      await settle(tester);
      expect(find.text('1 · 198.51.100.11'), findsOneWidget);
      await core(tester, ServicePhase.stopping);
      expect(find.text('1 · 198.51.100.11'), findsNothing);
      expect(find.text('Подключение остановилось во время запуска: подключитесь и запустите снова'), findsOneWidget);
      run.steps.add(probe(2, EchoOutcome.timeExceeded, from: '198.51.100.12', rttUs: 50000));
      await settle(tester);
      expect(find.text('2 · 198.51.100.12'), findsNothing);
      await core(tester, ServicePhase.started);
      await tester.tap(runButton(true));
      await settle(tester);
      expect(daemon.traceRuns, hasLength(2));
    });

    testWidgets('refused: busy (another trace runs), and the private target', (tester) async {
      await openLog(tester);
      daemon.echoRefusal = GrpcError.aborted('a trace runs already');
      await typeHost(tester, 'example.com', trace: true);
      await tester.tap(runButton(true));
      await settle(tester);
      expect(find.text('Трассировка прервана: ядро остановилось, или другая уже идёт'), findsOneWidget);
      expect(find.text('a trace runs already'), findsOneWidget);
      daemon.echoRefusal = GrpcError.invalidArgument('Niko sends no probes to 192.0.2.1: not public');
      await tester.tap(runButton(true));
      await settle(tester);
      expect(find.text('Запрос не принят'), findsOneWidget);
      expect(find.text('Niko sends no probes to 192.0.2.1: not public'), findsOneWidget);
      expect(find.text('a trace runs already'), findsNothing);
      expect(daemon.traceRuns, isEmpty);
    });

    testWidgets('a failure in the middle keeps the rows and says the failure', (tester) async {
      await startTrace(tester);
      final run = daemon.traceRuns.single;
      run.steps
        ..add(nodeSends)
        ..add(probe(1, EchoOutcome.timeExceeded, from: '198.51.100.11', rttUs: 46000))
        ..addError(GrpcError.unavailable('connection lost'));
      await settle(tester);
      expect(find.text('Служба не отвечает'), findsOneWidget);
      expect(find.text('connection lost'), findsOneWidget);
      expect(find.text('1 · 198.51.100.11'), findsOneWidget);
      expect(find.text('Остановить'), findsNothing);
    });
  });

  group('the table of a trace', () {
    TraceTable table(TraceNode node, {String address = '203.0.113.20'}) => TraceTable(
      TraceStarted(
        address: address,
        outbound: 'proxy',
        outboundType: 'naive',
        size: 56,
        maxHops: 30,
        cycles: 10,
        node: node,
      ),
    );
    TraceAnswer answer(int hop, EchoOutcome outcome, {String from = '', int rttUs = 0, int code = 0}) =>
        TraceAnswer(hop: hop, cycle: 1, outcome: outcome, from: from, rttUs: rttUs, code: code);

    test('a probe past the hop that ends the way is not counted, but what its router said to it is', () {
      final t = table(TraceNode.sends);
      expect(t.add(answer(1, EchoOutcome.timeExceeded, from: '198.51.100.1', rttUs: 1000)), isTrue);
      expect(t.add(answer(2, EchoOutcome.reply, from: '203.0.113.20', rttUs: 2000)), isTrue);
      // sent before hop 2 was known to end the way
      expect(t.add(answer(3, EchoOutcome.timeout)), isFalse);
      expect(t.add(answer(4, EchoOutcome.timeExceeded, from: '198.51.100.9', rttUs: 4000)), isFalse);
      expect(t.hops.map((hop) => hop.hop), [1, 2]);
      expect(t.end, TraceEnd.destination);
      expect(t.probes, 2);
    });

    test('a router\'s "unreachable" ends the way one hop behind where it said "time exceeded"', () {
      final t = table(TraceNode.none);
      t.add(answer(1, EchoOutcome.timeExceeded, from: '198.51.100.1', rttUs: 1000));
      t.add(answer(2, EchoOutcome.timeExceeded, from: '198.51.100.2', rttUs: 2000));
      t.add(answer(3, EchoOutcome.unreachable, from: '198.51.100.2', rttUs: 3000, code: 1));
      t.add(answer(4, EchoOutcome.unreachable, from: '198.51.100.2', rttUs: 4000, code: 1));
      expect(t.end, TraceEnd.unreachable);
      final hops = t.hops;
      expect(hops.map((hop) => hop.hop), [1, 2, 3]);
      // the refused probes of the farther hops are the end hop's own
      expect(hops.last.sent, 2);
      expect(hops.last.routers.single.outcome, EchoOutcome.unreachable);
    });

    test('hop 0 of a node that sends the echoes itself is its refusal and no address; none where there is no node', () {
      final t = table(TraceNode.sends);
      expect(t.add(answer(0, EchoOutcome.unreachable, from: '127.0.0.1', rttUs: 40000, code: 13)), isTrue);
      expect(t.add(answer(0, EchoOutcome.timeout)), isTrue);
      final hop = t.hops.single;
      expect((hop.hop, hop.sent, hop.answered, hop.routers.length), (0, 2, 1, 0));
      expect((hop.lastUs, hop.bestUs, hop.worstUs), (40000, 40000, 40000));
      expect(hop.loss, 50);
      expect(table(TraceNode.none).add(answer(0, EchoOutcome.timeout)), isFalse);
      expect(table(TraceNode.sends).add(answer(256, EchoOutcome.timeout)), isFalse);
    });

    test('silent hops behind the last that answered are shown up to the tail', () {
      final t = table(TraceNode.none);
      t.add(answer(1, EchoOutcome.timeExceeded, from: '198.51.100.1', rttUs: 1000));
      for (var hop = 2; hop <= 9; hop++) {
        t.add(answer(hop, EchoOutcome.timeout));
      }
      expect(t.hops.map((hop) => hop.hop), [1, 2, 3, 4, 5, 6]);
      expect(t.end, TraceEnd.none);
    });
  });
}
