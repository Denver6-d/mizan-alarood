/// Finding the words of a half that were written without their harakat.
///
/// This reads the text as it was typed, before any writing rule touches it:
/// it answers "which words does the writer still have to vowel?", not "how
/// would the engine read them?".
library;

import 'chars.dart' as ch;
import 'model.dart';
import 'normalizer.dart';
import 'tokenizer.dart';

/// The indexes of the words of [half] that lack tashkeel, in order.
///
/// The indexes count the words the way [HalfResult.words] does.
///
/// A letter is missing its mark when it carries neither a haraka nor a sukun
/// and nothing around it says how it is read:
///
/// * a long vowel (ا، ى, and و or ي after their own vowel or after a bare
///   letter) is never missing, and neither is the letter right before one,
///   whose vowel the long vowel settles; the same holds before a ة;
/// * a hamzat al-wasl, the alif and lam of the article and the sakin letter
///   a wasl leans on are never missing; nor is the name الله;
/// * a bare proclitic (و ف ب ك ل) is never missing, as its vowel is known;
/// * a bare letter after a moving one or after a long vowel is read as
///   sakin: a sukun left out is no fault.
///
/// What is left is missing: the first letter of a word (after its
/// proclitics), a letter that follows a sakin or another bare letter, and a
/// doubled letter with no vowel.
List<int> missingTashkeelWords(String half) {
  final words = tokenize(normalizeArabic(half), <AmbiguityNote>[]);
  return [
    for (final word in words)
      if (_lacksTashkeel(word.graphemes)) word.index,
  ];
}

/// What the letter before the current one turned out to be.
enum _Before {
  /// Nothing yet: the current letter opens the word.
  nothing,

  /// A letter with a vowel, written or settled by what follows it.
  moving,

  /// A long vowel.
  longVowel,

  /// A sakin letter, written so or taken so.
  sakin,
}

/// الله with its particles, and اللهم.
final RegExp _allah = RegExp(r'^[وف]?[بتلك]?ا?لله(?:م)?$');

bool _lacksTashkeel(List<Grapheme> g) {
  if (g.length < 2) return false;
  final skeleton = [
    for (final x in g) x.base == ch.alifWasla ? ch.alif : x.base,
  ].join();
  if (_allah.hasMatch(skeleton)) return false;

  var i = _afterProclitics(g);
  var before = _Before.nothing;

  if (i > 0 && g[i].base == 'ل' && g[i - 1].base == 'ل') {
    // لِلْقَمَرِ: the lam of the article, its alif left out after the لِ.
    if (g[i].isBare && i + 1 < g.length) {
      before = _Before.sakin;
      i++;
    }
  } else if (i == 0 && g[0].isAlif) {
    if (!_isWasl(g)) {
      // A hamza written as a plain alif, with no vowel on it.
      if (!_hasVowel(g[0])) return true;
    } else {
      i = 1;
      before = _Before.sakin;
      // The letter a wasl leans on is sakin whether marked or not.
      if (!_hasVowel(g[1]) && !g[1].shadda) i = 2;
    }
  }

  for (; i < g.length; i++) {
    final x = g[i];
    if (x.isAlif) {
      // A vowelled alif is a hamza; any other alif here is a long vowel, or
      // the silent seat of a tanween.
      before = x.haraka != null ? _Before.moving : _Before.longVowel;
      continue;
    }
    if (x.base == ch.alifMadda) {
      before = _Before.longVowel;
      continue;
    }
    if (_hasVowel(x)) {
      before = _Before.moving;
      continue;
    }
    if (x.sukun) {
      before = _Before.sakin;
      continue;
    }

    // From here on the letter has no haraka and no sukun.
    final afterLongVowel = before == _Before.longVowel;
    if (!x.shadda &&
        before != _Before.nothing &&
        _isLongVowel(g, i, afterLongVowel: afterLongVowel)) {
      before = _Before.longVowel;
      continue;
    }
    if (_vowelSettledByNext(g, i) || x.base == ch.alifHamzaBelow) {
      before = _Before.moving;
      continue;
    }
    if (x.shadda || before == _Before.nothing || before == _Before.sakin) {
      return true;
    }
    // After a moving letter or a long vowel: a sukun left out.
    before = _Before.sakin;
  }
  return false;
}

