import 'chars.dart' as ch;
import 'lexicon.dart';
import 'model.dart';
import 'tokenizer.dart';

/// The kinds of قافية, by the number of moving letters between its two sakin
/// letters.
enum QafiyaType {
  mutakawis('متكاوس', 4),
  mutarakib('متراكب', 3),
  mutadarik('متدارك', 2),
  mutawatir('متواتر', 1),
  mutaradif('مترادف', 0);

  const QafiyaType(this.label, this.movingBetween);

  /// The Arabic name.
  final String label;

  /// The number of moving letters between the two sakin letters.
  final int movingBetween;

  /// The kind that has [count] moving letters between its sakin letters;
  /// null when there are more than four.
  static QafiyaType? ofCount(int count) {
    for (final type in values) {
      if (type.movingBetween == count) return type;
    }
    return null;
  }
}

/// The name a poem takes from each rawi letter: the 28 letters and the hamza.
const Map<String, String> rawiNames = {
  'ء': 'همزية',
  'ا': 'ألفية',
  'ب': 'بائية',
  'ت': 'تائية',
  'ث': 'ثائية',
  'ج': 'جيمية',
  'ح': 'حائية',
  'خ': 'خائية',
  'د': 'دالية',
  'ذ': 'ذالية',
  'ر': 'رائية',
  'ز': 'زائية',
  'س': 'سينية',
  'ش': 'شينية',
  'ص': 'صادية',
  'ض': 'ضادية',
  'ط': 'طائية',
  'ظ': 'ظائية',
  'ع': 'عينية',
  'غ': 'غينية',
  'ف': 'فائية',
  'ق': 'قافية',
  'ك': 'كافية',
  'ل': 'لامية',
  'م': 'ميمية',
  'ن': 'نونية',
  'ه': 'هائية',
  'و': 'واوية',
  'ي': 'يائية',
};

/// One of the letters of the قافية.
class QafiyaLetter {
  const QafiyaLetter({
    required this.letter,
    required this.unitIndex,
    required this.wordIndex,
    required this.haraka,
  });

  /// The letter, by its sound: a hamza on any seat is ء, an alif maqsura
  /// read as an alif is ا.
  final String letter;

  /// Index of the letter among the units of the reading the قافية was taken
  /// from.
  final int unitIndex;

  /// Index of the source word of the letter in its half.
  final int wordIndex;

  /// The vowel of the letter; null when it is sakin.
  final Haraka? haraka;

  bool get isMoving => haraka != null;

  @override
  String toString() => '$letter${haraka?.mark ?? ''}';
}

/// What a note on a قافية is about.
enum QafiyaNoteKind {
  /// The verse ends in a long vowel that is a suffix (ألف الاثنين، واو
  /// الجماعة، ياء المخاطبة، ياء المتكلم): the rawi may be that vowel.
  suffixVowel,

  /// The verse ends in a long vowel that belongs to the word (الهوى، يرمي،
  /// يدعو): the rawi is taken to be the letter before it, but may be that
  /// vowel.
  finalVowel,

  /// The ha at the end may be a pronoun or part of the word.
  haMayBeRoot,

  /// The alif of the تأسيس and the rawi are in different words.
  tasisAcrossWords,

  /// The line ends in a pronounced tanween, not in a pause.
  tanweenAtEnd,

  /// More than four moving letters between the two sakin letters.
  tooLong,
}

/// A place where the letters of a قافية could be read otherwise.
class QafiyaNote {
  const QafiyaNote({
    required this.kind,
    required this.word,
    required this.wordIndex,
    required this.defaultApplied,
  });

  final QafiyaNoteKind kind;

  /// The source word the note is about.
  final String word;
  final int wordIndex;

  /// What was chosen.
  final String defaultApplied;

  @override
  String toString() => '${kind.name} on "$word": $defaultApplied';
}

