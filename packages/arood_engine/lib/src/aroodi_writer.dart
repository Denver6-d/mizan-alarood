import 'chars.dart' as ch;
import 'lexicon.dart';
import 'model.dart';
import 'normalizer.dart';
import 'tokenizer.dart';

/// First engine stage: turns a fully diacritized verse into its arudi writing,
/// in which every pronounced letter is written and every silent one dropped.
class AroodiWriter {
  const AroodiWriter();

  /// Converts both halves of a verse.
  VerseResult convertVerse({required String sadr, required String ajuz}) {
    return VerseResult(
      sadr: convertHalf(sadr, position: HalfPosition.sadr),
      ajuz: convertHalf(ajuz, position: HalfPosition.ajuz),
    );
  }

  /// Converts one half of a verse.
  HalfResult convertHalf(
    String text, {
    HalfPosition position = HalfPosition.sadr,
  }) {
    final notes = <AmbiguityNote>[];
    final normalized = normalizeArabic(text);
    final words = tokenize(normalized, notes);
    final converted = [
      for (final word in words) _WordConverter(word, notes).convert(),
    ];
    final sounds = _HalfAssembler(converted, position, notes).assemble();

    return HalfResult(
      position: position,
      normalizedText: normalized,
      words: [for (final word in words) word.text],
      units: [
        for (final s in sounds)
          AroodUnit(
            letter: s.letter,
            haraka: s.haraka,
            sourceWordIndex: s.wordIndex,
            isLongVowel: s.isMadd,
            isOptional: s.isOptional,
            isOnByDefault: s.isOnByDefault,
            isFallback: s.isFallback,
            origin: s.origin,
          ),
      ],
      ambiguities: _inTextOrder(notes),
    );
  }
}

/// A pronounced letter while it is still being worked on.
class _Sound {
  _Sound(
    this.letter,
    this.haraka,
    this.wordIndex, {
    this.isMadd = false,
    this.isWasl = false,
    this.isTanweenNoon = false,
    this.unmarked = false,
    this.isGeminateTail = false,
    this.isOptional = false,
    this.isOnByDefault = true,
    this.origin = UnitOrigin.written,
  });

  String letter;

  /// Null for a sakin letter.
  Haraka? haraka;

  final int wordIndex;

  /// A sakin letter that lengthens the vowel before it.
  bool isMadd;

  /// A hamzat al-wasl whose fate depends on where the word stands.
  bool isWasl;

  /// The nun of a tanween.
  bool isTanweenNoon;

  /// Sakin only because the text gave the letter no mark.
  bool unmarked;

  /// The second half of a doubled letter that carries no vowel (ـرّْ).
  bool isGeminateTail;

  /// May or may not be pronounced; the meter decides.
  bool isOptional;

  /// Whether the default reading pronounces the letter.
  bool isOnByDefault;

  /// An optional letter whose other state is a last resort.
  bool isFallback = false;

  /// The hamza of a word-initial alif written with a vowel: a hamzat
  /// al-qat', that may still be a hamzat al-wasl if nothing else scans.
  bool mayBeWasl = false;

  /// Where the letter comes from.
  final UnitOrigin origin;

  bool get isMoving => haraka != null;
}

/// A word after the word-level rules, with what the cross-word rules need.
class _ConvertedWord {
  _ConvertedWord(this.word, this.sounds);

  final Word word;
  final List<_Sound> sounds;

  /// Vowel of the leading hamzat al-wasl when it has to be pronounced.
  Haraka waslVowel = Haraka.kasra;

  /// Starts with the definite article.
  bool isArticle = false;

  /// The pronoun أنا.
  bool isAna = false;

  /// The preposition مِنْ.
  bool isMin = false;

  /// Ends in the mim of the plural pronouns.
  bool mimAlJam = false;

  /// Ends in the waw of the plural followed by its silent alif.
  bool wawAlJamaa = false;

  /// Ends in a pronoun ha that follows a moving letter.
  bool haCandidate = false;

  /// [haCandidate], but the ha may also belong to the root.
  bool haUnsure = false;
}

/// Applies the word-level rules (2-9, 11, 13, 14) to one word.
class _WordConverter {
  _WordConverter(this.word, this.notes) : g = word.graphemes;

  final Word word;
  final List<AmbiguityNote> notes;
  final List<Grapheme> g;

