// One half weighed on its own (analyzeHalf): the line of a مشطور or a
// منهوك, or a sadr or an ajuz of any meter, as a poet checks it while
// composing.
//
// The single-line forms and their last feet, as the sources give them:
//
// - الرجز: مشطور, مستفعلن مستفعلن مستفعلن, its عروض its ضرب; منهوك,
//   مستفعلن مستفعلن, the same. (al-Damamini, al-ʿUyun al-ghamiza ʿala
//   khabaya al-Ramiza, «العروض الثالثة مشطورة وضربها مثلها، والرابعة
//   منهوكة وضربها مثلها», shamela.ws/book/5421/63.)
// - السريع: مشطور, مستفعلن مستفعلن مفعولاتْ, موقوف (مفعولانْ) or مكشوف
//   (مفعولن), with خبن allowed in that foot: فعولانْ, فعولن (ibid. /67;
//   al-Mustansiriyya University, lecture on السريع).
// - المنسرح: منهوك, مستفعلن مفعولاتْ, موقوف (مفعولانْ) or مكشوف (مفعولن)
//   (ibid. /68). al-Akhfash held it was not poetry; Ibn Barri that it is.
import 'package:arood_engine/arood_engine.dart';
import 'package:arood_engine/src/meters/pattern_index.dart';
import 'package:test/test.dart';

import 'guided_diacritizer_test.dart' show qifaAjuz, qifaSadr, rowsOf;
import 'half_cases.dart';
import 'meters_test.dart' show darbCases, sym;

/// What [text] is first found to be: «الرجز مشطور line».
String firstOf(String text) {
  final best = analyzeHalf(text).best!;
  return '${best.meter.name} ${best.form.name} ${best.role.name}';
}

