/// The catalog of the library: every poet and diwan, bundled with the app,
/// and the commentaries of the diwans.
library;

import 'package:sqlite3/sqlite3.dart';

class LibraryPoet {
  const LibraryPoet({
    required this.name,
    required this.era,
    this.kunya,
    this.diedAh,
  });

  final String name;

  /// The poet's kunya, when the name shown is not it (أبو الطيب).
  final String? kunya;

  /// The year of the poet's death, hijri; null when not known (before
  /// Islam).
  final int? diedAh;
  final String era;
}

/// A commentary of a diwan.
class LibraryCommentary {
  const LibraryCommentary({
    required this.work,
    required this.commentator,
    required this.diedAh,
    required this.versesLinked,
    this.pack,
    this.bytes,
    this.sha256,
    this.url,
  });

  final String work;
  final String commentator;
  final int diedAh;

  /// How many verses of the diwan it explains.
  final int versesLinked;

  /// Its pack; null for a commentary only listed.
  final String? pack;
  final int? bytes;
  final String? sha256;
  final String? url;
}

class LibraryDiwan {
  const LibraryDiwan({
    required this.pack,
    required this.poet,
    required this.title,
    required this.poems,
    required this.verses,
    required this.bytes,
    required this.sha256,
    required this.core,
    required this.licence,
    this.url,
    this.commentary,
    this.otherCommentaries = const [],
  });

  /// The id of its pack: the name of its file.
  final String pack;
  final LibraryPoet poet;
  final String title;
  final int poems;
  final int verses;

  /// The size of its pack, gzipped, and its sha256: a download must match
  /// both.
  final int bytes;
  final String sha256;

  /// Where it is downloaded from; null for a diwan bundled with the app.
  final String? url;

  /// Bundled with the app.
  final bool core;
  final String licence;

  /// The commentary with a pack, if it has one.
  final LibraryCommentary? commentary;

  /// The commentaries listed only.
  final List<LibraryCommentary> otherCommentaries;
}

class LibraryCatalog {
  LibraryCatalog(this.diwans)
    : _byPack = {for (final d in diwans) d.pack: d},
      eras = _erasOf(diwans);

  /// In the order of the poets' deaths.
  final List<LibraryDiwan> diwans;
  final Map<String, LibraryDiwan> _byPack;

  /// Every era of the catalog, the oldest first.
  final List<String> eras;

  LibraryDiwan? byPack(String pack) => _byPack[pack];

  /// The eras in the order of history; an era not listed comes after them,
  /// by its first diwan.
  static const List<String> eraOrder = [
    'جاهلي',
    'مخضرم',
    'صدر الإسلام',
    'إسلامي',
    'أموي',
    'عباسي',
    'أندلسي',
    'فاطمي',
    'أيوبي',
    'مملوكي',
    'عثماني',
    'النهضة',
    'حديث',
  ];

  static List<String> _erasOf(List<LibraryDiwan> diwans) {
    final first = <String, int>{};
    for (final (n, d) in diwans.indexed) {
      first.putIfAbsent(d.poet.era, () => n);
    }
    int rank(String era) {
      final known = eraOrder.indexOf(era);
      return known >= 0 ? known : eraOrder.length + first[era]!;
    }

    return first.keys.toList()..sort((a, b) => rank(a).compareTo(rank(b)));
  }

  /// Reads the catalog database at [path].
  static LibraryCatalog read(String path) {
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      final commentaries = <int, List<LibraryCommentary>>{};
      for (final r in db.select(
        'SELECT diwan_id, work, commentator, died_ah, verses_linked, pack, '
        'pack_bytes, pack_sha256, url FROM commentary ORDER BY verses_linked DESC',
      )) {
        commentaries
            .putIfAbsent(r['diwan_id'] as int, () => [])
            .add(
              LibraryCommentary(
                work: r['work'] as String,
                commentator: r['commentator'] as String,
                diedAh: r['died_ah'] as int,
                versesLinked: r['verses_linked'] as int,
                pack: r['pack'] as String?,
                bytes: r['pack_bytes'] as int?,
                sha256: r['pack_sha256'] as String?,
                url: r['url'] as String?,
              ),
            );
      }
      final diwans = <LibraryDiwan>[];
      for (final r in db.select(
        'SELECT d.id, d.pack, d.title, d.poems, d.verses, d.pack_bytes, '
        'd.pack_sha256, d.url, d.core, d.licence, p.name, p.kunya, p.died_ah, '
        'p.era FROM diwan d JOIN poet p ON p.id = d.poet_id ORDER BY d.id',
      )) {
        final listed = commentaries[r['id'] as int] ?? const [];
        diwans.add(
          LibraryDiwan(
            pack: r['pack'] as String,
            poet: LibraryPoet(
              name: r['name'] as String,
              kunya: r['kunya'] as String?,
              diedAh: r['died_ah'] as int?,
              era: r['era'] as String,
            ),
            title: r['title'] as String,
            poems: r['poems'] as int,
            verses: r['verses'] as int,
            bytes: r['pack_bytes'] as int,
            sha256: r['pack_sha256'] as String,
            url: r['url'] as String?,
            core: (r['core'] as int) == 1,
            licence: r['licence'] as String,
            commentary: listed.where((c) => c.pack != null).firstOrNull,
            otherCommentaries: [
              for (final c in listed)
                if (c.pack == null) c,
            ],
          ),
        );
      }
      return LibraryCatalog(diwans);
    } finally {
      db.close();
    }
  }
}