  final List<_Sound> out = [];
  final Set<int> _dropped = {};
  int _waslIndex = -1;

  /// The word opens with an alif that carries a vowel before a sakin
  /// letter and is not a known wasl form: read as a hamzat al-qat'.
  bool _qatMayBeWasl = false;

  /// The origin of the letters being written for the current grapheme.
  UnitOrigin _origin = UnitOrigin.written;
  bool _wawAlJamaa = false;

  static final RegExp _waslNoun = RegExp('^ا(?:بن|سم|مر[ؤأئ]|ثن)');

  _ConvertedWord convert() {
    final info = applyLexicon(word);
    final converted = _ConvertedWord(word, out)..isAna = info.isAna;

    _waslIndex = _findWasl();
    final lamIndex = _waslIndex >= 0 ? _waslIndex + 1 : _prepositionLam();
    final verbLike = lamIndex > 0 && _resolveArticleLam(lamIndex);
    if (_waslIndex == 0) {
      converted.isArticle = g[1].base == 'ل' && !verbLike;
      converted.waslVowel = _waslVowel(converted.isArticle);
    }

    for (var i = 0; i < g.length; i++) {
      if (_dropped.contains(i)) continue;
      final c = g[i];
      _origin = c.lexical ? UnitOrigin.addedLetter : UnitOrigin.written;
      if (i == _waslIndex) {
        // Dropped after a particle; at the start of a word it is decided
        // once the neighbouring word is known.
        if (i == 0) out.add(_Sound(ch.alif, null, word.index, isWasl: true));
        continue;
      }
      switch (c.base) {
        case ch.alifMadda:
          // Rule 2.
          _add(ch.hamza, Haraka.fatha);
          _addMadd(ch.alif);
        case ch.alif || ch.alifWasla:
          _alif(c, i);
        case ch.alifMaqsura:
          _alifMaqsura(c, i);
        case 'و' || 'ي':
          _wawOrYa(c, i);
        case ch.taMarbuta:
          _taMarbuta(c, i);
        default:
          _consonant(c.base, c, i);
      }
    }

    _finish(converted);
    return converted;
  }

  // ---------------------------------------------------------------- wasl ---

  /// Rule 5: index of the hamzat al-wasl of this word, or -1.
  ///
  /// It is the first alif of the word, standing either first or right after
  /// one-letter particles, and it is always followed by a sakin letter. A
  /// long alif never is, except before a doubled letter (كَافَّة), which is
  /// why that one case needs more care.
  int _findWasl() {
    final p = g.indexWhere((x) => x.isAlif);
    if (p < 0 || p > 3) return -1;
    final a = g[p];
    if (a.lexical) return -1;
    for (var i = 0; i < p; i++) {
      if (!ch.cliticLetters.contains(g[i].base) || !_isSimple(g[i])) return -1;
    }
    if (a.base == ch.alifWasla) return p;
    if (a.shadda || a.sukun || a.tanween != null || a.dagger) return -1;

    final next = p + 1 < g.length ? g[p + 1] : null;
    final hasMore = p + 2 < g.length;

    if (p == 0) {
      if (next == null) return -1;
      if (hasMore && _isSakinLike(next)) {
        // A vowel written on the alif says it is a hamza (اَصْبَحَ for
        // أَصْبَحَ), unless the word is one that begins with a hamzat
        // al-wasl.
        if (a.haraka != null && !_isWaslForm()) {
          _qatMayBeWasl = true;
          return -1;
        }
        return 0;
      }
      // الِاسْمُ: the lam of the article takes a kasra before another wasl.
      final lamBeforeWasl =
          g.length >= 4 &&
          a.haraka == null &&
          next.base == 'ل' &&
          next.haraka == Haraka.kasra &&
          !next.shadda &&
          g[2].isAlif &&
          g[2].isBare;
      return lamBeforeWasl ? 0 : -1;
    }

    if (a.haraka != null) return -1;
    final vowelBefore = g[p - 1].haraka;
    // An alif after kasra or damma can never be a long vowel (بِاسْمِ).
    if (vowelBefore == Haraka.kasra || vowelBefore == Haraka.damma) return p;
    if (next == null || !hasMore) return -1;
    if (next.sukun && !next.shadda) return p;
    if (next.base == 'ل') {
      if (next.isBare) return p;
      // وَالَّذِي، وَالَّتِي.
      if (next.shadda && 'ذت'.contains(g[p + 2].base)) return p;
      return -1;
    }
    // وَاتَّقُوا (wasl) against بَاتٌّ (long alif).
    if (next.shadda &&
        ch.assimilatedTaLetters.contains(next.base) &&
        g[p + 2].base != ch.taMarbuta) {
      _note(
        AmbiguityRule.waslOrLongVowel,
        'alif before a doubled letter read as hamzat al-wasl and dropped',
      );
      return p;
    }
    return -1;
  }

