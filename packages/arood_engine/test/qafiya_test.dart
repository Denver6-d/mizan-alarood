// Stage 3: القافية and its letters.
//
// Every expectation is worked out by hand from the definitions (the قافية of
// al-Khalil, the rawi rules, الردف، التأسيس، الوصل، الخروج) on the arudi
// writing of the half, never read off the engine.
import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'meter_verses.dart';
import 'support.dart';
import 'verses.dart';

/// The قافية of [text] written as a second half.
Qafiya qafiyaOf(String text) => analyzeQafiya(ajuz(text))!;

/// What a قافية is expected to be.
class Expected {
  const Expected(
    this.text,
    this.symbols,
    this.type,
    this.rawi,
    this.rawiHaraka,
    this.label, {
    this.ridf,
    this.tasis,
    this.dakhil,
    this.wasl,
    this.khuruj,
    this.alternative,
  });

  final String text;
  final String symbols;
  final QafiyaType type;
  final String rawi;
  final Haraka? rawiHaraka;
  final String label;
  final String? ridf;
  final String? tasis;
  final String? dakhil;
  final String? wasl;
  final String? khuruj;
  final String? alternative;
}

void expectQafiya(Qafiya? found, Expected e) {
  expect(found, isNotNull);
  final q = found!;
  expect(q.text, e.text, reason: 'text');
  expect(q.symbols, e.symbols, reason: 'symbols');
  expect(q.type, e.type, reason: 'type');
  expect(q.rawi.letter, e.rawi, reason: 'rawi');
  expect(q.rawi.haraka, e.rawiHaraka, reason: 'haraka of the rawi');
  expect(q.isMutlaqa, e.rawiHaraka != null, reason: 'مطلقة');
  expect(q.ridf?.letter, e.ridf, reason: 'ردف');
  expect(q.tasis?.letter, e.tasis, reason: 'تأسيس');
  expect(q.dakhil?.letter, e.dakhil, reason: 'دخيل');
  expect(q.wasl?.letter, e.wasl, reason: 'وصل');
  expect(q.khuruj?.letter, e.khuruj, reason: 'خروج');
  expect(q.alternativeRawi?.letter, e.alternative, reason: 'alternative rawi');
  expect(q.label, e.label, reason: 'label');
}

List<QafiyaNoteKind> kindsOf(Qafiya q) => [
  for (final note in q.ambiguities) note.kind,
];

const fatha = Haraka.fatha;
const damma = Haraka.damma;
const kasra = Haraka.kasra;

/// The قافية of each of the ten verses of stage 1, in the order of `verses`.
const stage1 = <Expected>[
  // فَحَوْمَلِ: ح و م ل ي
  Expected(
    'حَوْمَلِي',
    '/0//0',
    QafiyaType.mutadarik,
    'ل',
    kasra,
    'لامية مكسورة',
    wasl: 'ي',
  ), // VERIFY
  // وَالْقَلَمُ: و ل ق ل م و
  Expected(
    'وَلْقَلَمُو',
    '/0///0',
    QafiyaType.mutarakib,
    'م',
    damma,
    'ميمية مضمومة',
    wasl: 'و',
  ), // VERIFY
  // تَوَهُّمِ: و ه ه م ي
  Expected(
    'وَهْهُمِي',
    '/0//0',
    QafiyaType.mutadarik,
    'م',
    kasra,
    'ميمية مكسورة',
    wasl: 'ي',
  ), // VERIFY
  // الْأَنْدَرِينَا: ر ي ن ا
  Expected(
    'رِينَا',
    '/0/0',
    QafiyaType.mutawatir,
    'ن',
    fatha,
    'نونية مفتوحة',
    ridf: 'ي',
    wasl: 'ا',
  ), // VERIFY
  // شَادِ: ش ا د ي
  Expected(
    'شَادِي',
    '/0/0',
    QafiyaType.mutawatir,
    'د',
    kasra,
    'دالية مكسورة',
    ridf: 'ا',
    wasl: 'ي',
  ), // VERIFY
  // رَيْثِي وَعَجَلْ: ث ي و ع ج ل
  Expected(
    'ثِي وَعَجَلْ',
    '/0///0',
    QafiyaType.mutarakib,
    'ل',
    null,
    'لامية ساكنة',
  ), // VERIFY
  // مِثْلَ الزُّبُرْ: ل ز ز ب ر
  Expected(
    'لَزْزُبُرْ',
    '/0//0',
    QafiyaType.mutadarik,
    'ر',
    null,
    'رائية ساكنة',
  ), // VERIFY
  // نِيَامَا: ي ا م ا
  Expected(
    'يَامَا',
    '/0/0',
    QafiyaType.mutawatir,
    'م',
    fatha,
    'ميمية مفتوحة',
    ridf: 'ا',
    wasl: 'ا',
  ), // VERIFY
  // بِهِ صَمَمُ: ه ي ص م م و
  Expected(
    'هِي صَمَمُو',
    '/0///0',
    QafiyaType.mutarakib,
    'م',
    damma,
    'ميمية مضمومة',
    wasl: 'و',
  ), // VERIFY
  // الْمَكَارِمُ: ك ا ر م و
  Expected(
    'كَارِمُو',
    '/0//0',
    QafiyaType.mutadarik,
    'م',
    damma,
    'ميمية مضمومة',
    tasis: 'ا',
    dakhil: 'ر',
    wasl: 'و',
  ), // VERIFY
];

