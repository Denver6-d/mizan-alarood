// The halves of set A, on their own: sound, with a mark wrong, with a
// letter wrong; and short prose. What the calibration of analyzeHalf and
// its tests are run on.
import 'dart:convert';
import 'dart:io';

import 'package:arood_engine/arood_engine.dart';

/// One half typed on its own, with what a diacritizer makes of its letters.
class HalfCase {
  const HalfCase(
    this.text,
    this.probs, {
    this.meter,
    this.role = HalfRole.sadr,
  });

  final String text;

  /// One row per letter (and space) of [text] without its marks; null
  /// when no diacritizer was asked (a letter added or dropped: its rows
  /// are not those of set A).
  final List<List<double>>? probs;

  /// The meter of the verse it comes from; null for prose.
  final String? meter;

  /// Which half of its verse it is.
  final HalfRole role;
}

/// The four verdicts on a half marked in full, as the app gives them.
enum HalfVerdict { sound, marks, words, none }

/// The verdict on [text], a half marked in full, and the meter it names:
/// the one it scans in, is repaired into, or is nearest to (none when it is
/// near no meter). Without [probs], no repair of the marks is looked for:
/// the verdict is by the distance alone.
({HalfVerdict verdict, String? meter}) halfVerdictOf(
  String text,
  List<List<double>>? probs,
) {
  final analysis = analyzeHalf(text);
  final best = analysis.best;
  if (best != null) return (verdict: HalfVerdict.sound, meter: best.meter.name);
  final report = analysis.breakReport!;
  final repair = probs == null
      ? null
      : MarkRepairer.find(
          text,
          '',
          probs,
          nearest: report.plainest,
          oneHalf: true,
        );
  if (repair != null) {
    return (verdict: HalfVerdict.marks, meter: repair.meter.name);
  }
  return report.isFar
      ? (verdict: HalfVerdict.none, meter: null)
      : (verdict: HalfVerdict.words, meter: report.meter.name);
}

/// Short prose, marked in full: near no meter.
const List<String> proseHalves = [
  'ذَهَبَ الْوَلَدُ إِلَى الْمَدْرَسَةِ فِي الصَّبَاحِ',
  'وَجَلَسَ مَعَ أَصْدِقَائِهِ فِي الْفَصْلِ',
  'اشْتَرَيْتُ خُبْزًا وَحَلِيبًا مِنَ الدُّكَّانِ الْقَرِيبِ',
  'تَبْدَأُ الْمُحَاضَرَةُ فِي السَّاعَةِ الثَّامِنَةِ تَمَامًا',
  'أَرْسَلْتُ إِلَيْكَ الْمِلَفَّ بِالْبَرِيدِ الْإِلِكْتُرُونِيِّ',
  'يُغْلَقُ الْمَتْجَرُ يَوْمَ الْجُمُعَةِ',
  'هَلْ رَاجَعْتَ الْحِسَابَاتِ قَبْلَ الِاجْتِمَاعِ',
  'سَافَرَ أَخِي إِلَى الْقَاهِرَةِ لِلْعِلَاجِ',
  'نَحْتَاجُ إِلَى ثَلَاثَةِ كَرَاسِيَّ أُخْرَى',
  'تَرْتَفِعُ دَرَجَاتُ الْحَرَارَةِ فِي فَصْلِ الصَّيْفِ',
  'وَصَلَتِ الطَّائِرَةُ مُتَأَخِّرَةً عَنْ مَوْعِدِهَا',
  'قَرَأْتُ الْكِتَابَ كُلَّهُ فِي لَيْلَةٍ وَاحِدَةٍ',
  'يَجِبُ تَحْدِيثُ الْبَرْنَامَجِ قَبْلَ تَشْغِيلِهِ',
  'اتَّصَلَتْ أُمِّي بِالطَّبِيبِ صَبَاحَ الْيَوْمِ',
  'تُعْقَدُ الِانْتِخَابَاتُ الْبَلَدِيَّةُ فِي الْخَرِيفِ الْمُقْبِلِ',
  'غَسَلْتُ السَّيَّارَةَ ثُمَّ نَظَّفْتُ الْمَرْأَبَ',
  'سَجَّلَ اللَّاعِبُ هَدَفَيْنِ فِي الشَّوْطِ الْأَوَّلِ',
  'لَمْ يَحْضُرِ الْمُوَظَّفُونَ بِسَبَبِ الْمَطَرِ',
  'وَضَعْتُ الْمَفَاتِيحَ عَلَى الطَّاوِلَةِ',
  'أَعْلَنَتِ الشَّرِكَةُ عَنْ وَظَائِفَ جَدِيدَةٍ',
];

