/// Reading the packs: the poems of a diwan, a poem's verses and source,
/// the commentary of a verse, and the search over several diwans. Every
/// pack is opened read-only and closed when done.
library;

import 'package:sqlite3/sqlite3.dart';

import 'arabic_search.dart';

class PoemSummary {
  const PoemSummary({
    required this.id,
    required this.title,
    required this.firstSadr,
    required this.verses,
  });

  final int id;

  /// Empty when the poem has none.
  final String title;
  final String firstSadr;
  final int verses;
}

class PoemVerse {
  const PoemVerse({required this.id, required this.sadr, required this.ajuz});

  /// The verse's id in its pack: what a commentary is keyed to.
  final int id;

  /// The halves as the reader shows them (see [joinDetachedWaw]).
  final String sadr;
  final String ajuz;
}

class PoemSource {
  const PoemSource({
    required this.name,
    required this.licence,
    required this.work,
  });

  /// OpenITI or ويكي مصدر.
  final String name;
  final String licence;

  /// The work it was taken from: «شرح ديوان المتنبي» للواحدي.
  final String work;
}

class PoemText {
  const PoemText({
    required this.id,
    required this.title,
    required this.verses,
    required this.source,
  });

  final int id;
  final String title;
  final List<PoemVerse> verses;
  final PoemSource source;

  /// The words the poem opens with, for a title when it has none.
  String get opening => verses.isEmpty ? '' : verses.first.sadr;

  /// The name of the poem by its rhyme letter («ميمية»), when most of its
  /// verses end on one letter that has such a name.
  String? get rawiName {
    final counts = <String, int>{};
    for (final v in verses) {
      final r = rawiLetter(v.ajuz.isEmpty ? v.sadr : v.ajuz);
      if (r != null) counts[r] = (counts[r] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    final top = counts.entries.reduce((a, b) => a.value >= b.value ? a : b);
    if (top.value * 5 < verses.length * 3) return null;
    return rawiNames[top.key];
  }
}

/// The letter a half ends on, a lengthening alif, waw or ya after it
/// aside; null when it ends on no letter.
String? rawiLetter(String half) {
  final words = searchWords(half);
  if (words.isEmpty) return null;
  var word = words.last;
  if (word.length > 2 && 'اوي'.contains(word[word.length - 1])) {
    word = word.substring(0, word.length - 1);
  }
  return word.isEmpty ? null : word[word.length - 1];
}

/// A poem's name by its rhyme letter (in the search's form of the
/// letters).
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

/// A «و» that stands alone before a word, with or without marks of its
/// own, and the space after it.
final RegExp _detachedWaw = RegExp(r'(^|\s)(و[ً-ٰٟ]*)\s+(?=[ء-ي])');

/// [text] as the reader shows it: a «و» that some sources set apart from
/// the word it joins («و قلوبهن») is written with it («وقلوبهن»), as it is
/// read and scanned. Nothing else is changed. The packs keep the text of
/// their sources, and the search reads the packs.
String joinDetachedWaw(String text) =>
    text.replaceAllMapped(_detachedWaw, (match) => '${match[1]}${match[2]}');

T _withPack<T>(String path, T Function(Database db) read) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    return read(db);
  } finally {
    db.close();
  }
}

/// The poems of the diwan whose pack is at [path], in order.
List<PoemSummary> readPoems(String path) => _withPack(
  path,
  (db) => [
    for (final r in db.select(
      'SELECT p.id, p.title, p.verse_count, (SELECT v.sadr FROM verse v '
      'WHERE v.poem_id = p.id ORDER BY v.id LIMIT 1) AS first '
      'FROM poem p ORDER BY p.id',
    ))
      PoemSummary(
        id: r['id'] as int,
        title: r['title'] as String,
        firstSadr: joinDetachedWaw((r['first'] as String?) ?? ''),
        verses: r['verse_count'] as int,
      ),
  ],
);