/// The قافية of a verse and its letters. Immutable.
class Qafiya {
  Qafiya({
    required List<AroodUnit> units,
    required this.startIndex,
    required this.type,
    required this.rawi,
    required this.alternativeRawi,
    required this.wasl,
    required this.khuruj,
    required this.ridf,
    required this.tasis,
    required this.dakhil,
    required List<QafiyaNote> ambiguities,
  }) : units = List.unmodifiable(units),
       ambiguities = List.unmodifiable(ambiguities),
       _writing = AroodReading(units);

  /// The letters of the قافية (al-Khalil): from the last sakin letter of the
  /// verse back to the sakin before it, with the moving letter before that.
  final List<AroodUnit> units;

  /// Index of the first of [units] in the reading the قافية was taken from.
  final int startIndex;

  final AroodReading _writing;

  /// [units] written out with their marks.
  String get text => _writing.aroodiText;

  /// "/" for a moving letter, "0" for a sakin one.
  String get symbols => _writing.symbols;

  /// Null when more than four moving letters stand between the two sakin
  /// letters, which no sound verse has.
  final QafiyaType? type;

  /// The letter the poem is built on.
  final QafiyaLetter rawi;

  /// The long vowel the verse ends in, when the rawi may be that vowel and
  /// not the consonant before it. Null once the first half has confirmed the
  /// consonant; otherwise only the other verses of the poem can settle it.
  final QafiyaLetter? alternativeRawi;

  /// الوصل: the letter that follows a moving rawi.
  final QafiyaLetter? wasl;

  /// الخروج: the long vowel after a هاء الوصل.
  final QafiyaLetter? khuruj;

  /// الردف: a sakin ا، و or ي right before the rawi.
  final QafiyaLetter? ridf;

  /// التأسيس: an alif with one moving letter between it and the rawi.
  final QafiyaLetter? tasis;

  /// الدخيل: that moving letter.
  final QafiyaLetter? dakhil;

  /// Every place where the letters could be read otherwise.
  final List<QafiyaNote> ambiguities;

  /// مطلقة: the rawi is moving. Otherwise the قافية is مقيدة.
  bool get isMutlaqa => rawi.isMoving;

  /// The name of the poem by its rawi: لامية مكسورة، رائية ساكنة ...
  /// A poem whose rawi is the alif is a مقصورة.
  String get label {
    if (rawi.letter == ch.alif) return 'مقصورة';
    final name = rawiNames[rawi.letter] ?? rawi.letter;
    final vowel = switch (rawi.haraka) {
      Haraka.fatha => 'مفتوحة',
      Haraka.damma => 'مضمومة',
      Haraka.kasra => 'مكسورة',
      null => 'ساكنة',
    };
    return '$name $vowel';
  }

  /// This قافية with its rawi settled: no alternative, and no note about the
  /// long vowel the verse ends in.
  Qafiya _confirmed() => Qafiya(
    units: units,
    startIndex: startIndex,
    type: type,
    rawi: rawi,
    alternativeRawi: null,
    wasl: wasl,
    khuruj: khuruj,
    ridf: ridf,
    tasis: tasis,
    dakhil: dakhil,
    ambiguities: [
      for (final note in ambiguities)
        if (note.kind != QafiyaNoteKind.suffixVowel &&
            note.kind != QafiyaNoteKind.finalVowel)
          note,
    ],
  );

  @override
  String toString() => '$text  $symbols  $label';
}

/// The kind of قافية a string of "/" and "0" ends in, by the definition of
/// al-Khalil; null when it has no sakin letter or more than four moving
/// letters between the last two.
QafiyaType? qafiyaTypeOfSymbols(String symbols) {
  final span = _span([for (final code in symbols.codeUnits) code == 0x2F]);
  return span == null ? null : QafiyaType.ofCount(span.between);
}