  /// Whether the word, which opens with an alif that carries a vowel and
  /// is followed by a sakin letter, is known to begin with a hamzat
  /// al-wasl: the article, the nouns ابن، اسم، امرؤ، اثنان and theirs, and
  /// the verbs of the patterns انفعل، افتعل، افعلّ، استفعل with their
  /// masdars, and the imperative of the bare verb.
  ///
  /// Anything else is a hamzat al-qat' written without its hamza (اَنْتَ،
  /// اِنْ، اُمٌّ، اَكْرَمَ).
  bool _isWaslForm() {
    final a = g[0];
    final second = g[1];
    final third = g.length > 2 ? g[2] : null;
    final fourth = g.length > 3 ? g[3] : null;

    // The article: its lam is bare or sakin, and its alif never has a kasra
    // or a damma. الَّذِي and الَّتِي are written with one lam.
    if (second.base == 'ل') {
      if (!second.shadda) {
        if (a.haraka == Haraka.fatha) return true;
      } else if (third != null && 'ذت'.contains(third.base)) {
        return true;
      }
    }
    // No verb or noun of the wasl begins with a fatha.
    if (a.haraka == Haraka.fatha) return false;
    if (_waslNoun.hasMatch(word.skeleton)) return true;

    final kasra = a.haraka == Haraka.kasra;
    bool consonant(Grapheme? x) =>
        x != null &&
        x.base != ch.alif &&
        x.base != ch.alifMaqsura &&
        x.base != ch.taMarbuta;

    if (second.shadda) {
      // اِتَّقَى، اِدَّعَى، اِطَّلَعَ and their masdars: the ta of افتعل
      // gone into the first radical.
      return kasra &&
          ch.assimilatedTaLetters.contains(second.base) &&
          third != null;
    }
    // اِسْتَفْعَلَ، اُسْتُفْعِلَ، اِسْتِفْعَال (but أُسْتَاذ).
    if (second.base == 'س' &&
        third?.base == 'ت' &&
        g.length >= 5 &&
        fourth!.base != ch.alif) {
      return true;
    }
    if (third == null || fourth == null) return false;
    if (kasra) {
      // اِنْفَعَلَ، اِفْتَعَلَ، اِفْعَلَّ.
      if (third.haraka == Haraka.fatha &&
          consonant(fourth) &&
          fourth.haraka == Haraka.fatha) {
        return true;
      }
      // اِنْفِعَال، اِفْتِعَال.
      if (third.haraka == Haraka.kasra &&
          g.length > 4 &&
          g[4].isAlif &&
          g[4].isBare) {
        return true;
      }
    } else if (third.haraka == Haraka.damma && fourth.haraka == Haraka.kasra) {
      // اُنْفُعِلَ، اُفْتُعِلَ.
      return true;
    }
    // The imperative of the bare verb: اِذْهَبْ، اِضْرِبْ، اُكْتُبْ، and
    // with the waw of the plural, اُكْتُبُوا.
    final vowelFits = kasra
        ? third.haraka == Haraka.fatha || third.haraka == Haraka.kasra
        : third.haraka == Haraka.damma;
    if (!vowelFits || !consonant(fourth)) return false;
    if (g.length == 4) return fourth.sukun && !fourth.shadda;
    return g.length == 6 &&
        fourth.haraka == Haraka.damma &&
        g[4].base == 'و' &&
        g[5].isAlif;
  }

  /// Index of the article lam in the لِلْ spelling, where the alif of the
  /// article is not written (لِلْقَوْمِ), or -1.
  int _prepositionLam() {
    var q = 0;
    while (q < 2 &&
        q < g.length &&
        'أوف'.contains(g[q].base) &&
        _isSimple(g[q])) {
      q++;
    }
    if (q + 2 < g.length &&
        g[q].base == 'ل' &&
        _isSimple(g[q]) &&
        g[q + 1].base == 'ل') {
      return q + 1;
    }
    return -1;
  }

