// Stage 2 on real text: analyzeVerse on well-known verses, on verses that
// need a reading other than the default, and on verses broken on purpose.
import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'meter_verses.dart';
import 'support.dart';
import 'verses.dart';

String formOf(MeterCandidate candidate) =>
    '${candidate.meter.name} ${candidate.form.name}';

/// A verse of a known meter with one letter added to or taken from one word.
class BrokenVerse {
  const BrokenVerse({
    required this.meter,
    required this.edit,
    required this.sadr,
    required this.ajuz,
    required this.brokenHalf,
    required this.editedWord,
    required this.unitIndex,
    required this.kind,
  });

  /// The meter of the verse before the edit.
  final String meter;

  /// What was done to it.
  final String edit;

  final String sadr;
  final String ajuz;

  /// The half that holds the edited word.
  final HalfPosition brokenHalf;

  /// Index of the edited word in that half.
  final int editedWord;

  /// The unit at which the half first leaves the meter, counted by hand on
  /// the arudi writing of the edited half.
  final int unitIndex;

  final MismatchKind kind;
}

const brokenVerses = <BrokenVerse>[
  BrokenVerse(
    meter: 'الطويل',
    edit: 'حَبِيبٍ → حَبِبٍ (ي dropped)',
    sadr: 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِبٍ وَمَنْزِلِ',
    ajuz: 'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ',
    brokenHalf: HalfPosition.sadr,
    editedWord: 4,
    // ق ف ا ن ب ك م ن ذ ك ر ى ح ب [ب]: a sakin is due after حَبِ.
    unitIndex: 14,
    kind: MismatchKind.missingSakin,
  ),
  BrokenVerse(
    meter: 'الوافر',
    edit: 'بِصَحْنِكِ → وَبِصَحْنِكِ (و added)',
    sadr: 'أَلَا هُبِّي وَبِصَحْنِكِ فَاصْبَحِينَا',
    ajuz: 'وَلَا تُبْقِي خُمُورَ الْأَنْدَرِينَا',
    brokenHalf: HalfPosition.sadr,
    editedWord: 2,
    // أ ل ا ه ب ب ي و ب [ص]: a third moving letter where a sakin is due.
    unitIndex: 9,
    kind: MismatchKind.extraMoving,
  ),
  BrokenVerse(
    meter: 'الكامل',
    edit: 'الشُّعَرَاءُ → الشُّعَرَءُ (ا dropped)',
    sadr: 'هَلْ غَادَرَ الشُّعَرَءُ مِنْ مُتَرَدَّمِ',
    ajuz: 'أَمْ هَلْ عَرَفْتَ الدَّارَ بَعْدَ تَوَهُّمِ',
    brokenHalf: HalfPosition.sadr,
    editedWord: 2,
    // ه ل غ ا د ر ش ش ع ر [ء]: a sakin is due after شُعَرَ.
    unitIndex: 10,
    kind: MismatchKind.missingSakin,
  ),
  BrokenVerse(
    meter: 'الرمل',
    edit: 'رَيْثِي → وَرَيْثِي (و added)',
    sadr: 'إِنَّ تَقْوَى رَبِّنَا خَيْرُ نَفَلْ',
    ajuz: 'وَبِإِذْنِ اللَّهِ وَرَيْثِي وَعَجَلْ',
    brokenHalf: HalfPosition.ajuz,
    editedWord: 2,
    // و ب إ ذ ن ل ل ا ه و [ر]: a third moving letter where a sakin is due.
    unitIndex: 10,
    kind: MismatchKind.extraMoving,
  ),
  BrokenVerse(
    meter: 'البسيط',
    edit: 'وَاللَّيْلُ → اللَّيْلُ (و dropped)',
    sadr: 'الْخَيْلُ اللَّيْلُ وَالْبَيْدَاءُ تَعْرِفُنِي',
    ajuz: 'وَالسَّيْفُ وَالرُّمْحُ وَالْقِرْطَاسُ وَالْقَلَمُ',
    brokenHalf: HalfPosition.sadr,
    editedWord: 1,
    // أ ل خ ي ل [ل]: a moving letter is due after الْخَيْلُ.
    unitIndex: 5,
    kind: MismatchKind.missingMoving,
  ),
  BrokenVerse(
    meter: 'المتقارب',
    edit: 'رَوْبَى → رَبَى (و dropped)',
    sadr: 'فَأَمَّا تَمِيمٌ تَمِيمُ بْنُ مُرٍّ',
    ajuz: 'فَأَلْفَاهُمُ الْقَوْمُ رَبَى نِيَامَا',
    brokenHalf: HalfPosition.ajuz,
    editedWord: 2,
    // ف أ ل ف ا ه م ل ق و م ر [ب]: a sakin is due after مُ رَ.
    unitIndex: 12,
    kind: MismatchKind.missingSakin,
  ),
];

