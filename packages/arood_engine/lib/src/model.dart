/// The three Arabic short vowels.
enum Haraka {
  fatha('\u064E'),
  damma('\u064F'),
  kasra('\u0650');

  const Haraka(this.mark);

  /// The combining mark used to write this vowel.
  final String mark;
}

/// Which half of the verse a text is.
enum HalfPosition {
  /// The first half (الصدر).
  sadr,

  /// The second half (العجز).
  ajuz,
}

/// The cases in which the engine had to pick a default reading.
///
/// [number] is the number of the writing rule the case belongs to.
enum AmbiguityRule {
  unsupportedCharacter(1, 'Character outside the supported Arabic set'),
  alifAsHamza(1, 'Alif that can only be read as a hamza'),
  shaddaWithoutHaraka(3, 'Shadda with no vowel'),
  tanweenAtHalfEnd(4, 'Tanween on the last letter of a half'),
  waslAtAjuzStart(5, 'Hamzat al-wasl at the start of the second half'),
  waslOrLongVowel(5, 'Alif that is either hamzat al-wasl or a long vowel'),
  sunLetterWithoutShadda(6, 'Sun letter after the article with no shadda'),
  silentAlif(7, 'Alif that cannot be pronounced'),
  haDamir(11, 'Final ha that may be a pronoun or part of the root'),
  mimAlJam(11, 'Mim al-jam'),
  sakinsMeeting(12, 'Two sakin letters meeting across words'),
  sakinsInsideWord(12, 'Two sakin letters inside one word'),
  anaAlif(13, 'Final alif of ana'),
  missingHaraka(14, 'Letter with no haraka');

  const AmbiguityRule(this.number, this.title);

  /// The writing rule this case belongs to (1-14).
  final int number;

  /// A short English description of the case.
  final String title;
}

/// A place where more than one reading was possible, and what was chosen.
class AmbiguityNote {
  const AmbiguityNote({
    required this.rule,
    required this.word,
    required this.wordIndex,
    required this.defaultApplied,
  });

  final AmbiguityRule rule;

  /// The source word (as written) the note is about.
  final String word;

  /// Index of [word] among the words of its half.
  final int wordIndex;

  /// The reading the engine applied.
  final String defaultApplied;

  @override
  String toString() =>
      'rule ${rule.number} (${rule.name}) on "$word": $defaultApplied';
}

/// One pronounced letter of the arudi writing.
class AroodUnit {
  const AroodUnit({
    required this.letter,
    required this.haraka,
    required this.sourceWordIndex,
    this.isLongVowel = false,
  });

  /// The bare letter, without marks.
  final String letter;

  /// The vowel of a moving letter; null when the letter is sakin.
  final Haraka? haraka;

  /// Index of the source word this letter came from.
  final int sourceWordIndex;

  /// True for a sakin letter that only lengthens the vowel before it.
  final bool isLongVowel;

  /// True for a mutaharrik letter, false for a sakin one.
  bool get isMoving => haraka != null;

  /// "/" for a moving letter, "0" for a sakin one.
  String get symbol => isMoving ? '/' : '0';

  @override
  String toString() =>
      '$letter${haraka?.mark ?? (isLongVowel ? '' : '\u0652')}';
}

/// The arudi writing of one half of a verse.
class HalfResult {
  HalfResult({
    required this.position,
    required this.normalizedText,
    required List<String> words,
    required List<AroodUnit> units,
    required this.aroodiText,
    required List<AmbiguityNote> ambiguities,
  }) : words = List.unmodifiable(words),
       units = List.unmodifiable(units),
       ambiguities = List.unmodifiable(ambiguities);

  final HalfPosition position;

  /// The input after normalization (rule 1).
  final String normalizedText;

  /// The source words; [AroodUnit.sourceWordIndex] points into this list.
  final List<String> words;

  /// The pronounced letters, in order.
  final List<AroodUnit> units;

  /// The pronounced letters written out with their marks.
  final String aroodiText;

  /// Every default the engine had to choose while writing this half.
  final List<AmbiguityNote> ambiguities;

  /// One symbol per unit: "/" for a moving letter, "0" for a sakin one.
  String get symbols => units.map((u) => u.symbol).join();
}

/// The arudi writing of a whole verse.
class VerseResult {
  const VerseResult({required this.sadr, required this.ajuz});

  final HalfResult sadr;
  final HalfResult ajuz;

  /// The notes of both halves, first half first.
  List<AmbiguityNote> get ambiguities => [
    ...sadr.ambiguities,
    ...ajuz.ambiguities,
  ];
}