void main() {
  group('every half of the tables, on its own', () {
    test('each first half fits its meter as a sadr, each second half as '
        'an ajuz, each single line as a line', () {
      var count = 0;
      for (final form in PatternIndex.instance.forms) {
        for (final pattern in form.all) {
          final role = switch (pattern.role) {
            PatternRole.arud => HalfRole.sadr,
            PatternRole.darb => HalfRole.ajuz,
            PatternRole.single => HalfRole.line,
          };
          final found = matchHalf(pattern.symbols);
          expect(
            found.any(
              (m) =>
                  identical(m.form, pattern.form) &&
                  m.role == role &&
                  m.cost == pattern.cost,
            ),
            isTrue,
            reason: '$pattern',
          );
          count++;
        }
      }
      expect(count, patternCount());
    });

    test('a verse of each ضرب of the tables: its sadr and its ajuz', () {
      for (final c in darbCases) {
        final line = c.ajuz.isEmpty;
        final sadr = matchHalf(sym(c.sadr));
        expect(
          sadr.any(
            (m) =>
                m.meter.name == c.meter &&
                m.form.name == c.form &&
                m.role == (line ? HalfRole.line : HalfRole.sadr),
          ),
          isTrue,
          reason: c.id,
        );
        if (line) continue;
        final ajuz = matchHalf(sym(c.ajuz));
        expect(
          ajuz.any(
            (m) =>
                m.meter.name == c.meter &&
                m.form.name == c.form &&
                m.role == HalfRole.ajuz &&
                m.last.variant.key == c.darbKey,
          ),
          isTrue,
          reason: c.id,
        );
      }
    });

    test('a half of a verse of two halves is never taken for a line', () {
      // فعولن مفاعيلن فعولن مفاعيلن: a ضرب of الطويل, and no عروض of it.
      final found = matchHalf(
        sym('فَعُولُنْ مَفَاعِيلُنْ فَعُولُنْ مَفَاعِيلُنْ'),
      );
      expect({for (final m in found) m.meter.name}, {'الطويل'});
      expect({for (final m in found) m.role}, {HalfRole.ajuz});
      // مستفعلن مفعولاتُ مستفعلن: the عروض of المنسرح, which no ضرب of it
      // ends in.
      final munsarih = [
        for (final m in matchHalf(
          sym('مُسْتَفْعِلُنْ مَفْعُولَاتُ مُسْتَفْعِلُنْ'),
        ))
          if (m.meter.name == 'المنسرح') m,
      ];
      expect({for (final m in munsarih) m.role}, {HalfRole.sadr});
    });

    test('the roles asked for, and no others', () {
      final symbols = sym('مُسْتَفْعِلُنْ مُسْتَفْعِلُنْ مُسْتَفْعِلُنْ');
      expect(
        matchHalf(symbols, roles: {HalfRole.line}).map((m) => m.role).toSet(),
        {HalfRole.line},
      );
      expect(matchHalf(symbols).map((m) => m.role).toSet(), {
        HalfRole.line,
        HalfRole.sadr,
        HalfRole.ajuz,
      });
    });
  });

  group('the single-line forms, in their classical verses', () {
    final verses = <(String, String, String, String)>[
      // (verse, meter and form, the last foot, where it is from)
      (
        'الشِّعْرُ صَعْبٌ وَطَوِيلٌ سُلَّمُهْ',
        'الرجز مشطور',
        'مستفعلن',
        'الحطيئة; al-Mustansiriyya lecture on الرجز',
      ),
      (
        'مَا هَاجَ أَحْزَانًا وَشَجْوًا قَدْ شَجَا',
        'الرجز مشطور',
        'مستفعلن',
        'al-Damamini, shamela 5421/63',
      ),
      (
        'يَا لَيْتَنِي فِيهَا جَذَعْ',
        'الرجز منهوك',
        'مستفعلن',
        'دريد بن الصمة; al-Damamini, 5421/63 and /65',
      ),
      (
        'أَخُبُّ فِيهَا وَأَضَعْ',
        'الرجز منهوك',
        'مستعلن',
        'دريد بن الصمة; al-Damamini, 5421/65',
      ),
      (
        'الْحَمْدُ وَالنِّعْمَةُ لَكْ',
        'الرجز منهوك',
        'مستعلن',
        'أبو العتاهية; al-Mustansiriyya lecture on الرجز',
      ),
      (
        'يَنْضَحْنَ فِي حَافَاتِهَا بِالْأَبْوَالْ',
        'السريع مشطور',
        'مفعولانْ',
        'al-Damamini, 5421/67 (موقوف)',
      ),
      (
        'وَمَنْزِلٍ مُسْتَوْحِشٍ رَثِّ الْحَالْ',
        'السريع مشطور',
        'مفعولانْ',
        'al-Mustansiriyya lecture on السريع (موقوف)',
      ),
      (
        'يَا صَاحِبَيْ رَحْلِي أَقِلَّا عَذْلِي',
        'السريع مشطور',
        'مفعولن',
        'al-Damamini, 5421/67 (مكشوف)',
      ),
      (
        'مِنْ آلِ مَخْزُومٍ هُمُ الْأَعْلَامُ',
        'السريع مشطور',
        'مفعولن',
        'al-Mustansiriyya lecture on السريع (مكشوف)',
      ),
      (
        'يَا رَبِّ إِنْ أَخْطَأْتُ أَوْ نَسِيتُ',
        'السريع مشطور',
        'فعولن',
        'al-Damamini, 5421/67 (مكشوف مخبون)',
      ),
      (
        'صَبْرًا بَنِي عَبْدِ الدَّارْ',
        'المنسرح منهوك',
        'مفعولانْ',
        'al-Damamini, 5421/68 (موقوف)',
      ),
      (
        // «ويلُ امِّ», as it is said: the hamza of أمّ dropped.
        'وَيْلُمِّ سَعْدٍ سَعْدَا',
        'المنسرح منهوك',
        'مفعولن',
        'al-Damamini, 5421/68 (مكشوف)',
      ),
    ];

    for (final (verse, form, last, source) in verses) {
      test('$form: $verse ($source)', () {
        final analysis = analyzeHalf(verse);
        final best = analysis.best!;
        expect('${best.meter.name} ${best.form.name}', form);
        expect(best.role, HalfRole.line);
        expect(best.feet.last.name, last);
        // Every line of an أرجوزة rhymes: its قافية is read.
        expect(analysis.qafiya, isNotNull);
        expect(analysis.breakReport, isNull);
      });
    }

    test('a line of مشطور الرجز is also a half of الرجز التام, listed after '
        'it', () {
      final analysis = analyzeHalf('مَا هَاجَ أَحْزَانًا وَشَجْوًا قَدْ شَجَا');
      expect(analysis.lines.map((c) => c.meter.name), ['الرجز']);
      final halves = analysis.halves.toList();
      expect(halves.first.meter.name, 'الرجز');
      expect(halves.first.form.name, 'تام');
      expect(analysis.rolesIn(halves.first.meter), {
        HalfRole.sadr,
        HalfRole.ajuz,
      });
      expect(analysis.candidates.indexOf(halves.first), greaterThan(0));
    });
  });

  group('a half of a meter of two halves', () {
    test('the sadr of قفا نبك is a half of الطويل, not a line', () {
      final analysis = analyzeHalf(qifaSadr);
      expect(firstOf(qifaSadr), 'الطويل تام sadr');
      expect(analysis.lines, isEmpty);
      // It ends in مفاعلن: the عروض of الطويل, and one of its أضرب.
      expect(analysis.rolesIn(analysis.best!.meter), {
        HalfRole.sadr,
        HalfRole.ajuz,
      });
      // Not the line of a مشطور: no قافية is read on it.
      expect(analysis.qafiya, isNull);
    });

    test('a tanween at the end is pronounced in a sadr, not in an ajuz', () {
      // حَبِيبٍ: the nun of its tanween is read in a first half only.
      final analysis = analyzeHalf('قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ');
      expect(analysis.writing.aroodiText, endsWith('بِنْ'));
      expect(analysis.rhymeWriting.aroodiText, endsWith('بِي'));
    });

    test('ordered as the verse is: by cost, then by the rank of the meter', () {
      final analysis = analyzeHalf(qifaSadr);
      final halves = analysis.halves.toList();
      for (var i = 1; i < halves.length; i++) {
        final order = HalfMatch.compare(halves[i - 1].match, halves[i].match);
        expect(order, lessThanOrEqualTo(0));
      }
    });

    test('nothing typed: nothing found, no break', () {
      final analysis = analyzeHalf('');
      expect(analysis.fits, isFalse);
      expect(analysis.breakReport, isNull);
    });
  });

  group('the four verdicts on one half', () {
    final probs = rowsOf(qifaSadr);

    test('sound', () {
      expect(halfVerdictOf(qifaSadr, probs).verdict, HalfVerdict.sound);
    });

    test('an error in the marks: repaired, with the words changed', () {
      final typed = qifaSadr.replaceFirst('نَبْكِ', 'نَبَكِ');
      expect(analyzeHalf(typed).fits, isFalse);
      final v = halfVerdictOf(typed, probs);
      expect(v.verdict, HalfVerdict.marks);
      expect(v.meter, 'الطويل');
      final repair = MarkRepairer.find(typed, '', probs, oneHalf: true)!;
      expect(repair.sadr, qifaSadr);
      expect(repair.sadrWords, [1]);
      expect(repair.ajuz, isEmpty);
    });

    test('an error in the words: near its meter, and where it leaves it', () {
      // A sakin too many in «مِنْهْ».
      final typed = qifaSadr.replaceFirst('مِنْ', 'مِنْهْ');
      final rows = rowsOf(typed);
      expect(halfVerdictOf(typed, rows).verdict, HalfVerdict.words);
      final analysis = analyzeHalf(typed);
      final report = analysis.breakReport!;
      expect(report.meter.name, 'الطويل');
      expect(report.role, HalfRole.sadr);
      expect(report.distance, 1);
      expect(report.ajuz, isNull);
      expect(report.sadr.mismatch!.kind, MismatchKind.extraSakin);
      expect(
        analysis.writing.words[report.sadr.mismatch!.sourceWordIndex],
        'مِنْهْ',
      );
    });

    test('an error in the words: the meters as near as the one named', () {
      // A letter dropped from «تُزَوِّدِ» (طرفة): one symbol from halves of
      // الطويل, الكامل and الرجز. The most common is named, and the break
      // is where the half leaves it.
      const typed = 'وَيَأْتِيكَ بِالْأَخْبَارِ مَنْ لَمْ تُوِّدِ';
      final analysis = analyzeHalf(typed);
      final report = analysis.breakReport!;
      expect(report.distance, 1);
      expect(report.isFar, isFalse);
      expect(report.meter.name, 'الطويل');
      expect([for (final m in report.tied) m.name], ['الكامل', 'الرجز']);
      // The repair of the marks looks first where the feet are plainest.
      expect(report.plainest.name, 'الرجز');
      expect(report.sadr.mismatch!.kind, MismatchKind.missingMoving);
      expect(
        (report.role == HalfRole.sadr
                ? analysis.writing
                : analysis.rhymeWriting)
            .words[report.sadr.mismatch!.sourceWordIndex],
        'تُوِّدِ',
      );
      // A meter strictly nearer is named however rare: one symbol from
      // المضارع, and from no other.
      final rare = analyzeHalf('دَعَانِينْ إِلَى سُعَادَا').breakReport!;
      expect(rare.meter.name, 'المضارع');
      expect(rare.distance, 1);
      expect(rare.tied, isEmpty);
      // One meter nearest: none tied with it.
      final one = analyzeHalf(qifaSadr.replaceFirst('مِنْ', 'مِنْهْ'));
      expect(one.breakReport!.tied, isEmpty);
      // A verse lists none.
      final verse = analyzeVerse(
        qifaSadr.replaceFirst('مِنْ', 'مِنْهْ'),
        qifaAjuz,
      );
      expect(verse.breakReport!.tied, isEmpty);
      expect(verse.breakReport!.plainest, same(verse.breakReport!.meter));
    });

    test('the meters by how common they are', () {
      final order = [...meters]..sort(compareByFrequency);
      expect(
        [for (final m in order) m.name],
        [
          'الطويل',
          'الكامل',
          'البسيط',
          'الوافر',
          'الخفيف',
          'السريع',
          'المتقارب',
          'الرمل',
          'المنسرح',
          'الرجز',
          'المجتث',
          'الهزج',
          'المديد',
          'المتدارك',
          'المقتضب',
          'المضارع',
        ],
      );
      expect(
        meters.fold(0, (sum, meter) => sum + meterFrequency(meter)),
        18357,
      );
    });

    test('near no meter: prose', () {
      const prose = 'ذَهَبَ الْوَلَدُ إِلَى الْمَدْرَسَةِ فِي الصَّبَاحِ';
      expect(halfVerdictOf(prose, rowsOf(prose)).verdict, HalfVerdict.none);
      expect(analyzeHalf(prose).breakReport!.isFar, isTrue);
    });

    test('a half is near within the limit of each half of a verse', () {
      expect(MeterBreak.nearHalfDistance, 2);
      // A word missing: three symbols from the sadr of الطويل, but two
      // from a half of another meter.
      const typed = 'قِفَا نَبْكِ مِنْ ذِكْرَى وَمَنْزِلِ';
      final report = analyzeHalf(typed).breakReport!;
      expect(report.distance, 2);
      expect(report.isFar, isFalse);
      const prose =
          'تُعْقَدُ الِانْتِخَابَاتُ الْبَلَدِيَّةُ فِي الْخَرِيفِ الْمُقْبِلِ';
      expect(analyzeHalf(prose).breakReport!.distance, greaterThan(2));
      expect(analyzeHalf(prose).breakReport!.isFar, isTrue);
    });
  });

  group('the guided search on a half typed without its marks', () {
    test('it reads the half as a line or as either half', () {
      final (:base, classes: _) = TashkeelClass.split(qifaAjuz);
      final result = GuidedDiacritizer.analyze(
        base,
        '',
        rowsOf(qifaAjuz),
        oneHalf: true,
      );
      expect(result.best!.meter.name, 'الطويل');
      final found = TashkeelClass.split(result.best!.sadr);
      expect(found.base, base);
      expect(found.classes, TashkeelClass.split(qifaAjuz).classes);
      expect(result.best!.ajuz, isEmpty);
      // What it found scans as a half.
      expect(analyzeHalf(result.best!.sadr).fits, isTrue);
    });

    test('a line of a منهوك', () {
      const line = 'صَبْرًا بَنِي عَبْدِ الدَّارْ';
      final result = GuidedDiacritizer.analyze(
        TashkeelClass.split(line).base,
        '',
        rowsOf(line),
        oneHalf: true,
      );
      expect(result.best!.meter.name, 'المنسرح');
      expect(result.best!.form.name, 'منهوك');
    });

    test('one half only', () {
      expect(
        () => GuidedDiacritizer.analyze('a', 'b', const [], oneHalf: true),
        throwsArgumentError,
      );
      expect(
        () => MarkRepairer.find('a', 'b', const [], oneHalf: true),
        throwsArgumentError,
      );
    });
  });

  group('set A, half by half (tool/half_calibration.dart)', () {
    final set = HalfSet.load();

    test('the meter of the verse comes first for nearly every half, and is '
        'always found', () {
      var first = 0;
      var found = 0;
      for (final h in set.sound) {
        final analysis = analyzeHalf(h.text);
        if (analysis.best?.meter.name == h.meter) first++;
        if (analysis.candidates.any((c) => c.meter.name == h.meter)) found++;
      }
      expect(set.sound, hasLength(135));
      // 133 of 135 at the calibration: the ajuz of a مجزوء الوافر that is
      // also a الهزج, a الرجز ending مقطوع that is also مشطور السريع.
      expect(first, greaterThanOrEqualTo(133));
      expect(found, set.sound.length);
    });

    test('marks wrong: repaired or sound, nearly always', () {
      // One case in three, as in verdict_test.dart.
      final sample = [
        for (final (n, c) in set.marks.indexed)
          if (n % 3 == 0) c,
      ];
      var repairedOrSound = 0;
      for (final c in sample) {
        final v = halfVerdictOf(c.text, c.probs);
        if (v.verdict == HalfVerdict.marks || v.verdict == HalfVerdict.sound) {
          repairedOrSound++;
        }
      }
      // 99.0% over all the cases at the calibration.
      expect(repairedOrSound / sample.length, greaterThanOrEqualTo(0.97));
    });

    test('a letter wrong: near a meter or sound, mostly', () {
      var near = 0;
      for (final c in set.edits) {
        if (halfVerdictOf(c.text, null).verdict != HalfVerdict.none) near++;
      }
      // 93.4% at the calibration.
      expect(near / set.edits.length, greaterThanOrEqualTo(0.92));
    });

    test('short prose: near no meter, mostly', () {
      var far = 0;
      for (final c in set.prose) {
        if (halfVerdictOf(c.text, c.probs).verdict == HalfVerdict.none) far++;
      }
      // 16 of 20: four are within two symbols of some half.
      expect(far, greaterThanOrEqualTo(16));
    });
  });
}
