import 'analysis.dart' show maxReadingsTried;
import 'aroodi_writer.dart';
import 'meter_matcher.dart';
import 'meters/meter.dart';
import 'model.dart';
import 'qafiya.dart';

/// One way a half typed on its own fits a meter, with the reading that
/// makes it fit.
class HalfCandidate {
  const HalfCandidate({
    required this.match,
    required this.reading,
    required this.readingIndex,
  });

  /// The fit itself: meter, form, role, feet, cost.
  final HalfMatch match;

  /// The reading of the half that fits; the ranges of [feet] index its
  /// units.
  final AroodReading reading;

  /// The position of [reading] among the readings of the half; 0 is the
  /// default reading.
  final int readingIndex;

  Meter get meter => match.meter;
  MeterForm get form => match.form;
  HalfRole get role => match.role;
  List<ScannedFoot> get feet => match.feet;
  int get cost => match.cost;

  /// Whether this is the whole line of a single-line form (مشطور، منهوك).
  bool get isLine => role == HalfRole.line;

  @override
  String toString() => '$match (reading $readingIndex)';
}

/// A half typed on its own, analyzed: the forms whose one line it is, and
/// the meters it can be a half of.
class HalfAnalysis {
  HalfAnalysis({
    required this.writing,
    required this.rhymeWriting,
    required List<HalfCandidate> candidates,
    required this.breakReport,
    required this.qafiya,
  }) : candidates = List.unmodifiable(candidates);

  /// The arudi writing of the half as a first half.
  final HalfResult writing;

  /// The arudi writing of the half as a second half, or as the line of a
  /// single-line form: it ends at the rhyme. It differs from [writing]
  /// only when the half ends in a tanween.
  final HalfResult rhymeWriting;

  /// Every way the half fits: first the lines of single-line forms
  /// (مشطور، منهوك), then the halves of the other forms. Each group is
  /// ordered as [analyzeVerse] orders its candidates: a reading that needs
  /// a last resort last, then by cost, the rank of the meter, the order of
  /// the forms, a first half before a second. Empty when it fits none.
  final List<HalfCandidate> candidates;

  /// Where the half breaks, when it fits nothing; null when it fits (or is
  /// empty). See [locateHalfBreak].
  final MeterBreak? breakReport;

  /// The قافية of the half, when it is the line of a single-line form:
  /// every line of an أرجوزة rhymes. Null otherwise.
  final Qafiya? qafiya;

  bool get fits => candidates.isNotEmpty;

  /// The candidate shown first; null when the half fits nothing.
  HalfCandidate? get best => candidates.isEmpty ? null : candidates.first;

  /// The lines of single-line forms the half is.
  Iterable<HalfCandidate> get lines => candidates.where((c) => c.isLine);

  /// The halves of two-half forms the half can be.
  Iterable<HalfCandidate> get halves => candidates.where((c) => !c.isLine);

  /// The writing a candidate was read on.
  HalfResult writingOf(HalfCandidate candidate) =>
      candidate.role == HalfRole.sadr ? writing : rhymeWriting;

  /// The roles the half fits [meter] in, as a half of a verse: a first
  /// half, a second half, or both.
  Set<HalfRole> rolesIn(Meter meter) => {
    for (final c in halves)
      if (identical(c.meter, meter)) c.role,
  };
}

/// Analyzes one half typed on its own: as the line of a single-line form
/// (مشطور، منهوك), as a first half and as a second half of the other forms.
///
/// What a poet weighs while composing: a sadr or an ajuz before the other
/// half is written, or a line of a أرجوزة. Every reading of the half is
/// tried, up to [maxReadingsTried].
HalfAnalysis analyzeHalf(String text) {
  const writer = AroodiWriter();
  final asSadr = writer.convertHalf(text, position: HalfPosition.sadr);
  final asAjuz = writer.convertHalf(text, position: HalfPosition.ajuz);
  if (asSadr.units.isEmpty) {
    return HalfAnalysis(
      writing: asSadr,
      rhymeWriting: asAjuz,
      candidates: const [],
      breakReport: null,
      qafiya: null,
    );
  }

  final sadrReadings = asSadr.readings(max: maxReadingsTried);
  final ajuzReadings = asAjuz.readings(max: maxReadingsTried);
  final candidates = <HalfCandidate>[];
  final seen = <String>{};
  void add(List<AroodReading> readings, Set<HalfRole> roles) {
    for (var i = 0; i < readings.length; i++) {
      for (final match in matchHalf(readings[i].symbols, roles: roles)) {
        candidates.add(
          HalfCandidate(match: match, reading: readings[i], readingIndex: i),
        );
      }
    }
  }

  add(sadrReadings, const {HalfRole.sadr});
  add(ajuzReadings, const {HalfRole.line, HalfRole.ajuz});
  candidates.sort(_compare);
  // One candidate per form, role and feet: the first reading that fits.
  candidates.retainWhere(
    (c) => seen.add(
      '${c.meter.number}/${c.match.formIndex}/${c.role.name}/'
      '${c.feet.map((f) => f.variant.key).join('|')}',
    ),
  );

  final best = candidates.isEmpty ? null : candidates.first;
  return HalfAnalysis(
    writing: asSadr,
    rhymeWriting: asAjuz,
    candidates: candidates,
    breakReport: candidates.isNotEmpty
        ? null
        : locateHalfBreak(asSadr: sadrReadings, asAjuz: ajuzReadings),
    qafiya: best != null && best.isLine
        ? analyzeQafiya(asAjuz, reading: best.reading)
        : null,
  );
}

int _compare(HalfCandidate a, HalfCandidate b) {
  // The lines of the single-line forms first: a half that is one is a
  // verse of its own.
  if (a.isLine != b.isLine) return a.isLine ? -1 : 1;
  var order = a.reading.fallbacks.compareTo(b.reading.fallbacks);
  if (order != 0) return order;
  order = HalfMatch.compare(a.match, b.match);
  if (order != 0) return order;
  return a.readingIndex.compareTo(b.readingIndex);
}