  /// Rule 6: settles the lam at [index] when it is the lam of the article.
  ///
  /// Returns true when the lam belongs to a verb instead (الْتَقَى).
  bool _resolveArticleLam(int index) {
    if (index >= g.length) return false;
    final lam = g[index];
    if (lam.base != 'ل' ||
        lam.shadda ||
        lam.haraka != null ||
        lam.tanween != null) {
      return false;
    }
    final next = index + 1 < g.length ? g[index + 1] : null;
    if (next != null && ch.sunLetters.contains(next.base)) {
      if (next.shadda) {
        // The shadda already doubles the sun letter.
        _dropped.add(index);
        return false;
      }
      if (!lam.sukun) {
        _dropped.add(index);
        next.shadda = true;
        _note(
          AmbiguityRule.sunLetterWithoutShadda,
          'read as the definite article: lam dropped, '
          '"${next.base}" doubled',
        );
        return false;
      }
      // A written sukun on the lam and no shadda after it: الْتَقَى.
      return true;
    }
    lam.sukun = true;
    return false;
  }

  /// The vowel of a pronounced hamzat al-wasl.
  Haraka _waslVowel(bool isArticle) {
    final written = g[0].haraka;
    if (written != null) return written;
    if (isArticle) return Haraka.fatha;
    if (_waslNoun.hasMatch(word.skeleton)) return Haraka.kasra;
    // Verbs: damma when the third letter carries a damma, kasra otherwise.
    final third = g[1].shadda ? g[1] : (g.length > 2 ? g[2] : null);
    return third?.haraka == Haraka.damma ? Haraka.damma : Haraka.kasra;
  }

  // ------------------------------------------------------------- letters ---

  void _add(String letter, Haraka? haraka, {bool unmarked = false}) {
    out.add(
      _Sound(letter, haraka, word.index, unmarked: unmarked, origin: _origin),
    );
  }

  void _addMadd(String letter) {
    out.add(_Sound(letter, null, word.index, isMadd: true, origin: _origin));
  }

  void _addTanweenNoon() {
    out.add(
      _Sound(
        'ن',
        null,
        word.index,
        isTanweenNoon: true,
        origin: UnitOrigin.tanweenNun,
      ),
    );
  }

  Grapheme? _nextAfter(int i) {
    for (var j = i + 1; j < g.length; j++) {
      if (!_dropped.contains(j)) return g[j];
    }
    return null;
  }

  /// A letter that is always a consonant.
  void _consonant(String letter, Grapheme c, int i) {
    final vowel = c.haraka ?? c.tanween ?? (c.dagger ? Haraka.fatha : null);
    if (c.shadda) {
      // Rule 3.
      _add(letter, null);
      if (vowel == null) {
        // Both halves are sakin. What becomes of the second one depends on
        // where the word stands, so it is settled with the half.
        out.add(
          _Sound(
            letter,
            null,
            word.index,
            isGeminateTail: true,
            origin: _origin,
          ),
        );
        return;
      }
    }
    if (vowel == null) {
      _add(letter, null, unmarked: !c.sukun);
      return;
    }
    _add(letter, vowel);
    if (c.tanween != null) {
      // Rule 4.
      _addTanweenNoon();
    } else if (c.dagger) {
      final next = _nextAfter(i);
      final alifFollows =
          next != null &&
          (next.isAlif || next.base == ch.alifMaqsura) &&
          next.haraka == null &&
          next.tanween == null;
      if (!alifFollows) _addMadd(ch.alif);
    }
  }

