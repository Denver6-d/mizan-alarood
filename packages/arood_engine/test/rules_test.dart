// One group per writing rule. Every expectation is worked out by hand from
// the rule, written the way the engine renders it: a haraka on a moving
// letter, a sukun on a sakin consonant, nothing on a long vowel.
import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'support.dart';

const tanweenEnd = AmbiguityRule.tanweenAtVerseEnd;

void main() {
  group('rule 1: letters and marks', () {
    test('hamza on any seat is a consonant', () {
      check('سَأَلَ', 'سَأَلَا', '///0');
      check('بِئْسَ', 'بِئْسَا', '/0/0');
      check('سُؤَالُ', 'سُؤَالُو', '//0/0');
      check('مَاءُ', 'مَاءُو', '/0/0');

      final units = sadr('بِئْسَ').units;
      expect(units[1].letter, 'ئ');
      expect(units[1].isMoving, isFalse);
      expect(sadr('سَأَلَ').units[1].letter, 'أ');
      expect(sadr('مَاءُ').units[2].letter, 'ء');
    });

    test('alif wasla is hamzat al-wasl', () {
      check('$alifWaslaلْحَمْدُ', 'أَلْحَمْدُو', '/0/0/0');
      check('بِسْمِ $alifWaslaللَّهِ', 'بِسْمِ لْلَاهِي', '/0/0/0/0');
    });

    test('dagger alif is a long alif', () {
      check('هَ$daggerAlifذَا', 'هَاذَا', '/0/0');
      check('الرَّحْمَ$daggerAlifنُ', 'أَرْرَحْمَانُو', '/0/0/0/0');

      final units = sadr('هَ$daggerAlifذَا').units;
      expect(units[1].letter, 'ا');
      expect(units[1].isMoving, isFalse);
      expect(units[1].isLongVowel, isTrue);
    });

    test('tatweel does not change the reading', () {
      check('كَ$tatweelتَبَ', 'كَتَبَا', '///0');
    });

    test('punctuation only separates words', () {
      check('قَالَ: نَعَمْ!', 'قَالَ نَعَمْ', '/0///0');
    });

    test('an unsupported character is reported, not swallowed', () {
      final result = sadr('قَالَ x نَعَمْ');
      expectWriting(result, 'قَالَ نَعَمْ', '/0///0');
      expect(rulesOf(result), [AmbiguityRule.unsupportedCharacter]);
      expect(result.ambiguities.single.word, 'x');
    });
  });

  group('rule 2: alif madda', () {
    test('at the start of a word', () {
      check('آمَنَ', 'ءَامَنَا', '/0//0');

      final units = sadr('آمَنَ').units;
      expect(units[0].letter, 'ء');
      expect(units[0].haraka, Haraka.fatha);
      expect(units[1].letter, 'ا');
      expect(units[1].isMoving, isFalse);
    });

    test('inside a word', () {
      check('الْقُرْآنُ', 'أَلْقُرْءَانُو', '/0/0/0/0');
    });

    test('after the article', () {
      check('قَرَأَ الْآيَةَ', 'قَرَأَ لْءَايَتَا', '///0/0//0');
    });
  });

  group('rule 3: shadda', () {
    test('is a sakin letter followed by the same letter moving', () {
      check('مَدَّ', 'مَدْدَا', '/0/0');
      check('عَلَّمَ', 'عَلْلَمَا', '/0//0');

      final units = sadr('مَدَّ').units;
      expect(units[1].letter, 'د');
      expect(units[1].isMoving, isFalse);
      expect(units[2].letter, 'د');
      expect(units[2].haraka, Haraka.fatha);
    });

    test('with tanween', () {
      check('حَقٌّ وَاضِحٌ', 'حَقْقُنْ وَاضِحُنْ', '/0/0/0//0');
    });

    test('with a sukun at the end of the second half is one sakin letter', () {
      checkAjuz('اسْتَمَرّْ', 'إِسْتَمَرْ', '/0//0');
      checkAjuz('حَتَّى اسْتَمَرّْ', 'حَتْتَ سْتَمَرْ', '/0/0//0');

      final units = ajuz('اسْتَمَرّْ').units;
      expect(units.map((u) => u.letter).join(), 'إستمر');
      expect(units.last.isMoving, isFalse);
    });

    test('with no mark at the end of the second half is one sakin letter', () {
      checkAjuz('اسْتَمَرّ', 'إِسْتَمَرْ', '/0//0');
      checkAjuz('حَقّ', 'حَقْ', '/0');
    });

    test('with a sukun at the end of the first half is one sakin letter', () {
      check('اسْتَمَرّْ', 'إِسْتَمَرْ', '/0//0');
      check('حَتَّى اسْتَمَرّْ', 'حَتْتَ سْتَمَرْ', '/0/0//0');

      final units = sadr('اسْتَمَرّْ').units;
      expect(units.map((u) => u.letter).join(), 'إستمر');
      expect(units.last.isMoving, isFalse);
    });

    test('with no mark at the end of the first half is one sakin letter', () {
      check('اسْتَمَرّ', 'إِسْتَمَرْ', '/0//0');
      check('حَقّ', 'حَقْ', '/0');
    });

    test('with a vowel at the end of a half is still doubled, with ishba', () {
      check('اسْتَمَرَّ', 'إِسْتَمَرْرَا', '/0//0/0');
      checkAjuz('اسْتَمَرَّ', 'إِسْتَمَرْرَا', '/0//0/0');
      check('الْحَقُّ', 'أَلْحَقْقُو', '/0/0/0');
      checkAjuz('الْحَقِّ', 'أَلْحَقْقِي', '/0/0/0');
    });

    test('with no vowel inside a half stays two letters, with a note', () {
      const doubled = AmbiguityRule.shaddaWithoutHaraka;
      for (final position in HalfPosition.values) {
        // ح ق ق | ق و م ي
        check(
          'حَقّ قَوْمِي',
          'حَقْقْ قَوْمِي',
          '/00/0/0',
          notes: [doubled],
          position: position,
        );
        // إ س ت م ر ر | ق و م ي
        check(
          'اسْتَمَرّْ قَوْمِي',
          'إِسْتَمَرْرْ قَوْمِي',
          '/0//00/0/0',
          notes: [doubled],
          position: position,
        );
      }
      expect(
        sadr('حَقّ قَوْمِي').ambiguities.single.word,
        normalizeArabic('حَقّ'),
      );
    });

    test('with no vowel before a sakin letter takes the kasra of rule 12', () {
      // ح ق ق | ر ر ج ل ي
      check(
        'حَقّ الرَّجُلِ',
        'حَقْقِ رْرَجُلِي',
        '/0/0///0',
        notes: [AmbiguityRule.sakinsMeeting],
      );
    });
  });

  group('rule 4: tanween', () {
    test('is a haraka followed by a sakin nun', () {
      final result = sadr('كِتَابٌ جَدِيدٌ');
      expectWriting(result, 'كِتَابُنْ جَدِيدُنْ', '//0/0//0/0');
      expect(result.units[4].letter, 'ن');
      expect(result.units[4].isMoving, isFalse);
      expect(result.units[4].sourceWordIndex, 0);
    });

    test('the alif written after fathatan is dropped', () {
      check('كِتَابًا جَدِيدًا', 'كِتَابَنْ جَدِيدَنْ', '//0/0//0/0');
    });

    test('the alif carrying fathatan is dropped', () {
      check('كِتَاباً جَدِيداً', 'كِتَابَنْ جَدِيدَنْ', '//0/0//0/0');
    });

    test('fathatan on a hamza has no alif to drop', () {
      check('مَاءً بَارِدًا', 'مَاءَنْ بَارِدَنْ', '/0/0/0//0');
    });

    test('the alif maqsura after fathatan is dropped', () {
      check('هُدًى لِلنَّاسِ', 'هُدَنْ لِنْنَاسِي', '//0/0/0/0');
      check('فَتًى', 'فَتَنْ', '//0');
      check('فَتىً', 'فَتَنْ', '//0');
    });

    test('ta marbuta with tanween is a ta', () {
      check('مَدِينَةٌ كَبِيرَةٌ', 'مَدِينَتُنْ كَبِيرَتُنْ', '//0//0//0//0');
      check('مَدِينَةً كَبِيرَةً', 'مَدِينَتَنْ كَبِيرَتَنْ', '//0//0//0//0');
      check('مَدِينَةٍ كَبِيرَةٍ', 'مَدِينَتِنْ كَبِيرَتِنْ', '//0//0//0//0');
    });

    test('before hamzat al-wasl the nun takes a kasra', () {
      final result = sadr('رَجُلٌ الْكَرِيمُ');
      expectWriting(result, 'رَجُلُنِ لْكَرِيمُو', '////0//0/0');
      expect(result.units[3].letter, 'ن');
      expect(result.units[3].haraka, Haraka.kasra);
      expect(result.ambiguities, isEmpty);
    });

    test('at the end of the first half: the nun stays, sakin, no note', () {
      final result = sadr('كِتَابٌ جَدِيدٌ');
      expect(result.units.last.letter, 'ن');
      expect(result.units.last.isMoving, isFalse);
      expect(result.units.last.isOptional, isFalse);
      expect(result.units.last.sourceWordIndex, 1);
      expect(result.ambiguities, isEmpty);

      // The two cases named in the rule.
      check('سُلَيْمَى جَارَةٌ', 'سُلَيْمَى جَارَتُنْ', '//0/0/0//0');
      check('بْنُ مُرٍّ', 'بْنُ مُرْرِنْ', '0//0/0');
    });

    test('at the end of the second half: no nun, ishba, and a note', () {
      checkAjuz(
        'كِتَابٌ جَدِيدٌ',
        'كِتَابُنْ جَدِيدُو',
        '//0/0//0/0',
        notes: [tanweenEnd],
      );
      checkAjuz(
        'كِتَابًا جَدِيدًا',
        'كِتَابَنْ جَدِيدَا',
        '//0/0//0/0',
        notes: [tanweenEnd],
      );
      checkAjuz(
        'كِتَابٍ جَدِيدٍ',
        'كِتَابِنْ جَدِيدِي',
        '//0/0//0/0',
        notes: [tanweenEnd],
      );
      checkAjuz(
        'مَدِينَةٌ كَبِيرَةٌ',
        'مَدِينَتُنْ كَبِيرَتُو',
        '//0//0//0//0',
        notes: [tanweenEnd],
      );
      checkAjuz('فَتًى', 'فَتَا', '//0', notes: [tanweenEnd]);
      checkAjuz(
        'سُلَيْمَى جَارَةٌ',
        'سُلَيْمَى جَارَتُو',
        '//0/0/0//0',
        notes: [tanweenEnd],
      );
      checkAjuz('مُرٍّ', 'مُرْرِي', '/0/0', notes: [tanweenEnd]);

      final result = ajuz('كِتَابٌ جَدِيدٌ');
      expect(result.units.last.letter, 'و');
      expect(rulesOf(result), [tanweenEnd]);
      expect(result.ambiguities.single.word, 'جَدِيدٌ');
      expect(result.ambiguities.single.wordIndex, 1);
      expect(result.ambiguities.single.defaultApplied, isNotEmpty);
    });
  });

  group('rule 5: hamzat al-wasl', () {
    test('is dropped in the middle of speech', () {
      check('قَالَ اسْمَعْ', 'قَالَ سْمَعْ', '/0/0/0');
    });

    test('is pronounced at the start of the first half', () {
      check('اسْمَعْ قَوْلِي', 'إِسْمَعْ قَوْلِي', '/0/0/0/0');
    });

    test('is pronounced at the start of the second half, with no note', () {
      checkAjuz('اسْمَعْ قَوْلِي', 'إِسْمَعْ قَوْلِي', '/0/0/0/0');
      checkAjuz('الْقَمَرُ', 'أَلْقَمَرُو', '/0///0');
      checkAjuz('اكْتُبْ', 'أُكْتُبْ', '/0/0');

      final first = ajuz('اسْمَعْ قَوْلِي').units.first;
      expect(first.letter, 'إ');
      expect(first.haraka, Haraka.kasra);
      expect(first.isOptional, isFalse);
    });

    test('is still dropped inside the second half', () {
      checkAjuz('قَالَ اسْمَعْ', 'قَالَ سْمَعْ', '/0/0/0');
    });

    test('raises no note in a second half that starts otherwise', () {
      expect(ajuz('قَالَ اسْمَعْ').ambiguities, isEmpty);
    });

    test('takes fatha in the article', () {
      check('الْقَمَرُ', 'أَلْقَمَرُو', '/0///0');
    });

    test('takes the vowel of the third letter in verbs', () {
      check('اكْتُبْ', 'أُكْتُبْ', '/0/0');
      check('انْطَلَقَ', 'إِنْطَلَقَا', '/0///0');
    });

    test('takes kasra in the nouns that begin with it', () {
      check('ابْنُ', 'إِبْنُو', '/0/0');
      check('اسْمُ', 'إِسْمُو', '/0/0');
      check('امْرُؤُ الْقَيْسِ', 'إِمْرُؤُ لْقَيْسِي', '/0//0/0/0');
    });

    test('takes the vowel written on it', () {
      check('اُدْخُلْ', 'أُدْخُلْ', '/0/0');
    });

    test('is dropped after an attached particle', () {
      check('وَاسْتَغْفَرَ', 'وَسْتَغْفَرَا', '/0/0//0');
      check('فَانْظُرْ', 'فَنْظُرْ', '/0/0');
      check('بِاسْمِ', 'بِسْمِي', '/0/0');
      check('لِابْنِهِ', 'لِبْنِهِي', '/0//0');
    });

    test('is dropped inside a word after the article', () {
      check('الِاسْمُ', 'أَلِسْمُو', '//0/0');
    });

    test('a long alif after the same letters is kept', () {
      check('وَادِي', 'وَادِي', '/0/0');
      check('بَابُ', 'بَابُو', '/0/0');
      check('كَانَ', 'كَانَا', '/0/0');
      check('وَالِدُ', 'وَالِدُو', '/0//0');
    });

    test('a long alif before a doubled letter is kept', () {
      check(
        'كَافَّةَ النَّاسِ',
        'كَافْفَتَ نْنَاسِي',
        '/00//0/0/0',
        notes: [AmbiguityRule.sakinsInsideWord],
      );
    });

    test('alif before an assimilated ta is read as wasl, with a note', () {
      check(
        'وَاتَّقُوا',
        'وَتْتَقُو',
        '/0//0',
        notes: [AmbiguityRule.waslOrLongVowel],
      );
    });
  });

  group('a word-initial alif written with a vowel, before a sakin letter', () {
    const hamza = [AmbiguityRule.alifAsHamza];

    test("is a hamzat al-qat' typed without its hamza", () {
      check('قَالَ اَصْبَحَ', 'قَالَ أَصْبَحَا', '/0//0//0', notes: hamza);
      check('قَالَ اَنْتَ', 'قَالَ أَنْتَا', '/0//0/0', notes: hamza);
      check('قَالَ اَكْرَمَ', 'قَالَ أَكْرَمَا', '/0//0//0', notes: hamza);
      check('قَالَ اِنْ', 'قَالَ إِنْ', '/0//0', notes: hamza);
      check('قَالَ اُمِّي', 'قَالَ أُمْمِي', '/0//0/0', notes: hamza);
      check('قَالَ اِلَّا', 'قَالَ إِلْلَا', '/0//0/0', notes: hamza);
      check('قَالَ اَسْمَاءُ', 'قَالَ أَسْمَاءُو', '/0//0/0/0', notes: hamza);
      check('قَالَ اُسْتَاذُ', 'قَالَ أُسْتَاذُو', '/0//0/0/0', notes: hamza);
    });

    test('the article, and the nouns and verbs of the wasl, stay as they '
        'were: dropped in the middle of speech', () {
      check('قَالَ اَلْقَمَرُ', 'قَالَ لْقَمَرُو', '/0/0///0');
      check('قَالَ اَلَّذِي', 'قَالَ لْلَذِي', '/0/0//0');
      check('قَالَ اِسْمُ', 'قَالَ سْمُو', '/0/0/0');
      check('قَالَ اِبْنُ', 'قَالَ بْنُو', '/0/0/0');
      check('قَالَ اِنْطَلَقَ', 'قَالَ نْطَلَقَا', '/0/0///0');
      check('قَالَ اِجْتَمَعَ', 'قَالَ جْتَمَعَا', '/0/0///0');
      check('قَالَ اِحْمَرَّ', 'قَالَ حْمَرْرَا', '/0/0/0/0');
      check('قَالَ اِتَّقَى', 'قَالَ تْتَقَى', '/0/0//0');
      check('قَالَ اِسْتَغْفَرَ', 'قَالَ سْتَغْفَرَا', '/0/0/0//0');
      check('قَالَ اُسْتُخْرِجَ', 'قَالَ سْتُخْرِجَا', '/0/0/0//0');
      check('قَالَ اِنْطِلَاقُ', 'قَالَ نْطِلَاقُو', '/0/0//0/0');
      check('قَالَ اِذْهَبْ', 'قَالَ ذْهَبْ', '/0/0/0');
      check('قَالَ اُكْتُبْ', 'قَالَ كْتُبْ', '/0/0/0');
      check('قَالَ اُكْتُبُوا', 'قَالَ كْتُبُو', '/0/0//0');
    });

    test('the hamza may still be a hamzat al-wasl after a moving letter, as '
        'a last resort', () {
      final result = sadr('قَالَ اَصْبَحَ');
      final readings = result.readings();
      expect(readingsOf(result), [
        ('قَالَ أَصْبَحَا', '/0//0//0'),
        ('قَالَ صْبَحَا', '/0/0//0'),
      ]);
      expect(readings.map((r) => r.fallbacks), [0, 1]);
      final unit = result.units.firstWhere((u) => u.letter == 'أ');
      expect(unit.isOptional, isTrue);
      expect(unit.isOnByDefault, isTrue);
      expect(unit.isFallback, isTrue);
    });

    test('not after a sakin letter, nor at the start of a half', () {
      expect(readingsOf(sadr('قَدْ اَصْبَحَ')), [
        ('قَدْ أَصْبَحَا', '/0/0//0'),
      ]);
      expect(readingsOf(sadr('اَصْبَحَ')), [('أَصْبَحَا', '/0//0')]);
      expect(readingsOf(ajuz('اَصْبَحَ')), [('أَصْبَحَا', '/0//0')]);
    });

    test('a verse scans with the hamza, not with the rare foot its loss '
        'would leave', () {
      const sadrText = 'كَفْكِفْ دُمُوعَكَ وَانْسَحِبْ يَا عَنْتَرَهْ';
      // فَدُمُوعُ عَبْ / لَةَ أَصْبَحَتْ / مُسْتَعْمَرَهْ: مُتَفَاعِلُنْ
      // twice, then مُتْفَاعِلُنْ. Without the hamza the second foot would
      // be مُفَاعِلُنْ.
      for (final ajuzText in [
        'فَدُمُوعُ عَبْلَةَ اَصْبَحَتْ مُسْتَعْمَرَهْ',
        'فَدُمُوعُ عَبْلَةَ أَصْبَحَتْ مُسْتَعْمَرَهْ',
      ]) {
        final best = analyzeVerse(sadrText, ajuzText).best!;
        expect(best.meter.name, 'الكامل', reason: ajuzText);
        expect(best.ajuzReading!.symbols, '///0//0///0//0/0/0//0');
        expect(best.ajuzReading!.fallbacks, 0);
      }
    });

    test('a reading that needs the last resort comes after every one that '
        'does not, and is found when nothing else scans', () {
      // مُسْتَفْعِلُنْ three times, with the alif of the imperative
      // اِذْهَبِي dropped: قُلْتُ ذْهَبِي / عَنْ دَارِنَا / يَا هِنْدُ لَا.
      final analysis = analyzeVerse(
        'قُلْتُ اِذْهَبِي عَنْ دَارِنَا يَا هِنْدُ لَا',
      );
      final best = analysis.best!;
      expect(best.meter.name, 'الرجز');
      expect(best.sadrReading.symbols, '/0/0//0/0/0//0/0/0//0');
      expect(best.sadrReading.fallbacks, 1);
      // Whatever scans without it is ranked first.
      final counts = [
        for (final c in analysis.candidates) c.sadrReading.fallbacks,
      ];
      expect(counts, [...counts]..sort());
    });
  });

  group('rule 6: the definite article', () {
    test('sun letter: the lam is dropped and the letter doubled', () {
      final result = sadr('الشَّمْسُ');
      expectWriting(result, 'أَشْشَمْسُو', '/0/0/0');
      expect(result.units.map((u) => u.letter), isNot(contains('ل')));
      expect(result.ambiguities, isEmpty);
    });

    test('sun letter already carrying shadda is not doubled again', () {
      check('طَلَعَتِ الشَّمْسُ', 'طَلَعَتِ شْشَمْسُو', '////0/0/0');
      check('اللَّيْلُ', 'أَلْلَيْلُو', '/0/0/0');
    });

    test('sun letter written without shadda is still doubled, with a note', () {
      check(
        'الشَمْسُ',
        'أَشْشَمْسُو',
        '/0/0/0',
        notes: [AmbiguityRule.sunLetterWithoutShadda],
      );
    });

    test('moon letter: the lam is sakin and the alif dropped', () {
      check('طَلَعَ الْقَمَرُ', 'طَلَعَ لْقَمَرُو', '///0///0');
    });

    test('after the particles و ف ب ك', () {
      check('وَالشَّمْسِ', 'وَشْشَمْسِي', '/0/0/0');
      check('فَالْحَقُّ', 'فَلْحَقْقُو', '/0/0/0');
      check('بِالْقَلَمِ', 'بِلْقَلَمِي', '/0///0');
      check('كَالْبَدْرِ', 'كَلْبَدْرِي', '/0/0/0');
      check('وَبِالْحَقِّ', 'وَبِلْحَقْقِي', '//0/0/0');
    });

    test('after the particle ل, where the alif is not written', () {
      check('لِلْقَوْمِ', 'لِلْقَوْمِي', '/0/0/0');
      check('لِلشَّمْسِ', 'لِشْشَمْسِي', '/0/0/0');
      check('وَلِلنَّاسِ', 'وَلِنْنَاسِي', '//0/0/0');
    });

    test('relative pronouns', () {
      check('الَّذِي', 'أَلْلَذِي', '/0//0');
      check('وَالَّذِينَ', 'وَلْلَذِينَا', '/0//0/0');
    });

    test('a verb that begins with ال is not the article', () {
      check('الْتَقَى', 'إِلْتَقَى', '/0//0');
      check('فَالْتَقَى', 'فَلْتَقَى', '/0//0');
    });
  });

  group('rule 7: written but silent', () {
    test('alif after the waw of the plural', () {
      check('كَتَبُوا', 'كَتَبُو', '///0');
      check('رَمَوْا', 'رَمَوْ', '//0');
      check('كَتَبُوا الدَّرْسَ', 'كَتَبُ دْدَرْسَا', '///0/0/0');
      check('اخْشَوُا اللَّهَ', 'إِخْشَوُ لْلَاهَا', '/0//0/0/0');
    });

    test('waw of عمرو', () {
      check(
        'جَاءَ عَمْرٌو وَزَيْدٌ',
        'جَاءَ عَمْرُنْ وَزَيْدُنْ',
        '/0//0/0//0/0',
      );
      check('عَمْرُو بْنُ كُلْثُومٍ', 'عَمْرُ بْنُ كُلْثُومِنْ', '/0/0//0/0/0');
    });

    test('waw of أولئك، أولو، أولي، أولات', () {
      check('أُولَئِكَ', 'أُلَائِكَا', '//0//0');
      check('أُولُو الْعِلْمِ', 'أُلُ لْعِلْمِي', '//0/0/0');
      check('أُولِي النُّهَى', 'أُلِ نْنُهَى', '//0//0');
      check('أُولَاتُ', 'أُلَاتُو', '//0/0');
    });

    test('the waw of أُولَى (first) is a real long vowel', () {
      check('أُولَى', 'أُولَى', '/0/0');
    });

    test('alif of مائة and مائتين', () {
      check('مِائَةُ رَجُلٍ', 'مِئَتُ رَجُلِنْ', '//////0');
      check('مِائَتَيْنِ', 'مِئَتَيْنِي', '///0/0');
      check('ثَلَاثُمِائَةٍ', 'ثَلَاثُمِئَتِنْ', '//0////0');
    });
  });

  group('rule 8: pronounced but not written', () {
    const cases = <String, (String, String)>{
      'هَذَا': ('هَاذَا', '/0/0'),
      'هَذِهِ': ('هَاذِهِي', '/0//0'),
      'هَذَانِ': ('هَاذَانِي', '/0/0/0'),
      'هَؤُلَاءِ': ('هَاؤُلَاءِي', '/0//0/0'),
      'هَكَذَا': ('هَاكَذَا', '/0//0'),
      'ذَلِكَ': ('ذَالِكَا', '/0//0'),
      'لَكِنْ': ('لَاكِنْ', '/0/0'),
      'لَكِنَّ': ('لَاكِنْنَا', '/0/0/0'),
      'أُولَئِكَ': ('أُلَائِكَا', '//0//0'),
      'اللَّهُ': ('أَلْلَاهُو', '/0/0/0'),
      'اللهُ': ('أَلْلَاهُو', '/0/0/0'),
      'اللَّهُمَّ': ('أَلْلَاهُمْمَا', '/0/0/0/0'),
      'إِلَهُ': ('إِلَاهُو', '//0/0'),
      'الرَّحْمَنُ': ('أَرْرَحْمَانُو', '/0/0/0/0'),
      'دَاوُدُ': ('دَاوُودُو', '/0/0/0'),
    };
    cases.forEach((word, expected) {
      test(word, () => check(word, expected.$1, expected.$2));
    });

    test('الله after a particle', () {
      check('وَاللَّهِ', 'وَلْلَاهِي', '/0/0/0');
      check('بِاللَّهِ', 'بِلْلَاهِي', '/0/0/0');
      check('تَاللَّهِ', 'تَلْلَاهِي', '/0/0/0');
      check('لِلَّهِ', 'لِلْلَاهِي', '/0/0/0');
    });

    test('the ha of الله is never lengthened', () {
      check('اللَّهُ أَكْبَرُ', 'أَلْلَاهُ أَكْبَرُو', '/0/0//0//0');
    });

    test('stems are matched after particles', () {
      check('وَلِهَذَا', 'وَلِهَاذَا', '///0/0');
      check('كَذَلِكَ', 'كَذَالِكَا', '//0//0');
      check('بِالرَّحْمَنِ', 'بِرْرَحْمَانِي', '/0/0/0/0');
      check('لِدَاوُدَ', 'لِدَاوُودَا', '//0/0/0');
    });

    test('stems are matched before suffixes', () {
      check('فَذَلِكُنَّ', 'فَذَالِكُنْنَا', '//0//0/0');
      check('لَكِنَّمَا', 'لَاكِنْنَمَا', '/0/0//0');
      check('إِلَهِي', 'إِلَاهِي', '//0/0');
      check('ذَلِكُمْ', 'ذَالِكُمْ', '/0//0');
      check('وَلَكِنَّكُمْ', 'وَلَاكِنْنَكُمْ', '//0/0//0');
    });

    test('a dagger alif that already writes the vowel is not doubled', () {
      check('ذَ$daggerAlifلِكَ', 'ذَالِكَا', '/0//0');
      check('لَ$daggerAlifكِنْ', 'لَاكِنْ', '/0/0');
      check('أُولَ$daggerAlifئِكَ', 'أُلَائِكَا', '//0//0');
    });

    test('look-alikes are left alone', () {
      check('لَكُنَّ', 'لَكُنْنَا', '//0/0');
      check('ذَلَّكَ', 'ذَلْلَكَا', '/0//0');
    });
  });

  group('rule 9: long vowels and diphthongs', () {
    test('alif after fatha', () {
      final result = sadr('قَالَ');
      expectWriting(result, 'قَالَا', '/0/0');
      expect(result.units[1].isLongVowel, isTrue);
    });

    test('alif maqsura after fatha', () {
      check('رَمَى', 'رَمَى', '//0');
    });

    test('waw after damma', () {
      check('يَقُولُ', 'يَقُولُو', '//0/0');
    });

    test('ya after kasra', () {
      check('قِيلَ', 'قِيلَا', '/0/0');
    });

    test('sakin waw and ya after fatha', () {
      check('يَوْمُ', 'يَوْمُو', '/0/0');
      check('بَيْتِي', 'بَيْتِي', '/0/0');

      final waw = sadr('يَوْمُ').units[1];
      expect(waw.isMoving, isFalse);
      expect(waw.isLongVowel, isFalse);
    });

    test('waw and ya carrying a vowel are consonants', () {
      check('وَعَدَ', 'وَعَدَا', '///0');
      check('يَدُ', 'يَدُو', '//0');
    });
  });

  group('rule 10: ishba at the end of a half', () {
    test('damma becomes waw', () {
      check('يَكْتُبُ', 'يَكْتُبُو', '/0//0');
    });

    test('kasra becomes ya', () {
      check('فِي الْبَيْتِ', 'فِلْبَيْتِي', '/0/0/0');
    });

    test('fatha becomes alif', () {
      check('ذَهَبَ', 'ذَهَبَا', '///0');
    });

    test('a sakin last letter is left as it is', () {
      check('لَمْ يَكْتُبْ', 'لَمْ يَكْتُبْ', '/0/0/0');
      check('رَمَى', 'رَمَى', '//0');
    });

    test('the added letter belongs to the last word', () {
      final units = sadr('ذَهَبَ الْوَلَدُ').units;
      expect(units.last.letter, 'و');
      expect(units.last.isLongVowel, isTrue);
      expect(units.last.sourceWordIndex, 1);
    });

    test('applies to both halves', () {
      expectWriting(ajuz('يَكْتُبُ'), 'يَكْتُبُو', '/0//0');
    });
  });

  group('rule 11: the pronoun ha', () {
    test('is lengthened by default between two moving letters', () {
      check('لَهُ مَالٌ', 'لَهُو مَالُنْ', '//0/0/0');
      check('مَرَّ بِهِ رَجُلٌ', 'مَرْرَ بِهِي رَجُلُنْ', '/0///0///0');
      check('كِتَابُهُ جَدِيدٌ', 'كِتَابُهُو جَدِيدُنْ', '//0//0//0/0');
    });

    test('the lengthening letter is optional, on by default', () {
      final result = sadr('لَهُ مَالٌ');
      final waw = result.units[2];
      expect(waw.letter, 'و');
      expect(waw.isLongVowel, isTrue);
      expect(waw.isOptional, isTrue);
      expect(waw.isOnByDefault, isTrue);
      expect(waw.sourceWordIndex, 0);
      expect(result.units.where((u) => u.isOptional), hasLength(1));

      final ya = sadr('مَرَّ بِهِ رَجُلٌ').units[5];
      expect(ya.letter, 'ي');
      expect(ya.isOptional, isTrue);
      expect(ya.isOnByDefault, isTrue);
    });

    test('is not lengthened after a sakin letter: no option', () {
      check('مِنْهُ قَرِيبٌ', 'مِنْهُ قَرِيبُنْ', '/0///0/0');
      check('فِيهِ خَيْرٌ', 'فِيهِ خَيْرُنْ', '/0//0/0');
      expect(sadr('مِنْهُ قَرِيبٌ').units.where((u) => u.isOptional), isEmpty);
      expect(sadr('فِيهِ خَيْرٌ').units.where((u) => u.isOptional), isEmpty);
    });

    test('is not lengthened before a sakin letter: no option', () {
      check('لَهُ الْمُلْكُ', 'لَهُ لْمُلْكُو', '//0/0/0');
      check('بِهِ الْقَوْمُ', 'بِهِ لْقَوْمُو', '//0/0/0');
      expect(sadr('لَهُ الْمُلْكُ').units.where((u) => u.isOptional), isEmpty);
      expect(sadr('بِهِ الْقَوْمُ').units.where((u) => u.isOptional), isEmpty);
    });

    test('at the end of a half the ishba is not optional', () {
      final result = sadr('فِي كِتَابِهِ');
      expectWriting(result, 'فِي كِتَابِهِي', '/0//0//0');
      expect(result.units.last.letter, 'ي');
      expect(result.units.where((u) => u.isOptional), isEmpty);
    });

    test('a ha that belongs to the root is skipped', () {
      check('شَبَهُ أَبِيهِ', 'شَبَهُ أَبِيهِي', '/////0/0');
      check('أَشْبَهُ مِنْهُ', 'أَشْبَهُ مِنْهُو', '/0///0/0');
      check('يَكْرَهُ ذَلِكَ', 'يَكْرَهُ ذَالِكَا', '/0///0//0');
      check('نَبَهُ قَوْمِي', 'نَبَهُ قَوْمِي', '////0/0');
      check('يَفْقَهُ قَوْلِي', 'يَفْقَهُ قَوْلِي', '/0///0/0');
      check('إِلَهُ مُوسَى', 'إِلَاهُ مُوسَى', '//0//0/0');
    });

    test('a ha that belongs to the root gets no option', () {
      for (final text in [
        'شَبَهُ أَبِيهِ',
        'يَكْرَهُ ذَلِكَ',
        'إِلَهُ مُوسَى',
      ]) {
        final result = sadr(text);
        expect(result.units.where((u) => u.isOptional), isEmpty, reason: text);
        expect(result.readings(), hasLength(1), reason: text);
      }
    });

    test('a ha that may be either keeps its note and gets the option', () {
      final result = sadr('وَلَهُ مَالٌ');
      expectWriting(result, 'وَلَهُو مَالُنْ', '///0/0/0');
      expect(rulesOf(result), [AmbiguityRule.haDamir]);
      expect(wordsNoted(result, AmbiguityRule.haDamir), ['وَلَهُ']);
      expect(result.units[3].isOptional, isTrue);
      expect(result.units[3].isOnByDefault, isTrue);

      check(
        'شَرُّهُ كَبِيرٌ',
        'شَرْرُهُو كَبِيرُنْ',
        '/0//0//0/0',
        notes: [AmbiguityRule.haDamir],
      );
    });
  });

  group('rule 11: mim al-jam', () {
    test('with a sukun stays sakin: no option, no note', () {
      check('لَهُمْ مَالٌ', 'لَهُمْ مَالُنْ', '//0/0/0');
      check('عَلَيْهِمْ دَارَتْ', 'عَلَيْهِمْ دَارَتْ', '//0/0/0/0');
      check('عَلَيْكُمْ', 'عَلَيْكُمْ', '//0/0');
      check('أَنْتُمْ', 'أَنْتُمْ', '/0/0');
      expect(sadr('لَهُمْ مَالٌ').units.where((u) => u.isOptional), isEmpty);
      expect(
        sadr('عَلَيْهِمْ دَارَتْ').units.where((u) => u.isOptional),
        isEmpty,
      );
    });

    test('with a damma before a moving letter: optional waw, off', () {
      final result = sadr('لَهُمُ مَالٌ');
      expectWriting(result, 'لَهُمُ مَالُنْ', '////0/0');
      expect(result.ambiguities, isEmpty);

      final waw = result.units[3];
      expect(waw.letter, 'و');
      expect(waw.isLongVowel, isTrue);
      expect(waw.isOptional, isTrue);
      expect(waw.isOnByDefault, isFalse);
      expect(waw.sourceWordIndex, 0);

      // The default reading leaves the optional letter out.
      expect(result.units, hasLength(result.symbols.length + 1));
      expect(result.defaultReading.units, isNot(contains(waw)));
    });

    test('with a damma after ha, kaf and ta', () {
      check('عَلَيْهِمُ دَارَتْ', 'عَلَيْهِمُ دَارَتْ', '//0///0/0');
      check('عَلَيْكُمُ دَارَتْ', 'عَلَيْكُمُ دَارَتْ', '//0///0/0');
      check('أَنْتُمُ قَوْمٌ', 'أَنْتُمُ قَوْمُنْ', '/0///0/0');
      for (final text in [
        'عَلَيْهِمُ دَارَتْ',
        'عَلَيْكُمُ دَارَتْ',
        'أَنْتُمُ قَوْمٌ',
      ]) {
        final optional = sadr(text).units.where((u) => u.isOptional);
        expect(optional.map((u) => u.letter), ['و'], reason: text);
      }
    });

    test('with a damma before a sakin letter: no option', () {
      check('هُمُ الْقَوْمُ', 'هُمُ لْقَوْمُو', '//0/0/0');
      expect(sadr('هُمُ الْقَوْمُ').units.where((u) => u.isOptional), isEmpty);
    });

    test('with a damma at the end of a half: plain ishba, no option', () {
      final result = sadr('وَهُمُ');
      expectWriting(result, 'وَهُمُو', '///0');
      expect(result.units.where((u) => u.isOptional), isEmpty);
    });

    test('a verb that ends the same way gets no option', () {
      final result = sadr('يَحْكُمُ بَيْنَهُمْ');
      // يَ حْ كُ مُ | بَ يْ نَ هُ مْ : nine letters.
      expectWriting(result, 'يَحْكُمُ بَيْنَهُمْ', '/0///0//0');
      expect(result.units.where((u) => u.isOptional), isEmpty);
    });
  });

  group('rule 11: mim al-jam against a verb ending', () {
    // Every word below is followed by قَوْمٌ, which starts with a moving
    // letter and, ending the first half, is written قَوْمُنْ (/0/0). A mim
    // al-jam written with a damma must then offer an optional waw; a verb
    // must not.

    // word: (default text, default symbols, text with waw, symbols with waw)
    const pronouns = <String, (String, String, String, String)>{
      // ع ل ي ك م
      'عَلَيْكُمُ': (
        'عَلَيْكُمُ قَوْمُنْ',
        '//0///0/0',
        'عَلَيْكُمُو قَوْمُنْ',
        '//0//0/0/0',
      ),
      // ل ه م
      'لَهُمُ': ('لَهُمُ قَوْمُنْ', '////0/0', 'لَهُمُو قَوْمُنْ', '///0/0/0'),
      // م ن ك م
      'مِنْكُمُ': (
        'مِنْكُمُ قَوْمُنْ',
        '/0///0/0',
        'مِنْكُمُو قَوْمُنْ',
        '/0//0/0/0',
      ),
      // أ ن ت م
      'أَنْتُمُ': (
        'أَنْتُمُ قَوْمُنْ',
        '/0///0/0',
        'أَنْتُمُو قَوْمُنْ',
        '/0//0/0/0',
      ),
      // ر أ ي ت م
      'رَأَيْتُمُ': (
        'رَأَيْتُمُ قَوْمُنْ',
        '//0///0/0',
        'رَأَيْتُمُو قَوْمُنْ',
        '//0//0/0/0',
      ),
      // ك ن ت م
      'كُنْتُمُ': (
        'كُنْتُمُ قَوْمُنْ',
        '/0///0/0',
        'كُنْتُمُو قَوْمُنْ',
        '/0//0/0/0',
      ),
    };
    pronouns.forEach((word, expected) {
      test('$word is a pronoun: optional waw', () {
        final result = sadr('$word قَوْمٌ');
        final optional = result.units.where((u) => u.isOptional).toList();
        expect(optional, hasLength(1));
        expect(optional.single.letter, 'و');
        expect(optional.single.isOnByDefault, isFalse);
        expect(optional.single.sourceWordIndex, 0);
        expect(result.readingCount, 2);
        expect(readingsOf(result), [
          (expected.$1, expected.$2),
          (expected.$3, expected.$4),
        ]);
        expect(result.ambiguities, isEmpty);
      });
    });

    // Each verb is prefix + sakin + damma + mim: four letters, /0//.
    const verbs = <String, String>{
      'يَحْكُمُ': 'يَحْكُمُ قَوْمُنْ',
      'يَكْتُمُ': 'يَكْتُمُ قَوْمُنْ',
      'تَكْتُمُ': 'تَكْتُمُ قَوْمُنْ',
      'نَحْكُمُ': 'نَحْكُمُ قَوْمُنْ',
      'أَكْتُمُ': 'أَكْتُمُ قَوْمُنْ',
    };
    verbs.forEach((word, text) {
      test('$word is a verb: no option', () {
        final result = sadr('$word قَوْمٌ');
        expect(result.units.where((u) => u.isOptional), isEmpty);
        expect(result.readingCount, 1);
        expect(readingsOf(result), [(text, '/0///0/0')]);
        expect(result.ambiguities, isEmpty);
      });
    });

    List<String> optionalLetters(String word) => [
      for (final unit in sadr('$word قَوْمٌ').units)
        if (unit.isOptional) unit.letter,
    ];

    test('more pronoun endings', () {
      for (final word in [
        'هُمُ',
        'بِهِمُ',
        'عَلَيْهِمُ',
        'وَأَنْتُمُ',
        'كِتَابُكُمُ',
        'كَتَبْتُمُ',
        'سَأَلْتُمُ',
        'فَتَحْتُمُ',
      ]) {
        expect(optionalLetters(word), ['و'], reason: word);
      }
    });

    test('a verb after an attached particle', () {
      for (final word in ['وَيَحْكُمُ', 'فَنَحْكُمُ', 'سَيَحْكُمُ']) {
        expect(optionalLetters(word), isEmpty, reason: word);
      }
    });

    test('other words that only look like the suffix', () {
      // A doubled ha, a kasra with no kasra or ya before it, a plural noun.
      for (final word in ['تَوَهُّمُ', 'يَهِمُ', 'أَسْهُمُ']) {
        expect(optionalLetters(word), isEmpty, reason: word);
      }
    });

    test(
      'before a sakin letter a verb takes the kasra, a pronoun the damma',
      () {
        const meeting = AmbiguityRule.sakinsMeeting;
        // ل م | ي ح ك م | ل ق و م و
        check(
          'لَمْ يَحْكُمْ الْقَوْمُ',
          'لَمْ يَحْكُمِ لْقَوْمُو',
          '/0/0//0/0/0',
          notes: [meeting],
        );
        // ع ل ي ك م | ل ق و م و
        check(
          'عَلَيْكُمْ الْقَوْمُ',
          'عَلَيْكُمُ لْقَوْمُو',
          '//0//0/0/0',
          notes: [meeting],
        );
      },
    );
  });

  group('rule 12: two sakin letters across words', () {
    test('a long vowel is dropped', () {
      check('فِي الدَّارِ', 'فِدْدَارِي', '/0/0/0');
      check('عَلَى الْأَرْضِ', 'عَلَ لْأَرْضِي', '//0/0/0');
      check('دَعَا اللَّهَ', 'دَعَ لْلَاهَا', '//0/0/0');
      check('ذُو الْعِلْمِ', 'ذُلْعِلْمِي', '/0/0/0');
    });

    test('every unit keeps the word it came from', () {
      final units = sadr('فِي الدَّارِ').units;
      expect(units.map((u) => u.letter).join(), 'فدداري');
      expect(units.map((u) => u.sourceWordIndex), [0, 1, 1, 1, 1, 1]);
    });

    test('a sakin consonant takes a kasra, with a note', () {
      const meeting = AmbiguityRule.sakinsMeeting;
      final result = sadr('قُلْ الْحَقَّ');
      expectWriting(result, 'قُلِ لْحَقْقَا', '//0/0/0');
      expect(rulesOf(result), [meeting]);
      expect(result.ambiguities.single.word, 'قُلْ');

      check('لَوْ اسْتَطَاعَ', 'لَوِ سْتَطَاعَا', '//0//0/0', notes: [meeting]);
      check('مِنْ ابْنِهِ', 'مِنِ بْنِهِي', '//0//0', notes: [meeting]);
    });

    test('a vowel that is already written needs no note', () {
      check('قُلِ الْحَقَّ', 'قُلِ لْحَقْقَا', '//0/0/0');
      check('مِنَ الْبَيْتِ', 'مِنَ لْبَيْتِي', '//0/0/0');
    });

    test('مِنْ before the article takes a fatha', () {
      check(
        'مِنْ الْبَيْتِ',
        'مِنَ لْبَيْتِي',
        '//0/0/0',
        notes: [AmbiguityRule.sakinsMeeting],
      );
    });

    test('the mim and the waw of the plural take a damma', () {
      const meeting = AmbiguityRule.sakinsMeeting;
      check(
        'لَهُمْ الْأَمْرُ',
        'لَهُمُ لْأَمْرُو',
        '///0/0/0',
        notes: [meeting],
      );
      check(
        'رَمَوْا الْكُرَةَ',
        'رَمَوُ لْكُرَتَا',
        '///0///0',
        notes: [meeting],
      );
    });
  });

  group('rule 13: أنا', () {
    test('before a moving letter the alif is optional, on by default', () {
      final result = sadr('أَنَا رَجُلٌ');
      expectWriting(result, 'أَنَا رَجُلُنْ', '//0///0');
      expect(result.ambiguities, isEmpty);

      final alif = result.units[2];
      expect(alif.letter, 'ا');
      expect(alif.isLongVowel, isTrue);
      expect(alif.isOptional, isTrue);
      expect(alif.isOnByDefault, isTrue);
      expect(result.units.where((u) => u.isOptional), hasLength(1));
    });

    test('after a particle', () {
      final result = sadr('وَأَنَا رَجُلٌ');
      expectWriting(result, 'وَأَنَا رَجُلُنْ', '///0///0');
      expect(result.units[3].isOptional, isTrue);
    });

    test('before a sakin letter the alif is dropped: no option', () {
      final result = sadr('أَنَا الَّذِي');
      expectWriting(result, 'أَنَ لْلَذِي', '//0//0');
      expect(result.ambiguities, isEmpty);
      expect(result.units.where((u) => u.isOptional), isEmpty);
    });

    test('at the end of a half the alif is pronounced: no option', () {
      for (final result in [sadr('وَأَنَا'), ajuz('وَأَنَا')]) {
        expectWriting(result, 'وَأَنَا', '///0');
        expect(result.ambiguities, isEmpty);
        expect(result.units.where((u) => u.isOptional), isEmpty);
      }
    });

    test('أَنَّا is a different word', () {
      check('أَنَّا', 'أَنْنَا', '/0/0');
    });
  });

  group('rule 14: letters with no haraka', () {
    const missing = AmbiguityRule.missingHaraka;

    test('are sakin, with a note', () {
      final result = sadr('كتَبَ');
      expectWriting(result, 'كْتَبَا', '0//0');
      expect(rulesOf(result), [missing]);
      expect(result.ambiguities.single.word, 'كتَبَ');

      check('قَالَ رَجُل', 'قَالَ رَجُلْ', '/0///0', notes: [missing]);
    });

    test('a waw after fatha with no sukun is sakin, with a note', () {
      check('يَومُ', 'يَوْمُو', '/0/0', notes: [missing]);
    });

    test('ta marbuta with no haraka is a sakin ha, with a note', () {
      check('مَدِينَة', 'مَدِينَهْ', '//0/0', notes: [missing]);
    });

    test('long vowels need no haraka and raise no note', () {
      check('قَالُوا', 'قَالُو', '/0/0');
      check('فِي', 'فِي', '/0');
    });

    test('a letter before a long alif can only carry a fatha', () {
      check('قالَ', 'قَالَا', '/0/0');
    });
  });

  group('output', () {
    test('units, text and symbols agree', () {
      final result = sadr('قَدْ قَالَ');
      expect(result.words, ['قَدْ', 'قَالَ']);
      expect(result.units, hasLength(6));
      expect(result.symbols, result.units.map((u) => u.symbol).join());
      expect(result.symbols, '/0/0/0');
      expect(result.aroodiText, 'قَدْ قَالَا');

      final qaf = result.units.first;
      expect(qaf.letter, 'ق');
      expect(qaf.isMoving, isTrue);
      expect(qaf.haraka, Haraka.fatha);
      expect(qaf.sourceWordIndex, 0);

      final dal = result.units[1];
      expect(dal.isMoving, isFalse);
      expect(dal.haraka, isNull);
    });

    test('an empty half gives an empty result', () {
      final result = sadr('   ');
      expect(result.units, isEmpty);
      expect(result.symbols, '');
      expect(result.aroodiText, '');
      expect(result.ambiguities, isEmpty);
    });

    test('a verse keeps the notes of both halves, first half first', () {
      final verse = writer.convertVerse(
        sadr: 'قُلْ الْحَقَّ',
        ajuz: 'كِتَابٌ جَدِيدٌ',
      );
      expect(verse.sadr.position, HalfPosition.sadr);
      expect(verse.ajuz.position, HalfPosition.ajuz);
      expect(
        [for (final note in verse.ambiguities) note.rule],
        [AmbiguityRule.sakinsMeeting, AmbiguityRule.tanweenAtVerseEnd],
      );
    });
  });
}
