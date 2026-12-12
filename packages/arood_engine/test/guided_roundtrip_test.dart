// The round trip of a suggestion: what the guided search shows is what it
// scanned. Each reading it suggests is taken as the user would adopt it and
// analyzed as any marked verse is: no word of it may lack tashkeel, and the
// analysis must find the meter, the form and the scansion of the
// suggestion.
//
// On set A typed without marks (guided_set_a.json), on set A typed the
// casual way (guided_set_a_casual.json: a bare alif for a hamza, ه for a
// final ة, ي for a final ى), and on two verses typed without marks whose
// suggestions were once incomplete (guided_typed.json).
import 'dart:convert';
import 'dart:io';

import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

typedef Typed = ({
  String sadr,
  String ajuz,
  String meter,
  List<List<double>> probs,
});

List<Typed> load(String file) {
  final json =
      jsonDecode(File('test/fixtures/$file').readAsStringSync()) as Map;
  return [
    for (final v in (json['verses'] as List).cast<Map>())
      (
        sadr: v['sadr'] as String,
        ajuz: v['ajuz'] as String,
        meter: v['meter'] as String,
        probs: [
          for (final row in v['probs'] as List)
            [for (final p in row as List) (p as num).toDouble()],
        ],
      ),
  ];
}

/// What fails of the round trip of [m], the first reading of a suggestion
/// when [first]; nothing when it holds.
List<String> roundTrip(GuidedMeter m, {required bool first}) {
  final failures = <String>[];
  final missing =
      missingTashkeelWords(m.sadr).length + missingTashkeelWords(m.ajuz).length;
  if (missing > 0) failures.add('$missing words lack tashkeel');

  final analysis = analyzeVerse(m.sadr, m.ajuz);
  bool same(MeterCandidate c) =>
      identical(c.meter, m.meter) &&
      identical(c.form, m.form) &&
      c.sadrReading.symbols == m.sadrSymbols &&
      (c.ajuzReading?.symbols ?? '') == m.ajuzSymbols;
  if (first) {
    // The reading the user is shown first: the analysis must choose its
    // meter, its form and its scansion.
    final best = analysis.best;
    if (best == null) {
      failures.add('the analysis finds no meter');
    } else if (!same(best)) {
      failures.add(
        'the analysis chooses ${best.meter.name} ${best.form.name} '
        '${best.sadrReading.symbols} ${best.ajuzReading?.symbols}, not '
        '${m.meter.name} ${m.form.name} ${m.sadrSymbols} ${m.ajuzSymbols}',
      );
    }
  } else if (!analysis.candidates.any(same)) {
    // The other reading of a likely answer may fit the first meter better
    // still; its own meter, form and scansion must be among what the
    // analysis finds.
    failures.add('the analysis does not find ${m.meter.name} ${m.form.name}');
  }
  return [for (final f in failures) '$f: ${m.sadr} / ${m.ajuz}'];
}

void main() {
  for (final (name, file) in [
    ('set A, typed without marks', 'guided_set_a.json'),
    ('set A, typed the casual way', 'guided_set_a_casual.json'),
  ]) {
    test('$name: every suggestion is what was scanned', () {
      final verses = load(file);
      expect(verses, hasLength(69));
      final failures = <String>[];
      var suggestions = 0;
      for (final v in verses) {
        final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
        for (final (n, m) in r.shortlist.indexed) {
          suggestions++;
          failures.addAll(roundTrip(m, first: n == 0));
          // Only letters and marks: the words are those that were typed.
          expect(
            TashkeelClass.split(m.sadr).base.split(' '),
            hasLength(v.sadr.split(' ').length),
          );
        }
      }
      expect(suggestions, greaterThan(69));
      expect(failures, isEmpty);
    });
  }

  group('verses whose suggestion was once incomplete', () {
    final verses = load('guided_typed.json');

    test('«قفا نبك»: the ن of نبك has its vowel, and قِفَا نَبْ is فعولن', () {
      final v = verses[0];
      expect(v.sadr, 'قفا نبك من ذكرى حبيب ومنزل');
      final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
      final best = r.best!;
      expect(r.confidence, GuidedConfidence.certain);
      expect(best.meter.name, 'الطويل');
      expect(best.form.name, 'تام');
      // فَعُولُنْ مَفَاعِيلُنْ فَعُولُنْ مَفَاعِلُنْ: the first foot whole,
      // not فَعُولُ with a word that begins on a sakin letter.
      expect(best.sadrSymbols, '//0/0//0/0/0//0/0//0//0');
      final nabki = best.sadr.split(' ')[1];
      expect(TashkeelClass.split(nabki).classes, [
        isNot(TashkeelClass.none),
        TashkeelClass.sukun,
        isNot(TashkeelClass.none),
      ]);
      expect(
        TashkeelClass.split(nabki).classes.first.group,
        TashkeelGroup.moving,
      );
      expect(roundTrip(best, first: true), isEmpty);
    });

    test('«كفكف دموعك»: اصبحت is read with a hamza, and عبلة has no '
        'tanween to make up for it', () {
      final v = verses[1];
      expect(v.ajuz, 'فدموع عبلة اصبحت مستعمرة');
      final r = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs);
      final best = r.best!;
      expect(r.secondPass, isFalse);
      expect(r.confidence, GuidedConfidence.certain);
      expect(best.meter.name, 'الكامل');
      expect(best.ajuz, contains('أَصْبَحَتْ'));
      // لَةَ أَصْبَحَتْ: مُتَفَاعِلُنْ.
      expect(best.ajuzSymbols, '///0//0///0//0/0/0//0');
      final abla = TashkeelClass.split(best.ajuz.split(' ')[1]).classes;
      expect(abla.last.group, TashkeelGroup.moving);
      expect(roundTrip(best, first: true), isEmpty);
    });
  });

  group('what a reading leaves bare', () {
    // Rows that are all but sure of the marks of a marked text, but give
    // no mark where the text has a sukun, as a diacritizer may.
    ({String sadr, String ajuz, List<List<double>> probs}) bareSukuns(
      String sadr,
      String ajuz,
    ) {
      List<double> row(TashkeelClass cls) => [
        for (final c in TashkeelClass.values)
          c == (cls == TashkeelClass.sukun ? TashkeelClass.none : cls)
              ? 0.9999
              : 0.0001 / (TashkeelClass.values.length - 1),
      ];
      final s = TashkeelClass.split(sadr);
      final a = TashkeelClass.split(ajuz);
      return (
        sadr: s.base,
        ajuz: a.base,
        probs: [
          for (final c in s.classes) row(c),
          row(TashkeelClass.none),
          for (final c in a.classes) row(c),
        ],
      );
    }

    test('a sakin consonant has its sukun; a long vowel, a hamzat al-wasl '
        'and the lam before a doubled letter have nothing', () {
      final v = bareSukuns(
        'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ',
        'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ',
      );
      final best = GuidedDiacritizer.analyze(v.sadr, v.ajuz, v.probs).best!;
      // Letter for letter and mark for mark (a shadda is written before
      // its vowel).
      for (final (got, wanted) in [
        (best.sadr, 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ'),
        (best.ajuz, 'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ'),
      ]) {
        expect(TashkeelClass.split(got).base, TashkeelClass.split(wanted).base);
        expect(
          TashkeelClass.split(got).classes,
          TashkeelClass.split(wanted).classes,
        );
      }
      expect(roundTrip(best, first: true), isEmpty);
    });
  });
}
