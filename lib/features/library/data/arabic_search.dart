/// How the library search reads Arabic: the text and the query are both
/// brought to one form, and a word may be looked for as written or with
/// the particles and pronouns that join it. Pure Dart.
library;

import 'package:arood_engine/arood_engine.dart' show foldLetterForms;

/// The marks of the Arabic block (harakat, tanween, shadda, sukun, the
/// combining hamzas and maddah, and the Quranic marks) and the dagger
/// alif.
bool _isMark(int c) => (c >= 0x064B && c <= 0x065F) || c == 0x0670;

const int _tatweel = 0x0640;
const int _taMarbuta = 0x0629;
const int _ha = 0x0647;

bool _isLetter(int c) => c >= 0x0621 && c <= 0x064A;

int _fold(int c) => switch (c) {
  0x0623 || 0x0625 || 0x0622 || 0x0671 => 0x0627, // أ إ آ ٱ: ا
  0x0649 => 0x064A, // ى: ي
  _ => c,
};

/// [text] as the search reads it: no marks or tatweel, أ إ آ ٱ as ا, ى as
/// ي, and ة at the end of a word as ه.
///
/// The packs are indexed in this form (by the library builder's
/// `search_form`); the two must agree.
///
/// Letters written in other code points are brought to the Arabic block
/// first, as the analyzer reads them: Persian ی and ک, and the presentation
/// forms of a text taken from a PDF (ﻻ is لا).
String normaliseArabic(String text) {
  final bare = <int>[
    for (final c in foldLetterForms(text).runes)
      if (!_isMark(c) && c != _tatweel) _fold(c),
  ];
  for (var i = 0; i < bare.length; i++) {
    if (bare[i] == _taMarbuta &&
        (i + 1 == bare.length || !_isLetter(bare[i + 1]))) {
      bare[i] = _ha;
    }
  }
  return String.fromCharCodes(bare);
}

final RegExp _word = RegExp('[ء-غف-ي]+');

/// The words of [text] in the search's form, in order.
List<String> searchWords(String text) => [
  for (final m in _word.allMatches(normaliseArabic(text))) m[0]!,
];

const String _marksClass = r'[\u064B-\u065F\u0670]';

/// A «و» the source sets apart from the word it belongs to («و قلوبهن»),
/// with the space after it.
final RegExp _detachedWaw = RegExp(
  '(^|\\s)(و$_marksClass*)\\s+(?=[\u0621-\u064A])',
);

final RegExp _wawAlone = RegExp('^و$_marksClass*\$');
final RegExp _opensWithLetter = RegExp('^[\u0621-\u064A]');
final RegExp _run = RegExp(r'\S+');

/// [text] with every «و» that stands alone before a word joined to it, as
/// it is written: «و قلوبهن» is «وقلوبهن». No other letter is touched.
String joinDetachedWaw(String text) =>
    text.replaceAllMapped(_detachedWaw, (m) => '${m[1]}${m[2]}');

/// How a word is looked for.
enum WordMatch {
  /// As it is written: «قلب» finds قلب and nothing else.
  exact,

  /// With the particles before it and the pronouns after it: «قلب» finds
  /// قلب، القلب، وقلبه، بقلبي.
  withAffixes,
}

/// The particles that join a word at its start: a conjunction (و، ف), a
/// preposition (ب، ل، ك) and the article, alone or together; ل with the
/// article is written لل.
final List<String> proclitics = () {
  final out = <String>{};
  for (final conjunction in const ['', 'و', 'ف']) {
    for (final preposition in const ['', 'ب', 'ل', 'ك']) {
      for (final article in const ['', 'ال']) {
        out.add(
          preposition == 'ل' && article == 'ال'
              ? '$conjunctionلل'
              : '$conjunction$preposition$article',
        );
      }
    }
  }
  return out.toList();
}();

/// The pronouns that join a word at its end.
const List<String> enclitics = [
  '',
  'ه',
  'ها',
  'هم',
  'هن',
  'هما',
  'ك',
  'كم',
  'كن',
  'كما',
  'ي',
  'ني',
  'نا',
];

/// Every form [stem] (in the search's form) is looked for in.
Set<String> wordForms(String stem, WordMatch match) {
  if (match == WordMatch.exact || stem.isEmpty) return {stem};
  return _affixed(stem, proclitics);
}

