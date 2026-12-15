/// What the result screen shows. Plain data: the widgets know nothing of the
/// engine, only of these.
library;

import '../../../core/arabic_text.dart';
import '../../../core/prosody_words.dart';
import '../../../core/strings.dart';

/// What the result screen makes of an analysis.
enum ResultState {
  /// The verse fits a meter.
  valid,

  /// It fits none, and is written out fully: the break is real.
  broken,

  /// Too much of its tashkeel is missing for the analysis to mean anything.
  undiacritized,

  /// Nothing in it can be scanned.
  empty;

  /// The most of its words a verse may lack the tashkeel of and still be
  /// analyzed: beyond 40% the result is not shown.
  static const double missingLimit = 0.4;

  /// The state of a verse of [words] words, [missing] of them without their
  /// tashkeel, that [fits] a meter or does not.
  ///
  /// A verse is undiacritized when more than 40% of its words lack tashkeel,
  /// or when it fits no meter and any word does: a break cannot be told from
  /// a missing haraka.
  static ResultState select({
    required bool fits,
    required int words,
    required int missing,
  }) {
    if (words == 0) return empty;
    if (missing > words * missingLimit) return undiacritized;
    if (!fits && missing > 0) return undiacritized;
    return fits ? valid : broken;
  }
}

/// How a foot cell is shown.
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
    required this.missingWords,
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

  /// The words written without their tashkeel, in order.
  final List<int> missingWords;
}

/// Where and how a half leaves the meter.
class MismatchView {
  const MismatchView({
    required this.halfIndex,
    required this.halfTitle,
    required this.word,
    required this.kind,
    required this.plain,
    required this.footName,
    required this.expectedSymbols,
    required this.actualSymbols,
  });

  /// 0 for the first half, 1 for the second.
  final int halfIndex;
  final String halfTitle;

  /// The word the break falls in.
  final String word;

  /// What is wrong: a letter too many, a letter missing ...
  final String kind;

  /// What is wrong and where, in one plain sentence: ينقصه حرف متحرك في
  /// «حبيب».
  final String plain;

  /// The foot the meter expects there, and its symbols.
  final String footName;
  final String expectedSymbols;

  /// What the verse has in its place.
  final String actualSymbols;

  /// The heading of the explanation: الصدر · كلمة «...».
  String get title => '$halfTitle${Strings.dot}${Strings.wordLabel} «$word»';

  /// The break in one sentence of plain text: what is read out and what is
  /// shared. Each run of symbols is isolated, so that it keeps its order
  /// inside the Arabic.
  String get sentence =>
      '${Strings.expectedHere} «$footName» (${ltrIsolate(expectedSymbols)})، '
      '${Strings.foundHere} '
      '(${actualSymbols.isEmpty ? Strings.noLetters : ltrIsolate(actualSymbols)}): '
      '$kind.';
}

/// What a fit is of: a verse, or one half weighed on its own.
enum FitRole {
  /// A verse of two halves, or a single line given as a verse.
  verse,

  /// A half on its own that is the whole line of a مشطور or a منهوك.
  line,

  /// A half on its own that can only be the first half of a verse of the
  /// meter.
  sadr,

  /// A half on its own that can only be the second half of one.
  ajuz,

  /// A half on its own that can be either half.
  either,
}

/// The meter a verse fits.
class FitView {
  const FitView({
    required this.meter,
    required this.form,
    required this.arud,
    required this.arudState,
    required this.darb,
    required this.darbState,
    required this.isMusarra,
    required this.alternatives,
    this.role = FitRole.verse,
    this.halfOf = const [],
  });

  final String meter;

  /// تام، مجزوء، مشطور or منهوك.
  final String form;

  /// The last foot of each half, with its changes.
  final String arud;
  final String darb;

  /// What the عروض is called: مقبوضة، صحيحة ... Null in a single line,
  /// which has no عروض apart from its ضرب.
  final String? arudState;

  /// What the ضرب is called: مقبوض، محذوف ...
  final String darbState;

  final bool isMusarra;

  /// The other meters the verse also fits, cheapest first.
  final List<String> alternatives;

  /// What the fit is of.
  final FitRole role;

  /// For the line of a مشطور or a منهوك: the meters (and forms) of two
  /// halves it can also be a half of, cheapest first.
  final List<String> halfOf;

  /// The heading of the result: البحر الطويل; مشطور الرجز; صدر من البحر
  /// الطويل.
  String get title => switch (role) {
    FitRole.verse => '${Strings.meterPrefix} $meter',
    FitRole.line => '$form $meter',
    FitRole.sadr => '${Strings.sadrOfMeter} $meter',
    FitRole.ajuz => '${Strings.ajuzOfMeter} $meter',
    FitRole.either => '${Strings.halfOfMeter} $meter',
  };

