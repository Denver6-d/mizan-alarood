// The library's data: how the search reads Arabic, how a pack is
// downloaded and checked, how a core pack is unzipped, and a search over a
// real pack through FTS5.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/core/arabic_text.dart';
import 'package:mizan_alarood/features/library/data/arabic_search.dart';
import 'package:mizan_alarood/features/library/data/downloader.dart';
import 'package:mizan_alarood/features/library/data/library_files.dart';
import 'package:mizan_alarood/features/library/data/packs.dart';

/// The app's assets, read from the project.
Future<ByteData> projectAsset(String key) async =>
    ByteData.sublistView(File(key).readAsBytesSync());

/// A fetcher that serves [body] in chunks of [chunk] bytes, waiting for
/// [gate] (when given) after the first.
class FakeFetcher implements PackFetcher {
  FakeFetcher(this.body, {this.chunk = 1000, this.gate, this.status = 200});

  final Uint8List body;
  final int chunk;
  final Completer<void>? gate;
  final int status;
  int opened = 0;
  bool cancelled = false;

  @override
  Future<FetchResponse> open(Uri url) async {
    opened++;
    if (status != 200) throw DownloadFailure('HTTP $status');
    final controller = StreamController<List<int>>();
    () async {
      for (var at = 0; at < body.length; at += chunk) {
        if (cancelled) return;
        controller.add(body.sublist(at, (at + chunk).clamp(0, body.length)));
        if (at == 0 && gate != null) await gate!.future;
        await Future<void>.delayed(Duration.zero);
      }
      await controller.close();
    }();
    return FetchResponse(
      controller.stream,
      length: body.length,
      onCancel: () => cancelled = true,
    );
  }
}

