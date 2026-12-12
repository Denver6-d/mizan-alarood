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
        'and marked as added', () {
      // What a diacritizer gives the verse typed with a bare alif: the true
      // mark of every letter, and none on the alif that stands for أ.
      const sadr = 'كَفْكِفْ دُمُوعَكَ وَانْسَحِبْ يَا عَنْتَرَهْ';
      const ajuz = 'فَدُمُوعُ عَبْلَةَ اصْبَحَتْ مُسْتَعْمَرَهْ';
      final typedSadr = TashkeelClass.split(sadr).base;
      final typedAjuz = TashkeelClass.split(ajuz).base;
      final s = suggestTashkeel(_MarksOf('$sadr $ajuz'), typedSadr, typedAjuz);
      expect(s.state, SuggestionState.certain);
      final reading = s.readings.single;
      expect(reading.meter, 'الكامل');
      expect(reading.ajuz, contains('أَصْبَحَتْ'));
      final at = typedAjuz.indexOf('اصبحت');
      expect(TashkeelClass.split(reading.ajuz).base[at], 'أ');
      expect(reading.addedAjuz[at], isTrue);
      // Nothing else of what was typed is changed.
      expect(TashkeelClass.split(reading.sadr).base, typedSadr);
      expect(
        TashkeelClass.split(reading.ajuz).base,
        typedAjuz.replaceFirst('اصبحت', 'أصبحت'),
      );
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

    test('a verse only the wider second search can read: its meter, as '
        'likely, with one reading', () {
      final verse = FixtureDiacritizer.verse(secondPassVerse);
      final s = suggestTashkeel(FixtureDiacritizer(), verse.sadr, verse.ajuz);
      expect(s.state, SuggestionState.likely);
      expect(s.readings.single.meter, 'الوافر');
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

/// A diacritizer that is all but sure of the marks of one marked line.
class _MarksOf implements Diacritizer {
  _MarksOf(String marked) : _classes = TashkeelClass.split(marked).classes;

  final List<TashkeelClass> _classes;

  @override
  List<List<double>> classProbabilities(String line) => [
    for (final cls in _classes)
      [
        for (final c in TashkeelClass.values)
          c == cls ? 0.9999 : 0.0001 / (TashkeelClass.values.length - 1),
      ],
  ];
}

int _argmax(List<double> row) {
  var best = 0;
  for (var k = 1; k < row.length; k++) {
    if (row[k] > row[best]) best = k;
  }
  return best;
}