  /// What the history shows: the meter of a verse; the form of a line; a
  /// half and its meter.
  String get headline => switch (role) {
    FitRole.verse => meter,
    FitRole.line => '$form $meter',
    _ => '${Strings.halfHeadline}${Strings.dot}$meter',
  };

  /// The form, the عروض and the ضرب on one line. Of a half on its own,
  /// the form and its last foot; of a line, its ضرب (its form is in the
  /// title).
  String get summary => switch (role) {
    FitRole.verse => [
      form,
      if (arudState != null) '${Strings.arud} $arudState',
      '${Strings.darb} $darbState',
      if (isMusarra) Strings.musarra,
    ].join(Strings.dot),
    FitRole.line => '${Strings.darb} $darbState',
    _ => '$form${Strings.dot}${Strings.lastFoot} $darb',
  };
}

/// What is known of a verse that fits no meter.
class BreakView {
  const BreakView({
    required this.meter,
    required this.form,
    required this.halfCount,
    required this.mismatches,
    this.isFar = false,
    this.tied = const [],
  });

  /// The meter the verse is nearest to, and the form of it.
  final String meter;
  final String form;

  /// How many halves the verse has.
  final int halfCount;

  final List<MismatchView> mismatches;

  /// The verse is too far from every meter to be called near one: no meter
  /// is shown for it.
  final bool isFar;

  /// For a half typed on its own: the other meters it is as near to as
  /// [meter], the more common first. Empty for a verse.
  final List<String> tied;

  /// The most meters named after [meter].
  static const int tiedShown = 3;

  /// The line that names the meters of [tied]: three at most, then
  /// «وغيرها». Null when there is none.
  String? get tiedLine {
    if (tied.isEmpty) return null;
    final shown = tied.take(tiedShown).join(Strings.changeSeparator);
    final more = tied.length > tiedShown ? ' ${Strings.andOthers}' : '';
    return '${Strings.mayAlsoBe}: $shown$more';
  }

  /// Which half is sound and which is not.
  String get summary {
    final broken = {for (final mismatch in mismatches) mismatch.halfIndex};
    if (halfCount < 2) return Strings.lineBroken;
    if (broken.length != 1) return Strings.bothHalvesBroken;
    return broken.single == 0 ? Strings.onlySadrBroken : Strings.onlyAjuzBroken;
  }
}

/// One row of the قافية: what a letter is, and which.
class QafiyaRowView {
  const QafiyaRowView(
    this.label,
    this.value, {
    this.note,
    this.isVerse = false,
  });

  /// القافية، الرويّ، النوع ...
  final String label;
  final String value;

  /// What is said under the value, if anything.
  final String? note;

  /// The value is a piece of the verse, set as verse.
  final bool isVerse;
}

/// The قافية of the verse.
class QafiyaView {
  const QafiyaView({required this.text, required this.rows});

  /// The letters of the قافية in arudi writing.
  final String text;

  /// The rows that exist for this verse, in order.
  final List<QafiyaRowView> rows;

  /// The row named [label], if the verse has it.
  QafiyaRowView? row(String label) {
    for (final row in rows) {
      if (row.label == label) return row;
    }
    return null;
  }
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
    this.isHalf = false,
  });

  /// One half weighed on its own: [sadr] is the half, [ajuz] is empty.
  final bool isHalf;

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

  bool get fits => fit != null;

  /// How many words the verse has, and how many lack tashkeel.
  int get wordCount =>
      halves.fold(0, (count, half) => count + half.words.length);
  int get missingCount =>
      halves.fold(0, (count, half) => count + half.missingWords.length);

  /// The words that lack tashkeel, as written, in order.
  List<String> get missingWords => [
    for (final half in halves)
      for (final index in half.missingWords) half.words[index],
  ];

  /// The first word that lacks tashkeel: its half and its place in it.
  ({int half, int word})? get firstMissing {
    for (final (index, half) in halves.indexed) {
      if (half.missingWords.isNotEmpty) {
        return (half: index, word: half.missingWords.first);
      }
    }
    return null;
  }

  /// What the screen shows: the result, the break, or that the verse has to
  /// be vowelled first.
  ResultState get state =>
      ResultState.select(fits: fits, words: wordCount, missing: missingCount);

  /// The verse was analyzed and found sound; some of its words lack
  /// tashkeel, which the result says.
  bool get hasMissingBanner => state == ResultState.valid && missingCount > 0;

  /// How many of its words lack tashkeel, in a sentence.
  String get missingSentence =>
      missingTashkeelSentence(missingCount, wordCount);

  /// What the history shows beside the verse.
  String get headline => fit?.headline ?? brokenHeadline;

  static const String brokenHeadline = 'مكسور';
}
