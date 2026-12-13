// The four verdicts on a verse that is marked in full: sound; an error in
// its marks (a few words marked otherwise and it scans); an error in its
// words (near a meter, and where it leaves it); near no meter at all.
//
// The limits were calibrated on set A and on prose; the cases made from
// set A are kept in test/fixtures/verdict_set_a.json.
import 'dart:convert';
import 'dart:io';

import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'guided_diacritizer_test.dart' show peaked, qifaAjuz, qifaSadr, rowsOf;

final Map<String, Object?> _setA = jsonDecode(
  File('test/fixtures/guided_set_a.json').readAsStringSync(),
) as Map<String, Object?>;
final List<Map<String, Object?>> verses = [
  for (final v in _setA['verses']! as List) v as Map<String, Object?>,
];
final Map<String, Object?> _cases = jsonDecode(
  File('test/fixtures/verdict_set_a.json').readAsStringSync(),
) as Map<String, Object?>;

final Map<String, Object?> _pinned = jsonDecode(
  File('test/fixtures/verdict_pinned.json').readAsStringSync(),
) as Map<String, Object?>;

List<List<double>> rowsFrom(Object? rows) => [
  for (final row in rows! as List)
    [for (final p in row as List) (p as num).toDouble()],
];

List<List<double>> probsOf(int verse) => [
  for (final row in verses[verse]['probs']! as List)
    [for (final p in row as List) (p as num).toDouble()],
];

enum Verdict { sound, marks, words, none }

/// The verdict on a marked verse, with what a diacritizer makes of its
/// letters when there is one.
Verdict verdictOf(String sadr, String ajuz, [List<List<double>>? probs]) {
  final analysis = analyzeVerse(sadr, ajuz);
  if (analysis.best != null) return Verdict.sound;
  final report = analysis.breakReport!;
  if (probs != null &&
      MarkRepairer.find(sadr, ajuz, probs, nearest: report.meter) != null) {
    return Verdict.marks;
  }
  return report.isFar ? Verdict.none : Verdict.words;
}