void main() {
  group('well-known verses', () {
    test('there are at least two for every meter', () {
      final perMeter = <String, int>{};
      for (final verse in knownVerses) {
        perMeter[verse.meter] = (perMeter[verse.meter] ?? 0) + 1;
      }
      for (final meter in meters) {
        expect(
          perMeter[meter.name] ?? 0,
          greaterThanOrEqualTo(2),
          reason: meter.name,
        );
      }
      expect(knownVerses.length, greaterThanOrEqualTo(32));
    });

    test('the shorter forms are covered', () {
      final forms = {for (final v in knownVerses) '${v.meter} ${v.form}'};
      expect(
        forms,
        containsAll([
          'الكامل مجزوء',
          'الرمل مجزوء',
          'البسيط مجزوء',
          'الوافر مجزوء',
          'الرجز مشطور',
        ]),
      );
    });

    for (final verse in knownVerses) {
      final title = verse.ajuz.isEmpty
          ? verse.sadr
          : '${verse.sadr} / ${verse.ajuz}';
      test('${verse.meter} ${verse.form} (${verse.poet}): $title', () {
        final analysis = analyzeVerse(verse.sadr, verse.ajuz);
        expect(
          analysis.fits,
          isTrue,
          reason:
              'no meter fits\n'
              '${analysis.sadr.aroodiText}  ${analysis.sadr.symbols}\n'
              '${analysis.ajuz.aroodiText}  ${analysis.ajuz.symbols}\n'
              'nearest: ${analysis.breakReport?.meter.name} '
              '${analysis.breakReport?.form.name}',
        );
        final best = analysis.best!;
        expect(formOf(best), '${verse.meter} ${verse.form}'); // VERIFY
        expect(best.isMusarra, verse.isMusarra); // VERIFY
        expect(analysis.breakReport, isNull);
      });
    }

    test('مخلع البسيط is the مجزوء with خبن+قطع at both ends', () {
      final verse = knownVerses.firstWhere((v) => v.poet.contains('مخلع'));
      final best = analyzeVerse(verse.sadr, verse.ajuz).best!;
      expect(best.arud.name, 'فعولن');
      expect(best.arud.changeNames, ['خبن', 'قطع']);
      expect(best.darb.changeNames, ['خبن', 'قطع']);
    });
  });

  group('the verses of stage 1', () {
    for (final verse in verses) {
      test('${verse.meter} (${verse.poet}): ${verse.sadr}', () {
        final analysis = analyzeVerse(verse.sadr, verse.ajuz);
        expect(analysis.fits, isTrue);
        expect(analysis.best!.meter.name, verse.meter); // VERIFY

        // The feet found are the feet the verse was scanned on by hand.
        final best = analysis.best!;
        expect(
          best.sadrFeet.map((foot) => foot.symbols).join(),
          symbolsOfFeet(verse.sadrFeet),
        );
        expect(
          best.ajuzFeet.map((foot) => foot.symbols).join(),
          symbolsOfFeet(verse.ajuzFeet),
        );
        expect(
          [for (final foot in best.sadrFeet) foot.symbols],
          [for (final foot in verse.sadrFeet) symbolsOfFoot(foot)],
        );
        expect(
          [for (final foot in best.ajuzFeet) foot.symbols],
          [for (final foot in verse.ajuzFeet) symbolsOfFoot(foot)],
        );
      });
    }
  });

  group('analyzeVerse', () {
    const sadrText = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ';
    const ajuzText = 'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ';

    test('carries the stage 1 result unchanged', () {
      final analysis = analyzeVerse(sadrText, ajuzText);
      final stage1 = writer.convertVerse(sadr: sadrText, ajuz: ajuzText);
      expect(analysis.sadr.aroodiText, stage1.sadr.aroodiText);
      expect(analysis.sadr.symbols, stage1.sadr.symbols);
      expect(analysis.ajuz.aroodiText, stage1.ajuz.aroodiText);
      expect(analysis.ajuz.symbols, stage1.ajuz.symbols);
      expect(analysis.writing.sadr.position, HalfPosition.sadr);
      expect(analysis.writing.ajuz.position, HalfPosition.ajuz);
      expect(analysis.sadr.ambiguities, isEmpty);
    });

    test('names the meter, the form, the عروض and the ضرب', () {
      final best = analyzeVerse(sadrText, ajuzText).best!;
      expect(best.meter.name, 'الطويل');
      expect(best.meter.number, 1);
      expect(best.form.name, 'تام');
      expect(best.arud.name, 'مفاعلن');
      expect(best.arud.changeNames, ['قبض']);
      expect(best.darb.name, 'مفاعلن');
      expect(best.arudNumber, 1);
      expect(best.darbNumber, 2);
      expect(best.isMusarra, isFalse);
    });

    test('gives the feet of each half with their units and changes', () {
      final best = analyzeVerse(sadrText, ajuzText).best!;
      expect(
        [for (final foot in best.sadrFeet) foot.name],
        ['فعولن', 'مفاعيلن', 'فعولن', 'مفاعلن'],
      );
      expect(
        [for (final foot in best.ajuzFeet) foot.name],
        ['فعولن', 'مفاعيلن', 'فعولُ', 'مفاعلن'],
      );
      expect(
        [for (final foot in best.ajuzFeet) foot.changeNames],
        [
          [],
          [],
          ['قبض'],
          ['قبض'],
        ],
      );
      // 2 for the قبض of the عروض and ضرب, 1 for فعولُ.
      expect(best.cost, 3);

      // قِفَا نَبْ | كِ مِنْ ذِكْرَى | حَبِيبِنْ | وَمَنْزِلِي
      String letters(ScannedFoot foot) => best.sadrReading.units
          .sublist(foot.start, foot.end)
          .map((unit) => unit.letter)
          .join();
      expect(
        [for (final foot in best.sadrFeet) letters(foot)],
        ['قفانب', 'كمنذكرى', 'حبيبن', 'ومنزلي'],
      );
      // The ranges follow one another and cover the half.
      expect(best.sadrFeet.first.start, 0);
      for (var i = 1; i < best.sadrFeet.length; i++) {
        expect(best.sadrFeet[i].start, best.sadrFeet[i - 1].end);
      }
      expect(best.sadrFeet.last.end, best.sadrReading.units.length);
      expect(best.ajuzFeet.last.end, best.ajuzReading!.units.length);
    });

    test('sorts candidates by cost, then by the order of the meters', () {
      final analysis = analyzeVerse(
        'دَارٌ لِسَلْمَى إِذْ سُلَيْمَى جَارَةٌ',
        'قَفْرٌ تُرَى آيَاتُهَا مِثْلَ الزُّبُرْ',
      );
      expect(analysis.candidates.map(formOf), ['الرجز تام', 'الكامل تام']);
      expect(analysis.candidates.map((c) => c.cost), [0, 6]);
    });

    test('a single line is matched against single-line forms', () {
      final analysis = analyzeVerse('الْحَمْدُ لِلَّهِ الْوَهُوبِ الْمُجْزِلِ');
      expect(analysis.candidates.map(formOf), ['الرجز مشطور']);
      final best = analysis.best!;
      expect(best.ajuzReading, isNull);
      expect(best.ajuzFeet, isEmpty);
      expect(best.sadrFeet, hasLength(3));
      expect(analysis.ajuz.units, isEmpty);
    });

    test('an empty verse has no candidate and no break', () {
      final analysis = analyzeVerse('', '');
      expect(analysis.fits, isFalse);
      expect(analysis.best, isNull);
      expect(analysis.candidates, isEmpty);
      expect(analysis.breakReport, isNull);
    });
  });

  group('readings', () {
    test('a verse that fits only when the alif of أنا is silent', () {
      final analysis = analyzeVerse(
        'أَنَا صَخْرَةُ الْوَادِي إِذَا مَا زُوحِمَتْ',
        'وَإِذَا نَطَقْتُ فَإِنَّنِي الْجَوْزَاءُ',
      );
      // The default reading keeps the alif: //0/0//0, which is no كامل.
      expect(analysis.sadr.symbols.startsWith('//0/0//0'), isTrue);
      expect(analysis.sadr.readingCount, 2);

      final best = analysis.best!;
      expect(formOf(best), 'الكامل تام');
      expect(best.sadrReadingIndex, 1);
      expect(best.ajuzReadingIndex, 0);
      expect(best.sadrReading.symbols, '///0//0/0/0//0/0/0//0');
      expect(best.sadrReading.aroodiText.startsWith('أَنَ صَخْرَتُ'), isTrue);
      expect(best.sadrFeet.first.name, 'متفاعلن');
      expect(best.sadrFeet.first.end, 7);
      // No candidate uses the default reading of the first half.
      expect(
        analysis.candidates.where((c) => c.sadrReadingIndex == 0),
        isEmpty,
      );
    });

    test('a verse that fits only when the mim of the plural is lengthened', () {
      final analysis = analyzeVerse(
        'لَكُمُ كِتَابٌ وَاضِحٌ',
        'وَلَنَا كِتَابٌ وَاضِحُ',
      );
      // Default: the mim stays short, لَ كُ مُ كِ تَ ا: /////0.
      expect(analysis.sadr.symbols.startsWith('/////0'), isTrue);

      final best = analysis.best!;
      expect(formOf(best), 'الكامل مجزوء');
      expect(best.sadrReadingIndex, 1);
      expect(
        best.sadrReading.aroodiText.startsWith('لَكُمُو كِتَابُنْ'),
        isTrue,
      );
      expect(best.sadrReading.symbols, '///0//0/0/0//0');
    });

    test('a verse that fits on the default reading uses it', () {
      final analysis = analyzeVerse(
        'لِلْفَتَى عَقْلٌ يَعِيشُ بِهِ',
        'حَيْثُ تَهْدِي سَاقَهُ قَدَمُهْ',
      );
      // سَاقَهُ has an optional waw, on by default: سَاقَهُو is فاعلن.
      expect(analysis.ajuz.readingCount, 2);
      expect(analysis.best!.ajuzReadingIndex, 0);
      expect(analysis.candidates, hasLength(1));
    });
  });

  group('breaks', () {
    test('six different meters are broken', () {
      expect({for (final verse in brokenVerses) verse.meter}, hasLength(6));
    });

    for (final verse in brokenVerses) {
      test('${verse.meter}: ${verse.edit}', () {
        final analysis = analyzeVerse(verse.sadr, verse.ajuz);
        expect(analysis.fits, isFalse);
        final report = analysis.breakReport!;
        expect(report.meter.name, verse.meter);
        expect(report.distance, 1);

        final sadrBroken = verse.brokenHalf == HalfPosition.sadr;
        final broken = sadrBroken ? report.sadr : report.ajuz!;
        final sound = sadrBroken ? report.ajuz! : report.sadr;
        expect(sound.distance, 0);
        expect(sound.isBroken, isFalse);
        expect(sound.mismatch, isNull);
        expect(broken.distance, 1);
        expect(broken.isBroken, isTrue);

        final mismatch = broken.mismatch!;
        // The break is reported in the very word that was edited.
        expect(mismatch.sourceWordIndex, verse.editedWord);
        expect(mismatch.unitIndex, verse.unitIndex);
        expect(mismatch.kind, verse.kind);

        // The broken half is compared on its default reading, and the unit
        // reported belongs to the edited word.
        final half = sadrBroken ? analysis.sadr : analysis.ajuz;
        expect(broken.readingIndex, 0);
        expect(broken.reading.symbols, half.symbols);
        expect(
          half.defaultReading.units[mismatch.unitIndex].sourceWordIndex,
          verse.editedWord,
        );
        // The closest pattern is one edit away and is cut into feet.
        expect(broken.closestSymbols, isNot(half.symbols));
        expect(
          broken.closestFeet.map((foot) => foot.symbols).join(),
          broken.closestSymbols,
        );
      });
    }

    test('the closest pattern of a broken half is the verse as it was', () {
      // قفا نبك with حَبِيبٍ restored: فعولن مفاعيلن فعولن مفاعلن.
      final report = analyzeVerse(
        brokenVerses.first.sadr,
        brokenVerses.first.ajuz,
      ).breakReport!;
      expect(report.form.name, 'تام');
      expect(report.sadr.closestSymbols, '//0/0//0/0/0//0/0//0//0');
      expect(
        [for (final foot in report.sadr.closestFeet) foot.name],
        ['فعولن', 'مفاعيلن', 'فعولن', 'مفاعلن'],
      );
      expect(report.ajuz!.closestSymbols, report.ajuz!.reading.symbols);
    });

    test('each kind of mismatch has an Arabic label', () {
      for (final kind in MismatchKind.values) {
        expect(kind.label, isNotEmpty);
      }
    });

    test('a broken single line is set against single-line forms', () {
      // الْوَهُوبِ → الْوَهُبِ: مشطور الرجز with a sakin missing.
      final analysis = analyzeVerse('الْحَمْدُ لِلَّهِ الْوَهُبِ الْمُجْزِلِ');
      expect(analysis.fits, isFalse);
      final report = analysis.breakReport!;
      expect(report.meter.name, 'الرجز');
      expect(report.form.name, 'مشطور');
      expect(report.ajuz, isNull);
      expect(report.sadr.mismatch!.sourceWordIndex, 2);
    });

    test('a broken verse with تصريع is set against the ضرب it imitates', () {
      // بانت سعاد, with a و added to فَقَلْبِي: دُ وَ فَ قَ لْ has four
      // moving letters where فعِلن has three.
      final analysis = analyzeVerse(
        'بَانَتْ سُعَادُ وَفَقَلْبِي الْيَوْمَ مَتْبُولُ',
        'مُتَيَّمٌ إِثْرَهَا لَمْ يُفْدَ مَكْبُولُ',
      );
      expect(analysis.fits, isFalse);
      final report = analysis.breakReport!;
      expect(report.meter.name, 'البسيط');
      // Set against the regular عروض فعِلن the half would be two edits away.
      expect(report.isMusarra, isTrue);
      expect(report.distance, 1);
      expect(report.sadr.closestFeet.last.name, 'فعْلن');
      // The edited word is where the break is reported.
      expect(report.sadr.mismatch!.sourceWordIndex, 2);
      // دُ وَ فَ قَ لْ (////0) is one edit from two feet: فعِلن (///0, a
      // moving letter too many) and فاعلن (/0//0, the و should be sakin).
      // Of two equally near patterns the cheaper wins, and فاعلن is the
      // unchanged foot: ب ا ن ت س ع ا د [و].
      expect(report.sadr.closestFeet[1].name, 'فاعلن');
      expect(report.sadr.mismatch!.unitIndex, 8);
      expect(report.sadr.mismatch!.kind, MismatchKind.movingForSakin);
    });

    test('dropping a letter does not always break a verse', () {
      // بَانَتْ → بَنَتْ turns مستفعلن into متفعلن, which is a lawful خبن.
      final analysis = analyzeVerse(
        'بَنَتْ سُعَادُ فَقَلْبِي الْيَوْمَ مَتْبُولُ',
        'مُتَيَّمٌ إِثْرَهَا لَمْ يُفْدَ مَكْبُولُ',
      );
      expect(analysis.fits, isTrue);
      expect(analysis.best!.meter.name, 'البسيط');
      expect(analysis.best!.sadrFeet.first.changeNames, ['خبن']);
    });

    test('text that is far from every meter still gets a nearest form', () {
      final analysis = analyzeVerse(
        'ذَهَبَ الْوَلَدُ إِلَى الْمَدْرَسَةِ',
        'ثُمَّ عَادَ',
      );
      expect(analysis.fits, isFalse);
      final report = analysis.breakReport!;
      expect(report.distance, greaterThan(1));
      expect(report.sadr.distance + report.ajuz!.distance, report.distance);
    });
  });

  group('speed', () {
    const sadrText = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ';
    const ajuzText = 'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ';

    double millisecondsPerCall(String sadr, String ajuz) {
      for (var i = 0; i < 50; i++) {
        analyzeVerse(sadr, ajuz);
      }
      const runs = 200;
      final watch = Stopwatch()..start();
      for (var i = 0; i < runs; i++) {
        analyzeVerse(sadr, ajuz);
      }
      watch.stop();
      return watch.elapsedMicroseconds / runs / 1000;
    }

    test('a verse that fits takes less than 20 ms once warm', () {
      final ms = millisecondsPerCall(sadrText, ajuzText);
      printOnFailure('analyzeVerse: ${ms.toStringAsFixed(3)} ms per call');
      expect(ms, lessThan(20));
    });

    test('a broken verse takes less than 20 ms once warm', () {
      final ms = millisecondsPerCall(
        brokenVerses.first.sadr,
        brokenVerses.first.ajuz,
      );
      printOnFailure('analyzeVerse: ${ms.toStringAsFixed(3)} ms per call');
      expect(ms, lessThan(20));
    });
  });
}