void main() {
  group('the form the search reads', () {
    test('no marks or tatweel; أ إ آ ٱ as ا; ى as ي; a final ة as ه', () {
      // The same as the library builder's search_form gives.
      expect(
        normaliseArabic('أَغَرَّكِ مِنِّي أَنَّ حُبَّكِ قاتِلي'),
        'اغرك مني ان حبك قاتلي',
      );
      expect(normaliseArabic('الشَّيْـ'), 'الشي');
      expect(
        normaliseArabic('هُدًى وَرَحْمَةً لِلْعالَمِينَ'),
        'هدي ورحمه للعالمين',
      );
      expect(normaliseArabic('إلى آدمَ ٱلنّاسِ'), 'الي ادم الناس');
      expect(normaliseArabic('مدرسةٌ،'), 'مدرسه،');
      // ة inside a word is not at its end: kept.
      expect(normaliseArabic('ةا'), 'ةا');
    });

    test('the words of a text', () {
      expect(searchWords('قِفا نَبْكِ، مِن ذِكرى!'), [
        'قفا',
        'نبك',
        'من',
        'ذكري',
      ]);
    });

    test('the word itself', () {
      final q = SearchQuery('قلب', WordMatch.exact);
      expect(q.matches('قَلْبُ'), isTrue);
      expect(q.matches('القلب'), isFalse);
      expect(q.matches('قلبه'), isFalse);
      expect(q.fts('plain'), 'plain : ("قلب")');
    });

    test('with the particles before it and the pronouns after it', () {
      final q = SearchQuery('قلب', WordMatch.withAffixes);
      for (final w in [
        'قلب',
        'القلب',
        'وقلبه',
        'بقلبي',
        'لقلبك',
        'فالقلب',
        'للقلب',
        'وبقلبها',
        'قلبهما',
      ]) {
        expect(q.matches(w), isTrue, reason: w);
      }
      for (final w in ['قلبت', 'تقلب', 'القلبه', 'مقلب']) {
        expect(q.matches(w), isFalse, reason: w);
      }
    });

    test('ة before a pronoun is ت, ى is ا', () {
      final q = SearchQuery('قلعة', WordMatch.withAffixes);
      expect(q.matches('قلعته'), isTrue);
      expect(q.matches('القلعة'), isTrue);
      final h = SearchQuery('هدى', WordMatch.withAffixes);
      expect(h.matches('هداه'), isTrue);
      expect(h.matches('الهدى'), isTrue);
    });

    test('every particle and its combinations', () {
      expect(
        proclitics,
        containsAll([
          '',
          'و',
          'ف',
          'ب',
          'ل',
          'ك',
          'ال',
          'وال',
          'لل',
          'ولل',
          'وب',
          'فبال',
        ]),
      );
      expect(proclitics, isNot(contains('لال')));
    });

    test('several words: each must be found', () {
      final q = SearchQuery('قلب حب', WordMatch.exact);
      expect(q.fts('plain'), 'plain : ("قلب") AND plain : ("حب")');
    });
  });

  group('counting in Arabic', () {
    const results = CountedNoun(
      one: 'نتيجة واحدة',
      two: 'نتيجتان',
      few: 'نتائج',
      many: 'نتيجة',
      hundreds: 'نتيجة',
    );
    test('one, two, three to ten, eleven and up, a round hundred', () {
      expect(results.count(1), 'نتيجة واحدة');
      expect(results.count(2), 'نتيجتان');
      expect(results.count(3), '٣ نتائج');
      expect(results.count(10), '١٠ نتائج');
      expect(results.count(11), '١١ نتيجة');
      expect(results.count(99), '٩٩ نتيجة');
      expect(results.count(100), '١٠٠ نتيجة');
      expect(results.count(103), '١٠٣ نتائج');
      expect(results.count(1000), '١٬٠٠٠ نتيجة');
      expect(results.count(4817), '٤٬٨١٧ نتيجة');
    });

    test('sizes', () {
      expect(arabicFileSize(40 * 1024), '٤٠ ك.ب');
      expect(arabicFileSize(600), '١ ك.ب');
      expect(arabicFileSize((2.7 * 1024 * 1024).round()), '٢٫٧ م.ب');
      expect(arabicFileSize(3 * 1024 * 1024), '٣ م.ب');
    });
  });

  group('downloading a pack', () {
    late Directory root;
    late LibraryFiles files;
    // A small pack: the gzip of some bytes.
    final pack = Uint8List.fromList(List.generate(50000, (i) => i * 7 % 251));
    final gz = Uint8List.fromList(gzip.encode(pack));
    final sha = crypto.sha256.convert(gz).toString();

    setUp(() {
      root = Directory.systemTemp.createTempSync('library-test');
      files = LibraryFiles(root, projectAsset);
    });
    tearDown(() => root.deleteSync(recursive: true));

    Future<void> download(
      PackFetcher fetcher, {
      DownloadJob? job,
      int? bytes,
      String? sha256,
      List<double>? progress,
    }) => PackDownloader(files, fetcher).download(
      pack: 'p',
      url: Uri.parse('https://example.org/p.db.gz'),
      bytes: bytes ?? gz.length,
      sha256: sha256 ?? sha,
      job: job ?? DownloadJob(),
      progress: progress?.add,
    );

    void expectNothingLeft() {
      expect(files.isOnDevice('p'), isFalse);
      final left = root.listSync(recursive: true).whereType<File>().toList();
      expect(left, isEmpty, reason: '$left');
    }

    test('checked, unzipped, and moved into place', () async {
      final progress = <double>[];
      await download(FakeFetcher(gz), progress: progress);
      expect(files.isOnDevice('p'), isTrue);
      expect(files.packFile('p').readAsBytesSync(), pack);
      expect(progress.last, 1.0);
      expect(progress, orderedEquals([...progress]..sort()));
      // Nothing of the download is left but the pack.
      expect(files.temp.listSync(), isEmpty);
    });

    test('shorter than the catalog says: thrown away', () async {
      await expectLater(
        download(FakeFetcher(gz.sublist(0, gz.length - 10))),
        throwsA(isA<DownloadFailure>()),
      );
      expectNothingLeft();
    });

    test('longer than the catalog says: thrown away', () async {
      await expectLater(
        download(FakeFetcher(gz), bytes: gz.length - 10),
        throwsA(isA<DownloadFailure>()),
      );
      expectNothingLeft();
    });

    test('another sha256: thrown away', () async {
      final other = Uint8List.fromList(gz)..[gz.length ~/ 2] ^= 1;
      await expectLater(
        download(FakeFetcher(other)),
        throwsA(isA<DownloadFailure>()),
      );
      expectNothingLeft();
    });

    test('a server error: nothing kept', () async {
      await expectLater(
        download(FakeFetcher(gz, status: 404)),
        throwsA(isA<DownloadFailure>()),
      );
      expectNothingLeft();
    });

    test('cancelled: stopped, nothing kept', () async {
      final gate = Completer<void>();
      final fetcher = FakeFetcher(gz, gate: gate);
      final job = DownloadJob();
      final running = download(fetcher, job: job);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      job.cancel();
      gate.complete();
      await expectLater(running, throwsA(isA<DownloadCancelled>()));
      expect(fetcher.cancelled, isTrue);
      expectNothingLeft();
    });

    test('tried again after a failure: installed', () async {
      await expectLater(
        download(FakeFetcher(gz.sublist(0, 100))),
        throwsA(isA<DownloadFailure>()),
      );
      await download(FakeFetcher(gz));
      expect(files.packFile('p').readAsBytesSync(), pack);
    });
  });

  group('a «و» set apart from its word', () {
    test('is joined to the word after it', () {
      expect(
        joinDetachedWaw('و قلوبهن من الوفاء خلاء'),
        'وقلوبهن من الوفاء خلاء',
      );
      expect(joinDetachedWaw('لهم مثل و لا شكل'), 'لهم مثل ولا شكل');
      expect(
        joinDetachedWaw('و أصفر مشهوم و كعب و  بان'),
        'وأصفر مشهوم وكعب وبان',
      );
      // With marks of its own.
      expect(joinDetachedWaw('وَ قُلوبُهُنَّ'), 'وَقُلوبُهُنَّ');
    });

    test('nothing else is touched', () {
      for (final text in [
        'وقلوبهن من الوفاء خلاء',
        'أو قلوبهن',
        'عدو قلوبهن',
        'دنا و',
        'قال و ، ثم',
        'ف قلوبهن',
        'ب قلوبهن',
        '',
      ]) {
        expect(joinDetachedWaw(text), text, reason: text);
      }
    });
  });

  group('a core pack', () {
    late Directory root;
    late LibraryFiles files;
    setUp(() {
      root = Directory.systemTemp.createTempSync('library-core');
      files = LibraryFiles(root, projectAsset);
    });
    tearDown(() => root.deleteSync(recursive: true));

    test('is unzipped from the assets the first time only', () async {
      final a = await files.corePack('0001tarafaibncabd', 'one');
      expect(a.existsSync(), isTrue);
      expect(files.unzipped, 1);
      await files.corePack('0001tarafaibncabd', 'one');
      await files.corePack('0001tarafaibncabd', 'one');
      expect(files.unzipped, 1);
      // A new catalog with another pack: unzipped again.
      await files.corePack('0001tarafaibncabd', 'two');
      expect(files.unzipped, 2);
      expect(
        root.listSync(recursive: true).where((f) => f.path.endsWith('.part')),
        isEmpty,
      );
    });

    test('a «و» set apart in the pack: joined for the reader, and found by '
        'its word', () async {
      final path = (await files.corePack('0357abufirashamdani', 'x')).path;
      // The pack: «كان قضيبا له انثناء / و كان بدرا له ضياء».
      final poem = readPoem(path, 2);
      expect(poem.verses.first.id, 4);
      expect(poem.verses.first.sadr, 'كان قضيبا له انثناء');
      expect(poem.verses.first.ajuz, 'وكان بدرا له ضياء');
      expect(
        readPoems(path).every((p) => !p.firstSadr.startsWith('و ')),
        isTrue,
      );
      // The packs are as their sources write them, and the search reads
      // the packs: «و تهتز» is the words «و» and «تهتز». The word finds the
      // verse, alone or with its particles; the joined form typed as one
      // word does not, until the packs are built again.
      SearchResults search(String text, WordMatch match) =>
          runSearch(SearchJob(packs: [('x', path)], text: text, match: match));
      final word = search('تهتز', WordMatch.exact);
      expect(word.total, 1);
      // What the search lists is the text of the pack.
      expect(word.hits.single.ajuz, startsWith('و تهتز'));
      expect(search('تهتز', WordMatch.withAffixes).total, 1);
      expect(search('وتهتز', WordMatch.exact).total, 0);
      expect(search('وتهتز', WordMatch.withAffixes).total, 0);
    });

    test('a search through FTS5 over the column without marks', () async {
      final path = (await files.corePack('0354mutanabbi', 'x')).path;
      SearchResults search(String text, WordMatch match) => runSearch(
        SearchJob(packs: [('0354mutanabbi', path)], text: text, match: match),
      );
      final exact = search('قلب', WordMatch.exact);
      final affixes = search('قلب', WordMatch.withAffixes);
      expect(exact.total, greaterThan(0));
      expect(affixes.total, greaterThan(exact.total));
      final query = SearchQuery('قلب', WordMatch.withAffixes);
      for (final hit in affixes.hits.take(50)) {
        final words = '${hit.sadr} ${hit.ajuz}'.split(' ');
        expect(
          words.any(query.matches),
          isTrue,
          reason: '${hit.sadr} / ${hit.ajuz}',
        );
      }
      // A hamza written or not is found alike.
      expect(
        search('أهل', WordMatch.exact).total,
        search('اهل', WordMatch.exact).total,
      );
      // The poem a verse is in.
      final poem = readPoem(path, affixes.hits.first.poemId);
      expect(
        poem.verses.map((v) => v.id),
        contains(affixes.hits.first.verseId),
      );
    });
  });
}
