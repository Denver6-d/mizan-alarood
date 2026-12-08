import 'chars.dart';
import 'model.dart';

/// A written letter together with the marks on it.
class Grapheme {
  Grapheme(this.base, {this.lexical = false});

  /// The letter itself.
  String base;

  /// A short vowel written on the letter.
  Haraka? haraka;

  /// The vowel of a tanween written on the letter.
  Haraka? tanween;

  bool shadda = false;
  bool sukun = false;
  bool dagger = false;

  /// True for a letter the lexicon added because it is pronounced but not
  /// written (rule 8).
  final bool lexical;

  /// No mark at all.
  bool get isBare =>
      haraka == null && tanween == null && !shadda && !sukun && !dagger;

  bool get isAlif => base == alif || base == alifWasla;
}

/// One word of a half.
class Word {
  Word(this.index, this.text, this.graphemes)
    : originalSkeleton = _skeletonOf(graphemes),
      originalHarakat = [for (final g in graphemes) g.haraka];

  /// Position of the word in its half.
  final int index;

  /// The word as written (after normalization).
  final String text;

  /// The letters of the word. The lexicon may add or remove letters.
  final List<Grapheme> graphemes;

  /// The letters of the word as written, without marks.
  final String originalSkeleton;

  /// The short vowel written on each letter of [originalSkeleton].
  final List<Haraka?> originalHarakat;

  /// The current letters of the word, without marks.
  String get skeleton => _skeletonOf(graphemes);

  static String _skeletonOf(List<Grapheme> graphemes) =>
      graphemes.map((g) => g.base == alifWasla ? alif : g.base).join();
}

final RegExp _separator = RegExp(r'[\s\p{P}\p{S}]', unicode: true);

/// Splits normalized [text] into words and attaches every mark to its letter.
List<Word> tokenize(String text, List<AmbiguityNote> notes) {
  final words = <Word>[];
  var letters = <Grapheme>[];
  var written = StringBuffer();

  void flush() {
    if (letters.isNotEmpty) {
      words.add(Word(words.length, written.toString(), letters));
    }
    letters = <Grapheme>[];
    written = StringBuffer();
  }

  void unsupported(String char, String what) {
    notes.add(
      AmbiguityNote(
        rule: AmbiguityRule.unsupportedCharacter,
        word: char,
        wordIndex: words.length,
        defaultApplied: what,
      ),
    );
  }

  for (final codePoint in text.runes) {
    final char = String.fromCharCode(codePoint);
    if (isArabicLetter(codePoint)) {
      letters.add(Grapheme(char));
      written.write(char);
    } else if (isArabicMark(codePoint)) {
      if (letters.isEmpty) {
        unsupported(char, 'mark with no letter before it: ignored');
      } else if (_applyMark(letters.last, char)) {
        written.write(char);
      } else {
        unsupported(char, 'mark not valid on this letter: ignored');
      }
    } else if (_separator.hasMatch(char)) {
      flush();
    } else {
      flush();
      unsupported(char, 'ignored, treated as a word break');
    }
  }
  flush();
  return words;
}

bool _applyMark(Grapheme g, String mark) {
  switch (mark) {
    case fathatan:
      g.tanween = Haraka.fatha;
    case dammatan:
      g.tanween = Haraka.damma;
    case kasratan:
      g.tanween = Haraka.kasra;
    case fatha:
      g.haraka = Haraka.fatha;
    case damma:
      g.haraka = Haraka.damma;
    case kasra:
      g.haraka = Haraka.kasra;
    case shadda:
      g.shadda = true;
    case sukun:
      g.sukun = true;
    case daggerAlif:
      g.dagger = true;
    case maddahAbove:
      if (g.base != alif) return false;
      g.base = alifMadda;
    case hamzaAbove:
      if (g.base == alif) {
        g.base = alifHamzaAbove;
      } else if (g.base == 'و') {
        g.base = wawHamza;
      } else if (g.base == 'ي' || g.base == alifMaqsura) {
        g.base = yaHamza;
      } else {
        return false;
      }
    case hamzaBelow:
      if (g.base != alif) return false;
      g.base = alifHamzaBelow;
    default:
      return false;
  }
  return true;
}
