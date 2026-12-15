import 'dart:async';
import 'dart:isolate';

import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/analyzer_service.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';
import 'package:mizan_alarood/features/analyzer/result/result_models.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/suggest/repair.dart';
import 'package:mizan_alarood/features/analyzer/suggest/suggestion.dart';
import 'package:mizan_alarood/features/analyzer/verse_text.dart';

import 'helpers.dart';

/// What makes [moody] throw, and what makes it take the whole worker down.
const boom = 'boom';
const exit = 'exit';

/// The analysis of the app, except that it fails on demand. It runs in the
/// worker, so it is a top-level function.
AnalysisView moody(String sadr, String ajuz, String? meter, bool half) {
  if (sadr == boom) throw StateError('the engine fell over on "$ajuz"');
  if (sadr == exit) Isolate.exit();
  return analyzeToView(sadr, ajuz);
}

/// An analyzer whose answers come when the test says so.
class HeldAnalyzer implements Analyzer {
  final Completer<void> release = Completer<void>();
  bool started = false;

  @override
  void start() => started = true;

  @override
  Future<void> get ready async {}

  @override
  Future<AnalysisView> analyze(
    String sadr,
    String ajuz, {
    String? meter,
    bool half = false,
  }) async {
    await release.future;
    return analyzeToView(sadr, ajuz);
  }

  @override
  Future<SuggestionView> suggest(
    String sadr,
    String ajuz, {
    bool half = false,
  }) async => const SuggestionView.unavailable();

  @override
  Future<RepairView> repair(
    String sadr,
    String ajuz, {
    bool half = false,
  }) async => const RepairView.none();

  @override
  Future<void> dispose() async {}
}

/// An analyzer whose every answer is an error.
class FailingAnalyzer implements Analyzer {
  @override
  void start() {}

  @override
  Future<void> get ready =>
      Future.error(const AnalyzerException('the engine fell over'));

  @override
  Future<AnalysisView> analyze(
    String sadr,
    String ajuz, {
    String? meter,
    bool half = false,
  }) => Future.error(const AnalyzerException('the engine fell over'));

  @override
  Future<SuggestionView> suggest(
    String sadr,
    String ajuz, {
    bool half = false,
  }) => Future.error(const AnalyzerException('the model fell over'));

  @override
  Future<RepairView> repair(String sadr, String ajuz, {bool half = false}) =>
      Future.error(const AnalyzerException('the model fell over'));

  @override
  Future<void> dispose() async {}
}

