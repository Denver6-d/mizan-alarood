/// What the result screen shows. Plain data: the widgets know nothing of the
/// engine, only of these.
library;

/// How a foot cell is colored.
enum FootTone {
  /// The foot as it is in the circle.
  plain,

  /// The foot carries a zihaf or an illa.
  changed,

  /// The verse leaves the meter in this foot.
  broken,
}

/// One foot of a half.
class FootView {
  const FootView({
    required this.arudiText,
    required this.symbols,
    required this.name,
    required this.changes,
    required this.tone,
    required this.wordIndexes,
    required this.expectedSymbols,
  });

  /// The letters of the verse that fall in this foot, in arudi writing.
  /// Empty when a broken half has no letter for it.
  final String arudiText;

  /// The symbols of those letters.
  final String symbols;

  /// The name of the foot, as it is realised here (فعولُ، مستعلن ...).
  final String name;

  /// The names of the changes; empty for an unchanged foot.
  final List<String> changes;

  final FootTone tone;

  /// The words of the half this foot covers, by their index.
  final Set<int> wordIndexes;

  /// The symbols the meter asks for here. They differ from [symbols] only in
  /// a broken foot.
  final String expectedSymbols;
}

/// One half of the verse.
class HalfView {
  const HalfView({
    required this.title,
    required this.words,
    required this.feet,
    required this.arudiText,
    required this.symbols,
    required this.brokenWords,
  });

  /// الصدر or العجز.
  final String title;

  /// The words of the half as written.
  final List<String> words;

  final List<FootView> feet;

  /// The whole half in arudi writing, and its symbols.
  final String arudiText;
  final String symbols;

  /// The words where the half leaves the meter.
  final Set<int> brokenWords;
}

/// Where and how a half leaves the meter.
class MismatchView {
  const MismatchView({
    required this.halfTitle,
    required this.word,
    required this.kind,
    required this.footName,
    required this.expectedSymbols,
    required this.actualSymbols,
  });

  final String halfTitle;

  /// The word the break falls in.
  final String word;

  /// What is wrong: a letter too many, a letter missing ...
  final String kind;

  /// The foot the meter expects there, and its symbols.
  final String footName;
  final String expectedSymbols;

  /// What the verse has in its place.
  final String actualSymbols;

  /// The break in one sentence.
  String get sentence => 'في $halfTitle، عند «$word»: $kind.';
}

/// The meter a verse fits.
class FitView {
  const FitView({
    required this.meter,
    required this.form,
    required this.arud,
    required this.darb,
    required this.isMusarra,
    required this.alternatives,
  });

  final String meter;

  /// تام، مجزوء، مشطور or منهوك.
  final String form;

  /// The last foot of each half, with its changes.
  final String arud;
  final String darb;

  final bool isMusarra;

  /// The other meters the verse also fits, cheapest first.
  final List<String> alternatives;
}

/// What is known of a verse that fits no meter.
class BreakView {
  const BreakView({required this.nearest, required this.mismatches});

  /// The meter the verse is nearest to, with its form.
  final String nearest;

  final List<MismatchView> mismatches;
}

/// A letter of the قافية with the name of its role.
class QafiyaLetterView {
  const QafiyaLetterView(this.role, this.letter);

  /// الرويّ، الوصل ...
  final String role;

  /// The letter with its vowel.
  final String letter;
}

/// The قافية of the verse.
class QafiyaView {
  const QafiyaView({
    required this.text,
    required this.label,
    required this.type,
    required this.binding,
    required this.letters,
    required this.alternativeRawi,
  });

  final String text;

  /// لامية مكسورة ...
  final String label;

  /// متدارك، متواتر ...; null when the قافية has no kind.
  final String? type;

  /// مطلقة or مقيدة.
  final String binding;

  /// The letters that are there, the rawi first.
  final List<QafiyaLetterView> letters;

  /// The other letter the rawi may be.
  final String? alternativeRawi;
}

/// Everything the result screen shows for one verse.
class AnalysisView {
  const AnalysisView({
    required this.sadr,
    required this.ajuz,
    required this.fit,
    required this.breakInfo,
    required this.halves,
    required this.qafiya,
    required this.notes,
    required this.hasMissingHarakat,
  });

  /// The verse as it was typed.
  final String sadr;
  final String ajuz;

  /// Set when the verse fits a meter; then [breakInfo] is null.
  final FitView? fit;

  /// Set when it fits none.
  final BreakView? breakInfo;

  /// The first half, then the second.
  final List<HalfView> halves;

  final QafiyaView? qafiya;

  /// Every reading the analysis had to choose, in plain words.
  final List<String> notes;

  /// Some letters carry no haraka, so the result may be off.
  final bool hasMissingHarakat;

  bool get fits => fit != null;

  /// What the history shows beside the verse.
  String get headline => fit?.meter ?? brokenHeadline;

  static const String brokenHeadline = 'مكسور';
}
