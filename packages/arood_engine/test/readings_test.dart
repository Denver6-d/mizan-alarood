// Optional letters and the readings they give. Every expected reading is
// worked out by hand: the default reading first, then the others in the
// documented order (the earliest optional letter changes fastest).
import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('mim al-jam', () {
    test('written with damma before a moving letter: 2 readings', () {
      final result = sadr('عَلَيْهِمُ دَارَتْ');
      expect(readingsOf(result), [
        ('عَلَيْهِمُ دَارَتْ', '//0///0/0'),
        ('عَلَيْهِمُو دَارَتْ', '//0//0/0/0'),
      ]);
      expect(result.ambiguities, isEmpty);
    });

    test('written with sukun: 1 reading', () {
      final result = sadr('عَلَيْهِمْ دَارَتْ');
      expect(readingsOf(result), [('عَلَيْهِمْ دَارَتْ', '//0/0/0/0')]);
      expect(result.ambiguities, isEmpty);
    });

    test('written with damma before a sakin letter: 1 reading', () {
      expect(readingsOf(sadr('هُمُ الْقَوْمُ')), [
        ('هُمُ لْقَوْمُو', '//0/0/0'),
      ]);
    });
  });

  group('the pronoun ha', () {
    test('لَهُ before a moving letter: 2 readings', () {
      final result = sadr('لَهُ مَالٌ');
      expect(readingsOf(result), [
        ('لَهُو مَالُنْ', '//0/0/0'),
        ('لَهُ مَالُنْ', '///0/0'),
      ]);
      expect(result.ambiguities, isEmpty);
    });

    test('بِهِ before a moving letter: 2 readings', () {
      expect(readingsOf(sadr('مَنْ بِهِ صَمَمُ')), [
        ('مَنْ بِهِي صَمَمُو', '/0//0///0'),
        ('مَنْ بِهِ صَمَمُو', '/0/////0'),
      ]);
    });

    test('بِهِ before a sakin letter: no ishba, 1 reading', () {
      final result = sadr('بِهِ الْقَوْمُ');
      expect(readingsOf(result), [('بِهِ لْقَوْمُو', '//0/0/0')]);
      expect(result.units.map((u) => u.letter).join(), 'بهلقومو');
      expect(result.ambiguities, isEmpty);
    });

    test('a root ha: 1 reading', () {
      expect(readingsOf(sadr('شَبَهُ أَبِيهِ')), [
        ('شَبَهُ أَبِيهِي', '/////0/0'),
      ]);
    });
  });

  group('أنا', () {
    test('before a moving letter: 2 readings', () {
      final result = sadr('أَنَا رَجُلٌ');
      expect(readingsOf(result), [
        ('أَنَا رَجُلُنْ', '//0///0'),
        ('أَنَ رَجُلُنْ', '/////0'),
      ]);
      expect(result.ambiguities, isEmpty);
    });

    test('before a sakin letter: 1 reading', () {
      final result = sadr('أَنَا الَّذِي');
      expect(readingsOf(result), [('أَنَ لْلَذِي', '//0//0')]);
      expect(result.ambiguities, isEmpty);
    });
  });

  group('readings', () {
    test('a half with no optional letter has one reading', () {
      final result = sadr('قِفَا نَبْكِ');
      expect(readingsOf(result), [('قِفَا نَبْكِي', '//0/0/0')]);
      expect(result.readings().single.units, result.units);
    });

    test('the default reading comes first and equals text and symbols', () {
      for (final text in ['لَهُ مَالٌ', 'عَلَيْهِمُ دَارَتْ', 'أَنَا رَجُلٌ']) {
        final result = sadr(text);
        final first = result.readings().first;
        expect(first.aroodiText, result.aroodiText, reason: text);
        expect(first.symbols, result.symbols, reason: text);
        expect(first.units, result.defaultReading.units, reason: text);
      }
    });

    test('every combination of three optional letters', () {
      final result = sadr('أَنَا لَهُ عَلَيْهِمُ دَلِيلٌ');
      expect(readingsOf(result), [
        ('أَنَا لَهُو عَلَيْهِمُ دَلِيلُنْ', '//0//0//0////0/0'),
        ('أَنَ لَهُو عَلَيْهِمُ دَلِيلُنْ', '////0//0////0/0'),
        ('أَنَا لَهُ عَلَيْهِمُ دَلِيلُنْ', '//0////0////0/0'),
        ('أَنَ لَهُ عَلَيْهِمُ دَلِيلُنْ', '//////0////0/0'),
        ('أَنَا لَهُو عَلَيْهِمُو دَلِيلُنْ', '//0//0//0//0//0/0'),
        ('أَنَ لَهُو عَلَيْهِمُو دَلِيلُنْ', '////0//0//0//0/0'),
        ('أَنَا لَهُ عَلَيْهِمُو دَلِيلُنْ', '//0////0//0//0/0'),
        ('أَنَ لَهُ عَلَيْهِمُو دَلِيلُنْ', '//////0//0//0/0'),
      ]);
      expect(result.ambiguities, isEmpty);
    });

    test('no reading appears twice', () {
      final readings = readingsOf(sadr('أَنَا لَهُ عَلَيْهِمُ دَلِيلٌ'));
      expect(readings.toSet(), hasLength(readings.length));
      expect(readings.map((r) => r.$2).toSet(), hasLength(readings.length));
    });

    test('each reading keeps only pronounced letters', () {
      final result = sadr('لَهُ مَالٌ');
      final short = result.readings()[1];
      expect(short.units.map((u) => u.letter).join(), 'لهمالن');
      expect(short.symbols, hasLength(short.units.length));
      expect(short.units.where((u) => u.isOptional), isEmpty);
    });
  });

  group('the readings cap', () {
    // Seven pronoun has, each between two moving letters: 2^7 = 128 readings.
    const seven = 'لَهُ لَهُ لَهُ لَهُ لَهُ لَهُ لَهُ مَالٌ';
    const tooMany = AmbiguityRule.tooManyReadings;

    test('the half really has 7 optional letters', () {
      final result = sadr(seven);
      expect(result.units.where((u) => u.isOptional), hasLength(7));
      expect(result.ambiguities, isEmpty);
    });

    test('by default only the first 64 are returned, with a note', () {
      final result = sadr(seven);
      final readings = result.readings();
      expect(readings, hasLength(64));
      expect(readings.first.aroodiText, result.aroodiText);
      expect(readings.map((r) => r.aroodiText).toSet(), hasLength(64));
      expect(rulesOf(result), [tooMany]);
      expect(result.ambiguities.single.wordIndex, -1);
      expect(result.ambiguities.single.defaultApplied, contains('64'));
    });

    test('a smaller cap returns that many, with a note', () {
      final result = sadr(seven);
      expect(readingsOf(result, max: 3), [
        (
          'لَهُو لَهُو لَهُو لَهُو لَهُو لَهُو لَهُو مَالُنْ',
          '//0//0//0//0//0//0//0/0/0',
        ),
        (
          'لَهُ لَهُو لَهُو لَهُو لَهُو لَهُو لَهُو مَالُنْ',
          '////0//0//0//0//0//0/0/0',
        ),
        (
          'لَهُو لَهُ لَهُو لَهُو لَهُو لَهُو لَهُو مَالُنْ',
          '//0////0//0//0//0//0/0/0',
        ),
      ]);
      expect(rulesOf(result), [tooMany]);
    });

    test('a cap that is large enough returns all 128, with no note', () {
      final result = sadr(seven);
      final readings = result.readings(max: 128);
      expect(readings, hasLength(128));
      expect(readings.map((r) => r.aroodiText).toSet(), hasLength(128));
      expect(result.ambiguities, isEmpty);
    });

    test('a count exactly at the cap raises no note', () {
      final result = sadr('أَنَا لَهُ عَلَيْهِمُ دَلِيلٌ');
      expect(result.readings(max: 8), hasLength(8));
      expect(result.ambiguities, isEmpty);
    });

    test('the note is added once, however often readings is called', () {
      final result = sadr(seven);
      result.readings();
      result.readings(max: 2);
      expect(rulesOf(result), [tooMany]);
    });

    test('a cap below one is rejected', () {
      expect(() => sadr(seven).readings(max: 0), throwsArgumentError);
    });
  });
}