void main() {
  const limit = Timeout(Duration(seconds: 30));
  final verses = engine.sampleVerses;

  AnalyzerService serviceWith({
    AnalysisFunction analyze = analyzeToView,
    VerseText? warmUpVerse,
  }) {
    final service = AnalyzerService(
      analysis: analyze,
      warmUpVerse: warmUpVerse,
    );
    addTearDown(service.dispose);
    return service;
  }

  /// What the engine says of a verse, asked directly.
  Map<String, Object?> direct(String sadr, String ajuz) =>
      snapshot(ResultMapper.map(sadr, ajuz, engine.analyzeVerse(sadr, ajuz)));

  group('the worker', () {
    test('gives what the engine gives, for five verses', () async {
      final service = serviceWith()..start();
      final asked = [
        (qifaSadr, qifaAjuz),
        (brokenSadr, qifaAjuz),
        (verses[3].sadr, verses[3].ajuz),
        (verses[9].sadr, verses[9].ajuz),
        (verses[17].sadr, verses[17].ajuz),
      ];
      for (final (sadr, ajuz) in asked) {
        final view = await service.analyze(sadr, ajuz);
        expect(snapshot(view), direct(sadr, ajuz), reason: sadr);
        expect(view.sadr, sadr);
        expect(view.ajuz, ajuz);
      }
      // And the meters are the ones the verses are known to be in.
      expect((await service.analyze(qifaSadr, qifaAjuz)).fit!.meter, 'الطويل');
      expect((await service.analyze(brokenSadr, qifaAjuz)).fits, isFalse);
      for (final index in [3, 9, 17]) {
        final view = await service.analyze(
          verses[index].sadr,
          verses[index].ajuz,
        );
        expect(view.fit!.meter, verses[index].meter);
      }
      expect(service.pendingCount, 0);
    }, timeout: limit);

    test('ten requests at once each get their own answer', () async {
      final service = serviceWith()..start();
      await service.ready;
      // Ten different verses, in ten different meters or forms.
      final asked = [for (var i = 0; i < 10; i++) verses[i * 2]];
      expect({for (final verse in asked) verse.sadr}, hasLength(10));

      final futures = [
        for (final verse in asked) service.analyze(verse.sadr, verse.ajuz),
      ];
      expect(service.pendingCount, 10);
      final views = await Future.wait(futures);

      for (final (index, verse) in asked.indexed) {
        expect(views[index].sadr, verse.sadr);
        expect(views[index].ajuz, verse.ajuz);
        expect(views[index].fit!.meter, verse.meter);
        expect(snapshot(views[index]), direct(verse.sadr, verse.ajuz));
      }
      expect(service.pendingCount, 0);
    }, timeout: limit);

    test('a request made before the warm-up is over waits, and is '
        'answered', () async {
      final service = serviceWith()..start();
      expect(service.isReady, isFalse);
      final early = service.analyze(qifaSadr, qifaAjuz);
      final second = service.analyze(brokenSadr, qifaAjuz);
      expect(service.isReady, isFalse);
      expect(service.pendingCount, 2);

      final warmUp = await service.ready;
      expect(service.isReady, isTrue);
      expect(warmUp, greaterThan(Duration.zero));
      expect(snapshot(await early), direct(qifaSadr, qifaAjuz));
      expect(snapshot(await second), direct(brokenSadr, qifaAjuz));
    }, timeout: limit);

    test('a request made before start() starts the worker', () async {
      final service = serviceWith();
      expect(service.isReady, isFalse);
      final view = await service.analyze(qifaSadr, qifaAjuz);
      expect(view.fit!.meter, 'الطويل');
      expect(service.isReady, isTrue);
      // Starting again changes nothing.
      service.start();
      expect((await service.analyze(qifaSadr, qifaAjuz)).fit!.meter, 'الطويل');
    }, timeout: limit);

    test('an exception in the engine fails its own request, and the next '
        'one is served', () async {
      final service = serviceWith(analyze: moody)..start();
      await service.ready;

      await expectLater(
        service.analyze(boom, 'one'),
        throwsA(
          isA<AnalyzerException>().having(
            (e) => e.message,
            'message',
            contains('the engine fell over on "one"'),
          ),
        ),
      );
      expect(service.isReady, isTrue);
      expect(service.pendingCount, 0);
      final next = await service.analyze(qifaSadr, qifaAjuz);
      expect(snapshot(next), direct(qifaSadr, qifaAjuz));
    }, timeout: limit);

    test('among requests at once, only the one that throws fails', () async {
      final service = serviceWith(analyze: moody);
      final first = service.analyze(qifaSadr, qifaAjuz);
      final bad = service.analyze(boom, 'two');
      final last = service.analyze(brokenSadr, qifaAjuz);
      final failure = expectLater(
        bad,
        throwsA(
          isA<AnalyzerException>().having(
            (e) => e.message,
            'message',
            contains('"two"'),
          ),
        ),
      );
      expect((await first).fit!.meter, 'الطويل');
      expect((await last).fits, isFalse);
      await failure;
    }, timeout: limit);

    test('a warm-up that throws still leaves a worker that serves', () async {
      final service = serviceWith(
        analyze: moody,
        warmUpVerse: const VerseText(boom, 'warm-up'),
      )..start();
      await service.ready;
      expect((await service.analyze(qifaSadr, qifaAjuz)).fit!.meter, 'الطويل');
    }, timeout: limit);

    test('a worker that dies fails what it owed, and the next request '
        'starts another', () async {
      final service = serviceWith(analyze: moody)..start();
      await service.ready;
      final lost = service.analyze(exit, '');
      final behind = service.analyze(qifaSadr, qifaAjuz);
      await expectLater(lost, throwsA(isA<AnalyzerException>()));
      await expectLater(behind, throwsA(isA<AnalyzerException>()));
      expect(service.isReady, isFalse);

      final view = await service.analyze(qifaSadr, qifaAjuz);
      expect(view.fit!.meter, 'الطويل');
      expect(service.isReady, isTrue);
    }, timeout: limit);

    test('dispose kills the isolate and refuses what comes after', () async {
      final service = AnalyzerService()..start();
      await service.ready;
      expect((await service.analyze(qifaSadr, qifaAjuz)).fits, isTrue);

      // Completes only once the isolate has exited.
      await service.dispose();
      expect(service.isReady, isFalse);
      await expectLater(
        service.analyze(qifaSadr, qifaAjuz),
        throwsA(isA<AnalyzerException>()),
      );
      // A second dispose is harmless.
      await service.dispose();
    }, timeout: limit);

    test('dispose fails the requests that have no answer yet', () async {
      final service = AnalyzerService();
      final unanswered = service.analyze(qifaSadr, qifaAjuz);
      final failure = expectLater(
        unanswered,
        throwsA(isA<AnalyzerException>()),
      );
      // Disposed while the isolate is still being spawned.
      await service.dispose();
      await failure;
      expect(service.pendingCount, 0);
    }, timeout: limit);

    test('dispose of a service that never started', () async {
      await AnalyzerService().dispose();
    }, timeout: limit);
  });

  group('the app', () {
    testWidgets('starts its analyzer after the first frame, and disposes it '
        'with the app', (tester) async {
      final analyzer = InPlaceAnalyzer();
      await pumpApp(tester, analyzer: analyzer);
      expect(analyzer.started, isTrue);
      expect(analyzer.disposed, isFalse);

      await tester.pumpWidget(const SizedBox());
      expect(analyzer.disposed, isTrue);
    });

    testWidgets('shows progress until the answer comes', (tester) async {
      setScreen(tester, const Size(412, 2000));
      final analyzer = HeldAnalyzer();
      await pumpApp(tester, analyzer: analyzer);

      await tester.enterText(find.byKey(InputScreen.sadrField), qifaSadr);
      await tester.enterText(find.byKey(InputScreen.ajuzField), qifaAjuz);
      await tester.tap(find.byKey(InputScreen.analyzeButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ResultScreen), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(Strings.analyzing), findsOneWidget);
      expect(find.text('الطويل'), findsNothing);

      analyzer.release.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('البحر الطويل'), findsOneWidget);
    });

    testWidgets('shows a message when the analysis fails', (tester) async {
      await pumpApp(tester, analyzer: FailingAnalyzer());
      await tester.enterText(find.byKey(InputScreen.sadrField), qifaSadr);
      await tester.enterText(find.byKey(InputScreen.ajuzField), qifaAjuz);
      await tester.tap(find.byKey(InputScreen.analyzeButton));
      await tester.pumpAndSettle();

      expect(find.byType(ResultScreen), findsOneWidget);
      expect(find.text(Strings.analysisFailed), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });
}