void main() {
  group('القافية of al-Khalil', () {
    test('its kinds, by the moving letters between the two sakin letters', () {
      expect(
        qafiyaTypeOfSymbols('//0/0//0/00'),
        QafiyaType.mutaradif,
      ); // VERIFY
      expect(qafiyaTypeOfSymbols('//0/0//0/0'), QafiyaType.mutawatir); // VERIFY
      expect(
        qafiyaTypeOfSymbols('//0/0//0//0'),
        QafiyaType.mutadarik,
      ); // VERIFY
      expect(
        qafiyaTypeOfSymbols('//0/0//0///0'),
        QafiyaType.mutarakib,
      ); // VERIFY
      expect(
        qafiyaTypeOfSymbols('//0/0//0////0'),
        QafiyaType.mutakawis,
      ); // VERIFY
      expect(qafiyaTypeOfSymbols('/0/////0'), isNull);
      expect(qafiyaTypeOfSymbols('///'), isNull);
      expect(qafiyaTypeOfSymbols(''), isNull);
    });

    test('each kind has its Arabic name', () {
      expect(
        {for (final type in QafiyaType.values) type.movingBetween: type.label},
        {4: 'متكاوس', 3: 'متراكب', 2: 'متدارك', 1: 'متواتر', 0: 'مترادف'},
      );
    });

    test('متكاوس: four moving letters between the sakin letters', () {
      // ق د ض ر ب ك م
      expectQafiya(
        qafiyaOf('قَدْ ضَرَبَكُمْ'),
        const Expected(
          'قَدْ ضَرَبَكُمْ',
          '/0////0',
          QafiyaType.mutakawis,
          'م',
          null,
          'ميمية ساكنة',
        ), // VERIFY
      );
    });

    test('مترادف: the two sakin letters meet', () {
      // د ا ر
      expectQafiya(
        qafiyaOf('هَذِهِ دَارْ'),
        const Expected(
          'دَارْ',
          '/00',
          QafiyaType.mutaradif,
          'ر',
          null,
          'رائية ساكنة',
          ridf: 'ا',
        ), // VERIFY
      );
    });

    test('it may span words', () {
      final q = qafiyaOf('وَبِإِذْنِ اللَّهِ رَيْثِي وَعَجَلْ');
      expect(q.text, 'ثِي وَعَجَلْ'); // VERIFY
      expect(q.units.map((u) => u.sourceWordIndex).toSet(), {2, 3});
    });

    test('its units are the tail of the half', () {
      final half = ajuz('بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ');
      final q = analyzeQafiya(half)!;
      final all = half.defaultReading.units;
      expect(q.units.map((u) => u.letter).join(), 'حوملي');
      expect(q.startIndex, all.length - 5);
      for (var i = 0; i < q.units.length; i++) {
        expect(identical(q.units[i], all[q.startIndex + i]), isTrue);
      }
      // ب س ق ط ل ل و ى ب ي ن د د خ و ل ف ح و م [ل] ي
      expect(q.rawi.unitIndex, 20);
      expect(q.rawi.wordIndex, 4);
      expect(q.wasl!.unitIndex, 21);
    });
  });

  group('the ten verses of stage 1', () {
    test('there is an expectation for each', () {
      expect(stage1, hasLength(verses.length));
    });

    for (var i = 0; i < verses.length; i++) {
      final verse = verses[i];
      test('${verse.meter}: ${verse.ajuz}', () {
        final analysis = analyzeVerse(verse.sadr, verse.ajuz);
        expectQafiya(analysis.qafiya, stage1[i]);
        expect(analysis.qafiya!.ambiguities, isEmpty);
      });
    }
  });

  group('هاء الوصل and الخروج', () {
    test(
      'a pronoun ha after a moving letter is the وصل, its vowel the خروج',
      () {
        final verse = knownVerses.firstWhere(
          (v) => v.poet == 'ابن زريق البغدادي',
        );
        final q = analyzeVerse(verse.sadr, verse.ajuz).qafiya;
        // يَسْمَعُهُ: ي س م ع ه و
        expectQafiya(
          q,
          const Expected(
            'يَسْمَعُهُو',
            '/0///0',
            QafiyaType.mutarakib,
            'ع',
            damma,
            'عينية مضمومة',
            wasl: 'ه',
            khuruj: 'و',
          ), // VERIFY
        );
        expect(q!.ambiguities, isEmpty);
        expect(q.wasl!.haraka, damma);
        expect(q.khuruj!.haraka, isNull);
      },
    );

    test('the pronoun ها: ha is the وصل, its alif the خروج', () {
      // وَأَوَّلُهَا: أ و و ل ه ا
      expectQafiya(
        qafiyaOf('آخِرُهَا مُزْعِجٌ وَأَوَّلُهَا'),
        const Expected(
          'أَوْوَلُهَا',
          '/0///0',
          QafiyaType.mutarakib,
          'ل',
          damma,
          'لامية مضمومة',
          wasl: 'ه',
          khuruj: 'ا',
        ), // VERIFY
      );
    });

    test('a pronoun ha with a sukun is a وصل with no خروج', () {
      // سَاقَهُ قَدَمُهْ: ه و ق د م ه
      final q = qafiyaOf('حَيْثُ تَهْدِي سَاقَهُ قَدَمُهْ');
      expectQafiya(
        q,
        const Expected(
          'هُو قَدَمُهْ',
          '/0///0',
          QafiyaType.mutarakib,
          'م',
          damma,
          'ميمية مضمومة',
          wasl: 'ه',
        ), // VERIFY
      );
      expect(q.wasl!.haraka, isNull);
      expect(q.isMutlaqa, isTrue);
    });

    test('the ha of a ta marbuta at a pause is a وصل', () {
      // فَاطِمَهْ: ف ا ط م ه
      expectQafiya(
        qafiyaOf('يَا فَاطِمَةْ'),
        const Expected(
          'فَاطِمَهْ',
          '/0//0',
          QafiyaType.mutadarik,
          'م',
          fatha,
          'ميمية مفتوحة',
          wasl: 'ه',
          tasis: 'ا',
          dakhil: 'ط',
        ), // VERIFY
      );
    });

    test('a ta marbuta that is pronounced is a ta, and can be the rawi', () {
      // الْحَيَاةِ: ي ا ت ي
      expectQafiya(
        qafiyaOf('فِي الْحَيَاةِ'),
        const Expected(
          'يَاتِي',
          '/0/0',
          QafiyaType.mutawatir,
          'ت',
          kasra,
          'تائية مكسورة',
          ridf: 'ا',
          wasl: 'ي',
        ), // VERIFY
      );
    });

    test('a ha after a sakin letter is the rawi', () {
      // مِنْهُ: م ن ه و
      expectQafiya(
        qafiyaOf('الْخَيْرُ مِنْهُ'),
        const Expected(
          'مِنْهُو',
          '/0/0',
          QafiyaType.mutawatir,
          'ه',
          damma,
          'هائية مضمومة',
          wasl: 'و',
        ), // VERIFY
      );
      // فِيهَا: ف ي ه ا
      expectQafiya(
        qafiyaOf('وَمَا فِيهَا'),
        const Expected(
          'فِيهَا',
          '/0/0',
          QafiyaType.mutawatir,
          'ه',
          fatha,
          'هائية مفتوحة',
          ridf: 'ي',
          wasl: 'ا',
        ), // VERIFY
      );
    });

    test('a ha that belongs to the word is the rawi', () {
      // هَذَا شَبَهُ: ذ ا ش ب ه و
      final q = qafiyaOf('هَذَا شَبَهُ');
      expectQafiya(
        q,
        const Expected(
          'ذَا شَبَهُو',
          '/0///0',
          QafiyaType.mutarakib,
          'ه',
          damma,
          'هائية مضمومة',
          wasl: 'و',
        ), // VERIFY
      );
      expect(q.khuruj, isNull);
      expect(q.ambiguities, isEmpty);
    });

    test('a ha that may be either is read as a pronoun, with a note', () {
      // قَلْبٌ وَلَهُ: ب ن و ل ه و
      final q = qafiyaOf('قَلْبٌ وَلَهُ');
      expect(q.rawi.letter, 'ل'); // VERIFY
      expect(q.rawi.haraka, fatha);
      expect(q.wasl!.letter, 'ه');
      expect(q.khuruj!.letter, 'و');
      expect(kindsOf(q), [QafiyaNoteKind.haMayBeRoot]);
      expect(q.ambiguities.single.word, 'وَلَهُ');
    });

    test('an alif two letters before the rawi is a تأسيس here too', () {
      // هَذَا وَلَهُ: the alif of هذا, then وَ, then the rawi ل. The alif is
      // in another word, so rule 6 adds its own note.
      final q = qafiyaOf('هَذَا وَلَهُ');
      expect(q.rawi.letter, 'ل'); // VERIFY
      expect(q.tasis!.letter, 'ا');
      expect(q.dakhil!.letter, 'و');
      expect(kindsOf(q), [
        QafiyaNoteKind.haMayBeRoot,
        QafiyaNoteKind.tasisAcrossWords,
      ]);
    });
  });

  group('a verse that ends in a long vowel', () {
    test('ياء المتكلم: the letter before it, with the ya as alternative', () {
      // يَا قَلْبِي: ق ل ب ي
      final q = qafiyaOf('يَا قَلْبِي');
      expectQafiya(
        q,
        const Expected(
          'قَلْبِي',
          '/0/0',
          QafiyaType.mutawatir,
          'ب',
          kasra,
          'بائية مكسورة',
          wasl: 'ي',
          alternative: 'ي',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.suffixVowel]);
      expect(q.ambiguities.single.word, 'قَلْبِي');
      expect(q.ambiguities.single.wordIndex, 1);
      expect(q.alternativeRawi!.haraka, isNull);
      expect(q.alternativeRawi!.unitIndex, q.rawi.unitIndex + 1);
    });

    test('ياء المخاطبة', () {
      final q = qafiyaOf('لَا تَجْزَعِي');
      expect(q.rawi.letter, 'ع'); // VERIFY
      expect(q.rawi.haraka, kasra);
      expect(q.alternativeRawi!.letter, 'ي');
      expect(q.label, 'عينية مكسورة');
      expect(kindsOf(q), [QafiyaNoteKind.suffixVowel]);
    });

    test('واو الجماعة: the letter before it, with the waw as alternative', () {
      // قَدْ كَتَبُوا: ق د ك ت ب و
      final q = qafiyaOf('قَدْ كَتَبُوا');
      expectQafiya(
        q,
        const Expected(
          'قَدْ كَتَبُو',
          '/0///0',
          QafiyaType.mutarakib,
          'ب',
          damma,
          'بائية مضمومة',
          wasl: 'و',
          alternative: 'و',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.suffixVowel]);
    });

    test('ألف الاثنين: the letter before it, with the alif as alternative', () {
      // تَجْمُدَا: ت ج م د ا
      final q = qafiyaOf('أَلَا تَجْمُدَا');
      expectQafiya(
        q,
        const Expected(
          'تَجْمُدَا',
          '/0//0',
          QafiyaType.mutadarik,
          'د',
          fatha,
          'دالية مفتوحة',
          wasl: 'ا',
          alternative: 'ا',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.suffixVowel]);
    });

    test('ألف مقصورة: the letter before it, with the alif as alternative', () {
      // أَيْنَ الْهَوَى: ن ل ه و ى
      final q = qafiyaOf('أَيْنَ الْهَوَى');
      expectQafiya(
        q,
        const Expected(
          'نَلْهَوَى',
          '/0//0',
          QafiyaType.mutadarik,
          'و',
          fatha,
          'واوية مفتوحة',
          wasl: 'ا',
          alternative: 'ا',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.finalVowel]);
      expect(q.ambiguities.single.word, 'الْهَوَى');
      expect(q.alternativeRawi!.haraka, isNull);
      expect(q.alternativeRawi!.unitIndex, q.rawi.unitIndex + 1);
      expect(q.isMutlaqa, isTrue);
    });

    test('a ya that belongs to the word', () {
      // هُوَ يَرْمِي: ي ر م ي
      final q = qafiyaOf('هُوَ يَرْمِي');
      expectQafiya(
        q,
        const Expected(
          'يَرْمِي',
          '/0/0',
          QafiyaType.mutawatir,
          'م',
          kasra,
          'ميمية مكسورة',
          wasl: 'ي',
          alternative: 'ي',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.finalVowel]);
    });

    test('a lone second half that ends in الْبَالِي', () {
      // الطَّلَلُ الْبَالِي: ب ا ل ي
      final q = qafiyaOf('أَيُّهَا الطَّلَلُ الْبَالِي');
      expectQafiya(
        q,
        const Expected(
          'بَالِي',
          '/0/0',
          QafiyaType.mutawatir,
          'ل',
          kasra,
          'لامية مكسورة',
          ridf: 'ا',
          wasl: 'ي',
          alternative: 'ي',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.finalVowel]);
      expect(q.ambiguities.single.word, 'الْبَالِي');
    });

    test('a waw that belongs to the word', () {
      // هُوَ يَدْعُو: ي د ع و
      final q = qafiyaOf('هُوَ يَدْعُو');
      expectQafiya(
        q,
        const Expected(
          'يَدْعُو',
          '/0/0',
          QafiyaType.mutawatir,
          'ع',
          damma,
          'عينية مضمومة',
          wasl: 'و',
          alternative: 'و',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.finalVowel]);
    });

    test('an alif that belongs to the word', () {
      // قَدْ دَعَا: ق د د ع ا
      final q = qafiyaOf('قَدْ دَعَا');
      expectQafiya(
        q,
        const Expected(
          'قَدْ دَعَا',
          '/0//0',
          QafiyaType.mutadarik,
          'ع',
          fatha,
          'عينية مفتوحة',
          wasl: 'ا',
          alternative: 'ا',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.finalVowel]);

      final idha = qafiyaOf('وَلَيْسَ إِذَا');
      expect(idha.rawi.letter, 'ذ'); // VERIFY
      expect(idha.alternativeRawi!.letter, 'ا');
    });

    test(
      'with the rawi on the consonant, an alif before it can be a تأسيس',
      () {
        // لَمَّا دَعَا: the alif of لَمَّا, then دَ, then the rawi ع. Rule 6
        // applies, with its note because the alif is in another word.
        final q = qafiyaOf('لَمَّا دَعَا');
        expect(q.rawi.letter, 'ع'); // VERIFY
        expect(q.tasis!.letter, 'ا');
        expect(q.dakhil!.letter, 'د');
        expect(kindsOf(q), [
          QafiyaNoteKind.finalVowel,
          QafiyaNoteKind.tasisAcrossWords,
        ]);
      },
    );

    test('the consonant comes first whether the vowel is a suffix or not', () {
      for (final text in [
        'يَا قَلْبِي', // ياء المتكلم
        'لَا تَجْزَعِي', // ياء المخاطبة
        'قَدْ كَتَبُوا', // واو الجماعة
        'أَلَا تَجْمُدَا', // ألف الاثنين
        'أَيْنَ الْهَوَى', // ألف مقصورة
        'هُوَ يَرْمِي',
        'هُوَ يَدْعُو',
      ]) {
        final q = qafiyaOf(text);
        final last = q.units.last;
        expect(last.isLongVowel, isTrue, reason: text);
        // The rawi is the moving letter before the long vowel ...
        expect(
          q.rawi.unitIndex,
          q.startIndex + q.units.length - 2,
          reason: text,
        );
        expect(q.rawi.isMoving, isTrue, reason: text);
        // ... and the vowel is both the وصل and the alternative.
        expect(q.wasl!.unitIndex, q.rawi.unitIndex + 1, reason: text);
        expect(q.alternativeRawi!.unitIndex, q.wasl!.unitIndex, reason: text);
        expect(q.ambiguities, hasLength(1), reason: text);
      }
    });
  });

  group('the first half as evidence', () {
    /// The قافية of [ajuzText] with [sadrText] as its first half.
    Qafiya withSadr(String sadrText, String ajuzText) =>
        analyzeQafiya(ajuz(ajuzText), sadr: sadr(sadrText))!;

    test('الخنساء: تَجْمُدَا / النَّدَى share the dal', () {
      final verse = knownVerses.firstWhere((v) => v.poet == 'الخنساء');
      final q = analyzeVerse(verse.sadr, verse.ajuz).qafiya;
      // لِصَخْرِ النَّدَى: ر ن ن د ى
      expectQafiya(
        q,
        const Expected(
          'رِنْنَدَى',
          '/0//0',
          QafiyaType.mutadarik,
          'د',
          fatha,
          'دالية مفتوحة',
          wasl: 'ا',
        ), // VERIFY
      );
      expect(q!.alternativeRawi, isNull);
      expect(q.ambiguities, isEmpty);
    });

    test('the same consonant in both halves confirms it', () {
      // قَلْبِي / حُبِّي: ح ب ب ي
      final q = withSadr('يَا قَلْبِي', 'هَذَا حُبِّي');
      expectQafiya(
        q,
        const Expected(
          'حُبْبِي',
          '/0/0',
          QafiyaType.mutawatir,
          'ب',
          kasra,
          'بائية مكسورة',
          wasl: 'ي',
        ), // VERIFY
      );
      expect(q.alternativeRawi, isNull);
      expect(q.ambiguities, isEmpty);
    });

    test('a shared long vowel alone confirms nothing', () {
      // عَيْنِي / قَلْبِي: both end in ي, but after ن and ب.
      final q = withSadr('يَا عَيْنِي', 'يَا قَلْبِي');
      expectQafiya(
        q,
        const Expected(
          'قَلْبِي',
          '/0/0',
          QafiyaType.mutawatir,
          'ب',
          kasra,
          'بائية مكسورة',
          wasl: 'ي',
          alternative: 'ي',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.suffixVowel]);
    });

    test('ألف مقصورة after different consonants stays open', () {
      // الْهُدَى / الْفَتَى: د and ت. The alif is not chosen on its own.
      // هَذَا الْفَتَى is written هَاذَ لْفَتَى: ذ ل ف ت ى
      final q = withSadr('إِلَى الْهُدَى', 'هَذَا الْفَتَى');
      expectQafiya(
        q,
        const Expected(
          'ذَلْفَتَى',
          '/0//0',
          QafiyaType.mutadarik,
          'ت',
          fatha,
          'تائية مفتوحة',
          wasl: 'ا',
          alternative: 'ا',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.finalVowel]);
    });

    test('ألف مقصورة after the same consonant is confirmed', () {
      // الْهُدَى / الْمَدَى: د and د.
      final q = withSadr('إِلَى الْهُدَى', 'طَالَ الْمَدَى');
      expect(q.rawi.letter, 'د'); // VERIFY
      expect(q.rawi.haraka, fatha);
      expect(q.label, 'دالية مفتوحة'); // VERIFY
      expect(q.wasl!.letter, 'ا');
      expect(q.alternativeRawi, isNull);
      expect(q.ambiguities, isEmpty);
    });

    test('it works across the kinds of final vowel', () {
      // واو الجماعة in both halves.
      expect(
        withSadr('قَدْ فَكَّرُوا', 'قَدْ أَبْصَرُوا').alternativeRawi,
        isNull,
      ); // VERIFY
      // ألف الاثنين in the first half, ألف مقصورة in the second.
      expect(
        withSadr('أَلَا تَجْمُدَا', 'أَيْنَ النَّدَى').alternativeRawi,
        isNull,
      ); // VERIFY
      // A plain consonant in the first half, a suffix in the second.
      final q = withSadr('فِي الْقَلْبِ', 'يَا قَلْبِي');
      expect(q.rawi.letter, 'ب');
      expect(q.alternativeRawi, isNull);
    });

    test('other notes are kept when the rawi is confirmed', () {
      // The alif of هذا is a تأسيس in another word; that note is not about
      // the final vowel.
      final q = withSadr('يَا قَلْبِي', 'هَذَا أَبِي');
      expect(q.rawi.letter, 'ب'); // VERIFY
      expect(q.alternativeRawi, isNull);
      expect(kindsOf(q), [QafiyaNoteKind.tasisAcrossWords]);
    });

    test('a verse with nothing to settle is not touched', () {
      final half = ajuz('وَالسَّيْفُ وَالرُّمْحُ وَالْقِرْطَاسُ وَالْقَلَمُ');
      final alone = analyzeQafiya(half)!;
      final withFirst = analyzeQafiya(
        half,
        sadr: sadr('الْخَيْلُ وَاللَّيْلُ وَالْبَيْدَاءُ تَعْرِفُنِي'),
      )!;
      expect(withFirst.text, alone.text);
      expect(withFirst.rawi.letter, 'م');
      expect(withFirst.alternativeRawi, isNull);
      expect(withFirst.ambiguities, isEmpty);
    });

    test('the same consonant with another vowel confirms nothing', () {
      // الْكِتَابَ / قَلْبِي: بَ and بِ.
      final q = withSadr('إِنَّ الْكِتَابَ', 'يَا قَلْبِي');
      expect(q.rawi.letter, 'ب'); // VERIFY
      expect(q.alternativeRawi!.letter, 'ي'); // VERIFY
      expect(kindsOf(q), [QafiyaNoteKind.suffixVowel]);
    });

    test('a first half that ends in a pronounced tanween confirms nothing', () {
      // كِتَابٌ / قَلْبِي: the first half is read كِتَابُنْ.
      for (final first in ['هَذَا كِتَابٌ', 'فِي كِتَابٍ']) {
        final q = withSadr(first, 'يَا قَلْبِي');
        expect(q.rawi.letter, 'ب', reason: first); // VERIFY
        expect(q.alternativeRawi!.letter, 'ي', reason: first); // VERIFY
        expect(kindsOf(q), [QafiyaNoteKind.suffixVowel], reason: first);
      }
    });

    test('the same consonant and vowel still confirm', () {
      // قَلْبِي / حُبِّي.
      final q = withSadr('يَا قَلْبِي', 'هَذَا حُبِّي');
      expect(q.rawi.letter, 'ب'); // VERIFY
      expect(q.alternativeRawi, isNull); // VERIFY
      expect(q.ambiguities, isEmpty);

      for (final poet in ['الخنساء', 'أبو العتاهية']) {
        final verse = knownVerses.firstWhere((v) => v.poet == poet);
        final found = analyzeVerse(verse.sadr, verse.ajuz).qafiya!;
        expect(found.alternativeRawi, isNull, reason: poet); // VERIFY
        expect(found.ambiguities, isEmpty, reason: poet);
      }
    });

    test('an empty first half is no evidence', () {
      final q = withSadr('', 'يَا قَلْبِي');
      expect(q.alternativeRawi!.letter, 'ي');
      expect(q.ambiguities, hasLength(1));
    });

    test('analyzeVerse uses the first half', () {
      // أبو العتاهية: فَكَّرُوا / أَبْصَرُوا.
      final abu = knownVerses.firstWhere((v) => v.poet == 'أبو العتاهية');
      final confirmed = analyzeVerse(abu.sadr, abu.ajuz).qafiya!;
      expect(confirmed.rawi.letter, 'ر'); // VERIFY
      expect(confirmed.alternativeRawi, isNull);
      expect(confirmed.ambiguities, isEmpty);
      expect(confirmed.label, 'رائية مضمومة');

      // عنترة: نَوَاهِلٌ / دَمِي: ل and م, so the ya stays as alternative.
      final antara = knownVerses.firstWhere((v) => v.ajuz.endsWith('دَمِي'));
      final open = analyzeVerse(antara.sadr, antara.ajuz).qafiya!;
      expect(open.rawi.letter, 'م'); // VERIFY
      expect(open.alternativeRawi!.letter, 'ي');
      expect(kindsOf(open), [QafiyaNoteKind.suffixVowel]);
    });

    test('a single line has no first half to confirm it', () {
      final q = analyzeVerse('يَا لَيْتَنِي فِي قَلْبِي').qafiya!;
      expect(q.rawi.letter, 'ب');
      expect(q.alternativeRawi!.letter, 'ي');
    });
  });

  group('what is never the rawi', () {
    test('the letter of an ishba', () {
      final q = qafiyaOf('بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ');
      expect(q.units.last.origin, UnitOrigin.ishbaa);
      expect(q.rawi.letter, 'ل'); // VERIFY
      expect(q.alternativeRawi, isNull);
      expect(q.ambiguities, isEmpty);
    });

    test('ألف الإطلاق after a noun', () {
      // قُلْتُ سَلَامَا: ل ا م ا
      final q = qafiyaOf('قُلْتُ سَلَامَا');
      expectQafiya(
        q,
        const Expected(
          'لَامَا',
          '/0/0',
          QafiyaType.mutawatir,
          'م',
          fatha,
          'ميمية مفتوحة',
          ridf: 'ا',
          wasl: 'ا',
        ), // VERIFY
      );
      expect(q.ambiguities, isEmpty);

      // With the article it cannot be a dual verb.
      final kitab = qafiyaOf('نَقْرَأُ الْكِتَابَا');
      expect(kitab.rawi.letter, 'ب'); // VERIFY
      expect(kitab.alternativeRawi, isNull);
      expect(kitab.wasl!.letter, 'ا');
    });

    test('the alif of نا', () {
      // يَا رَبَّنَا: ر ب ب ن ا
      final q = qafiyaOf('يَا رَبَّنَا');
      expectQafiya(
        q,
        const Expected(
          'رَبْبَنَا',
          '/0//0',
          QafiyaType.mutadarik,
          'ن',
          fatha,
          'نونية مفتوحة',
          wasl: 'ا',
        ), // VERIFY
      );
      expect(q.ambiguities, isEmpty);
    });

    test(
      'a tanween at the rhyme: its vowel is lengthened, the nun is gone',
      () {
        // كِتَابٌ جَدِيدٌ: د ي د و
        final q = qafiyaOf('كِتَابٌ جَدِيدٌ');
        expectQafiya(
          q,
          const Expected(
            'دِيدُو',
            '/0/0',
            QafiyaType.mutawatir,
            'د',
            damma,
            'دالية مضمومة',
            ridf: 'ي',
            wasl: 'و',
          ), // VERIFY
        );
        expect(q.ambiguities, isEmpty);
      },
    );

    test('a tanween that is pronounced: the nun is skipped, with a note', () {
      // Written as a first half, the tanween stays: ج ا ر ت ن.
      final q = analyzeQafiya(sadr('سُلَيْمَى جَارَةٌ'))!;
      expect(q.text, 'جَارَتُنْ');
      expect(q.units.last.origin, UnitOrigin.tanweenNun);
      expect(q.rawi.letter, 'ت'); // VERIFY
      expect(q.rawi.haraka, damma);
      expect(q.wasl, isNull);
      expect(kindsOf(q), [QafiyaNoteKind.tanweenAtEnd]);
    });
  });

  group('الردف', () {
    test('a long vowel before the rawi', () {
      expect(qafiyaOf('قُلْتُ سَلَامَا').ridf!.letter, 'ا'); // VERIFY
      expect(qafiyaOf('كِتَابٌ جَدِيدٌ').ridf!.letter, 'ي'); // VERIFY
      expect(qafiyaOf('هُوَ يَقُولُ').ridf!.letter, 'و'); // VERIFY
    });

    test('a sakin waw or ya after a fatha', () {
      final q = qafiyaOf('طَالَ اللَّيْلُ');
      expect(q.rawi.letter, 'ل'); // VERIFY
      expect(q.ridf!.letter, 'ي');
      expect(q.ridf!.unitIndex, q.rawi.unitIndex - 1);
    });

    test('none when a moving letter stands before the rawi', () {
      expect(qafiyaOf('وَالْقَلَمُ').ridf, isNull); // VERIFY
    });

    test('the first half of a doubled ya is not a ردف', () {
      // عَلِيُّ: ع ل ي ي و
      final q = qafiyaOf('هَذَا عَلِيُّ');
      expect(q.rawi.letter, 'ي'); // VERIFY
      expect(q.rawi.haraka, damma);
      expect(q.ridf, isNull);
      expect(q.label, 'يائية مضمومة');
    });
  });

  group('التأسيس and الدخيل', () {
    test('an alif with one moving letter before the rawi', () {
      final q = qafiyaOf('وَتَأْتِي عَلَى قَدْرِ الْكِرَامِ الْمَكَارِمُ');
      expect(q.tasis!.letter, 'ا'); // VERIFY
      expect(q.dakhil!.letter, 'ر'); // VERIFY
      expect(q.dakhil!.haraka, kasra);
      expect(q.tasis!.unitIndex, q.rawi.unitIndex - 2);
      expect(q.dakhil!.unitIndex, q.rawi.unitIndex - 1);
      expect(q.ridf, isNull);
      expect(q.ambiguities, isEmpty);
    });

    test('never together with a ردف', () {
      for (final text in ['قُلْتُ سَلَامَا', 'فِي الْحَيَاةِ', 'وَالْقَلَمُ']) {
        final q = qafiyaOf(text);
        expect(q.ridf != null && q.tasis != null, isFalse, reason: text);
        expect(q.tasis == null, q.dakhil == null, reason: text);
      }
    });

    test('kept, with a note, when the alif is in another word', () {
      // قُلْ مَا لَكْ: م ا ل ك
      final q = qafiyaOf('قُلْ مَا لَكْ');
      expectQafiya(
        q,
        const Expected(
          'مَا لَكْ',
          '/0/0',
          QafiyaType.mutawatir,
          'ك',
          null,
          'كافية ساكنة',
          tasis: 'ا',
          dakhil: 'ل',
        ), // VERIFY
      );
      expect(kindsOf(q), [QafiyaNoteKind.tasisAcrossWords]);
      expect(q.tasis!.wordIndex, 1);
      expect(q.rawi.wordIndex, 2);
    });
  });

  group('the name of the poem', () {
    test('there is a name for each of the 28 letters and for the hamza', () {
      const letters = 'ابتثجحخدذرزسشصضطظعغفقكلمنهوي';
      expect(letters.length, 28);
      expect(rawiNames.keys.toSet(), {...letters.split(''), 'ء'});
      expect(rawiNames, hasLength(29));
      for (final name in rawiNames.values) {
        expect(name.endsWith('ية'), isTrue, reason: name);
      }
      expect(rawiNames.values.toSet(), hasLength(29));
    });

    test('the names asked for', () {
      expect(
        [for (final letter in 'لمنعربدستء'.split('')) rawiNames[letter]],
        [
          'لامية',
          'ميمية',
          'نونية',
          'عينية',
          'رائية',
          'بائية',
          'دالية',
          'سينية',
          'تائية',
          'همزية',
        ],
      );
    });

    test('a hamza on any seat is a hamza', () {
      // السَّمَاءِ: م ا ء ي
      expectQafiya(
        qafiyaOf('فِي السَّمَاءِ'),
        const Expected(
          'مَاءِي',
          '/0/0',
          QafiyaType.mutawatir,
          'ء',
          kasra,
          'همزية مكسورة',
          ridf: 'ا',
          wasl: 'ي',
        ), // VERIFY
      );
      // قَدْ بَدَأْ: ق د ب د أ
      final q = qafiyaOf('قَدْ بَدَأْ');
      expect(q.units.last.letter, 'أ');
      expect(q.rawi.letter, 'ء'); // VERIFY
      expect(q.label, 'همزية ساكنة');
    });

    test('a poem whose rawi is the alif is a مقصورة', () {
      // No single verse chooses the alif by itself any more, so the قافية
      // is built by hand, as a later stage would once a poem settles on it.
      final half = ajuz('أَيْنَ الْهَوَى');
      final found = analyzeQafiya(half)!;
      final alif = found.alternativeRawi!;
      expect(alif.letter, 'ا');
      final maqsura = Qafiya(
        units: found.units,
        startIndex: found.startIndex,
        type: found.type,
        rawi: alif,
        alternativeRawi: null,
        wasl: null,
        khuruj: null,
        ridf: null,
        tasis: null,
        dakhil: null,
        ambiguities: const [],
      );
      expect(maqsura.label, 'مقصورة'); // VERIFY
      expect(maqsura.isMutlaqa, isFalse);
      // The same verse on its consonant keeps the usual name.
      expect(found.label, 'واوية مفتوحة'); // VERIFY
    });

    test('the vowel of the rawi, or ساكنة', () {
      expect(qafiyaOf('فِي الْقَلَمِ').label, 'ميمية مكسورة'); // VERIFY
      expect(qafiyaOf('هَذَا الْقَلَمُ').label, 'ميمية مضمومة'); // VERIFY
      expect(qafiyaOf('إِنَّ الْقَلَمَ').label, 'ميمية مفتوحة'); // VERIFY
      expect(qafiyaOf('هَذَا الْقَلَمْ').label, 'ميمية ساكنة'); // VERIFY
      expect(qafiyaOf('هَذَا الْقَلَمْ').isMutlaqa, isFalse);
      expect(qafiyaOf('هَذَا الْقَلَمُ').isMutlaqa, isTrue);
    });
  });

  group('the origin of units', () {
    List<UnitOrigin> origins(String text) => [
      for (final unit in sadr(text).units) unit.origin,
    ];
    const written = UnitOrigin.written;
    const added = UnitOrigin.addedLetter;
    const ishbaa = UnitOrigin.ishbaa;
    const nun = UnitOrigin.tanweenNun;

    test('letters of the text are written', () {
      expect(origins('لَمْ يَكْتُبْ'), List.filled(6, written));
      // Both halves of a doubled letter.
      expect(origins('مَدَّ'), [written, written, written, ishbaa]);
      // A dagger alif is written, as a mark.
      expect(origins('هَ$daggerAlifذَا'), List.filled(4, written));
    });

    test('the long vowel of an ishba', () {
      expect(origins('ذَهَبَ').last, ishbaa);
      // After the pronoun ha and after the mim of the plural.
      expect(origins('لَهُ مَالٌ')[2], ishbaa);
      expect(origins('لَهُمُ مَالٌ')[3], ishbaa);
    });

    test('the nun of a tanween', () {
      final all = origins('كِتَابٌ جَدِيدٌ');
      expect(all[4], nun);
      expect(all.last, nun);
      expect(all.where((origin) => origin == nun), hasLength(2));
    });

    test('a letter that is pronounced but not written', () {
      expect(origins('هَذَا'), [written, added, written, written]);
      expect(origins('لَكِنْ'), [written, added, written, written]);
      // أ ل ل ا ه و
      expect(origins('اللَّهُ'), [
        written,
        written,
        written,
        added,
        written,
        ishbaa,
      ]);
      // د ا و و د و
      expect(origins('دَاوُدُ'), [
        written,
        written,
        written,
        added,
        written,
        ishbaa,
      ]);
    });

    test('a pronounced hamzat al-wasl is a written letter', () {
      expect(origins('اسْمَعْ').first, written);
    });
  });

  group('in analyzeVerse', () {
    test('the قافية is read on the second half', () {
      final analysis = analyzeVerse(verses.first.sadr, verses.first.ajuz);
      final q = analysis.qafiya!;
      expect(q.text, 'حَوْمَلِي');
      final reading = analysis.best!.ajuzReading!;
      expect(q.startIndex + q.units.length, reading.units.length);
      expect(identical(q.units.last, reading.units.last), isTrue);
    });

    test('it follows the reading the best candidate chose', () {
      // مجزوء الكامل only when the alif of أنا is silent: reading 1.
      final analysis = analyzeVerse(
        'وَإِذَا نَطَقْتُ فَإِنَّنِي',
        'أَنَا صَخْرَةُ الْوَادِي إِذَا',
      );
      final best = analysis.best!;
      expect('${best.meter.name} ${best.form.name}', 'الكامل مجزوء');
      expect(best.ajuzReadingIndex, 1);
      final reading = best.ajuzReading!;
      expect(
        reading.units.length,
        analysis.ajuz.defaultReading.units.length - 1,
      );

      final q = analysis.qafiya!;
      expect(q.startIndex + q.units.length, reading.units.length);
      for (var i = 0; i < q.units.length; i++) {
        expect(identical(q.units[i], reading.units[q.startIndex + i]), isTrue);
      }
      // إِذَا: the dhal, with the alif as alternative. The first half ends in
      // فَإِنَّنِي, whose consonant is ن, so nothing is confirmed.
      expect(q.rawi.letter, 'ذ'); // VERIFY
      expect(q.rawi.unitIndex, reading.units.length - 2);
      expect(q.alternativeRawi!.letter, 'ا');
      expect(q.alternativeRawi!.unitIndex, reading.units.length - 1);
    });

    test('on a single line it is read on the line', () {
      final analysis = analyzeVerse('الْحَمْدُ لِلَّهِ الْوَهُوبِ الْمُجْزِلِ');
      // الْمُجْزِلِ: م ج ز ل ي
      expectQafiya(
        analysis.qafiya,
        const Expected(
          'مُجْزِلِي',
          '/0//0',
          QafiyaType.mutadarik,
          'ل',
          kasra,
          'لامية مكسورة',
          wasl: 'ي',
        ), // VERIFY
      );
    });

    test('when no meter fits it is read on the default reading', () {
      final analysis = analyzeVerse(
        'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِبٍ وَمَنْزِلِ',
        'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ',
      );
      expect(analysis.fits, isFalse);
      expect(analysis.qafiya!.text, 'حَوْمَلِي');
      expect(
        identical(
          analysis.qafiya!.units.last,
          analysis.ajuz.defaultReading.units.last,
        ),
        isTrue,
      );
    });

    test('an empty verse has none', () {
      expect(analyzeVerse('', '').qafiya, isNull);
      expect(analyzeQafiya(ajuz('')), isNull);
    });

    test('every well-known verse has a قافية with a kind and a name', () {
      for (final verse in knownVerses) {
        final q = analyzeVerse(verse.sadr, verse.ajuz).qafiya;
        expect(q, isNotNull, reason: verse.sadr);
        expect(q!.type, isNotNull, reason: verse.sadr);
        expect(q.units.last.isMoving, isFalse, reason: verse.sadr);
        expect(
          rawiNames.containsKey(q.rawi.letter),
          isTrue,
          reason: verse.sadr,
        );
        expect(q.label.startsWith(rawiNames[q.rawi.letter]!), isTrue);
        // A moving rawi always has a وصل here: every half ends in a pause.
        expect(q.isMutlaqa, q.wasl != null, reason: verse.sadr);
      }
    });
  });

  group('purity', () {
    test('reading the قافية changes nothing in the half', () {
      final half = ajuz('يَا قَلْبِي');
      final unitsBefore = List.of(half.units);
      final first = analyzeQafiya(half)!;
      final second = analyzeQafiya(half)!;
      expect(half.ambiguities, isEmpty);
      expect(half.units, hasLength(unitsBefore.length));
      for (var i = 0; i < unitsBefore.length; i++) {
        expect(identical(half.units[i], unitsBefore[i]), isTrue);
      }
      expect(second.text, first.text);
      expect(second.label, first.label);
      expect(kindsOf(second), kindsOf(first));
    });

    test('the result cannot be modified', () {
      final q = qafiyaOf('يَا قَلْبِي');
      expect(() => q.units.removeLast(), throwsUnsupportedError);
      expect(() => q.ambiguities.clear(), throwsUnsupportedError);
    });

    test('the notes of the قافية are kept apart from those of the writing', () {
      final analysis = analyzeVerse('يَا عَيْنِي', 'يَا قَلْبِي');
      expect(analysis.qafiya!.ambiguities, hasLength(1));
      expect(analysis.ajuz.ambiguities, isEmpty);
    });
  });
}
