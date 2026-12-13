import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:arood_engine/arood_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/analyzer_service.dart';
import 'package:mizan_alarood/features/analyzer/suggest/shakkala.dart';
import 'package:mizan_alarood/features/analyzer/suggest/suggestion.dart';

import 'helpers.dart';

/// The marked text of verse [n] of the engine's fixture.
({String sadr, String ajuz}) markedVerse(int n) {
  final fixture = jsonDecode(
    File('packages/arood_engine/test/fixtures/guided_set_a.json')
        .readAsStringSync(),
  ) as Map;
  final v = (fixture['verses'] as List)[n] as Map;
  return (sadr: v['sadrText'] as String, ajuz: v['ajuzText'] as String);
}

List<TashkeelClass> classesOf(String text) => TashkeelClass.split(text).classes;

/// A suggestion that says whether the model's bytes came with the request.
/// It runs in the worker, so it is a top-level function.
SuggestionView reportBytes(String sadr, String ajuz, Uint8List? modelBytes) =>
    SuggestionView(SuggestionState.certain, [
      SuggestedReading(
        meter: 'bytes: ${modelBytes?.length}',
        form: '',
        sadr: sadr,
        ajuz: ajuz,
        addedSadr: const [],
        addedAjuz: const [],
        rewrittenSadr: const [],
        rewrittenAjuz: const [],
      ),
    ]);