bool _hasVowel(Grapheme x) => x.haraka != null || x.tanween != null || x.dagger;

/// The index of the first letter after the bare one-letter particles the
/// word opens with: one of و ف, then one of ب ك ل.
///
/// A particle is only taken off a word that keeps two letters, and never
/// before an alif: there the plain reading of the letters already says the
/// same (وَالْقَمَرِ), and a root letter before a long alif (كان، واحد) is left
/// alone.
int _afterProclitics(List<Grapheme> g) {
  var i = 0;
  for (final particles in const ['وف', 'بكل']) {
    final rest = g.length - i - 1;
    if (rest >= 2 &&
        particles.contains(g[i].base) &&
        g[i].isBare &&
        !g[i + 1].isAlif) {
      i++;
    }
  }
  return i;
}

/// Whether the alif that opens [g] is a hamzat al-wasl: it is followed by a
/// sakin letter, which in turn is followed by something that can move.
bool _isWasl(List<Grapheme> g) {
  final a = g[0];
  if (a.base == ch.alifWasla) return g.length > 1;
  if (!a.isBare || g.length < 3) return false;
  final next = g[1];
  final third = g[2];
  if (next.shadda) return true;
  if (next.sukun) return !_hasVowel(next);
  if (next.isBare) {
    // إلى، إذا، أنا، أبي written without their hamza: no wasl there, as a
    // sakin letter cannot be followed by a long vowel.
    final thirdIsLong =
        third.isBare &&
        (third.isAlif ||
            third.base == ch.alifMaqsura ||
            (g.length == 3 && (third.base == 'و' || third.base == 'ي')));
    return !thirdIsLong;
  }
  // الِاسْمُ: the lam of the article takes a kasra before another wasl.
  return next.base == 'ل' &&
      next.haraka == Haraka.kasra &&
      third.isAlif &&
      third.isBare;
}

/// Whether the bare letter at [i] only lengthens the vowel before it.
bool _isLongVowel(List<Grapheme> g, int i, {required bool afterLongVowel}) {
  final x = g[i];
  if (!x.isBare || i == 0) return false;
  if (x.base == ch.alifMaqsura) return true;
  if (x.base != 'و' && x.base != 'ي') return false;
  if (afterLongVowel) return false;

  final previous = g[i - 1];
  if (previous.sukun || previous.tanween != null) return false;
  final matching = x.base == 'و' ? Haraka.damma : Haraka.kasra;
  if (previous.haraka != null && previous.haraka != matching) return false;

  final next = i + 1 < g.length ? g[i + 1] : null;
  if (next == null) return true;
  // قرية، قوة: the letter before a ة moves.
  if (next.base == ch.taMarbuta) return false;
  if (next.isAlif && next.haraka == null) {
    // قالوا keeps its long waw; دنيا and قوام do not.
    return x.base == 'و' && i + 2 == g.length && next.isBare;
  }
  return true;
}

/// Whether the letter after [i] says what vowel the bare letter at [i] has:
/// an alif or a ة asks for a fatha, a long waw or ya for its own vowel.
bool _vowelSettledByNext(List<Grapheme> g, int i) {
  if (i + 1 >= g.length) return false;
  final next = g[i + 1];
  if (next.base == ch.taMarbuta) return true;
  if (next.haraka != null) return false;
  if (next.isAlif || next.base == ch.alifMaqsura) {
    return !next.sukun && !next.shadda;
  }
  return _isLongVowel(g, i + 1, afterLongVowel: false);
}
