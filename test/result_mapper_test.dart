import 'package:arood_engine/arood_engine.dart' as engine;
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/core/prosody_words.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';
import 'package:mizan_alarood/features/analyzer/result/result_models.dart';

import 'helpers.dart';

final _latin = RegExp('[A-Za-z]');

void main() {
  test('a verse that scans in two meters is shown in the one asked for, if '
      'it scans in it', () {
    // مُسْتَفْعِلُنْ throughout: الرجز, and الكامل with every foot مضمر.
    const sadr = 'الْقَلْبُ مِنْهَا مُسْتَرِيحٌ سَالِمٌ';
    const ajuz = 'وَالْقَلْبُ مِنِّي جَاهِدٌ مَجْهُودُ';
    expect(analyzeToView(sadr, ajuz).fit!.meter, 'الرجز');
    final asked = analyzeToView(sadr, ajuz, 'الكامل');
    expect(asked.fit!.meter, 'الكامل');
    expect(asked.headline, 'الكامل');
    expect(asked.state, ResultState.valid);
    // A meter it does not scan in is not made up.
    expect(analyzeToView(sadr, ajuz, 'الطويل').fit!.meter, 'الرجز');
  });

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
      expect(fit.arudState, 'مقبوضة');
      expect(fit.darbState, 'مقبوض');
      expect(fit.summary, 'تام · العروض مقبوضة · الضرب مقبوض');
      expect(fit.isMusarra, isFalse);
      expect(fit.alternatives, isEmpty);
      expect(view.state, ResultState.valid);
      expect(view.hasMissingBanner, isFalse);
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
      // Only the rows this verse has.
      expect(qafiya.rows.map((row) => row.label), [
        'القافية',
        'الرويّ',
        'النوع',
        'الوصل',
      ]);
      expect(qafiya.row('القافية')!.value, 'حَوْمَلِي');
      expect(qafiya.row('القافية')!.isVerse, isTrue);
      expect(qafiya.row('الرويّ')!.value, 'اللام المكسورة · لامية');
      expect(qafiya.row('الرويّ')!.note, isNull);
      expect(qafiya.row('النوع')!.value, 'متداركة · مطلقة');
      expect(qafiya.row('الوصل')!.value, 'الياء');
      expect(qafiya.row('الردف'), isNull);
    });

    test('nothing to note', () {
      expect(view.notes, isEmpty);
      expect(view.missingWords, isEmpty);
    });
  });

  group('a verse that breaks', () {
    final view = analyzeToView(brokenSadr, qifaAjuz);

    test('no meter, but the nearest one', () {
      expect(view.fits, isFalse);
      expect(view.fit, isNull);
      expect(view.breakInfo!.meter, 'الطويل');
      expect(view.breakInfo!.form, 'تام');
      expect(view.breakInfo!.summary, 'العجز سليم، والكسر في الصدر.');
      expect(view.headline, 'مكسور');
      expect(view.state, ResultState.broken);
    });

    test('the break is told in plain words', () {
      final mismatch = view.breakInfo!.mismatches.single;
      expect(mismatch.halfIndex, 0);
      expect(mismatch.halfTitle, 'الصدر');
      expect(mismatch.title, 'الصدر · كلمة «حَبِبٍ»');
      expect(mismatch.word, 'حَبِبٍ');
      expect(mismatch.kind, 'ساكن ناقص');
      expect(mismatch.footName, 'فعولن');
      expect(mismatch.expectedSymbols, '//0/0');
      expect(mismatch.actualSymbols, '///0');
      // Each run of symbols is isolated from the Arabic around it.
      expect(
        mismatch.sentence,
        'ينتظر الوزن هنا «فعولن» (\u2066//0/0\u2069)، '
        'والذي في البيت (\u2066///0\u2069): ساكن ناقص.',
      );
      expect(mismatch.sentence.replaceAll('0', ''), isNot(matches(_latin)));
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
      expect(view.qafiya!.row('الرويّ')!.value, 'اللام المكسورة · لامية');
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
    expect(view.fit!.summary, 'تام · العروض مقطوعة · الضرب مقطوع · مصرّع');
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
      expect(view.missingWords, isEmpty);
    });

    test('letters with no haraka are noted, and their words named', () {
      final view = analyzeToView('قفا نَبْكِ', qifaAjuz);
      expect(view.missingWords, ['قفا']);
      expect(view.halves[0].missingWords, [0]);
      expect(view.halves[1].missingWords, isEmpty);
      expect(view.notes, contains('في «قفا»: حرف بلا حركة، فعُدّ ساكناً.'));
      expect(analyzeToView('حَقّ قَوْمِي', qifaAjuz).missingWords, ['حَقّ']);
    });

    test('a rawi that is not settled', () {
      final view = analyzeToView('يَا عَيْنِي', 'يَا قَلْبِي');
      expect(view.qafiya!.row('الرويّ')!.value, 'الباء المكسورة · بائية');
      expect(view.qafiya!.row('الرويّ')!.note, 'أو: الياء');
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
          expect(mismatch.title, isNot(matches(_latin)));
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
    expect(view.state, ResultState.empty);
  });

  group('the words the findings are said in', () {
    test('every change has a word for an عروض and for a ضرب', () {
      for (final change in engine.Change.values) {
        final masculine = footState([change], feminine: false);
        final feminine = footState([change], feminine: true);
        expect(masculine, isNot(matches(_latin)), reason: change.name);
        expect(masculine, isNot(feminine), reason: change.name);
        expect(masculine, isNot(change.label), reason: change.name);
      }
      expect(footState(const [], feminine: false), 'صحيح');
      expect(footState(const [], feminine: true), 'صحيحة');
      expect(
        footState([engine.Change.hadhf, engine.Change.khabn], feminine: true),
        'محذوفة مخبونة',
      );
      expect(footState([engine.Change.hadhadh], feminine: false), 'أحذّ');
      expect(footState([engine.Change.hadhadh], feminine: true), 'حذّاء');
    });

    test('every rawi letter has a name', () {
      for (final letter in engine.rawiNames.keys) {
        expect(letterName(letter), startsWith('ال'), reason: letter);
      }
      for (final hamza in ['أ', 'إ', 'ؤ', 'ئ', 'ء']) {
        expect(letterName(hamza), 'الهمزة');
      }
      expect(letterWithVowel('م', engine.Haraka.damma), 'الميم المضمومة');
      expect(letterWithVowel('ر', null), 'الراء الساكنة');
    });

    test('how many words lack tashkeel, by the rules of the number', () {
      // The numbers are written in Arabic-Indic digits.
      expect(missingTashkeelSentence(1, 9), 'كلمة واحدة من ٩ تحتاج إلى تشكيل.');
      expect(missingTashkeelSentence(2, 9), 'كلمتان من ٩ تحتاجان إلى تشكيل.');
      expect(missingTashkeelSentence(3, 9), '٣ كلمات من ٩ تحتاج إلى تشكيل.');
      expect(missingTashkeelSentence(8, 9), '٨ كلمات من ٩ تحتاج إلى تشكيل.');
      expect(
        missingTashkeelSentence(10, 12),
        '١٠ كلمات من ١٢ تحتاج إلى تشكيل.',
      );
      expect(missingTashkeelSentence(11, 12), '١١ كلمة من ١٢ تحتاج إلى تشكيل.');
    });
  });

  group('the قافية, row by row', () {
    QafiyaView qafiyaOf(String sadr, String ajuz) =>
        analyzeToView(sadr, ajuz).qafiya!;

    test('a ردف is named', () {
      // مَتْبُولُ: the waw before the rawi.
      final qafiya = qafiyaOf(
        'بَانَتْ سُعَادُ فَقَلْبِي الْيَوْمَ مَتْبُولُ',
        'مُتَيَّمٌ إِثْرَهَا لَمْ يُفْدَ مَكْبُولُ',
      );
      expect(qafiya.row('الردف')!.value, 'الواو');
      expect(qafiya.row('الرويّ')!.value, 'اللام المضمومة · لامية');
      expect(qafiya.row('الوصل')!.value, 'الواو');
      expect(qafiya.row('التأسيس والدخيل'), isNull);
    });

    test('a تأسيس comes with its دخيل', () {
      // الْمَكَارِمُ: an alif, one moving letter, then the rawi.
      final qafiya = qafiyaOf(
        'عَلَى قَدْرِ أَهْلِ الْعَزْمِ تَأْتِي الْعَزَائِمُ',
        'وَتَأْتِي عَلَى قَدْرِ الْكِرَامِ الْمَكَارِمُ',
      );
      expect(qafiya.row('التأسيس والدخيل')!.value, 'الألف · الراء');
      expect(qafiya.row('الرويّ')!.value, 'الميم المضمومة · ميمية');
      expect(qafiya.row('الردف'), isNull);
    });

    test('a قافية مقيدة has no وصل', () {
      final qafiya = qafiyaOf(
        'دَارٌ لِسَلْمَى إِذْ سُلَيْمَى جَارَةٌ',
        'قَفْرٌ تُرَى آيَاتُهَا مِثْلَ الزُّبُرْ',
      );
      expect(qafiya.row('الرويّ')!.value, 'الراء الساكنة · رائية');
      expect(qafiya.row('النوع')!.value, endsWith('مقيدة'));
      expect(qafiya.row('الوصل'), isNull);
    });

    test('no row shows a Latin letter', () {
      for (final verse in engine.sampleVerses) {
        for (final row in qafiyaOf(verse.sadr, verse.ajuz).rows) {
          expect(row.value, isNot(matches(_latin)), reason: verse.sadr);
          expect(row.value, isNotEmpty);
        }
      }
    });
  });
}