  void _alif(Grapheme c, int i) {
    final last = out.isEmpty ? null : out.last;

    if (c.tanween != null) {
      // Tanween written on the alif (ـاً).
      if (last != null && !last.isTanweenNoon) {
        _setVowel(last, Haraka.fatha);
        _addTanweenNoon();
      }
      return;
    }
    if (c.base == ch.alifWasla) return;

    if (c.haraka != null) {
      final letter = c.haraka == Haraka.kasra
          ? ch.alifHamzaBelow
          : ch.alifHamzaAbove;
      _add(letter, c.haraka);
      if (i == 0 && _qatMayBeWasl) out.last.mayBeWasl = true;
      _note(AmbiguityRule.alifAsHamza, 'alif carrying a vowel read as a hamza');
      return;
    }

    if (last == null) {
      if (i == 0 && g.length > 1) {
        _add(ch.alifHamzaAbove, Haraka.fatha);
        _note(
          AmbiguityRule.alifAsHamza,
          'word-initial alif before a moving letter read as a hamza '
          'with fatha',
        );
      } else {
        _note(AmbiguityRule.silentAlif, 'alif with nothing before it: dropped');
      }
      return;
    }

    // The alif written after a tanween (ـًا).
    if (last.isTanweenNoon) return;

    final isFinal = _nextAfter(i) == null;
    if (last.unmarked) {
      final before = out.length >= 2 ? out[out.length - 2] : null;
      final pluralWaw =
          last.letter == 'و' && isFinal && before?.haraka == Haraka.fatha;
      if (pluralWaw) {
        _wawAlJamaa = true;
        return;
      }
      // Only a fatha can stand before an alif.
      _setVowel(last, Haraka.fatha);
    }
    if (last.haraka == Haraka.fatha) {
      // Rule 9.
      _addMadd(ch.alif);
      return;
    }

    // Rule 7: the alif after the waw of the plural (كَتَبُوا، رَمَوْا).
    if (last.letter == 'و' && isFinal) {
      _wawAlJamaa = true;
      return;
    }
    // A hamzat al-wasl inside the word (الِاسْمُ).
    final next = _nextAfter(i);
    if (next != null && _isSakinLike(next)) return;
    _note(
      AmbiguityRule.silentAlif,
      'alif that does not follow a fatha: dropped',
    );
  }

  void _alifMaqsura(Grapheme c, int i) {
    final last = out.isEmpty ? null : out.last;

    if (c.tanween != null) {
      // Tanween written on the alif maqsura (ـىً).
      if (last != null && !last.isTanweenNoon) {
        _setVowel(last, Haraka.fatha);
        _addTanweenNoon();
      }
      return;
    }
    if (c.haraka != null || c.shadda) {
      // Written for a ya.
      _consonant('ي', c, i);
      return;
    }
    if (last == null) {
      _add(ch.alifMaqsura, null, unmarked: true);
      return;
    }
    // The alif maqsura written after a tanween (ـًى).
    if (last.isTanweenNoon) return;

    if (last.unmarked) {
      _setVowel(last, Haraka.fatha);
      _note(
        AmbiguityRule.missingHaraka,
        '"${last.letter}" before alif maqsura has no vowel: fatha assumed',
      );
    }
    if (last.haraka == Haraka.fatha) {
      _addMadd(ch.alifMaqsura);
    } else if (last.haraka == Haraka.kasra) {
      _addMadd('ي');
    } else {
      _add(ch.alifMaqsura, null, unmarked: !c.sukun);
    }
  }

  void _wawOrYa(Grapheme c, int i) {
    final last = out.isEmpty ? null : out.last;
    if (c.dagger && c.haraka == null && c.tanween == null && !c.shadda) {
      // The letter is only a seat for the dagger alif (الصَّلَوٰة).
      if (last != null) _setVowel(last, Haraka.fatha);
      _addMadd(ch.alif);
      return;
    }
    if (c.shadda || c.haraka != null || c.tanween != null) {
      _consonant(c.base, c, i);
      return;
    }
    final matching = c.base == 'و' ? Haraka.damma : Haraka.kasra;
    if (last == null) {
      _add(c.base, null, unmarked: !c.sukun);
      return;
    }
    if (last.unmarked && !last.isWasl) {
      // A written sukun marks a diphthong; a bare letter a long vowel.
      final assumed = c.sukun ? Haraka.fatha : matching;
      _setVowel(last, assumed);
      _note(
        AmbiguityRule.missingHaraka,
        '"${last.letter}" before "${c.base}" has no vowel: '
        '${assumed.name} assumed',
      );
    }
    if (last.haraka == matching) {
      // Rule 9: long vowel.
      _addMadd(c.base);
    } else if (last.haraka == Haraka.fatha) {
      // Rule 9: diphthong (لين).
      _add(c.base, null, unmarked: !c.sukun);
    } else {
      _add(c.base, null, unmarked: !c.sukun);
    }
  }

  void _taMarbuta(Grapheme c, int i) {
    if (c.haraka != null || c.tanween != null) {
      _consonant('ت', c, i);
    } else {
      // Pausal form.
      _add('ه', null, unmarked: !c.sukun);
    }
  }

