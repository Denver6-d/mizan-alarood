import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/features/analyzer/result/analysis_runner.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';
import 'package:mizan_alarood/features/analyzer/result/result_models.dart';

import 'helpers.dart';

final _latin = RegExp('[A-Za-z]');

void main() {
  group('a verse that fits', () {
    final view = analyzeToView(qifaSadr, qifaAjuz);

    test('the meter, its form, the عروض and the ضرب', () {
      expect(view.fits, isTrue);
      expect(view.breakInfo, isNull);
      final fit = view.fit!;
      expect(fit.meter, 'الطويل');
      expect(fit.form, 'تام');
      expect(fit.arud, 'مفاعلن (قبض)');
      expect(fit.darb, 'مفاعلن (قبض)');
      expect(fit.isMusarra, isFalse);
      expect(fit.alternatives, isEmpty);
      expect(view.headline, 'الطويل');
      expect(view.sadr, qifaSadr);
      expect(view.ajuz, qifaAjuz);
    });

    test('two halves, each with its words and feet', () {
      expect(view.halves.map((h) => h.title), ['الصدر', 'العجز']);
      final sadr = view.halves[0];
      expect(sadr.words, [
        'قِفَا',
        'نَبْكِ',
        'مِنْ',
        'ذِكْرَى',
        'حَبِيبٍ',
        'وَمَنْزِلِ',
      ]);
      expect(sadr.feet.map((f) => f.name), [
        'فعولن',
        'مفاعيلن',
        'فعولن',
        'مفاعلن',
      ]);
      expect(sadr.feet.map((f) => f.symbols), [
        '//0/0',
        '//0/0/0',
        '//0/0',
        '//0//0',
      ]);
      expect(sadr.feet.map((f) => f.arudiText), [
        'قِفَا نَبْ',
        'كِمِنْ ذِكْرَى',
        'حَبِيبِنْ',
        'وَمَنْزِلِي',
      ]);
      expect(sadr.arudiText, 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبِنْ وَمَنْزِلِي');
      expect(sadr.symbols, '//0/0//0/0/0//0/0//0//0');
      expect(sadr.brokenWords, isEmpty);
    });

    test('a foot knows the words it covers', () {
      expect(view.halves[0].feet.map((f) => f.wordIndexes), [
        {0, 1},
        {1, 2, 3},
        {4},
        {5},
      ]);
    });

    test('a foot with a change is toned, an unchanged one is plain', () {
      expect(view.halves[0].feet.map((f) => f.tone), [
        FootTone.plain,
        FootTone.plain,
        FootTone.plain,
        FootTone.changed,
      ]);
      // دَخُولِ is فعولُ.
      final third = view.halves[1].feet[2];
      expect(third.name, 'فعولُ');
      expect(third.changes, ['قبض']);
      expect(third.tone, FootTone.changed);
      for (final half in view.halves) {
        for (final foot in half.feet) {
          expect(foot.symbols, foot.expectedSymbols);
        }
      }
    });

    test('the قافية', () {
      final qafiya = view.qafiya!;
      expect(qafiya.text, 'حَوْمَلِي');
      expect(qafiya.label, 'لامية مكسورة');
      expect(qafiya.type, 'متدارك');
      expect(qafiya.binding, 'مطلقة');
      expect(qafiya.letters.map((l) => l.role), ['الرويّ', 'الوصل']);
      expect(qafiya.letters.map((l) => l.letter), ['لِ', 'ي']);
      expect(qafiya.alternativeRawi, isNull);
    });

    test('nothing to note', () {
      expect(view.notes, isEmpty);
      expect(view.hasMissingHarakat, isFalse);
    });
  });

  group('a verse that breaks', () {
    final view = analyzeToView(brokenSadr, qifaAjuz);

    test('no meter, but the nearest one', () {
      expect(view.fits, isFalse);
      expect(view.fit, isNull);
      expect(view.breakInfo!.nearest, 'الطويل (تام)');
      expect(view.headline, 'مكسور');
    });

    test('the break is told in plain words', () {
      final mismatch = view.breakInfo!.mismatches.single;
      expect(mismatch.halfTitle, 'الصدر');
      expect(mismatch.word, 'حَبِبٍ');
      expect(mismatch.kind, 'ساكن ناقص');
      expect(mismatch.footName, 'فعولن');
      expect(mismatch.expectedSymbols, '//0/0');
      expect(mismatch.actualSymbols, '///0');
      expect(mismatch.sentence, 'في الصدر، عند «حَبِبٍ»: ساكن ناقص.');
      expect(mismatch.sentence, isNot(matches(_latin)));
    });

    test('the broken word and the broken foot are marked', () {
      final sadr = view.halves[0];
      expect(sadr.brokenWords, {4});
      expect(sadr.words[4], 'حَبِبٍ');
      expect(sadr.feet.map((f) => f.tone), [
        FootTone.plain,
        FootTone.plain,
        FootTone.broken,
        FootTone.changed,
      ]);
      final broken = sadr.feet[2];
      expect(broken.arudiText, 'حَبِبِنْ');
      expect(broken.symbols, '///0');
      expect(broken.expectedSymbols, '//0/0');
      expect(broken.wordIndexes, {4});
    });

    test('the sound half is scanned as usual', () {
      final ajuz = view.halves[1];
      expect(ajuz.brokenWords, isEmpty);
      expect(ajuz.feet.every((f) => f.tone != FootTone.broken), isTrue);
      expect(ajuz.feet.map((f) => f.name), [
        'فعولن',
        'مفاعيلن',
        'فعولُ',
        'مفاعلن',
      ]);
    });

    test('the قافية is still read', () {
      expect(view.qafiya!.label, 'لامية مكسورة');
    });
  });

  test('a verse with تصريع says so', () {
    final view = analyzeToView(
      'بَانَتْ سُعَادُ فَقَلْبِي الْيَوْمَ مَتْبُولُ',
      'مُتَيَّمٌ إِثْرَهَا لَمْ يُفْدَ مَكْبُولُ',
    );
    expect(view.fit!.meter, 'البسيط');
    expect(view.fit!.isMusarra, isTrue);
    expect(view.fit!.arud, 'فعْلن (قطع)');
    expect(view.fit!.darb, 'فعْلن (قطع)');
    expect(analyzeToView(qifaSadr, qifaAjuz).fit!.isMusarra, isFalse);
  });

  test('the other meters a verse fits are listed', () {
    final view = analyzeToView(
      'دَارٌ لِسَلْمَى إِذْ سُلَيْمَى جَارَةٌ',
      'قَفْرٌ تُرَى آيَاتُهَا مِثْلَ الزُّبُرْ',
    );
    expect(view.fit!.meter, 'الرجز');
    expect(view.fit!.alternatives, ['الكامل تام']);
  });

  group('notes become sentences', () {
    test('a reading other than the default is said', () {
      final view = analyzeToView(
        'أَنَا صَخْرَةُ الْوَادِي إِذَا مَا زُوحِمَتْ',
        'وَإِذَا نَطَقْتُ فَإِنَّنِي الْجَوْزَاءُ',
      );
      expect(view.fit!.meter, 'الكامل');
      expect(view.notes.first, startsWith('قُرئ الصدر'));
      // The scansion is that of the reading that fits.
      expect(view.halves[0].arudiText, startsWith('أَنَ صَخْرَتُ'));
    });

    test('a tanween at the end of the verse', () {
      final view = analyzeToView('هَذَا كِتَابٌ', 'كِتَابٌ جَدِيدٌ');
      expect(
        view.notes,
        contains(
          'في «جَدِيدٌ»: التنوين في آخر البيت لا يُنطق نوناً، فأُشبعت الحركة قبله.',
        ),
      );
      expect(view.hasMissingHarakat, isFalse);
    });

    test('letters with no haraka raise the banner', () {
      final view = analyzeToView('قفا نَبْكِ', qifaAjuz);
      expect(view.hasMissingHarakat, isTrue);
      expect(view.notes, contains('في «قفا»: حرف بلا حركة، فعُدّ ساكناً.'));
      expect(analyzeToView('حَقّ قَوْمِي', qifaAjuz).hasMissingHarakat, isTrue);
    });

    test('a rawi that is not settled', () {
      final view = analyzeToView('يَا عَيْنِي', 'يَا قَلْبِي');
      expect(view.qafiya!.letters.first.letter, 'بِ');
      expect(view.qafiya!.alternativeRawi, 'ي');
      expect(
        view.notes.last,
        startsWith('في «قَلْبِي»: حرف المدّ الأخير ضمير'),
      );
    });

    test('every kind of note has an Arabic sentence, with the word in it', () {
      const word = 'كَلِمَة';
      for (final rule in engine.AmbiguityRule.values) {
        final sentence = ResultMapper.writingNote(rule, word);
        expect(sentence, contains(word), reason: rule.name);
        expect(sentence, isNot(matches(_latin)), reason: rule.name);
        expect(sentence, isNot(contains(rule.name)));
      }
      for (final kind in engine.QafiyaNoteKind.values) {
        final sentence = ResultMapper.qafiyaNote(kind, word);
        expect(sentence, isNot(matches(_latin)), reason: kind.name);
        expect(sentence, isNot(contains(kind.name)));
        expect(sentence.length, greaterThan(20));
      }
    });

    test('no sentence of a real analysis shows a Latin letter', () {
      for (final view in [
        analyzeToView('قفا نبك من ذكرى', 'بسقط اللوى'),
        analyzeToView('هَذَا وَلَهُ قُلْ الْحَقَّ', 'كِتَابٌ جَدِيدٌ'),
      ]) {
        expect(view.notes, isNotEmpty);
        for (final note in view.notes) {
          expect(note, isNot(matches(_latin)));
        }
        for (final mismatch in view.breakInfo?.mismatches ?? const []) {
          expect(mismatch.sentence, isNot(matches(_latin)));
        }
      }
    });
  });

  test('an empty verse maps to an empty result', () {
    final view = analyzeToView('', '');
    expect(view.fits, isFalse);
    expect(view.breakInfo, isNull);
    expect(view.qafiya, isNull);
    expect(view.halves.single.feet, isEmpty);
  });

  test(
    'the analysis gives the same result from a background isolate',
    () async {
      final here = analyzeToView(brokenSadr, qifaAjuz);
      final there = await analyzeInBackground(brokenSadr, qifaAjuz);
      expect(there.headline, here.headline);
      expect(
        there.breakInfo!.mismatches.single.sentence,
        here.breakInfo!.mismatches.single.sentence,
      );
      expect(
        there.halves[0].feet.map((f) => f.tone),
        here.halves[0].feet.map((f) => f.tone),
      );
      expect(there.qafiya!.label, here.qafiya!.label);

      final fits = await analyzeInBackground(qifaSadr, qifaAjuz);
      expect(fits.fit!.meter, 'الطويل');
      expect(fits.halves[1].feet[2].changes, ['قبض']);
    },
  );
}