/// The poem [id] of the diwan whose pack is at [path].
PoemText readPoem(String path, int id) => _withPack(path, (db) {
  final poem = db.select(
    'SELECT p.title, s.name, s.licence, s.work FROM poem p '
    'JOIN source s ON s.id = p.source_id WHERE p.id = ?',
    [id],
  ).single;
  return PoemText(
    id: id,
    title: poem['title'] as String,
    source: PoemSource(
      name: poem['name'] as String,
      licence: poem['licence'] as String,
      work: poem['work'] as String,
    ),
    verses: [
      for (final r in db.select(
        'SELECT id, sadr, ajuz FROM verse WHERE poem_id = ? ORDER BY id',
        [id],
      ))
        PoemVerse(
          id: r['id'] as int,
          sadr: joinDetachedWaw(r['sadr'] as String),
          ajuz: joinDetachedWaw(r['ajuz'] as String),
        ),
    ],
  );
});

/// The poems of the pack at [path] with a verse [query] finds.
Set<int> poemsMatching(String path, SearchQuery query) {
  if (query.isEmpty) return {};
  return _withPack(
    path,
    (db) => {
      for (final r in db.select(
        'SELECT DISTINCT v.poem_id FROM verse_fts f JOIN verse v ON v.id = f.rowid '
        'WHERE verse_fts MATCH ?',
        [query.fts('plain')],
      ))
        r['poem_id'] as int,
    },
  );
}

/// The commentary of the verse [verseId], from the commentary pack at
/// [path]; null when it does not explain it.
String? readComment(String path, int verseId) => _withPack(
  path,
  (db) =>
      db.select('SELECT text FROM comment WHERE verse_id = ?', [
            verseId,
          ]).firstOrNull?['text']
          as String?,
);

/// The verses the commentary pack at [path] explains.
Set<int> readCommentedVerses(String path) => _withPack(
  path,
  (db) => {
    for (final r in db.select('SELECT verse_id FROM comment'))
      r['verse_id'] as int,
  },
);

class SearchHit {
  const SearchHit({
    required this.pack,
    required this.poemId,
    required this.verseId,
    required this.sadr,
    required this.ajuz,
  });

  final String pack;
  final int poemId;
  final int verseId;
  final String sadr;
  final String ajuz;
}

class SearchResults {
  const SearchResults(this.hits, this.total);

  static const SearchResults none = SearchResults([], 0);

  /// The verses found, the first [cap] of them, in the order of the packs
  /// asked about and of the verses in each.
  final List<SearchHit> hits;

  /// How many verses were found in all.
  final int total;
}

/// What the search over several packs is given: plain data, so that it
/// can be sent to another isolate.
class SearchJob {
  const SearchJob({
    required this.packs,
    required this.text,
    required this.match,
    this.cap = 1000,
  });

  /// (pack id, path) of each diwan to search, in the order to list them.
  final List<(String, String)> packs;
  final String text;
  final WordMatch match;
  final int cap;
}

/// Runs [job] over its packs.
SearchResults runSearch(SearchJob job) {
  final query = SearchQuery(job.text, job.match);
  if (query.isEmpty) return SearchResults.none;
  final fts = query.fts('plain');
  final hits = <SearchHit>[];
  var total = 0;
  for (final (pack, path) in job.packs) {
    _withPack(path, (db) {
      total +=
          db.select(
                'SELECT count(*) AS n FROM verse_fts WHERE verse_fts MATCH ?',
                [fts],
              ).single['n']
              as int;
      if (hits.length >= job.cap) return;
      for (final r in db.select(
        'SELECT v.id, v.poem_id, v.sadr, v.ajuz FROM verse_fts f '
        'JOIN verse v ON v.id = f.rowid WHERE verse_fts MATCH ? '
        'ORDER BY v.id LIMIT ?',
        [fts, job.cap - hits.length],
      )) {
        hits.add(
          SearchHit(
            pack: pack,
            poemId: r['poem_id'] as int,
            verseId: r['id'] as int,
            sadr: r['sadr'] as String,
            ajuz: r['ajuz'] as String,
          ),
        );
      }
    });
  }
  return SearchResults(hits, total);
}