/// The قافية of [half] and its letters, read on [reading] (by default the
/// default reading of the half). Null for an empty half.
///
/// Pass the second half of a verse, or the line of a single-line form.
///
/// When the half ends in a long vowel, the rawi is taken to be the consonant
/// before it and the vowel is given as [Qafiya.alternativeRawi], with a note.
/// Pass the first half as [sadr] (read on [sadrReading], by default its
/// default reading) to settle it where the verse allows: if the first half,
/// read the same way, has the same consonant for its rawi, with the same
/// vowel (or both sakin), and does not end in a pronounced tanween, that
/// consonant is confirmed and the alternative and its note are dropped. A
/// long vowel the two halves share confirms nothing.
Qafiya? analyzeQafiya(
  HalfResult half, {
  AroodReading? reading,
  HalfResult? sadr,
  AroodReading? sadrReading,
}) {
  final units = (reading ?? half.defaultReading).units;
  if (units.isEmpty) return null;
  final qafiya = _QafiyaReader(half, units).read();
  if (qafiya.alternativeRawi == null || sadr == null) return qafiya;

  final sadrUnits = (sadrReading ?? sadr.defaultReading).units;
  if (sadrUnits.isEmpty) return qafiya;
  // A first half that ends in a pronounced tanween does not rhyme.
  if (sadrUnits.last.origin == UnitOrigin.tanweenNun) return qafiya;
  final evidence = _QafiyaReader(sadr, sadrUnits).read().rawi;
  final rhymes =
      !sadrUnits[evidence.unitIndex].isLongVowel &&
      evidence.letter == qafiya.rawi.letter &&
      evidence.haraka == qafiya.rawi.haraka;
  return rhymes ? qafiya._confirmed() : qafiya;
}

/// Where the قافية lies in a run of letters ([moving] is true for a moving
/// letter): its first and last index, and the number of moving letters
/// between its two sakin letters.
({int start, int end, int between})? _span(List<bool> moving) {
  final end = moving.lastIndexOf(false);
  if (end < 0) return null;
  final previous = end == 0 ? -1 : moving.lastIndexOf(false, end - 1);
  if (previous < 0) return (start: 0, end: end, between: end);
  final start = previous > 0 && moving[previous - 1] ? previous - 1 : previous;
  return (start: start, end: end, between: end - previous - 1);
}

/// How the long vowel a verse ends in stands to the rawi.
enum _FinalVowel {
  /// Only ever a وصل: ألف الإطلاق, the alif of نا.
  wasl,

  /// A suffix: a وصل, though it may be the rawi.
  suffix,

  /// Part of the word: taken as a وصل too, though it may well be the rawi.
  root,
}

class _QafiyaReader {
  _QafiyaReader(this.half, this.units);

  final HalfResult half;
  final List<AroodUnit> units;
  final List<QafiyaNote> notes = [];

