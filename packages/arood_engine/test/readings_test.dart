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

  // Seven pronoun has, each between two moving letters: 2^7 = 128 readings.
  const seven = 'لَهُ لَهُ لَهُ لَهُ لَهُ لَهُ لَهُ مَالٌ';

  group('readingCount', () {
    test('is 1 when there is no optional letter', () {
      expect(sadr('قِفَا نَبْكِ').readingCount, 1);
      expect(sadr('عَلَيْهِمْ دَارَتْ').readingCount, 1);
      expect(sadr('').readingCount, 1);
    });

    test('is 2 to the power of the number of optional letters', () {
      expect(sadr('لَهُ مَالٌ').readingCount, 2);
      expect(sadr('عَلَيْهِمُ دَارَتْ').readingCount, 2);
      expect(sadr('أَنَا لَهُ عَلَيْهِمُ دَلِيلٌ').readingCount, 8);
      expect(sadr(seven).readingCount, 128);
    });

    test('equals the number of readings when the cap allows them all', () {
      for (final text in [
        'قِفَا نَبْكِ',
        'لَهُ مَالٌ',
        'أَنَا لَهُ عَلَيْهِمُ دَلِيلٌ',
        seven,
      ]) {
        final result = sadr(text);
        expect(
          result.readings(max: 1000),
          hasLength(result.readingCount),
          reason: text,
        );
      }
    });
  });

  group('the readings cap', () {
    test('the half really has 7 optional letters', () {
      expect(sadr(seven).units.where((u) => u.isOptional), hasLength(7));
    });

    test('by default only the first 64 are returned', () {
      final result = sadr(seven);
      final readings = result.readings();
      expect(readings, hasLength(64));
      expect(readings.first.aroodiText, result.aroodiText);
      expect(readings.map((r) => r.aroodiText).toSet(), hasLength(64));
      // The count still tells how many there are in all.
      expect(result.readingCount, 128);
    });

    test('a smaller cap returns that many, default first', () {
      expect(readingsOf(sadr(seven), max: 3), [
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
      expect(sadr(seven).readings(max: 1), hasLength(1));
    });

    test('a cap that is large enough returns all 128, each once', () {
      for (final max in [128, 129, 1000]) {
        final readings = sadr(seven).readings(max: max);
        expect(readings, hasLength(128));
        expect(readings.map((r) => r.aroodiText).toSet(), hasLength(128));
      }
    });

    test('a cap below one is rejected', () {
      expect(() => sadr(seven).readings(max: 0), throwsArgumentError);
    });
  });

  group('readings() is side-effect free', () {
    test('it adds no note, however small the cap', () {
      final result = sadr(seven);
      expect(result.ambiguities, isEmpty);
      result.readings();
      result.readings(max: 1);
      result.readings(max: 1000);
      expect(result.ambiguities, isEmpty);
    });

    test('it leaves the notes the half already has untouched', () {
      // وَلَهُ raises a note of its own and has an optional letter.
      final result = sadr('وَلَهُ مَالٌ وَلَهُ دَارٌ وَلَهُ عِلْمٌ');
      final notesBefore = List.of(result.ambiguities);
      expect(rulesOf(result), List.filled(3, AmbiguityRule.haDamir));

      result.readings(max: 2);
      result.readings();

      expect(result.ambiguities, hasLength(3));
      for (var i = 0; i < 3; i++) {
        expect(identical(result.ambiguities[i], notesBefore[i]), isTrue);
      }
    });

    test('it leaves units, text, symbols and count untouched', () {
      final result = sadr(seven);
      final unitsBefore = List.of(result.units);
      final textBefore = result.aroodiText;
      final symbolsBefore = result.symbols;
      final defaultBefore = result.defaultReading;

      result.readings();
      result.readings(max: 3);

      expect(result.units, hasLength(unitsBefore.length));
      for (var i = 0; i < unitsBefore.length; i++) {
        expect(identical(result.units[i], unitsBefore[i]), isTrue);
      }
      expect(result.aroodiText, textBefore);
      expect(result.symbols, symbolsBefore);
      expect(identical(result.defaultReading, defaultBefore), isTrue);
      expect(result.readingCount, 128);
    });

    test('calling it twice gives the same readings', () {
      final result = sadr('أَنَا لَهُ عَلَيْهِمُ دَلِيلٌ');
      expect(readingsOf(result), readingsOf(result));
    });

    test('the returned list belongs to the caller', () {
      final result = sadr('لَهُ مَالٌ');
      result.readings().clear();
      expect(result.readings(), hasLength(2));
    });

    test('the half cannot be modified from outside', () {
      final result = sadr('وَلَهُ مَالٌ');
      final note = result.ambiguities.single;
      expect(() => result.ambiguities.add(note), throwsUnsupportedError);
      expect(() => result.ambiguities.clear(), throwsUnsupportedError);
      expect(() => result.units.removeLast(), throwsUnsupportedError);
      expect(() => result.words.clear(), throwsUnsupportedError);
      expect(
        () => result.readings().first.units.removeLast(),
        throwsUnsupportedError,
      );
    });
  });
}