  void _setVowel(_Sound sound, Haraka vowel) {
    sound.haraka ??= vowel;
    sound.unmarked = false;
  }

  // -------------------------------------------------------------- finish ---

  void _finish(_ConvertedWord converted) {
    // Rule 14.
    for (final s in out) {
      if (s.unmarked) {
        _note(
          AmbiguityRule.missingHaraka,
          '"${s.letter}" has no haraka: treated as sakin',
        );
      }
    }
    for (var j = 0; j + 1 < out.length; j++) {
      // A doubled letter with no vowel gets its own note.
      if (out[j + 1].isGeminateTail) continue;
      if (!out[j].isWasl && !out[j].isMoving && !out[j + 1].isMoving) {
        _note(
          AmbiguityRule.sakinsInsideWord,
          'two sakin letters in a row kept as written',
        );
        break;
      }
    }

    converted.wawAlJamaa = _wawAlJamaa;
    converted.isMin =
        word.originalSkeleton == 'من' &&
        out.length == 2 &&
        out[0].haraka == Haraka.kasra &&
        !out[1].isMoving;

    if (out.length < 2 || g.isEmpty) return;
    final last = out.last;
    final before = out[out.length - 2];
    final lastWritten = g.last;

    // Rule 11: the pronoun ha.
    final shortVowel =
        last.haraka == Haraka.damma || last.haraka == Haraka.kasra;
    if (last.letter == 'ه' &&
        lastWritten.base == 'ه' &&
        shortVowel &&
        before.isMoving) {
      switch (classifyFinalHa(word)) {
        case HaKind.root:
          break;
        case HaKind.pronoun:
          converted.haCandidate = true;
        case HaKind.unsure:
          converted.haCandidate = true;
          converted.haUnsure = true;
      }
    }

    // Rule 11: mim al-jam.
    converted.mimAlJam = _endsInPluralPronoun();
  }

  static final RegExp _antum = RegExp(r'^[أوفل]{0,2}أنتم$');

  /// Letters that a following ta absorbs in Quranic spelling (أَرَدتُّمْ).
  static const String _dentals = 'دتطذثظض';

  /// Rule 11: whether the word ends in the mim of a plural pronoun.
  ///
  /// The word has to split into a stem and one of the suffixes هُمْ، هِمْ،
  /// كُمْ، تُمْ, each standing where Arabic allows it, and the stem must not
  /// be the mere opening of an imperfect verb, in which case the same letters
  /// are the end of the root (يَحْكُمُ، يَكْتُمُ).
  bool _endsInPluralPronoun() {
    final n = out.length;
    if (n < 2 || g.length < 2) return false;
    final mim = out[n - 1];
    final consonant = out[n - 2];
    final beforeSuffix = n >= 3 ? out[n - 3] : null;
    final mimWritten = g[g.length - 1];
    final consonantWritten = g[g.length - 2];

    // A single mim that is sakin or carries a damma.
    if (mim.letter != 'م' ||
        mimWritten.base != 'م' ||
        mimWritten.shadda ||
        mimWritten.tanween != null) {
      return false;
    }
    if (mim.haraka != null && mim.haraka != Haraka.damma) return false;

    // The pronoun أَنْتُمْ itself.
    if (_antum.hasMatch(word.originalSkeleton)) {
      return consonant.letter == 'ت' && consonant.haraka == Haraka.damma;
    }

    final stem = out.sublist(0, n - 2);
    switch ((consonant.letter, consonant.haraka)) {
      case ('ك', Haraka.damma) || ('ه', Haraka.damma):
        // كُمْ and هُمْ follow any stem. Their consonant is never doubled
        // (تَوَهُّمُ is a noun).
        if (consonantWritten.shadda) return false;
        return !_isImperfectOpening(stem, particles: true);

      case ('ه', Haraka.kasra):
        // هِمْ is هُمْ after a kasra or a sakin ya (بِهِمْ، عَلَيْهِمْ).
        if (consonantWritten.shadda || beforeSuffix == null) return false;
        final afterKasra = beforeSuffix.haraka == Haraka.kasra;
        final afterYa = beforeSuffix.letter == 'ي' && !beforeSuffix.isMoving;
        if (!afterKasra && !afterYa) return false;
        return !_isImperfectOpening(stem, particles: true);

      case ('ت', Haraka.damma):
        // تُمْ follows the sakin last letter of a past verb (كُنْتُمْ).
        if (beforeSuffix == null || beforeSuffix.isMoving) return false;
        if (consonantWritten.shadda) {
          // Doubled only where it absorbed a dental: أَرَدتُّمْ.
          final absorbed = g.length >= 3 ? g[g.length - 3] : null;
          if (absorbed == null ||
              !absorbed.isBare ||
              !_dentals.contains(absorbed.base)) {
            return false;
          }
        }
        // فَتَحْتُمْ and سَأَلْتُمْ are past verbs, so a leading particle is
        // not looked for here.
        return !_isImperfectOpening(stem, particles: false);

      default:
        return false;
    }
  }

