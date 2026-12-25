import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show GrpcError;
import 'package:niko_desktop/app.dart';
import 'package:niko_desktop/daemon/daemon.dart';
import 'package:niko_desktop/platform/updates.dart';
import 'package:niko_desktop/state/connection_controller.dart';
import 'package:niko_desktop/state/updates.dart';
import 'package:niko_desktop/state/window_settings.dart';

import 'fonts.dart';
import 'main_screen_test.dart' show MemoryDaemon;

const _found = UpdateFound(version: '0.2.0', file: 'niko_0.2.0_amd64.deb', size: 5);

Stream<UpdatePart> _whole() => Stream.fromIterable(const [
      UpdatePart(2),
      UpdatePart(5),
      UpdatePart(5, [1, 2, 3]),
      UpdatePart(5, [4, 5]),
    ]);

void main() {
  setUpAll(loadFonts);

  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('niko-updates-test'));
  tearDown(() => folder.deleteSync(recursive: true));

  group('the controller', () {
    late MemoryDaemon daemon;
    late ConnectionController link;
    late WindowSettings settings;
    var now = DateTime(2026, 12, 25, 12);

    Future<UpdateController> make(UpdateKind kind, {int api = 20, bool running = false}) async {
      now = DateTime(2026, 12, 25, 12);
      daemon = MemoryDaemon()
        ..api = api
        ..newer = _found
        ..updateParts = _whole;
      settings = WindowSettings.memory();
      link = ConnectionController(daemon: daemon, loadConfig: null)..attach();
      addTearDown(link.dispose);
      await pumpEventQueue();
      final updates = UpdateController(link, settings,
          kind: kind, installed: '0.1.0', saveTo: () => folder, temporary: folder, now: () => now);
      addTearDown(updates.dispose);
      if (running) {
        daemon.status.add(const ServiceState(ServicePhase.started));
        await pumpEventQueue();
      }
      return updates;
    }

    test('asks by itself only while the core runs, once a day; a failure is tried again in an hour, unsaid', () async {
      final updates = await make(UpdateKind.deb);
      expect(daemon.updateChecks, 0, reason: 'the core does not run');
      daemon.newer = const GrpcError.unavailable('no answer');
      daemon.status.add(const ServiceState(ServicePhase.started));
      await pumpEventQueue();
      expect(daemon.updateChecks, 1);
      expect((updates.phase, updates.problem), (UpdatePhase.idle, null));
      link.notifyListeners();
      await pumpEventQueue();
      expect(daemon.updateChecks, 1, reason: 'not at each change of the link');

      now = now.add(const Duration(hours: 1));
      daemon.newer = _found;
      link.notifyListeners();
      await pumpEventQueue();
      expect(daemon.updateChecks, 2);
      expect(updates.news?.version, '0.2.0');
      expect(daemon.updateThroughCore, isTrue, reason: 'the window asks by itself through the core alone');
      expect(settings.updateChecked, isNull, reason: 'a window opened again within the day finds the news too');
      now = now.add(const Duration(hours: 23));
      link.notifyListeners();
      await pumpEventQueue();
      expect(daemon.updateChecks, 2);
      now = now.add(const Duration(hours: 1));
      link.notifyListeners();
      await pumpEventQueue();
      expect(daemon.updateChecks, 3);

      updates.read();
      expect(updates.news, isNull, reason: 'told once');
      expect(settings.updateChecked, now);
      expect(updates.found, isNotNull);
      settings.checkUpdates = false;
      now = now.add(const Duration(days: 2));
      link.notifyListeners();
      await pumpEventQueue();
      expect(daemon.updateChecks, 3);
    });

    test('the window the installer opens tells once what came of the update', () async {
      final updates = await make(UpdateKind.setup, running: true);
      await updates.check();
      await updates.fetch();
      unawaited(updates.install());
      await pumpEventQueue();
      expect((updates.phase, settings.updateTried), (UpdatePhase.installing, '0.2.0'));

      // closed by the installer; the next window is of the new version, or of the old one
      for (final now in ['0.2.0', '0.1.0']) {
        settings.updateTried = '0.2.0';
        final next = UpdateController(link, settings,
            kind: UpdateKind.setup, installed: now, temporary: folder, installerSaid: () async => 'a file is in use');
        addTearDown(next.dispose);
        await pumpEventQueue();
        expect(next.outcome, (version: '0.2.0', installed: now == '0.2.0'));
        expect((next.problem, next.detail), now == '0.2.0' ? (null, '') : (UpdateProblem.notInstalled, 'a file is in use'));
        expect(settings.updateTried, '');
        next.outcomeRead();
        expect(next.outcome, isNull);
      }
    });

    test('a daemon that has no updates is not asked', () async {
      final updates = await make(UpdateKind.deb, api: 19, running: true);
      await updates.check();
      expect(updates.available, isFalse);
      expect(daemon.updateChecks, 0);
    });

    test('the file goes into the folder of downloads whole, never over another', () async {
      final updates = await make(UpdateKind.deb);
      File('${folder.path}/niko_0.2.0_amd64.deb').writeAsStringSync('mine');
      await updates.check();
      await updates.fetch();
      expect((updates.phase, updates.problem), (UpdatePhase.saved, null));
      expect(updates.file!.path, '${folder.path}${Platform.pathSeparator}niko_0.2.0_amd64 (2).deb');
      expect(updates.file!.readAsBytesSync(), [1, 2, 3, 4, 5]);
      expect(folder.listSync(), hasLength(2), reason: 'no piece left');
      await updates.install();
      expect(daemon.installedUpdates, isEmpty, reason: 'the user installs a package');
    });

    test('a file cut short, refused or cancelled leaves nothing', () async {
      final updates = await make(UpdateKind.portable);
      await updates.check();
      daemon.updateParts = () => Stream.value(const UpdatePart(5, [1, 2]));
      await updates.fetch();
      expect((updates.phase, updates.problem), (UpdatePhase.found, UpdateProblem.notWritten));
      daemon.updateParts = () => Stream.error(const GrpcError.dataLoss('not signed'));
      await updates.fetch();
      expect((updates.phase, updates.problem), (UpdatePhase.found, UpdateProblem.signature));

      daemon.updateParts = () => Stream.error(const GrpcError.internal('no space left on device'));
      await updates.fetch();
      expect((updates.phase, updates.problem), (UpdatePhase.found, UpdateProblem.notWritten));
      // a failure does not end the window's own questions
      daemon.status.add(const ServiceState(ServicePhase.started));
      await pumpEventQueue();
      final asked = daemon.updateChecks;
      now = now.add(const Duration(days: 1));
      link.notifyListeners();
      await pumpEventQueue();
      expect(daemon.updateChecks, asked + 1);

      final parts = StreamController<UpdatePart>();
      daemon.updateParts = () => parts.stream;
      final fetching = updates.fetch();
      parts.add(const UpdatePart(5, [1, 2]));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(updates.phase, UpdatePhase.fetching);
      updates.cancel();
      await fetching;
      expect((updates.phase, updates.problem), (UpdatePhase.found, null));
      expect(parts.hasListener, isFalse, reason: 'the call is closed');
      expect(folder.listSync(), isEmpty);

      // cancelled before the call is made: none is
      var calls = 0;
      daemon.updateParts = () {
        calls++;
        return _whole();
      };
      final early = updates.fetch();
      updates.cancel();
      await early;
      expect((updates.phase, updates.problem, calls), (UpdatePhase.found, null, 0));
      expect(folder.listSync(), isEmpty);
    });

    test('a file that is here waits; the next versions are asked for all the same', () async {
      final updates = await make(UpdateKind.deb, running: true);
      await updates.fetch();
      final file = updates.file;
      expect(updates.phase, UpdatePhase.saved);
      now = now.add(const Duration(days: 1));
      link.notifyListeners();
      await pumpEventQueue();
      expect(daemon.updateChecks, 2);
      expect((updates.phase, updates.file), (UpdatePhase.saved, file), reason: 'the same version');
      daemon.newer = const UpdateFound(version: '0.3.0', file: 'niko_0.3.0_amd64.deb', size: 5);
      now = now.add(const Duration(days: 1));
      link.notifyListeners();
      await pumpEventQueue();
      expect((updates.phase, updates.news?.version), (UpdatePhase.found, '0.3.0'));
    });

    test('the limit of GitHub is told as it is', () async {
      final updates = await make(UpdateKind.deb);
      daemon.newer = const GrpcError.resourceExhausted('403');
      await updates.check();
      expect(updates.problem, UpdateProblem.limited);
      expect(daemon.updateThroughCore, isFalse, reason: 'the user asked');
    });

    test('the service installs on Windows, from a folder of its own; the one before is swept', () async {
      Directory('${folder.path}/niko-update-old').createSync();
      Directory('${folder.path}/another').createSync();
      final updates = await make(UpdateKind.setup);
      await updates.check();
      await updates.fetch();
      expect(folder.listSync().map((e) => e.path.split(Platform.pathSeparator).last).where((n) => n != 'another'), hasLength(1));
      await updates.install();
      expect(daemon.installedUpdates, [updates.file!.path]);
      expect(updates.phase, UpdatePhase.installing);
    });

    test('an installer the service refuses', () async {
      final updates = await make(UpdateKind.setup);
      await updates.check();
      await updates.fetch();
      daemon.installOutcome = InstallOutcome.anotherSigner;
      await updates.install();
      expect((updates.phase, updates.problem), (UpdatePhase.found, UpdateProblem.signature));
      daemon.installOutcome = const GrpcError.internal('broken');
      await updates.fetch();
      await updates.install();
      expect((updates.phase, updates.problem, updates.detail), (UpdatePhase.found, UpdateProblem.other, 'broken'));

      // another user is connected: the file waits
      daemon.installOutcome = const GrpcError.failedPrecondition('another user');
      await updates.fetch();
      await updates.install();
      expect((updates.phase, updates.problem), (UpdatePhase.saved, UpdateProblem.anotherUser));
      // the file is gone from the temporary folder: downloaded again
      updates.file!.deleteSync();
      await updates.install();
      expect((updates.phase, updates.problem), (UpdatePhase.found, UpdateProblem.notInstalled));
      // the installer stopped the service before it answered
      daemon.installOutcome = const GrpcError.unavailable('gone');
      await updates.fetch();
      await updates.install();
      expect((updates.phase, updates.problem), (UpdatePhase.installing, null));
    });
  });

  test('which file updates the copy, and its page', () {
    final sep = Platform.pathSeparator;
    final window = '${folder.path}${sep}niko.exe';
    expect(updateKind(window, windows: true, linux: false), isNull);
    File('${folder.path}${sep}resources${sep}daemon${sep}niko-daemon.exe').createSync(recursive: true);
    expect(updateKind(window, windows: true, linux: false), UpdateKind.setup);
    File('${folder.path}${sep}portable').createSync();
    expect(updateKind(window, windows: true, linux: false), UpdateKind.portable);
    expect(updateKind('/usr/lib/niko/niko', windows: false, linux: true), UpdateKind.deb);
    expect(updateKind('/home/me/niko/niko', windows: false, linux: true), isNull);

    expect('${releasePage('0.2.0')}', 'https://github.com/arngory/niko-desktop/releases/tag/v0.2.0');
    expect(releasePage('0.2.0/../../x'), isNull);
    expect(releasePage(''), isNull);
    expect(shellWord("/home/me/it's here/a.deb"), r"'/home/me/it'\''s here/a.deb'");
  });

  testWidgets('from the note on the main screen to the settings, downloaded there', (tester) async {
    tester.view.physicalSize = const Size(960, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final daemon = MemoryDaemon()
      ..api = 20
      ..newer = _found
      ..updateParts = _whole;
    final settings = WindowSettings.memory();
    final controller = ConnectionController(daemon: daemon, loadConfig: null)..attach();
    addTearDown(controller.dispose);
    await tester.pumpWidget(NikoApp(
      controller: controller,
      settings: settings,
      saveTo: () => folder,
      locale: const Locale('ru'),
      updateKind: UpdateKind.deb,
    ));
    await tester.pump();
    expect(find.text('Вышла версия 0.2.0'), findsNothing);
    daemon.status.add(const ServiceState(ServicePhase.started));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect(find.text('Вышла версия 0.2.0'), findsOneWidget);
    await tester.tap(find.text('Открыть'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(settings.updateSeen, '0.2.0');
    expect(find.text('Скачать версию 0.2.0').hitTestable(), findsOneWidget, reason: 'the settings open at the row');
    expect(find.text('Что нового в версии 0.2.0'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Скачать версию 0.2.0'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(find.text('Версия 0.2.0 скачана'), findsOneWidget);
    expect(find.textContaining('sudo apt install'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
