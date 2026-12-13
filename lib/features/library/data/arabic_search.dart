/// How the library search reads Arabic: the text and the query are both
/// brought to one form, and a word may be looked for as written or with
/// the particles and pronouns that join it. Pure Dart.
library;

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
String normaliseArabic(String text) {
  final bare = <int>[
    for (final c in text.runes)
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
  // Before a pronoun ة is written ت (folded, the stem ends in ه), and ى is
  // written ا (folded, the stem ends in ي): قلعة، قلعته؛ هدى، هداه.
  final bases = {
    stem,
    if (stem.endsWith('ه')) '${stem.substring(0, stem.length - 1)}ت',
    if (stem.endsWith('ي')) '${stem.substring(0, stem.length - 1)}ا',
  };
  final forms = <String>{};
  for (final before in proclitics) {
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

/// A query: the words to look for, each with its forms.
class SearchQuery {
  SearchQuery(String text, this.match)
    : words = searchWords(text),
      _forms = [for (final w in searchWords(text)) wordForms(w, match)];

  final List<String> words;
  final WordMatch match;
  final List<Set<String>> _forms;

  bool get isEmpty => words.isEmpty;

  /// The FTS5 query over the column [column]: every word of the query, in
  /// any of its forms.
  String fts(String column) => [
    for (final forms in _forms)
      '$column : (${forms.map((f) => '"$f"').join(' OR ')})',
  ].join(' AND ');

  /// Whether [word] (as written in a verse) is one the query looks for.
  bool matches(String word) {
    final found = searchWords(word);
    if (found.length != 1) return false;
    return _forms.any((forms) => forms.contains(found.single));
  }
}
