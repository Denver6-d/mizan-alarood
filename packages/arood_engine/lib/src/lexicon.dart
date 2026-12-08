/// Words whose pronunciation differs from their spelling (rules 7, 8, 13) and
/// the words whose final ha is not a pronoun (rule 11).
library;

import 'chars.dart';
import 'model.dart';
import 'tokenizer.dart';

/// What the lexicon found out about a word.
class LexicalInfo {
  /// The word is the pronoun أنا (rule 13).
  bool isAna = false;
}

/// One-letter particles that may precede a word.
const String _clitic = '[أوفبكل]';

/// Attached pronouns.
const String _pronoun = 'ي|ني|نا|ك|كم|كما|كن|ه|ها|هم|هما|هن';

final RegExp _demonstrative = RegExp(
  '^($_clitic{0,3})(هذا|هذه|هذي|هذان|هذين|هؤلاء|هكذا|ههنا)\$',
);
final RegExp _dhalika = RegExp('^($_clitic{0,3})ذلك(?:م|ما|ن)?\$');
final RegExp _lakin = RegExp('^([أوف]{0,2})لكن(?:$_pronoun|ما)?\$');
final RegExp _ulaika = RegExp('^($_clitic{0,3})أولئك(?:م|ما|ن)?\$');
final RegExp _ulu = RegExp('^($_clitic{0,3})أول(و|وا|ي|ى|ات|اء)\$');
final RegExp _amr = RegExp('^($_clitic{0,3})عمرو\$');
final RegExp _miah = RegExp(
  '^$_clitic{0,3}(?:ثلاث|ثلث|أربع|خمس|ست|سبع|ثمان|ثماني|تسع)?مائ[ةت]',
);
final RegExp _dawud = RegExp('^($_clitic{0,3})داود\$');
final RegExp _rahman = RegExp('^[أوف]{0,2}(?:[بكل]?ال|لل|[بكل])?رحمن\$');
final RegExp _allah = RegExp('^[أوف]{0,2}(?:[بتك]?ال|ل)له(?:م)?\$');
final RegExp _ilah = RegExp(
  '^$_clitic{0,3}(?:ال|ل)?إله(?:$_pronoun|ا|ين|ان)?\$',
);
final RegExp _ana = RegExp('^[وفل]{0,2}أنا\$');