/// What may follow a «و» set apart from its word, for [stem] to be found
/// there too: a pack that holds «و تهتز» holds two words, and «وتهتز» is
/// looked for as the word «تهتز» right after the word «و».
///
/// Empty unless [stem] opens with a «و» and two letters at least: a «و»
/// with one letter after it is a word of its own (وا، وي). The rest takes
/// the pronouns after it as the whole does, and no particle before it: one
/// that comes after the «و» is part of [stem] already.
Set<String> detachedForms(String stem, WordMatch match) {
  if (!stem.startsWith('و') || stem.length < 3) return const {};
  final rest = stem.substring(1);
  return match == WordMatch.exact ? {rest} : _affixed(rest, const ['']);
}

/// [stem] with each of [before] in front of it and each of the pronouns
/// after it.
Set<String> _affixed(String stem, List<String> before) {
  // Before a pronoun ة is written ت (folded, the stem ends in ه), and ى is
  // written ا (folded, the stem ends in ي): قلعة، قلعته؛ هدى، هداه.
  final bases = {
    stem,
    if (stem.endsWith('ه')) '${stem.substring(0, stem.length - 1)}ت',
    if (stem.endsWith('ي')) '${stem.substring(0, stem.length - 1)}ا',
  };
  final forms = <String>{};
  for (final before in before) {
    final definite = before.endsWith('ال') || before.endsWith('لل');
    for (final after in enclitics) {
      if (after.isEmpty) {
        forms.add('$before$stem');
      } else if (!definite) {
        // The article and a pronoun never go together.
        for (final base in bases) {
          forms.add('$before$base$after');
        }
      }
    }
  }
  return forms;
}

/// A stretch of a half of a verse as a search result shows it: marked
/// when it is what the query found.
typedef MarkedRun = ({String text, bool found});

/// A query: the words to look for, each with its forms.
///
/// A «و» typed apart from the word after it is read as the reader shows
/// it, joined ([joinDetachedWaw]): «و تهتز» is the query «وتهتز». And a
/// word that opens with a «و» is looked for both as one word and after a
/// «و» set apart ([detachedForms]), so either spelling of the query finds
/// either spelling of the verse.
class SearchQuery {
  SearchQuery(String text, WordMatch match)
    : this._(searchWords(joinDetachedWaw(text)), match);

  SearchQuery._(this.words, this.match)
    : _forms = [for (final w in words) wordForms(w, match)],
      _detached = [for (final w in words) detachedForms(w, match)];

  final List<String> words;
  final WordMatch match;
  final List<Set<String>> _forms;

  /// For each word, what is looked for after a «و» set apart.
  final List<Set<String>> _detached;

  bool get isEmpty => words.isEmpty;

  /// The FTS5 query over the column [column]: every word of the query, in
  /// any of its forms; a form after a «و» set apart is the phrase of the
  /// two.
  String fts(String column) => [
    for (final (n, forms) in _forms.indexed)
      '$column : (${[for (final f in forms) '"$f"', for (final f in _detached[n]) '"و $f"'].join(' OR ')})',
  ].join(' AND ');

  /// Whether [word] (as written in a verse) is one the query looks for.
  bool matches(String word) {
    final found = searchWords(word);
    if (found.length != 1) return false;
    return _forms.any((forms) => forms.contains(found.single));
  }

  /// [half], a half of a verse as its pack holds it, the way the reader
  /// shows it (every «و» set apart joined to its word: the text of the runs
  /// is [joinDetachedWaw] of [half]), cut into what the query found and
  /// the rest.
  ///
  /// A «و» joined here is marked with its word when the query looks for the
  /// two as one word («وتهتز»), and left out of the mark when it looks for
  /// the word alone («تهتز»): the mark falls on the letters asked for.
  List<MarkedRun> runs(String half) {
    final out = <MarkedRun>[];
    void add(String text, bool found) {
      if (text.isEmpty) return;
      if (!found && out.isNotEmpty && !out.last.found) {
        out.last = (text: out.last.text + text, found: false);
      } else {
        out.add((text: text, found: found));
      }
    }

    final words = _run.allMatches(half).toList();
    var at = 0;
    for (var n = 0; n < words.length; n++) {
      final word = words[n];
      add(half.substring(at, word.start), false);
      at = word.end;
      final text = word[0]!;
      final next = n + 1 < words.length ? words[n + 1][0]! : null;
      if (next != null &&
          _wawAlone.hasMatch(text) &&
          _opensWithLetter.hasMatch(next)) {
        // The «و» and its word, written as one.
        if (matches('$text$next')) {
          add('$text$next', true);
        } else {
          add(text, false);
          add(next, matches(next));
        }
        at = words[n + 1].end;
        n++;
      } else {
        add(text, matches(text));
      }
    }
    add(half.substring(at), false);
    return out;
  }
}