  Qafiya read() {
    // Rule 3e: what can never be the rawi is set aside first.
    var i = units.length - 1;
    int? vowelAfter;
    if (i > 0 && units[i].origin == UnitOrigin.tanweenNun) {
      _note(
        QafiyaNoteKind.tanweenAtEnd,
        i,
        'the nun of the tanween is not taken as the rawi',
      );
      i--;
    } else if (i > 0 && units[i].origin == UnitOrigin.ishbaa) {
      vowelAfter = i;
      i--;
    }

    final shape = _WordShape(_wordOf(i));
    // The alif of the pronoun ها stands to its ha as an ishba does.
    if (vowelAfter == null &&
        i > 0 &&
        units[i].letter == ch.alif &&
        units[i - 1].letter == 'ه' &&
        shape.endsInPronounHa) {
      vowelAfter = i;
      i--;
    }

    final last = units[i];
    int rawi;
    int? alternative;
    int? wasl;
    int? khuruj;

    if (last.letter == 'ه') {
      final kind = shape.finalHaKind;
      if (kind != HaKind.root && i > 0 && units[i - 1].isMoving) {
        // Rule 3a: هاء الوصل.
        rawi = i - 1;
        wasl = i;
        khuruj = vowelAfter;
        if (kind == HaKind.unsure) {
          _note(
            QafiyaNoteKind.haMayBeRoot,
            i,
            'final ha read as a pronoun: it is the وصل, not the rawi',
          );
        }
      } else {
        // Rule 3b.
        rawi = i;
        wasl = vowelAfter;
      }
    } else if (vowelAfter == null &&
        i > 0 &&
        last.isLongVowel &&
        !last.isMoving) {
      switch (shape.finalVowelKind(last.letter)) {
        case _FinalVowel.wasl:
          rawi = i - 1;
          wasl = i;
        case _FinalVowel.suffix:
          // Rule 3c.
          rawi = i - 1;
          wasl = i;
          alternative = i;
          _note(
            QafiyaNoteKind.suffixVowel,
            i,
            'final "${last.letter}" read as a suffix: the rawi is the '
            'letter before it',
          );
        case _FinalVowel.root:
          // Rule 3d: the consonant first here too, and the vowel as وصل.
          rawi = i - 1;
          wasl = i;
          alternative = i;
          _note(
            QafiyaNoteKind.finalVowel,
            i,
            'final "${last.letter}" belongs to the word, yet the rawi is '
            'taken to be the letter before it',
          );
      }
    } else {
      rawi = i;
      wasl = vowelAfter;
    }

    // Rule 5.
    int? ridf;
    if (rawi > 0 && _isRidf(rawi - 1, rawi)) ridf = rawi - 1;

    // Rule 6.
    int? tasis;
    int? dakhil;
    if (rawi > 1 &&
        units[rawi - 1].isMoving &&
        !units[rawi - 2].isMoving &&
        units[rawi - 2].letter == ch.alif) {
      tasis = rawi - 2;
      dakhil = rawi - 1;
      if (units[tasis].sourceWordIndex != units[rawi].sourceWordIndex) {
        _note(
          QafiyaNoteKind.tasisAcrossWords,
          tasis,
          'alif kept as تأسيس although the rawi is in another word; it '
          'counts only when the rawi is in a pronoun',
        );
      }
    }

    // Rule 1.
    final span = _span([for (final unit in units) unit.isMoving])!;
    final type = QafiyaType.ofCount(span.between);
    if (type == null) {
      _note(
        QafiyaNoteKind.tooLong,
        span.end,
        '${span.between} moving letters between the two sakin letters: '
        'no type',
      );
    }

    return Qafiya(
      units: units.sublist(span.start, span.end + 1),
      startIndex: span.start,
      type: type,
      rawi: _letter(rawi)!,
      alternativeRawi: _letter(alternative),
      wasl: _letter(wasl),
      khuruj: _letter(khuruj),
      ridf: _letter(ridf),
      tasis: _letter(tasis),
      dakhil: _letter(dakhil),
      ambiguities: notes,
    );
  }

  /// A sakin ا، و or ي that lengthens the vowel before it or forms a
  /// diphthong with it. The first half of a doubled و or ي is neither.
  bool _isRidf(int index, int rawi) {
    final unit = units[index];
    if (unit.isMoving) return false;
    if (unit.letter == ch.alif || unit.letter == ch.alifMaqsura) return true;
    if (unit.letter != 'و' && unit.letter != 'ي') return false;
    return unit.isLongVowel || unit.letter != units[rawi].letter;
  }

  String _wordOf(int unitIndex) {
    final index = units[unitIndex].sourceWordIndex;
    return index >= 0 && index < half.words.length ? half.words[index] : '';
  }

  QafiyaLetter? _letter(int? index) {
    if (index == null) return null;
    final unit = units[index];
    return QafiyaLetter(
      letter: _soundOf(unit.letter),
      unitIndex: index,
      wordIndex: unit.sourceWordIndex,
      haraka: unit.haraka,
    );
  }

  static String _soundOf(String letter) => switch (letter) {
    ch.alifHamzaAbove ||
    ch.alifHamzaBelow ||
    ch.wawHamza ||
    ch.yaHamza ||
    ch.hamza => ch.hamza,
    ch.alifMaqsura => ch.alif,
    _ => letter,
  };

