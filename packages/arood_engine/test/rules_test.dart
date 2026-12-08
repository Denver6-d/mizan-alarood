// One group per writing rule. Every expectation is worked out by hand from
// the rule, written the way the engine renders it: a haraka on a moving
// letter, a sukun on a sakin consonant, nothing on a long vowel.
import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'support.dart';

const tanweenEnd = AmbiguityRule.tanweenAtHalfEnd;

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
      check(
        'حَقٌّ وَاضِحٌ',
        'حَقْقُنْ وَاضِحُو',
        '/0/0/0//0',
        notes: [tanweenEnd],
      );
    });

    test('with no vowel is written once and reported', () {
      check('حَقّ', 'حَقْ', '/0', notes: [AmbiguityRule.shaddaWithoutHaraka]);
    });
  });

  group('rule 4: tanween', () {
    test('is a haraka followed by a sakin nun', () {
      final result = sadr('كِتَابٌ جَدِيدٌ');
      expectWriting(result, 'كِتَابُنْ جَدِيدُو', '//0/0//0/0');
      expect(result.units[4].letter, 'ن');
      expect(result.units[4].isMoving, isFalse);
      expect(result.units[4].sourceWordIndex, 0);
    });

    test('the alif written after fathatan is dropped', () {
      check(
        'كِتَابًا جَدِيدًا',
        'كِتَابَنْ جَدِيدَا',
        '//0/0//0/0',
        notes: [tanweenEnd],
      );
    });

    test('the alif carrying fathatan is dropped', () {
      check(
        'كِتَاباً جَدِيداً',
        'كِتَابَنْ جَدِيدَا',
        '//0/0//0/0',
        notes: [tanweenEnd],
      );
    });

    test('fathatan on a hamza has no alif to drop', () {
      check(
        'مَاءً بَارِدًا',
        'مَاءَنْ بَارِدَا',
        '/0/0/0//0',
        notes: [tanweenEnd],
      );
    });

    test('the alif maqsura after fathatan is dropped', () {
      check('هُدًى لِلنَّاسِ', 'هُدَنْ لِنْنَاسِي', '//0/0/0/0');
      check('فَتًى', 'فَتَا', '//0', notes: [tanweenEnd]);
      check('فَتىً', 'فَتَا', '//0', notes: [tanweenEnd]);
    });

    test('ta marbuta with tanween is a ta', () {
      check(
        'مَدِينَةٌ كَبِيرَةٌ',
        'مَدِينَتُنْ كَبِيرَتُو',
        '//0//0//0//0',
        notes: [tanweenEnd],
      );
      check(
        'مَدِينَةً كَبِيرَةً',
        'مَدِينَتَنْ كَبِيرَتَا',
        '//0//0//0//0',
        notes: [tanweenEnd],
      );
      check(
        'مَدِينَةٍ كَبِيرَةٍ',
        'مَدِينَتِنْ كَبِيرَتِي',
        '//0//0//0//0',
        notes: [tanweenEnd],
      );
    });

    test('before hamzat al-wasl the nun takes a kasra', () {
      final result = sadr('رَجُلٌ الْكَرِيمُ');
      expectWriting(result, 'رَجُلُنِ لْكَرِيمُو', '////0//0/0');
      expect(result.units[3].letter, 'ن');
      expect(result.units[3].haraka, Haraka.kasra);
      expect(result.ambiguities, isEmpty);
    });

    test('on the last letter of a half: no nun, ishba, and a note', () {
      final result = sadr('كِتَابٌ جَدِيدٌ');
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

    test('is pronounced at the start of the second half, with a note', () {
      final result = ajuz('اسْمَعْ قَوْلِي');
      expectWriting(result, 'إِسْمَعْ قَوْلِي', '/0/0/0/0');
      expect(rulesOf(result), [AmbiguityRule.waslAtAjuzStart]);
      expect(result.ambiguities.single.word, 'اسْمَعْ');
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
        'جَاءَ عَمْرُنْ وَزَيْدُو',
        '/0//0/0//0/0',
        notes: [tanweenEnd],
      );
      check(
        'عَمْرُو بْنُ كُلْثُومٍ',
        'عَمْرُ بْنُ كُلْثُومِي',
        '/0/0//0/0/0',
        notes: [tanweenEnd],
      );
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
      check('مِائَةُ رَجُلٍ', 'مِئَتُ رَجُلِي', '//////0', notes: [tanweenEnd]);
      check('مِائَتَيْنِ', 'مِئَتَيْنِي', '///0/0');
      check(
        'ثَلَاثُمِائَةٍ',
        'ثَلَاثُمِئَتِي',
        '//0////0',
        notes: [tanweenEnd],
      );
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
      check('ذَلِكُمْ', 'ذَالِكُمْ', '/0//0', notes: [AmbiguityRule.mimAlJam]);
      check(
        'وَلَكِنَّكُمْ',
        'وَلَاكِنْنَكُمْ',
        '//0/0//0',
        notes: [AmbiguityRule.mimAlJam],
      );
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
    test('is lengthened after a moving letter', () {
      check('لَهُ مَالٌ', 'لَهُو مَالُو', '//0/0/0', notes: [tanweenEnd]);
      check(
        'مَرَّ بِهِ رَجُلٌ',
        'مَرْرَ بِهِي رَجُلُو',
        '/0///0///0',
        notes: [tanweenEnd],
      );
      check(
        'كِتَابُهُ جَدِيدٌ',
        'كِتَابُهُو جَدِيدُو',
        '//0//0//0/0',
        notes: [tanweenEnd],
      );
    });

    test('is not lengthened after a sakin letter', () {
      check(
        'مِنْهُ قَرِيبٌ',
        'مِنْهُ قَرِيبُو',
        '/0///0/0',
        notes: [tanweenEnd],
      );
      check('فِيهِ خَيْرٌ', 'فِيهِ خَيْرُو', '/0//0/0', notes: [tanweenEnd]);
    });

    test('is not lengthened before a sakin letter', () {
      check('لَهُ الْمُلْكُ', 'لَهُ لْمُلْكُو', '//0/0/0');
    });

    test('a ha that belongs to the root is skipped', () {
      check('شَبَهُ أَبِيهِ', 'شَبَهُ أَبِيهِي', '/////0/0');
      check('أَشْبَهُ مِنْهُ', 'أَشْبَهُ مِنْهُو', '/0///0/0');
      check('يَكْرَهُ ذَلِكَ', 'يَكْرَهُ ذَالِكَا', '/0///0//0');
      check('نَبَهُ قَوْمِي', 'نَبَهُ قَوْمِي', '////0/0');
      check('يَفْقَهُ قَوْلِي', 'يَفْقَهُ قَوْلِي', '/0///0/0');
      check('إِلَهُ مُوسَى', 'إِلَاهُ مُوسَى', '//0//0/0');
    });

    test('a ha that may be either is lengthened, with a note', () {
      final result = sadr('وَلَهُ مَالٌ');
      expectWriting(result, 'وَلَهُو مَالُو', '///0/0/0');
      expect(rulesOf(result), [AmbiguityRule.haDamir, tanweenEnd]);
      expect(wordsNoted(result, AmbiguityRule.haDamir), ['وَلَهُ']);

      check(
        'شَرُّهُ كَبِيرٌ',
        'شَرْرُهُو كَبِيرُو',
        '/0//0//0/0',
        notes: [AmbiguityRule.haDamir, tanweenEnd],
      );
    });
  });

  group('rule 11: mim al-jam', () {
    test('stays sakin, with a note', () {
      final result = sadr('لَهُمْ مَالٌ');
      expectWriting(result, 'لَهُمْ مَالُو', '//0/0/0');
      expect(rulesOf(result), [AmbiguityRule.mimAlJam, tanweenEnd]);
      expect(wordsNoted(result, AmbiguityRule.mimAlJam), ['لَهُمْ']);
    });

    test('stays sakin at the end of a half, with a note', () {
      check(
        'عَلَيْكُمْ',
        'عَلَيْكُمْ',
        '//0/0',
        notes: [AmbiguityRule.mimAlJam],
      );
      check('أَنْتُمْ', 'أَنْتُمْ', '/0/0', notes: [AmbiguityRule.mimAlJam]);
    });

    test('written with damma before a moving letter stays short', () {
      check(
        'لَهُمُ مَالٌ',
        'لَهُمُ مَالُو',
        '////0/0',
        notes: [AmbiguityRule.mimAlJam, tanweenEnd],
      );
    });

    test('written with damma before a sakin letter needs no note', () {
      check('هُمُ الْقَوْمُ', 'هُمُ لْقَوْمُو', '//0/0/0');
    });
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
    test('the final alif is pronounced, with a note', () {
      final result = sadr('أَنَا رَجُلٌ');
      expectWriting(result, 'أَنَا رَجُلُو', '//0///0');
      expect(rulesOf(result), [AmbiguityRule.anaAlif, tanweenEnd]);
      expect(wordsNoted(result, AmbiguityRule.anaAlif), ['أَنَا']);
    });

    test('after a particle', () {
      check('وَأَنَا', 'وَأَنَا', '///0', notes: [AmbiguityRule.anaAlif]);
    });

    test('before a sakin letter the alif is dropped like any long vowel', () {
      check('أَنَا الَّذِي', 'أَنَ لْلَذِي', '//0//0');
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
        sadr: 'أَنَا رَجُلٌ',
        ajuz: 'اسْمَعْ قَوْلِي',
      );
      expect(verse.sadr.position, HalfPosition.sadr);
      expect(verse.ajuz.position, HalfPosition.ajuz);
      expect(
        [for (final note in verse.ambiguities) note.rule],
        [
          AmbiguityRule.anaAlif,
          AmbiguityRule.tanweenAtHalfEnd,
          AmbiguityRule.waslAtAjuzStart,
        ],
      );
    });
  });
}
