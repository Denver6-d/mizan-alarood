/// The repair of a verse whose words are all marked and that does not scan:
/// the same letters, the marks of a few words changed, so that it does.
/// Pure Dart, plain data: it crosses from the worker to the screen.
library;

import 'package:arood_engine/arood_engine.dart';

import 'shakkala.dart';
import 'suggestion.dart';

/// What the screen shows for a repair.
class RepairView {
  const RepairView({
    required this.meter,
    required this.form,
    required this.sadr,
    required this.ajuz,
    required this.sadrWords,
    required this.ajuzWords,
    this.confident = true,
  });

  /// No marking of the same letters, changed in few enough words, scans; or
  /// the search did not run (the verse is too long for the model, or there
  /// is no model).
  const RepairView.none()
    : meter = '',
      form = '',
      sadr = '',
      ajuz = '',
      sadrWords = const [],
      ajuzWords = const [],
      confident = true;

  /// The meter the repaired verse scans in, and its form.
  final String meter;
  final String form;

  /// The verse repaired: the letters typed, the marks of [sadrWords] and
  /// [ajuzWords] changed.
  final String sadr;
  final String ajuz;

  /// The words whose marks the repair changes, by their place in each half.
  final List<int> sadrWords;
  final List<int> ajuzWords;

  /// Whether the diacritizer finds the repair likely enough for the verse to
  /// be taken as wrongly marked, and nothing else (see
  /// [MarkRepair.isConfident]). When not, it may as well be short of a
  /// letter, or have one too many, and that is said too.
  final bool confident;

  /// Whether there is a repair.
  bool get found => meter.isNotEmpty;

  /// How many words it changes.
  int get wordCount => sadrWords.length + ajuzWords.length;
}

/// Looks for a repair of the marks of the verse [sadr] / [ajuz] with what
/// [diacritizer] makes of its letters. Nothing is looked for when the verse
/// scans as it is, or is longer than the model takes. With [half], [sadr]
/// is one half on its own ([ajuz] empty), weighed as [analyzeHalf] weighs
/// it.
RepairView repairMarks(
  Diacritizer diacritizer,
  String sadr,
  String ajuz, {
  bool half = false,
}) {
  final line = suggestionLine(sadr, ajuz);
  if (line.length > Shakkala.maxLength || line.trim().isEmpty) {
    return const RepairView.none();
  }
  final Meter? nearest;
  if (half) {
    final analysis = analyzeHalf(sadr);
    if (analysis.fits) return const RepairView.none();
    // Of the meters as near, the one whose feet the half leaves plainest:
    // where a mark wrong most often leaves it.
    nearest = analysis.breakReport?.plainest;
  } else {
    final analysis = analyzeVerse(sadr, ajuz);
    if (analysis.best != null) return const RepairView.none();
    nearest = analysis.breakReport?.meter;
  }
  final repair = MarkRepairer.find(
    sadr,
    ajuz,
    diacritizer.classProbabilities(line),
    nearest: nearest,
    oneHalf: half,
  );
  if (repair == null) return const RepairView.none();
  return RepairView(
    meter: repair.meter.name,
    form: repair.form.name,
    sadr: repair.sadr,
    ajuz: repair.ajuz,
    sadrWords: repair.sadrWords,
    ajuzWords: repair.ajuzWords,
    confident: repair.isConfident,
  );
}