  /// Whether [stem] is only the opening of an imperfect verb: one of the
  /// prefixes ي ت ن أ with a fatha, then a single sakin consonant. With
  /// [particles], up to two of و ف ل س أ may come first (وَيَحْكُمُ).
  bool _isImperfectOpening(List<_Sound> stem, {required bool particles}) {
    final n = stem.length;
    if (n < 2 || n > (particles ? 4 : 2)) return false;
    final prefix = stem[n - 2];
    final radical = stem[n - 1];
    if (!'يتنأ'.contains(prefix.letter) || prefix.haraka != Haraka.fatha) {
      return false;
    }
    if (radical.isMoving || radical.isMadd) return false;
    return stem
        .take(n - 2)
        .every((s) => 'وفلسأ'.contains(s.letter) && s.haraka == Haraka.fatha);
  }

  void _note(AmbiguityRule rule, String defaultApplied) {
    notes.add(
      AmbiguityNote(
        rule: rule,
        word: word.text,
        wordIndex: word.index,
        defaultApplied: defaultApplied,
      ),
    );
  }
}

/// Applies the rules that depend on neighbouring words and on the end of the
/// half (3, 4, 5, 10, 11, 12, 13).
class _HalfAssembler {
  _HalfAssembler(this.words, this.position, this.notes);

  final List<_ConvertedWord> words;
  final HalfPosition position;
  final List<AmbiguityNote> notes;

  final List<_Sound> result = [];

  List<_Sound> assemble() {
    _ConvertedWord? previous;
    for (final current in words) {
      final sounds = current.sounds;
      if (sounds.isEmpty) continue;

      if (sounds.first.isWasl) {
        if (result.isEmpty) {
          _pronounceWasl(current);
        } else {
          sounds.removeAt(0);
          if (sounds.isEmpty) continue;
        }
      }

      // A hamza that may be a hamzat al-wasl after all: after a moving
      // letter it can be dropped as one, as a last resort. (After a sakin
      // letter the two would have to be joined; that reading is left out.)
      if (sounds.first.mayBeWasl && result.isNotEmpty && result.last.isMoving) {
        sounds.first
          ..isOptional = true
          ..isFallback = true;
      }

      if (previous != null && result.isNotEmpty) {
        _connect(previous, current);
      }
      result.addAll(sounds);
      previous = current;
    }
    if (previous != null && result.isNotEmpty) _endOfHalf(previous);
    _noteVowellessGeminates();
    return result;
  }

  /// Rule 5: at the start of a half the hamzat al-wasl is a real hamza.
  ///
  /// This holds for the second half too: the first half always ends in a
  /// sakin letter, so a dropped hamza would leave two sakin letters meeting.
  void _pronounceWasl(_ConvertedWord current) {
    final wasl = current.sounds.first;
    final vowel = current.waslVowel;
    wasl
      ..letter = vowel == Haraka.kasra ? ch.alifHamzaBelow : ch.alifHamzaAbove
      ..haraka = vowel
      ..isWasl = false;
  }

  void _connect(_ConvertedWord previous, _ConvertedWord current) {
    final last = result.last;
    final first = current.sounds.first;

    if (first.isMoving) {
      _addOptions(previous, last);
      return;
    }

    if (last.isMoving) return;

    // Rule 12: two sakin letters meet.
    if (last.isMadd) {
      result.removeLast();
    } else if (last.isTanweenNoon) {
      // Rule 4.
      last.haraka = Haraka.kasra;
    } else {
      var vowel = Haraka.kasra;
      if (previous.mimAlJam || (previous.wawAlJamaa && last.letter == 'و')) {
        vowel = Haraka.damma;
      } else if (previous.isMin && current.isArticle) {
        vowel = Haraka.fatha;
      }
      last
        ..haraka = vowel
        ..unmarked = false;
      _note(
        AmbiguityRule.sakinsMeeting,
        previous,
        'sakin "${last.letter}" before a sakin letter given ${vowel.name}',
      );
    }
  }