void main() {
  const limit = Timeout(Duration(seconds: 60));

  group('suggestTashkeel', () {
    test('a verse typed with no marks gets a reading, every mark of it '
        'added', () {
      final verse = FixtureDiacritizer.verse(0);
      final s = suggestTashkeel(FixtureDiacritizer(), verse.sadr, verse.ajuz);
      expect(s.state, SuggestionState.certain);
      final reading = s.readings.single;
      expect(reading.meter, 'الطويل');
      expect(TashkeelClass.split(reading.sadr).base, verse.sadr);
      final classes = classesOf(reading.sadr);
      for (var i = 0; i < classes.length; i++) {
        expect(
          reading.addedSadr[i],
          classes[i] != TashkeelClass.none,
          reason: 'letter $i',
        );
      }
    });

    test('a bare alif read as a hamza: the letter is the suggestion’s, '
        'marked as added and as rewritten', () {
      final s = suggestTashkeel(
        MarksDiacritizer(bareAlifMarks.sadr, bareAlifMarks.ajuz),
        bareAlifVerse.sadr,
        bareAlifVerse.ajuz,
      );
      expect(s.state, SuggestionState.certain);
      expect(s.widerSearch, isFalse);
      final reading = s.readings.single;
      expect(reading.meter, 'الكامل');
      expect(reading.ajuz, contains('أَصْبَحَتْ'));
      final at = bareAlifVerse.ajuz.indexOf('اصبحت');
      expect(TashkeelClass.split(reading.ajuz).base[at], 'أ');
      expect(reading.addedAjuz[at], isTrue);
      // That letter is the only one written differently.
      expect(reading.rewrittenAjuz, [
        for (var i = 0; i < bareAlifVerse.ajuz.length; i++) i == at,
      ]);
      expect(reading.rewrittenSadr, everyElement(isFalse));
      expect(TashkeelClass.split(reading.sadr).base, bareAlifVerse.sadr);
    });

    test('when likely, the best reading of each of the two meters', () {
      final verse = FixtureDiacritizer.verse(13);
      final s = suggestTashkeel(FixtureDiacritizer(), verse.sadr, verse.ajuz);
      expect(s.state, SuggestionState.likely);
      expect(s.readings, hasLength(2));
      expect(s.readings[0].meter, isNot(s.readings[1].meter));
    });

    test('nothing that scans: none, and no reading', () {
      const verse = noMeterVerse;
      final s = suggestTashkeel(FixtureDiacritizer(), verse.sadr, verse.ajuz);
      expect(s.state, SuggestionState.none);
      expect(s.found, isFalse);
    });

    group('the marks the user typed are authoritative', () {
      test('a half typed in full is kept as typed; only the other is '
          'suggested', () {
        final marked = markedVerse(13);
        final bare = FixtureDiacritizer.verse(13);
        final s = suggestTashkeel(FixtureDiacritizer(), marked.sadr, bare.ajuz);
        expect(s.found, isTrue);
        for (final reading in s.readings) {
          expect(classesOf(reading.sadr), classesOf(marked.sadr));
          expect(reading.addedSadr, everyElement(isFalse));
          expect(reading.addedAjuz, contains(isTrue));
        }
      });

      test('a mark the model thinks unlikely is kept all the same', () {
        final marked = markedVerse(0);
        final bare = FixtureDiacritizer.verse(0);
        final rows = FixtureDiacritizer().classProbabilities(
          '${bare.sadr} ${bare.ajuz}',
        );
        // The first letter whose true mark is not the model's first choice.
        final truth = classesOf(marked.sadr);
        final i = [
          for (var i = 0; i < truth.length; i++)
            if (truth[i] != TashkeelClass.none &&
                truth[i].index != _argmax(rows[i]))
              i,
        ].first;
        final typed =
            bare.sadr.substring(0, i + 1) +
            truth[i].marks +
            bare.sadr.substring(i + 1);
        final s = suggestTashkeel(FixtureDiacritizer(), typed, bare.ajuz);
        for (final reading in s.readings) {
          expect(classesOf(reading.sadr)[i], truth[i]);
          expect(reading.addedSadr[i], isFalse);
        }
      });
    });

    test('a verse longer than the model takes is not given to it', () {
      final diacritizer = FixtureDiacritizer();
      final half = 'ب' * (Shakkala.maxLength ~/ 2);
      final s = suggestTashkeel(diacritizer, half, '$half بب');
      expect(
        suggestionLine(half, '$half بب').length,
        greaterThan(Shakkala.maxLength),
      );
      expect(s.state, SuggestionState.unavailable);
      expect(diacritizer.calls, 0);
      // At the limit itself it runs.
      final atLimit = 'ب' * (Shakkala.maxLength - 3);
      suggestTashkeel(diacritizer, atLimit, 'بب');
      expect(diacritizer.calls, 1);
    });
  });

  group('the analyzer loads the model lazily', () {
    AnalyzerService serviceWith(Future<Uint8List> Function() load) {
      final service = AnalyzerService(suggestion: reportBytes, loadModel: load);
      addTearDown(service.dispose);
      return service;
    }

    test('not at the start, not for an analysis; once for the first '
        'suggestion', () async {
      var loads = 0;
      final service = serviceWith(() async {
        loads++;
        return Uint8List(1234);
      });
      service.start();
      await service.ready;
      await service.analyze(qifaSadr, qifaAjuz);
      expect(loads, 0);

      final first = await service.suggest('قفا نبك', 'من ذكرى');
      expect(loads, 1);
      expect(first.readings.single.meter, 'bytes: 1234');
      // The worker keeps the model: the bytes go once.
      final second = await service.suggest('قفا نبك', 'من ذكرى');
      expect(loads, 1);
      expect(second.readings.single.meter, 'bytes: null');
    }, timeout: limit);

    test('two suggestions asked at once load it once', () async {
      var loads = 0;
      final service = serviceWith(() async {
        loads++;
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return Uint8List(10);
      });
      final both = await Future.wait([
        service.suggest('قفا', 'نبك'),
        service.suggest('من', 'ذكرى'),
      ]);
      expect(loads, 1);
      expect(both.map((s) => s.readings.single.meter), [
        'bytes: 10',
        'bytes: null',
      ]);
    }, timeout: limit);

    test('a verse too long for the model does not load it', () async {
      var loads = 0;
      final service = serviceWith(() async {
        loads++;
        return Uint8List(1);
      });
      final half = 'ب' * 200;
      final s = await service.suggest(half, half);
      expect(s.state, SuggestionState.unavailable);
      expect(loads, 0);
    }, timeout: limit);

    test('with no model, nothing is suggested', () async {
      final service = AnalyzerService();
      addTearDown(service.dispose);
      final s = await service.suggest('قفا', 'نبك');
      expect(s.state, SuggestionState.unavailable);
    }, timeout: limit);

    test('a loader that fails fails the request, and is tried again', () async {
      var loads = 0;
      final service = serviceWith(() async {
        loads++;
        if (loads == 1) throw StateError('no asset');
        return Uint8List(5);
      });
      await expectLater(service.suggest('قفا', 'نبك'), throwsStateError);
      final s = await service.suggest('قفا', 'نبك');
      expect(s.readings.single.meter, 'bytes: 5');
      expect(loads, 2);
    }, timeout: limit);

    testWidgets('the app asks no suggestion at its start, nor for a verse '
        'typed with its marks', (tester) async {
      setScreen(tester, const Size(412, 2000));
      final diacritizer = FixtureDiacritizer();
      final analyzer = InPlaceAnalyzer(diacritizer: diacritizer);
      await pumpApp(tester, analyzer: analyzer);
      expect(analyzer.started, isTrue);
      expect(analyzer.suggested, isEmpty);
      await analyze(tester, qifaSadr, qifaAjuz);
      expect(analyzer.suggested, isEmpty);
      expect(diacritizer.calls, 0);
      expect(find.byKey(InputScreen.sadrField), findsNothing);
    });
  });
}

int _argmax(List<double> row) {
  var best = 0;
  for (var k = 1; k < row.length; k++) {
    if (row[k] > row[best]) best = k;
  }
  return best;
}