/// Rows under which the marks of [text] are the most probable ones.
List<List<double>> peakedRows(String text, [double top = 0.9999]) => [
  for (final cls in TashkeelClass.split(text).classes)
    [
      for (final c in TashkeelClass.values)
        c == cls ? top : (1 - top) / (TashkeelClass.values.length - 1),
    ],
];

/// The cases, read from the fixtures of set A.
class HalfSet {
  HalfSet._(this.sound, this.marks, this.edits, this.prose);

  factory HalfSet.load() {
    final setA = jsonDecode(
      File('test/fixtures/guided_set_a.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final verses = [
      for (final v in setA['verses']! as List) v as Map<String, Object?>,
    ];
    final cases = jsonDecode(
      File('test/fixtures/verdict_set_a.json').readAsStringSync(),
    ) as Map<String, Object?>;

    List<List<double>> probsOf(Map<String, Object?> verse) => [
      for (final row in verse['probs']! as List)
        [for (final p in row as List) (p as num).toDouble()],
    ];

    // The rows of each half of a verse: the sadr's, then the ajuz's after
    // the row of the space between them.
    (List<List<double>>, List<List<double>>) rowsOfHalves(
      Map<String, Object?> verse,
    ) {
      final rows = probsOf(verse);
      final sadr = (verse['sadr']! as String).length;
      return (
        rows.sublist(0, sadr),
        // A single line has no second half.
        rows.length > sadr + 1 ? rows.sublist(sadr + 1) : <List<double>>[],
      );
    }

    final sound = <HalfCase>[];
    for (final v in verses) {
      final (s, a) = rowsOfHalves(v);
      final meter = v['meter']! as String;
      for (final (text, rows, role) in [
        (v['sadrText']! as String, s, HalfRole.sadr),
        (v['ajuzText']! as String, a, HalfRole.ajuz),
      ]) {
        if (text.isEmpty) continue;
        sound.add(HalfCase(text, rows, meter: meter, role: role));
      }
    }

    // The halves a case changes, each on its own; a half the change left
    // as it was is not one of them. The marks cases keep the diacritizer's
    // rows (their letters are those of the verse); the edits have none, as
    // in verdict_test.dart.
    List<HalfCase> changed(String key, {required bool withRows}) {
      final out = <HalfCase>[];
      for (final c in (cases[key]! as List).cast<Map<String, Object?>>()) {
        final v = verses[c['verse']! as int];
        final (s, a) = rowsOfHalves(v);
        final meter = v['meter']! as String;
        for (final (text, original, rows, role) in [
          (c['sadr']! as String, v['sadrText']! as String, s, HalfRole.sadr),
          (c['ajuz']! as String, v['ajuzText']! as String, a, HalfRole.ajuz),
        ]) {
          if (text == original || text.isEmpty) continue;
          out.add(
            HalfCase(text, withRows ? rows : null, meter: meter, role: role),
          );
        }
      }
      return out;
    }

    return HalfSet._(
      sound,
      changed('marks', withRows: true),
      changed('edits', withRows: false),
      [for (final text in proseHalves) HalfCase(text, peakedRows(text))],
    );
  }

  final List<HalfCase> sound;
  final List<HalfCase> marks;
  final List<HalfCase> edits;
  final List<HalfCase> prose;
}
