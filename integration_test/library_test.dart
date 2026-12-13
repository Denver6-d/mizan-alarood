// On the phone: a core pack of the library is unzipped from the app's
// assets and searched through FTS5, with the SQLite package:sqlite3 bundles.
//
//   flutter drive --profile --driver=test_driver/integration_test.dart \
//     --target=integration_test/library_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mizan_alarood/features/library/data/arabic_search.dart';
import 'package:mizan_alarood/features/library/data/library_files.dart';
import 'package:mizan_alarood/features/library/data/packs.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a core pack opened and searched through FTS5', (tester) async {
    final support = await getApplicationSupportDirectory();
    final root = Directory('${support.path}/library-test');
    if (root.existsSync()) root.deleteSync(recursive: true);
    final files = LibraryFiles(root, rootBundle.load);

    final watch = Stopwatch()..start();
    final pack = await files.corePack('0354mutanabbi', 'device-test');
    final unzipMs = watch.elapsedMilliseconds;
    // Opened again: not unzipped a second time.
    await files.corePack('0354mutanabbi', 'device-test');
    expect(files.unzipped, 1);

    final db = sqlite3.open(pack.path, mode: OpenMode.readOnly);
    final options = [
      for (final r in db.select('PRAGMA compile_options')) r.values.first,
    ];
    final version = db.select('SELECT sqlite_version() AS v').single['v'];
    db.close();

    SearchResults search(String text, WordMatch match) => runSearch(
      SearchJob(
        packs: [('0354mutanabbi', pack.path)],
        text: text,
        match: match,
      ),
    );
    watch.reset();
    final exact = search('قلب', WordMatch.exact);
    final exactMs = watch.elapsedMilliseconds;
    watch.reset();
    final affixes = search('قلب', WordMatch.withAffixes);
    final affixesMs = watch.elapsedMilliseconds;
    final hamza = search('أهل', WordMatch.exact).total;
    final bare = search('اهل', WordMatch.exact).total;
    final first = readPoem(pack.path, affixes.hits.first.poemId);

    final report = {
      'sqlite': version,
      'fts5': options.contains('ENABLE_FTS5'),
      'unzipMs': unzipMs,
      'packBytes': pack.lengthSync(),
      'exact': {'total': exact.total, 'ms': exactMs},
      'withAffixes': {'total': affixes.total, 'ms': affixesMs},
      'hamzaFolded': hamza == bare,
      'firstHit': '${affixes.hits.first.sadr} / ${affixes.hits.first.ajuz}',
      'firstPoemVerses': first.verses.length,
    };
    // ignore: avoid_print
    print('LIBRARY ${jsonEncode(report)}');
    binding.reportData = {'library': report};

    expect(options, contains('ENABLE_FTS5'));
    expect(exact.total, greaterThan(0));
    expect(affixes.total, greaterThan(exact.total));
    expect(hamza, bare);
    root.deleteSync(recursive: true);
  });
}