  /// Rules 11 and 13: the letters a word may or may not end in when the next
  /// word starts with a moving letter. [last] is the last letter of [word].
  void _addOptions(_ConvertedWord word, _Sound last) {
    if (word.haCandidate) {
      // The pronoun ha: lengthened unless the meter says otherwise.
      final long = last.haraka == Haraka.damma ? 'و' : 'ي';
      result.add(
        _Sound(
          long,
          null,
          last.wordIndex,
          isMadd: true,
          isOptional: true,
          origin: UnitOrigin.ishbaa,
        ),
      );
      if (word.haUnsure) {
        _note(
          AmbiguityRule.haDamir,
          word,
          'final ha may belong to the root: read as a pronoun, '
          'lengthened by default',
        );
      }
    } else if (word.mimAlJam && last.haraka == Haraka.damma) {
      // The mim of the plural written with a damma: short unless the meter
      // says otherwise.
      result.add(
        _Sound(
          'و',
          null,
          last.wordIndex,
          isMadd: true,
          isOptional: true,
          isOnByDefault: false,
          origin: UnitOrigin.ishbaa,
        ),
      );
    } else if (word.isAna && last.isMadd) {
      // The alif of ana: pronounced unless the meter says otherwise.
      last.isOptional = true;
    }
  }

  void _endOfHalf(_ConvertedWord lastWord) {
    var last = result.last;

    if (last.isTanweenNoon) {
      // Rule 4: the first half runs on into the second, so its tanween is
      // pronounced. At the rhyme it gives way to a lengthened vowel.
      if (position == HalfPosition.sadr) return;
      result.removeLast();
      _note(
        AmbiguityRule.tanweenAtVerseEnd,
        lastWord,
        'no nun at the rhyme: the vowel is lengthened instead',
      );
      if (result.isEmpty) return;
      last = result.last;
    }

    if (last.isGeminateTail && !last.isMoving) {
      // Rule 3: a doubled letter with no vowel at the end of a half, either
      // half, is one sakin letter (اسْتَمَرّْ is read اسْتَمَرْ).
      result.removeLast();
      return;
    }

    if (!last.isMoving) return;

    // Rule 10.
    final long = switch (last.haraka!) {
      Haraka.fatha => ch.alif,
      Haraka.damma => 'و',
      Haraka.kasra => 'ي',
    };
    result.add(
      _Sound(
        long,
        null,
        last.wordIndex,
        isMadd: true,
        origin: UnitOrigin.ishbaa,
      ),
    );
  }

  /// Rule 3: a doubled letter with no vowel anywhere but at the end of a
  /// half.
  void _noteVowellessGeminates() {
    final byIndex = {for (final word in words) word.word.index: word};
    for (final sound in result) {
      if (!sound.isGeminateTail || sound.isMoving) continue;
      _note(
        AmbiguityRule.shaddaWithoutHaraka,
        byIndex[sound.wordIndex]!,
        'doubled "${sound.letter}" has no vowel: kept as two sakin letters',
      );
    }
  }

  void _note(AmbiguityRule rule, _ConvertedWord about, String defaultApplied) {
    notes.add(
      AmbiguityNote(
        rule: rule,
        word: about.word.text,
        wordIndex: about.word.index,
        defaultApplied: defaultApplied,
      ),
    );
  }
}

bool _isSimple(Grapheme g) =>
    !g.shadda && !g.sukun && g.tanween == null && !g.dagger;

/// A letter that begins with a sakin sound: a written sukun, a doubled
/// letter, or the unmarked lam of the article.
bool _isSakinLike(Grapheme g) =>
    g.sukun || g.shadda || (g.base == 'ل' && g.isBare);

/// Notes ordered by the word they are about, keeping the order in which they
/// were raised within a word.
List<AmbiguityNote> _inTextOrder(List<AmbiguityNote> notes) {
  final indexed = notes.indexed.toList()
    ..sort((a, b) {
      final byWord = a.$2.wordIndex.compareTo(b.$2.wordIndex);
      return byWord != 0 ? byWord : a.$1.compareTo(b.$1);
    });
  return [for (final entry in indexed) entry.$2];
}
