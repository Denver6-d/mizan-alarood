import 'aroodi_writer.dart';
import 'meter_matcher.dart';
import 'meters/meter.dart';
import 'model.dart';

/// The most readings of a half that are tried against the meters.
const int maxReadingsTried = 64;

/// One meter a verse fits, with the readings and the feet that make it fit.
class MeterCandidate {
  const MeterCandidate({
    required this.match,
    required this.sadrReading,
    required this.sadrReadingIndex,
    required this.ajuzReading,
    required this.ajuzReadingIndex,
  });

  /// The fit itself: meter, form, feet, cost.
  final MeterMatch match;

  /// The reading of the first half that fits. The ranges of [sadrFeet] index
  /// its units.
  final AroodReading sadrReading;

  /// The position of [sadrReading] among the readings of the half; 0 is the
  /// default reading.
  final int sadrReadingIndex;

  /// The reading of the second half that fits; null for a single line.
  final AroodReading? ajuzReading;

  final int ajuzReadingIndex;

  Meter get meter => match.meter;
  MeterForm get form => match.form;

  /// See [MeterMatch.isMusarra].
  bool get isMusarra => match.isMusarra;

  /// The sum of the ranking costs of all feet.
  int get cost => match.cost;

  /// The last foot of the first half.
  ScannedFoot get arud => match.arud;

  /// The last foot of the verse.
  ScannedFoot get darb => match.darb;

  int get arudNumber => match.arudNumber;
  int get darbNumber => match.darbNumber;

  /// The feet of the first half; each range covers units of [sadrReading].
  List<ScannedFoot> get sadrFeet => match.sadrFeet;

  /// The feet of the second half; each range covers units of [ajuzReading].
  List<ScannedFoot> get ajuzFeet => match.ajuzFeet;

  @override
  String toString() =>
      '${meter.name} ${form.name} (cost $cost): '
      '${sadrFeet.join(' ')}${ajuzFeet.isEmpty ? '' : ' / ${ajuzFeet.join(' ')}'}';
}

/// Both stages for one verse: its arudi writing and the meters it fits.
class VerseAnalysis {
  VerseAnalysis({
    required this.writing,
    required List<MeterCandidate> candidates,
    required this.breakReport,
  }) : candidates = List.unmodifiable(candidates);

  /// Stage 1: the arudi writing of both halves.
  final VerseResult writing;

  /// Stage 2: every meter the verse fits, cheapest first. Empty when it fits
  /// none.
  final List<MeterCandidate> candidates;

  /// Where the verse breaks, when it fits no meter; null when it fits one
  /// (or is empty).
  final MeterBreak? breakReport;

  HalfResult get sadr => writing.sadr;
  HalfResult get ajuz => writing.ajuz;

  /// True when the verse fits at least one meter.
  bool get fits => candidates.isNotEmpty;

  /// The cheapest candidate; null when the verse fits no meter.
  MeterCandidate? get best => candidates.isEmpty ? null : candidates.first;
}

/// Writes a verse out (stage 1) and matches it against the sixteen meters
/// (stage 2).
///
/// Give both halves, or only [sadr] for a single-line form (مشطور، منهوك).
/// Every reading of each half is tried, up to [maxReadingsTried] per half.
///
/// Candidates are ordered by cost, then by the rank of the meter. When there
/// is none, [VerseAnalysis.breakReport] names the nearest form and the first
/// place where each broken half leaves it.
VerseAnalysis analyzeVerse(String sadr, [String ajuz = '']) {
  const writer = AroodiWriter();
  final writing = writer.convertVerse(sadr: sadr, ajuz: ajuz);
  final hasSadr = writing.sadr.units.isNotEmpty;
  final hasAjuz = writing.ajuz.units.isNotEmpty;
  if (!hasSadr && !hasAjuz) {
    return VerseAnalysis(writing: writing, candidates: [], breakReport: null);
  }

  final sadrReadings = writing.sadr.readings(max: maxReadingsTried);
  final ajuzReadings = hasAjuz
      ? writing.ajuz.readings(max: maxReadingsTried)
      : const <AroodReading>[];

  final candidates = <MeterCandidate>[];
  for (var i = 0; i < sadrReadings.length; i++) {
    if (!hasAjuz) {
      for (final match in matchSymbols(sadrReadings[i].symbols)) {
        candidates.add(
          MeterCandidate(
            match: match,
            sadrReading: sadrReadings[i],
            sadrReadingIndex: i,
            ajuzReading: null,
            ajuzReadingIndex: 0,
          ),
        );
      }
      continue;
    }
    for (var j = 0; j < ajuzReadings.length; j++) {
      final matches = matchSymbols(
        sadrReadings[i].symbols,
        ajuzReadings[j].symbols,
      );
      for (final match in matches) {
        candidates.add(
          MeterCandidate(
            match: match,
            sadrReading: sadrReadings[i],
            sadrReadingIndex: i,
            ajuzReading: ajuzReadings[j],
            ajuzReadingIndex: j,
          ),
        );
      }
    }
  }
  candidates.sort(_compare);

  return VerseAnalysis(
    writing: writing,
    candidates: candidates,
    breakReport: candidates.isNotEmpty
        ? null
        : locateBreak(sadrReadings: sadrReadings, ajuzReadings: ajuzReadings),
  );
}

int _compare(MeterCandidate a, MeterCandidate b) {
  var order = MeterMatch.compare(a.match, b.match);
  if (order != 0) return order;
  order = a.sadrReadingIndex.compareTo(b.sadrReadingIndex);
  if (order != 0) return order;
  return a.ajuzReadingIndex.compareTo(b.ajuzReadingIndex);
}