  void _note(QafiyaNoteKind kind, int unitIndex, String defaultApplied) {
    notes.add(
      QafiyaNote(
        kind: kind,
        word: _wordOf(unitIndex),
        wordIndex: units[unitIndex].sourceWordIndex,
        defaultApplied: defaultApplied,
      ),
    );
  }
}

/// What the spelling of the last word tells about its last letter.
///
/// These are rules of thumb on the written word, not a morphology: where
/// they cannot tell, both readings are reported.
class _WordShape {
  _WordShape(String text) : _words = tokenize(text, []);

  final List<Word> _words;

  Word? get _word => _words.isEmpty ? null : _words.first;
  List<Grapheme> get _g => _word?.graphemes ?? const [];

  /// The letters without their marks, after a leading و or ف.
  String get _core {
    final skeleton = _word?.originalSkeleton ?? '';
    final g = _g;
    if (skeleton.length > 3 &&
        'وف'.contains(skeleton[0]) &&
        g[0].haraka == Haraka.fatha &&
        !g[0].shadda) {
      return skeleton.substring(1);
    }
    return skeleton;
  }

  /// Particles and pronouns whose last alif is part of the word.
  static const Set<String> _alifWords = {
    'ما', 'لا', 'يا', 'ذا', 'إذا', 'هذا', 'كذا', 'هكذا', 'إلا', 'ألا', //
    'أما', 'إما', 'لما', 'كما', 'بما', 'مما', 'عما', 'فيما', 'إنما',
    'أنما', 'كلما', 'ربما', 'حيثما', 'أينما', 'مهما', 'لولا', 'كلا',
    'هلا', 'حاشا', 'خلا', 'عدا', 'هما', 'لهما', 'بهما', 'أنتما',
  };

  /// Words whose last ya is part of the word.
  static const Set<String> _yaWords = {
    'في', 'الذي', 'التي', 'اللاتي', 'اللائي', 'اللواتي', 'ذي', 'هذي', //
    'كي', 'لكي', 'إي',
  };

  /// Nouns with ياء المتكلم that are spelled like an imperfect verb.
  static const Set<String> _nounsLikeVerbs = {
    'نفسي', 'يومي', 'نومي', 'أهلي', 'أمري', 'أرضي', 'أصلي', 'أختي', //
  };

  /// The word carries the definite article.
  bool get hasArticle {
    final g = _g;
    var p = 0;
    while (p < 2 && p < g.length && 'وفبك'.contains(g[p].base)) {
      p++;
    }
    bool isArticleLam(int index) =>
        index + 1 < g.length &&
        g[index].base == 'ل' &&
        g[index].haraka == null &&
        !g[index].shadda;
    // ال, or لل where the alif is not written.
    if (p < g.length && g[p].isAlif && g[p].isBare) return isArticleLam(p + 1);
    if (p < g.length && g[p].base == 'ل' && !g[p].shadda) {
      return isArticleLam(p + 1);
    }
    return false;
  }

  /// The word ends in the pronoun ها.
  bool get endsInPronounHa {
    final g = _g;
    final n = g.length;
    return n >= 3 &&
        g[n - 1].base == ch.alif &&
        g[n - 1].isBare &&
        g[n - 2].base == 'ه' &&
        !g[n - 2].shadda &&
        g[n - 2].haraka != Haraka.damma &&
        g[n - 2].haraka != Haraka.kasra;
  }

  /// What the ha the word is pronounced to end in is: a pronoun, the ha of
  /// a ta marbuta at a pause, or part of the word.
  HaKind get finalHaKind {
    final g = _g;
    if (g.isEmpty) return HaKind.root;
    if (g.last.base == ch.taMarbuta || endsInPronounHa) return HaKind.pronoun;
    if (g.last.base == 'ه') return classifyFinalHa(_word!);
    return HaKind.root;
  }

