import 'dart:collection';

import 'chars.dart' as ch;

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
///
/// Readings the text leaves open to the meter (the mim of the plural, the
/// pronoun ha, the alif of ana) are not notes: they are optional letters, see
/// [AroodUnit.isOptional].
enum AmbiguityRule {
  tooManyReadings(0, 'More readings than were asked for'),
  unsupportedCharacter(1, 'Character outside the supported Arabic set'),
  alifAsHamza(1, 'Alif that can only be read as a hamza'),
  shaddaWithoutHaraka(3, 'Shadda with no vowel'),
  tanweenAtVerseEnd(4, 'Tanween on the last letter of the second half'),
  waslOrLongVowel(5, 'Alif that is either hamzat al-wasl or a long vowel'),
  sunLetterWithoutShadda(6, 'Sun letter after the article with no shadda'),
  silentAlif(7, 'Alif that cannot be pronounced'),
  haDamir(11, 'Final ha that may be a pronoun or part of the root'),
  sakinsMeeting(12, 'Two sakin letters meeting across words'),
  sakinsInsideWord(12, 'Two sakin letters inside one word'),
  missingHaraka(14, 'Letter with no haraka');

  const AmbiguityRule(this.number, this.title);

  /// The writing rule this case belongs to (1-14), or 0 when the note is not
  /// about a writing rule.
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

  /// The source word (as written) the note is about; empty when the note is
  /// about the whole half.
  final String word;

  /// Index of [word] among the words of its half; -1 when the note is about
  /// the whole half.
  final int wordIndex;

  /// The reading the engine applied.
  final String defaultApplied;

  @override
  String toString() =>
      'rule ${rule.number} (${rule.name}) on "$word": $defaultApplied';
}

/// One letter of the arudi writing.
class AroodUnit {
  const AroodUnit({
    required this.letter,
    required this.haraka,
    required this.sourceWordIndex,
    this.isLongVowel = false,
    this.isOptional = false,
    this.isOnByDefault = true,
  });

  /// The bare letter, without marks.
  final String letter;

  /// The vowel of a moving letter; null when the letter is sakin.
  final Haraka? haraka;

  /// Index of the source word this letter came from.
  final int sourceWordIndex;

  /// True for a sakin letter that only lengthens the vowel before it.
  final bool isLongVowel;

  /// True for a letter that may or may not be pronounced. The text allows
  /// both; the meter decides.
  final bool isOptional;

  /// Whether the default reading pronounces this letter. Always true for a
  /// letter that is not optional.
  final bool isOnByDefault;

  /// True for a mutaharrik letter, false for a sakin one.
  bool get isMoving => haraka != null;

  /// "/" for a moving letter, "0" for a sakin one.
  String get symbol => isMoving ? '/' : '0';

  @override
  String toString() =>
      '$letter${haraka?.mark ?? (isLongVowel ? '' : ch.sukun)}';
}

/// One way of reading a half: a choice made for each optional letter.
class AroodReading {
  AroodReading(List<AroodUnit> units) : units = List.unmodifiable(units);

  /// The letters pronounced in this reading, in order.
  final List<AroodUnit> units;

  /// The letters written out with their marks.
  late final String aroodiText = _write(units);

  /// One symbol per letter: "/" for a moving letter, "0" for a sakin one.
  late final String symbols = units.map((u) => u.symbol).join();

  @override
  String toString() => '$aroodiText  $symbols';

  /// A haraka on a moving letter, a sukun on a sakin consonant, nothing on a
  /// long vowel. A word reduced to a single letter is attached to the word
  /// after it, the way one-letter words are always written.
  static String _write(List<AroodUnit> units) {
    final buffer = StringBuffer();
    var lettersInWord = 0;
    for (var i = 0; i < units.length; i++) {
      final unit = units[i];
      if (i > 0 && unit.sourceWordIndex != units[i - 1].sourceWordIndex) {
        if (lettersInWord > 1) buffer.write(' ');
        lettersInWord = 0;
      }
      lettersInWord++;
      buffer.write(unit);
    }
    return buffer.toString();
  }
}

/// The arudi writing of one half of a verse.
class HalfResult {
  HalfResult({
    required this.position,
    required this.normalizedText,
    required List<String> words,
    required List<AroodUnit> units,
    required List<AmbiguityNote> ambiguities,
  }) : words = List.unmodifiable(words),
       units = List.unmodifiable(units),
       _ambiguities = List.of(ambiguities);

  /// Optional letters beyond this many are left at their default by
  /// [readings], so that the number of combinations stays a small integer.
  static const int _maxCombinedOptions = 30;

  final HalfPosition position;

  /// The input after normalization (rule 1).
  final String normalizedText;

  /// The source words; [AroodUnit.sourceWordIndex] points into this list.
  final List<String> words;

  /// Every letter of the half, in order, including optional letters that the
  /// default reading leaves out (see [AroodUnit.isOnByDefault]).
  final List<AroodUnit> units;

  final List<AmbiguityNote> _ambiguities;

  /// Every default the engine had to choose while writing this half.
  List<AmbiguityNote> get ambiguities => UnmodifiableListView(_ambiguities);

  /// The reading in which every optional letter is at its default.
  late final AroodReading defaultReading = AroodReading([
    for (final unit in units)
      if (unit.isOnByDefault) unit,
  ]);

  /// The default reading written out with its marks.
  String get aroodiText => defaultReading.aroodiText;

  /// The symbols of the default reading: "/" for a moving letter, "0" for a
  /// sakin one.
  String get symbols => defaultReading.symbols;

  /// Every combination of the optional letters, the default reading first and
  /// no reading twice.
  ///
  /// After the default, readings are ordered by which optional letters are
  /// switched away from their default, the earliest letter changing fastest.
  /// When there are more than [max] readings only the first [max] are
  /// returned and a [AmbiguityRule.tooManyReadings] note is added to
  /// [ambiguities].
  List<AroodReading> readings({int max = 64}) {
    if (max < 1) throw ArgumentError.value(max, 'max', 'must be at least 1');
    final optional = [
      for (var i = 0; i < units.length; i++)
        if (units[i].isOptional) i,
    ];
    final combined = optional.length > _maxCombinedOptions
        ? _maxCombinedOptions
        : optional.length;
    final total = 1 << combined;

    final result = <AroodReading>[];
    final seen = <String>{};
    for (var flips = 0; flips < total && result.length < max; flips++) {
      final silent = <int>{};
      for (var bit = 0; bit < optional.length; bit++) {
        final flipped = bit < combined && (flips >> bit) & 1 == 1;
        final index = optional[bit];
        if (units[index].isOnByDefault == flipped) silent.add(index);
      }
      final reading = AroodReading([
        for (var i = 0; i < units.length; i++)
          if (!silent.contains(i)) units[i],
      ]);
      if (seen.add(reading.aroodiText)) result.add(reading);
    }

    final truncated = total > max || optional.length > combined;
    final alreadyNoted = _ambiguities.any(
      (note) => note.rule == AmbiguityRule.tooManyReadings,
    );
    if (truncated && !alreadyNoted) {
      _ambiguities.add(
        AmbiguityNote(
          rule: AmbiguityRule.tooManyReadings,
          word: '',
          wordIndex: -1,
          defaultApplied:
              '${optional.length} optional letters give more than $max '
              'readings: only the first $max returned',
        ),
      );
    }
    return result;
  }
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
