/// A diacritization suggested for a verse typed without (all) its marks:
/// what the guided search finds from a diacritizer's probabilities. Pure
/// Dart, plain data: it crosses from the worker to the screen.
library;

import 'package:arood_engine/arood_engine.dart';

import 'shakkala.dart';

/// How a suggestion came out.
enum SuggestionState {
  /// One meter only, or far ahead of the next: one reading.
  certain,

  /// Two close meters: the best reading of each. Or one meter, found by
  /// the wider second search only: one reading, and not a sure one.
  likely,

  /// The search ran and no reading within reach scans.
  none,

  /// The search did not run: the verse is too long for the model, or there
  /// is no model.
  unavailable,
}

/// One suggested reading of the verse.
class SuggestedReading {
  const SuggestedReading({
    required this.meter,
    required this.form,
    required this.sadr,
    required this.ajuz,
    required this.addedSadr,
    required this.addedAjuz,
    required this.rewrittenSadr,
    required this.rewrittenAjuz,
  });

  /// The name of the meter and of its form: الطويل، تام.
  final String meter;
  final String form;

  /// Each half with a mark on every letter that takes one.
  final String sadr;
  final String ajuz;

  /// For each character of each half, once its marks are taken away:
  /// whether the suggestion gave it the marks it has (the user had typed
  /// none there), or wrote it with another letter than the one typed.
  final List<bool> addedSadr;
  final List<bool> addedAjuz;

  /// For each character of each half: whether the suggestion wrote it with
  /// another letter than the one typed (a hamza on an alif typed bare, an
  /// alif maqsura for a ya).
  final List<bool> rewrittenSadr;
  final List<bool> rewrittenAjuz;
}

/// What the screen shows for a suggestion.
class SuggestionView {
  const SuggestionView(this.state, this.readings, {this.widerSearch = false});

  /// The search did not run.
  const SuggestionView.unavailable()
    : state = SuggestionState.unavailable,
      readings = const [],
      widerSearch = false;

  final SuggestionState state;

  /// Whether it took the second, wider search to find a meter: the marks
  /// suggested are then less sure.
  final bool widerSearch;

  /// One reading when [SuggestionState.certain], two (or one) when
  /// [SuggestionState.likely], none otherwise.
  final List<SuggestedReading> readings;

  /// Whether there is a reading to show.
  bool get found => readings.isNotEmpty;
}

/// The text given to the diacritizer for a verse: both halves without their
/// marks, a space between them.
String suggestionLine(String sadr, String ajuz) {
  final s = TashkeelClass.split(sadr).base;
  final a = TashkeelClass.split(ajuz).base;
  return a.isEmpty ? s : '$s $a';
}

/// Suggests a diacritization of the verse [sadr] / [ajuz] ([ajuz] empty for
/// a single line) with [diacritizer]. With [half], [sadr] is one half on
/// its own: its readings may scan as any half, or as the line of a مشطور
/// or a منهوك.
///
/// The marks the user typed are kept: on every letter that has some, the
/// diacritizer's row is replaced by certainty for the user's class. A verse
/// longer than [Shakkala.maxLength] is not given to the diacritizer.
SuggestionView suggestTashkeel(
  Diacritizer diacritizer,
  String sadr,
  String ajuz, {
  bool half = false,
}) {
  final s = TashkeelClass.split(sadr);
  final a = TashkeelClass.split(ajuz);
  final line = suggestionLine(sadr, ajuz);
  if (line.length > Shakkala.maxLength || s.base.trim().isEmpty) {
    return const SuggestionView.unavailable();
  }
  final user = [
    ...s.classes,
    if (a.base.isNotEmpty) ...[TashkeelClass.none, ...a.classes],
  ];
  final rows = [...diacritizer.classProbabilities(line)];
  for (var i = 0; i < rows.length; i++) {
    if (user[i] != TashkeelClass.none) rows[i] = _certain(user[i]);
  }
  final result = GuidedDiacritizer.analyze(s.base, a.base, rows, oneHalf: half);
  final state = switch (result.confidence) {
    GuidedConfidence.certain => SuggestionState.certain,
    GuidedConfidence.likely => SuggestionState.likely,
    GuidedConfidence.none => SuggestionState.none,
  };
  return SuggestionView(state, [
    for (final m in result.shortlist)
      SuggestedReading(
        meter: m.meter.name,
        form: m.form.name,
        sadr: m.sadr,
        ajuz: m.ajuz,
        addedSadr: _added(s, m.sadr),
        addedAjuz: _added(a, m.ajuz),
        rewrittenSadr: _rewritten(s.base, m.sadr),
        rewrittenAjuz: _rewritten(a.base, m.ajuz),
      ),
  ], widerSearch: result.secondPass);
}

/// A row that is sure of [cls].
List<double> _certain(TashkeelClass cls) => [
  for (final c in TashkeelClass.values) c == cls ? 1.0 : 0.0,
];

/// Where [suggested] has marks on a character the user left bare, or
/// another letter than the one typed: a hamza on an alif typed bare (اصبح
/// read as أصبح), an alif maqsura for a ya (علي read as على).
List<bool> _added(
  ({String base, List<TashkeelClass> classes}) user,
  String suggested,
) {
  final mine = TashkeelClass.split(suggested);
  return [
    for (var i = 0; i < mine.classes.length; i++)
      i >= user.classes.length ||
          mine.base[i] != user.base[i] ||
          (mine.classes[i] != TashkeelClass.none &&
              user.classes[i] == TashkeelClass.none),
  ];
}

/// Where [suggested] is written with another letter than the one typed.
List<bool> _rewritten(String typed, String suggested) {
  final mine = TashkeelClass.split(suggested).base;
  return [
    for (var i = 0; i < mine.length; i++)
      i < typed.length && mine[i] != typed[i],
  ];
}