  /// How the long vowel [letter], the last letter pronounced in the word,
  /// stands to the rawi.
  _FinalVowel finalVowelKind(String letter) => switch (letter) {
    ch.alif => _finalAlif,
    'و' => _finalWaw,
    'ي' => _finalYa,
    _ => _FinalVowel.root, // alif maqsura
  };

  _FinalVowel get _finalAlif {
    final g = _g;
    final n = g.length;
    if (n < 2 || g[n - 1].base != ch.alif) return _FinalVowel.root;
    // نا, whether the pronoun or a nun with ألف الإطلاق: the rawi is the nun.
    if (g[n - 2].base == 'ن') return _FinalVowel.wasl;
    // A noun with the article cannot be a dual verb: ألف الإطلاق.
    if (hasArticle) return _FinalVowel.wasl;
    final core = _core;
    if (_alifWords.contains(core)) return _FinalVowel.root;
    // دعا، عصا، رضا: two letters and an alif.
    if (core.length <= 3) return _FinalVowel.root;
    // A long vowel before the last consonant is the mark of a noun
    // (نِيَامَا، سَلَامَا، قَرِيبَا): ألف الإطلاق.
    if (n >= 3 && _isLongVowelLetter(n - 3)) return _FinalVowel.wasl;
    // Otherwise it may be ألف الاثنين (تَجْمُدَا).
    return _FinalVowel.suffix;
  }

  _FinalVowel get _finalWaw {
    final g = _g;
    final n = g.length;
    // واو الجماعة is written with a silent alif after it.
    final plural = n >= 2 && g[n - 1].base == ch.alif && g[n - 2].base == 'و';
    return plural ? _FinalVowel.suffix : _FinalVowel.root;
  }

  _FinalVowel get _finalYa {
    if (hasArticle) return _FinalVowel.root;
    final core = _core;
    if (_yaWords.contains(core) ||
        core.endsWith('الذي') ||
        core.endsWith('التي')) {
      return _FinalVowel.root;
    }
    if (_looksLikeImperfect && !_nounsLikeVerbs.contains(core)) {
      return _FinalVowel.root;
    }
    // ياء المتكلم or ياء المخاطبة.
    return _FinalVowel.suffix;
  }

  /// يَرْمِي، يُنَادِي، يَشْتَرِي: an imperfect verb whose last root letter
  /// is the ya.
  bool get _looksLikeImperfect {
    var g = _g;
    if (g.length != _core.length) g = g.sublist(1);
    final n = g.length;
    if (n < 4 || !'يتنأ'.contains(g[0].base) || g[0].shadda) return false;
    final prefix = g[0].haraka;
    final beforeYa = g[n - 2];
    if (beforeYa.haraka != Haraka.kasra || beforeYa.shadda) return false;

    bool sakin(Grapheme x) => x.haraka == null && !x.shadda;
    if (n == 4) {
      // يَفْعِي
      return prefix != Haraka.kasra && sakin(g[1]);
    }
    if (n == 5) {
      // يُفَاعِي
      final third = g[2].base == ch.alif && g[2].isBare;
      if (prefix == Haraka.damma && g[1].haraka == Haraka.fatha && third) {
        return true;
      }
      // يَفْتَعِي
      return prefix == Haraka.fatha &&
          sakin(g[1]) &&
          g[2].base == 'ت' &&
          g[2].haraka == Haraka.fatha;
    }
    return false;
  }

  /// The letter at [index] is an unmarked ا، و or ي that lengthens a vowel.
  bool _isLongVowelLetter(int index) {
    final g = _g;
    if (index < 1) return false;
    final letter = g[index];
    if (letter.haraka != null || letter.shadda || letter.tanween != null) {
      return false;
    }
    final before = g[index - 1].haraka;
    return switch (letter.base) {
      ch.alif => before == null || before == Haraka.fatha,
      'و' => before == Haraka.damma,
      'ي' => before == Haraka.kasra,
      _ => false,
    };
  }
}