/// Applies rules 7 and 8 to [word] by editing its letters, and recognises أنا.
///
/// Every entry checks the written vowels before it fires, so that look-alikes
/// such as لَكُنَّ (against لَكِنَّ) or أُولَى (against أُولِي) are left alone.
LexicalInfo applyLexicon(Word word) {
  final info = LexicalInfo();
  final g = word.graphemes;
  final sk = word.skeleton;

  final demonstrative = _demonstrative.firstMatch(sk);
  if (demonstrative != null) {
    final p = demonstrative.group(1)!.length;
    if (_isDemonstrative(g, p, demonstrative.group(2)!)) {
      _insertAlifAfter(g, p);
    }
    return info;
  }

  final dhalika = _dhalika.firstMatch(sk);
  if (dhalika != null) {
    final p = dhalika.group(1)!.length;
    if (_plain(g[p], Haraka.fatha) && _plain(g[p + 1], Haraka.kasra)) {
      _insertAlifAfter(g, p);
    }
    return info;
  }

  final lakin = _lakin.firstMatch(sk);
  if (lakin != null) {
    final p = lakin.group(1)!.length;
    if (_plain(g[p], Haraka.fatha) && _plain(g[p + 1], Haraka.kasra)) {
      _insertAlifAfter(g, p);
    }
    return info;
  }

  final ulaika = _ulaika.firstMatch(sk);
  if (ulaika != null) {
    final p = ulaika.group(1)!.length;
    if (_vowelIs(g[p], Haraka.damma) && _isSilentCandidate(g[p + 1])) {
      g.removeAt(p + 1);
      if (_plain(g[p + 1], Haraka.fatha)) _insertAlifAfter(g, p + 1);
    }
    return info;
  }

  final ulu = _ulu.firstMatch(sk);
  if (ulu != null) {
    final p = ulu.group(1)!.length;
    final ending = ulu.group(2)!;
    final lam = g[p + 2];
    // أُولَى (first, feminine) keeps its long vowel; أُولِي does not.
    final endingOk = switch (ending) {
      'ي' => lam.haraka == null || lam.haraka == Haraka.kasra,
      'ى' => lam.haraka == Haraka.kasra,
      _ => true,
    };
    if (g[p].haraka == Haraka.damma &&
        _isSilentCandidate(g[p + 1]) &&
        !g[p + 1].sukun &&
        endingOk) {
      g.removeAt(p + 1);
    }
    return info;
  }

  final amr = _amr.firstMatch(sk);
  if (amr != null) {
    final p = amr.group(1)!.length;
    final mim = g[p + 1];
    final ra = g[p + 2];
    final waw = g[p + 3];
    if (_vowelIs(g[p], Haraka.fatha) &&
        mim.haraka == null &&
        !mim.shadda &&
        waw.haraka == null &&
        !waw.shadda) {
      if (waw.tanween != null && ra.tanween == null && ra.haraka == null) {
        ra.tanween = waw.tanween;
      }
      g.removeAt(p + 3);
    }
    return info;
  }

  if (_miah.hasMatch(sk)) {
    final p = sk.indexOf('مائ');
    if (_vowelIs(g[p], Haraka.kasra) && !g[p].shadda && g[p + 1].isBare) {
      g[p].haraka = Haraka.kasra;
      g.removeAt(p + 1);
    }
    return info;
  }

  final dawud = _dawud.firstMatch(sk);
  if (dawud != null) {
    final p = dawud.group(1)!.length + 2;
    if (_plain(g[p], Haraka.damma)) {
      g[p].haraka = Haraka.damma;
      g.insert(p + 1, Grapheme('و', lexical: true));
    }
    return info;
  }

  if (_rahman.hasMatch(sk)) {
    final p = sk.length - 2;
    if (_plain(g[p], Haraka.fatha)) _insertAlifAfter(g, p);
    return info;
  }

  if (_allah.hasMatch(sk)) {
    _applyAllah(g, sk);
    return info;
  }

  if (_ilah.hasMatch(sk)) {
    final p = sk.indexOf('إله');
    if (_vowelIs(g[p], Haraka.kasra) && _plain(g[p + 1], Haraka.fatha)) {
      _insertAlifAfter(g, p + 1);
    }
    return info;
  }

  if (_ana.hasMatch(sk)) {
    final n = g.length;
    info.isAna =
        _vowelIs(g[n - 3], Haraka.fatha) &&
        _plain(g[n - 2], Haraka.fatha) &&
        g[n - 1].isBare;
    return info;
  }

  return info;
}

/// الله and its forms: the lam is doubled and followed by an unwritten alif.
///
/// The lam of the article is assimilated into the lam of the name, so it is
/// removed here; after a particle (بالله، والله، تالله) the alif of the article
/// goes with it.
void _applyAllah(List<Grapheme> g, String sk) {
  final haIndex = sk.lastIndexOf('ه');
  final lam = g[haIndex - 1];
  if (lam.sukun || lam.tanween != null || g[haIndex].shadda) return;
  if (lam.haraka != null && lam.haraka != Haraka.fatha) return;

  final alifIndex = sk.indexOf(alif);
  if (alifIndex >= 0) {
    final articleLam = g[alifIndex + 1];
    if (articleLam.haraka != null && articleLam.haraka != Haraka.fatha) return;
  }

  lam.shadda = true;
  _insertAlifAfter(g, haIndex - 1);
  lam.haraka ??= Haraka.fatha;
  if (alifIndex >= 0) {
    g.removeAt(alifIndex + 1);
    if (alifIndex > 0) g.removeAt(alifIndex);
  }
}

bool _isDemonstrative(List<Grapheme> g, int p, String stem) {
  if (!_plain(g[p], Haraka.fatha)) return false;
  final second = g[p + 1];
  return switch (stem) {
    'هذا' || 'هذان' || 'هذين' || 'هكذا' => _plain(second, Haraka.fatha),
    'هذه' || 'هذي' => _plain(second, Haraka.kasra),
    'هؤلاء' || 'ههنا' => _plain(second, Haraka.damma),
    _ => false,
  };
}

/// A single letter whose vowel is [vowel], or is not written.
bool _plain(Grapheme g, Haraka vowel) =>
    !g.shadda && !g.sukun && g.tanween == null && _vowelIs(g, vowel);