void main() {
  group('one verse, four verdicts', () {
    final probs = [
      ...rowsOf(qifaSadr),
      peaked(TashkeelClass.none),
      ...rowsOf(qifaAjuz),
    ];

    test('sound: it scans as it is marked', () {
      expect(verdictOf(qifaSadr, qifaAjuz, probs), Verdict.sound);
    });

    test('an error in the marks: one word marked otherwise and it scans', () {
      final sadr = qifaSadr.replaceFirst('نَبْكِ', 'نَبَكِ');
      expect(verdictOf(sadr, qifaAjuz, probs), Verdict.marks);
    });

    test('an error in the words: near its meter, and where it leaves it', () {
      // A word is missing.
      const sadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى وَمَنْزِلِ';
      final rows = [
        ...rowsOf(sadr),
        peaked(TashkeelClass.none),
        ...rowsOf(qifaAjuz),
      ];
      expect(verdictOf(sadr, qifaAjuz, rows), Verdict.words);
      final analysis = analyzeVerse(sadr, qifaAjuz);
      final report = analysis.breakReport!;
      expect(report.meter.name, 'الطويل');
      expect(report.isFar, isFalse);
      expect(report.sadr.mismatch!.kind, MismatchKind.missingMoving);
      expect(
        analysis.sadr.words[report.sadr.mismatch!.sourceWordIndex],
        'ذِكْرَى',
      );
      expect(report.ajuz!.isBroken, isFalse);
    });

    test('no meter at all: prose', () {
      const sadr = 'ذَهَبَ الْوَلَدُ إِلَى الْمَدْرَسَةِ فِي الصَّبَاحِ';
      const ajuz = 'وَجَلَسَ مَعَ أَصْدِقَائِهِ فِي الْفَصْلِ';
      final rows = [
        ...rowsOf(sadr),
        peaked(TashkeelClass.none),
        ...rowsOf(ajuz),
      ];
      expect(verdictOf(sadr, ajuz, rows), Verdict.none);
      expect(analyzeVerse(sadr, ajuz).breakReport!.isFar, isTrue);
    });
  });

  group('near a meter or near none', () {
    MeterBreak breakOf(String sadr, String ajuz) =>
        analyzeVerse(sadr, ajuz).breakReport!;

    test('a slip in each half is still near: each half within 2', () {
      final sadr = qifaSadr.replaceFirst('مِنْ', 'مِنْهْ');
      final ajuz = qifaAjuz.replaceFirst('بَيْنَ', 'بَيْنْنَ');
      final report = breakOf(sadr, ajuz);
      expect(report.sadr.distance, 1);
      expect(report.ajuz!.distance, 1);
      expect(report.meter.name, 'الطويل');
      expect(report.isFar, isFalse);
    });

    test('three symbols in all are near, wherever they are', () {
      const sadr = 'قِفَا نَبْكِ مِنْ ذِكْرَى وَمَنْزِلِ';
      final report = breakOf(sadr, qifaAjuz);
      expect(report.distance, 3);
      expect(report.sadr.distance, 3);
      expect(report.isFar, isFalse);
    });

    test('the limits', () {
      expect(MeterBreak.nearDistance, 3);
      expect(MeterBreak.nearHalfDistance, 2);
      expect(RepairSettings.standard.maxWords, 2);
    });
  });

  group('how sure a repair of the marks is', () {
    // هل غادر الشعراء, verse 45 of set A.
    final verse = verses[45];
    final sadr = verse['sadrText']! as String;
    final ajuz = verse['ajuzText']! as String;

    test('the verse of these tests', () {
      expect(sadr, 'هَلْ غَادَرَ الشُّعَرَاءُ مِنْ مُتَرَدَّمِ');
      expect(analyzeVerse(sadr, ajuz).best!.meter.name, 'الكامل');
    });

    test('a letter missing: repaired, but not surely, and the break says '
        'where the letter is missing', () {
      // The alif of الشعراء deleted; what the diacritizer makes of the
      // letters that are left.
      final pinned = (_pinned['verses']! as List).single as Map;
      final typed = pinned['sadr']! as String;
      expect(typed, 'هَلْ غَادَرَ الشُّعَرَءُ مِنْ مُتَرَدَّمِ');
      expect(pinned['ajuz'], ajuz);
      final analysis = analyzeVerse(typed, ajuz);
      final report = analysis.breakReport!;
      final r = MarkRepairer.find(
        typed,
        ajuz,
        rowsFrom(pinned['probs']),
        nearest: report.meter,
      )!;
      // The marks bent to make up for the alif: «الشُّعْرَءُ», no word.
      final written = TashkeelClass.split(r.sadr);
      final expected = TashkeelClass.split(
        'هَلْ غَادَرَ الشُّعْرَءُ مِنْ مُتَرَدَّمِ',
      );
      expect(written.base, expected.base);
      expect(written.classes, expected.classes);
      expect(r.meter.name, 'الكامل');
      expect(r.gain, closeTo(3.58, 0.01));
      expect(r.isConfident, isFalse);
      // The other explanation, in the same meter: a sakin missing in
      // «الشُّعَرَءُ».
      expect(identical(report.meter, r.meter), isTrue);
      expect(report.isFar, isFalse);
      final mismatch = report.sadr.mismatch!;
      expect(mismatch.kind, MismatchKind.missingSakin);
      expect(analysis.sadr.words[mismatch.sourceWordIndex], 'الشُّعَرَءُ');
    });

    test('a mark wrong: repaired, surely', () {
      // A sukun on the dal of غادر.
      final typed = sadr.replaceFirst('غَادَرَ', 'غَادْرَ');
      expect(analyzeVerse(typed, ajuz).best, isNull);
      final r = MarkRepairer.find(
        typed,
        ajuz,
        probsOf(45),
        nearest: analyzeVerse(typed, ajuz).breakReport!.meter,
      )!;
      expect(r.sadrWords, [1]);
      expect(r.ajuzWords, isEmpty);
      expect(r.meter.name, 'الكامل');
      expect(r.gain, closeTo(9.20, 0.01));
      expect(r.isConfident, isTrue);
    });

    test('the threshold', () {
      expect(MarkRepair.confidentGain, 4);
    });
  });

  group('the cases of set A', () {
    final marks = (_cases['marks']! as List).cast<Map<String, Object?>>();
    final edits = (_cases['edits']! as List).cast<Map<String, Object?>>();

    test('every verse of set A is sound as it is marked', () {
      for (final v in verses) {
        final best = analyzeVerse(
          v['sadrText']! as String,
          v['ajuzText']! as String,
        ).best;
        expect(best?.meter.name, v['meter'], reason: '${v['source']}');
      }
    });

    test('the cases are what they say: none scans, none lacks a mark', () {
      expect(marks, hasLength(337));
      expect(edits, hasLength(343));
      for (final c in [...marks, ...edits]) {
        final sadr = c['sadr']! as String;
        final ajuz = c['ajuz']! as String;
        expect(analyzeVerse(sadr, ajuz).best, isNull, reason: sadr);
        expect(missingTashkeelWords(sadr), isEmpty, reason: sadr);
        expect(missingTashkeelWords(ajuz), isEmpty, reason: ajuz);
      }
    });

    test('marks of one or two words wrong: repaired, mostly to the meter '
        'of the verse, and what is shown is what scans', () {
      // One case in three: the search is not a quick one.
      final sample = [
        for (final (n, c) in marks.indexed)
          if (n % 3 == 0) c,
      ];
      var found = 0;
      var sameMeter = 0;
      for (final c in sample) {
        final verse = c['verse']! as int;
        final sadr = c['sadr']! as String;
        final ajuz = c['ajuz']! as String;
        final r = MarkRepairer.find(sadr, ajuz, probsOf(verse));
        if (r == null) continue;
        found++;
        if (r.meter.name == verses[verse]['meter']) sameMeter++;
        // Its letters are those typed, in no more than two words changed.
        expect(TashkeelClass.split(r.sadr).base, verses[verse]['sadr']);
        expect(TashkeelClass.split(r.ajuz).base, verses[verse]['ajuz']);
        expect(r.wordsChanged, inInclusiveRange(1, 2));
        // The round trip: adopted, it is sound, in that meter and form,
        // scanned that way, and no word of it lacks a mark.
        final analysis = analyzeVerse(r.sadr, r.ajuz);
        final same = analysis.candidates.firstWhere(
          (x) => identical(x.meter, r.meter),
        );
        expect(identical(same.form, r.form), isTrue, reason: sadr);
        expect(same.sadrReading.symbols, r.sadrSymbols, reason: sadr);
        expect(same.ajuzReading?.symbols ?? '', r.ajuzSymbols, reason: ajuz);
        expect(missingTashkeelWords(r.sadr), isEmpty, reason: r.sadr);
        expect(missingTashkeelWords(r.ajuz), isEmpty, reason: r.ajuz);
      }
      // 96% and 92% over all the cases, at the calibration.
      expect(found / sample.length, greaterThanOrEqualTo(0.93));
      expect(sameMeter / sample.length, greaterThanOrEqualTo(0.88));
    });

    test('a forgotten shadda is repaired, though a shadda added costs more '
        'than a vowel changed', () {
      // يَسْتَخِفُّهُ without its shadda.
      final c = marks.firstWhere(
        (c) => (c['ajuz']! as String).startsWith('يَسْتَخِفُهُ'),
      );
      final verse = c['verse']! as int;
      final r = MarkRepairer.find(
        c['sadr']! as String,
        c['ajuz']! as String,
        probsOf(verse),
      )!;
      // The ف has its shadda again (written before its vowel).
      expect(TashkeelClass.split(r.ajuz).base, startsWith('يستخفه'));
      expect(TashkeelClass.split(r.ajuz).classes[4], TashkeelClass.shaddaDamma);
      expect(r.ajuzWords, [0]);
      expect(r.meter.name, verses[verse]['meter']);
      const s = RepairSettings.standard;
      expect(s.shaddaCost, greaterThan(0));
      expect(s.shaddaCost, lessThan(s.changeCost));
    });

    test('one slip, or one in each half, does not make a verse near no '
        'meter', () {
      double near(Iterable<Map<String, Object?>> cases) {
        var count = 0;
        var total = 0;
        for (final c in cases) {
          total++;
          final report = analyzeVerse(
            c['sadr']! as String,
            c['ajuz']! as String,
          ).breakReport!;
          if (!report.isFar) count++;
        }
        return count / total;
      }

      // Without a diacritizer, by the distance alone (a repair of the
      // marks only takes verses out of "no meter").
      final one = edits.where((c) => c['kind'] != 'edit2');
      final each = edits.where((c) => c['halves'] == 'each');
      final oneHalf = edits.where((c) => c['halves'] == 'one');
      expect(one, hasLength(205));
      expect(near(one), greaterThanOrEqualTo(0.92));
      expect(near(each), greaterThanOrEqualTo(0.82));
      expect(near(oneHalf), greaterThanOrEqualTo(0.85));
    });
  });
}