bool _vowelIs(Grapheme g, Haraka vowel) =>
    g.haraka == null || g.haraka == vowel;

/// A letter with no vowel of its own, which may therefore be silent.
bool _isSilentCandidate(Grapheme g) =>
    g.haraka == null && g.tanween == null && !g.shadda;

/// Adds the pronounced-but-unwritten alif after letter [i], unless the text
/// already writes it as a dagger alif.
void _insertAlifAfter(List<Grapheme> g, int i) {
  final letter = g[i];
  if (letter.dagger) return;
  letter.haraka ??= Haraka.fatha;
  g.insert(i + 1, Grapheme(alif, lexical: true));
}

/// How a word-final ha is to be read.
enum HaKind {
  /// The attached pronoun: lengthened when it follows a moving letter.
  pronoun,

  /// Part of the word itself: never lengthened.
  root,

  /// Could be either.
  unsure,
}

/// Words whose final ha belongs to the root.
const Set<String> _rootHa = {
  'الله', 'إله', //
  'شبه', 'أشبه', 'يشبه', 'تشبه', 'نشبه', 'مشبه',
  'شابه', 'يشابه', 'تشابه', 'يتشابه', 'متشابه', 'مشابه',
  'نبه', 'أنبه', 'ينبه', 'تنبه', 'نابه',
  'انتبه', 'ينتبه', 'تنتبه', 'منتبه',
  'فقه', 'أفقه', 'يفقه', 'تفقه', 'نفقه', 'يتفقه',
  'سفه', 'أسفه', 'يسفه',
  'كره', 'أكره', 'يكره', 'تكره', 'مكره',
  'نزه', 'أنزه', 'ينزه', 'يتنزه', 'منزه',
  'شره', 'فكه', 'فاكه', 'تافه', 'واله', 'بده', 'عته',
  'أبله', 'أفوه', 'أكمه',
  'يوجه', 'توجه', 'نوجه', 'أوجه', 'يتوجه', 'تتوجه', 'متوجه',
  'اتجه', 'يتجه', 'تتجه', 'متجه',
  'واجه', 'يواجه', 'تواجه', 'نواجه', 'مواجه',
  'تأوه', 'يتأوه', 'متأوه',
  'تأله', 'يتأله', 'متأله',
  'يموه', 'مموه', 'ينوه', 'منوه', 'يشوه', 'مشوه', 'يرفه', 'مرفه',
};

/// Spellings shared by a root-ha word and a word plus pronoun.
const Set<String> _unsureHa = {'وله', 'موجه', 'نكره'};

/// Rule 11: decides whether the final ha of [word] is a pronoun.
HaKind classifyFinalHa(Word word) {
  final sk = word.originalSkeleton;
  if (_unsureHa.contains(sk)) return HaKind.unsure;

  final g = word.graphemes;
  final doubledBefore = g.length >= 2 && g[g.length - 2].shadda;
  for (final stem in _stems(word)) {
    if (!_rootHa.contains(stem)) continue;
    // شَرُّهُ (his evil) against شَرِهُ (greedy): a doubled middle letter
    // points to a short noun followed by the pronoun.
    if (stem.length == 3 && doubledBefore) return HaKind.unsure;
    return HaKind.root;
  }
  return HaKind.pronoun;
}

/// The word as written, then with its leading particles and article removed.
Iterable<String> _stems(Word word) sync* {
  final sk = word.originalSkeleton;
  yield sk;
  if (sk.startsWith('ال')) yield sk.substring(2);
  for (var i = 0; i < 3 && i < sk.length - 2; i++) {
    if (!_canBeClitic(sk[i], word.originalHarakat[i])) break;
    final rest = sk.substring(i + 1);
    yield rest;
    if (rest.startsWith('ال')) yield rest.substring(2);
  }
}

/// Whether [letter] carrying [vowel] can be a one-letter particle.
bool _canBeClitic(String letter, Haraka? vowel) => switch (letter) {
  'و' || 'ف' || 'ك' || 'أ' => vowel == null || vowel == Haraka.fatha,
  'ب' => vowel == null || vowel == Haraka.kasra,
  'ل' => vowel != Haraka.damma,
  _ => false,
};
