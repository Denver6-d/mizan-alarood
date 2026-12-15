// The library: its tab, its home, downloads, a diwan, a poem and what can
// be done with a verse, the commentary, the search, and its settings.
import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/router/app_router.dart';
import 'package:mizan_alarood/core/router/app_routes.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/widgets/app_bottom_bar.dart';
import 'package:mizan_alarood/core/router/app_shell.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/result/result_share.dart';
import 'package:mizan_alarood/features/library/data/catalog.dart';
import 'package:mizan_alarood/features/library/data/downloader.dart';
import 'package:mizan_alarood/features/library/data/library_files.dart';
import 'package:mizan_alarood/features/library/library_providers.dart';
import 'package:mizan_alarood/features/library/ui/diwan_screen.dart';
import 'package:mizan_alarood/features/library/ui/library_screen.dart';
import 'package:mizan_alarood/features/library/ui/library_search_screen.dart';
import 'package:mizan_alarood/features/library/ui/library_widgets.dart';
import 'package:mizan_alarood/features/library/ui/poem_screen.dart';
import 'package:mizan_alarood/features/library/ui/sources_screen.dart';
import 'package:mizan_alarood/features/settings/settings_screen.dart';

import 'helpers.dart';

const _phone = Size(412, 915);

/// A pack to download in the tests: the gzip of a core pack, served as the
/// pack of al-Shanfara (and of others, [_catalog]'s also), the catalog
/// changed to agree with it.
final Uint8List _gz = File('assets/library/core/0001tarafaibncabd.db.gz')
    .readAsBytesSync();
final String _gzSha = crypto.sha256.convert(_gz).toString();
const String _shanfara = '0001shanfara';

/// A bundled diwan with no commentary, and a poem of it whose first verse
/// the source writes «كان قضيبا له انثناء / و كان بدرا له ضياء».
const String _abuFiras = '0357abufirashamdani';
const int _detachedPoem = 2;
const int _detachedVerse = 4;

LibraryDiwan _withPack(LibraryDiwan d, int bytes, String sha) => LibraryDiwan(
  pack: d.pack,
  poet: d.poet,
  title: d.title,
  poems: d.poems,
  verses: d.verses,
  bytes: bytes,
  sha256: sha,
  core: d.core,
  licence: d.licence,
  url: d.url,
  commentary: d.commentary,
  otherCommentaries: d.otherCommentaries,
);

/// The catalog of the app, al-Shanfara's pack made [_gz], and al-Mutanabbi's
/// commentary made [commentary] when given.
Future<LibraryCatalog> _catalog(
  LibraryFiles files, {
  (int, String)? commentary,
  Set<String> also = const {},
}) async {
  final real = LibraryCatalog.read((await files.catalog()).path);
  return LibraryCatalog([
    for (final d in real.diwans)
      if (d.pack == _shanfara || also.contains(d.pack))
        _withPack(d, _gz.length, _gzSha)
      else if (d.pack == '0354mutanabbi' && commentary != null)
        LibraryDiwan(
          pack: d.pack,
          poet: d.poet,
          title: d.title,
          poems: d.poems,
          verses: d.verses,
          bytes: d.bytes,
          sha256: d.sha256,
          core: d.core,
          licence: d.licence,
          url: d.url,
          commentary: LibraryCommentary(
            work: d.commentary!.work,
            commentator: d.commentary!.commentator,
            diedAh: d.commentary!.diedAh,
            versesLinked: d.commentary!.versesLinked,
            pack: d.commentary!.pack,
            bytes: commentary.$1,
            sha256: commentary.$2,
            url: d.commentary!.url,
          ),
          otherCommentaries: d.otherCommentaries,
        )
      else
        d,
  ]);
}

/// A fetcher whose responses never end, until cancelled.
class _HangingFetcher implements PackFetcher {
  bool cancelled = false;

  @override
  Future<FetchResponse> open(Uri url) async {
    final controller = StreamController<List<int>>();
    controller.add(const [0, 0, 0]);
    return FetchResponse(
      controller.stream,
      onCancel: () {
        cancelled = true;
        controller.close();
      },
    );
  }
}

Future<LibraryFiles> _start(
  WidgetTester tester, {
  Size size = _phone,
  LibraryFiles? files,
  PackFetcher? fetcher,
  (int, String)? commentary,
  Set<String> also = const {},
  String location = AppRoutes.library,
}) async {
  setScreen(tester, size);
  final library = files ?? testLibraryFiles();
  final catalog = await _catalog(library, commentary: commentary, also: also);
  await pumpApp(
    tester,
    libraryFiles: library,
    fetcher: fetcher,
    overrides: [catalogProvider.overrideWith((ref) async => catalog)],
  );
  containerOf(tester).read(routerProvider).go(location);
  await tester.pumpAndSettle();
  return library;
}

List<String> _texts(WidgetTester tester, Finder of) => [
  for (final e
      in find.descendant(of: of, matching: find.byType(Text)).evaluate())
    (e.widget as Text).data ?? (e.widget as Text).textSpan!.toPlainText(),
];

void main() {
  group('the tab', () {
    testWidgets('المكتبة in the middle, with an open book', (tester) async {
      await pumpApp(tester);
      expect(AppShell.items.map((i) => i.label), [
        Strings.analyzerTab,
        Strings.libraryTab,
        Strings.metersTab,
      ]);
      expect(AppShell.items[1].icon, Icons.menu_book_outlined);
      await tester.tap(find.byKey(AppBottomBar.itemKey(1)));
      await tester.pumpAndSettle();
      expect(find.byType(LibraryScreen), findsOneWidget);
    });
  });

  group('the home', () {
    testWidgets('how many diwans, the eras, the diwans on the device', (
      tester,
    ) async {
      await _start(tester);
      expect(find.text('١٥٢ ديواناً من الشعر العربي القديم'), findsOneWidget);
      // الكل and every era, in the order of history.
      final catalog = await containerOf(tester).read(catalogProvider.future);
      expect(catalog.eras.first, 'جاهلي');
      expect(
        catalog.eras.indexOf('إسلامي'),
        lessThan(catalog.eras.indexOf('أموي')),
      );
      expect(find.byKey(LibraryScreen.eraChip(null)), findsOneWidget);
      for (final era in catalog.eras) {
        expect(find.byKey(LibraryScreen.eraChip(era)), findsOneWidget);
      }
      // Nothing downloaded yet: no «الدواوين المنزّلة».
      expect(find.text(Strings.downloadedDiwans), findsNothing);
      expect(find.byKey(LibraryScreen.downloadedCard), findsNothing);
      // The first four core diwans, then «الكل (٢٠)».
      expect(find.text(Strings.coreDiwans), findsOneWidget);
      final card = find.byKey(LibraryScreen.coreCard);
      expect(
        find.descendant(of: card, matching: find.byType(DiwanRow)),
        findsNWidgets(4),
      );
      expect(
        _texts(tester, find.byKey(LibraryScreen.diwanRow('0354mutanabbi'))),
        [
          'م',
          'المتنبي',
          'عباسي · ت ٣٥٤ هـ · ٥٬٢٩٣ بيتاً',
          Strings.withCommentary,
        ],
      );
      expect(
        _texts(
          tester,
          find.byKey(LibraryScreen.diwanRow('0001imruqaysibnhujr')),
        )[2],
        'جاهلي · ٥٥٠ بيتاً',
      );
      expect(find.text('الكل (٢٠)'), findsOneWidget);
      await tester.tap(find.byKey(LibraryScreen.showAllLink));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.byType(DiwanRow)),
        findsNWidgets(20),
      );
      expect(find.byKey(LibraryScreen.showAllLink), findsNothing);
    });

    testWidgets('to download: by era, each with its date and size', (
      tester,
    ) async {
      await _start(tester);
      final row = find.byKey(LibraryScreen.downloadRow('0110jarirshacir'));
      await tester.ensureVisible(row);
      final texts = _texts(tester, row);
      expect(texts[1], 'جرير');
      expect(texts[2], startsWith('ت ١١٠ هـ · '));
      expect(texts[2], endsWith('ك.ب'));
      expect(
        find.descendant(of: row, matching: find.byKey(DownloadButton.startKey)),
        findsOneWidget,
      );
      expect(find.text(Strings.downloadOnce), findsOneWidget);
    });

    testWidgets('an era chosen: only its diwans', (tester) async {
      await _start(tester);
      await tester.tap(find.byKey(LibraryScreen.eraChip('جاهلي')));
      await tester.pumpAndSettle();
      expect(find.byKey(LibraryScreen.diwanRow('0354mutanabbi')), findsNothing);
      expect(
        find.byKey(LibraryScreen.diwanRow('0001imruqaysibnhujr')),
        findsOneWidget,
      );
      expect(
        find.byKey(LibraryScreen.downloadRow('0110jarirshacir')),
        findsNothing,
      );
      expect(find.byKey(LibraryScreen.downloadRow(_shanfara)), findsOneWidget);
    });

    testWidgets('the search field opens the search', (tester) async {
      await _start(tester);
      await tester.tap(find.byKey(LibraryScreen.searchLauncher));
      await tester.pumpAndSettle();
      expect(find.byType(LibrarySearchScreen), findsOneWidget);
    });
  });

  group('a download', () {
    Finder button(String pack, Key key) => find.descendant(
      of: find.byKey(LibraryScreen.downloadRow(pack)),
      matching: find.byKey(key),
    );

    testWidgets('checked, and the diwan is on the device', (tester) async {
      final fetcher = TestFetcher({'$_shanfara.db.gz': _gz});
      final files = await _start(tester, fetcher: fetcher);
      await tester.ensureVisible(button(_shanfara, DownloadButton.startKey));
      await tester.tap(button(_shanfara, DownloadButton.startKey));
      await tester.pumpAndSettle();
      final catalog = await containerOf(tester).read(catalogProvider.future);
      expect(fetcher.asked.single.toString(), catalog.byPack(_shanfara)!.url);
      expect(files.isOnDevice(_shanfara), isTrue);
      // Out of the list to download, into «الدواوين المنزّلة».
      expect(find.byKey(LibraryScreen.downloadRow(_shanfara)), findsNothing);
      expect(find.text(Strings.downloadedDiwans), findsOneWidget);
      final rows = find.descendant(
        of: find.byKey(LibraryScreen.downloadedCard),
        matching: find.byType(DiwanRow),
      );
      expect((rows.evaluate().single.widget as DiwanRow).name, 'الشنفرى');
      // The core diwans are where they were.
      expect(
        find.descendant(
          of: find.byKey(LibraryScreen.coreCard),
          matching: find.byKey(LibraryScreen.diwanRow(_shanfara)),
        ),
        findsNothing,
      );
    });

    testWidgets('done: the row leaves the list, and a snackbar opens the '
        'diwan', (tester) async {
      await _start(tester, fetcher: TestFetcher({'$_shanfara.db.gz': _gz}));
      await tester.ensureVisible(button(_shanfara, DownloadButton.startKey));
      await tester.tap(button(_shanfara, DownloadButton.startKey));
      // The download ends; the row is on its way out, folding and fading.
      await tester.pump();
      await tester.pump();
      final leaving = find.ancestor(
        of: find.byKey(LibraryScreen.downloadRow(_shanfara)),
        matching: find.byType(SizeTransition),
      );
      expect(leaving, findsOneWidget);
      final full = tester.getSize(leaving).height;
      await tester.pump(AppMotion.leave ~/ 2);
      final half = tester.getSize(leaving).height;
      expect(half, lessThan(full));
      expect(half, greaterThan(0));
      await tester.pump(AppMotion.leave);
      await tester.pump();
      expect(find.byKey(LibraryScreen.downloadRow(_shanfara)), findsNothing);
      // «نُزِّل ديوان الشنفرى», and «افتح».
      expect(find.text('نُزِّل ديوان الشنفرى'), findsOneWidget);
      await tester.tap(find.byKey(LibraryScreen.openAction));
      await tester.pumpAndSettle();
      expect(find.byType(DiwanScreen), findsOneWidget);
      expect(find.text('ديوان الشنفرى'), findsOneWidget);
    });

    testWidgets('the diwans downloaded, the newest first', (tester) async {
      const other = '0001awsibnhajar';
      final files = await _start(
        tester,
        fetcher: TestFetcher({'$_shanfara.db.gz': _gz, '$other.db.gz': _gz}),
        also: {other},
      );
      for (final pack in [_shanfara, other]) {
        await tester.ensureVisible(button(pack, DownloadButton.startKey));
        await tester.tap(button(pack, DownloadButton.startKey));
        await tester.pumpAndSettle();
        // The first a day older than the second.
        if (pack == _shanfara) {
          files
              .packFile(pack)
              .setLastModifiedSync(
                DateTime.now().subtract(const Duration(days: 1)),
              );
        }
      }
      final rows = find.descendant(
        of: find.byKey(LibraryScreen.downloadedCard),
        matching: find.byType(DiwanRow),
      );
      expect(rows.evaluate().map((e) => (e.widget as DiwanRow).name).toList(), [
        'أوس بن حجر',
        'الشنفرى',
      ]);
    });

    testWidgets('failed: said so, and tried again', (tester) async {
      final fetcher = TestFetcher({});
      final files = await _start(tester, fetcher: fetcher);
      await tester.ensureVisible(button(_shanfara, DownloadButton.startKey));
      await tester.tap(button(_shanfara, DownloadButton.startKey));
      await tester.pumpAndSettle();
      expect(button(_shanfara, DownloadButton.retryKey), findsOneWidget);
      expect(
        _texts(tester, find.byKey(LibraryScreen.downloadRow(_shanfara))),
        contains(Strings.downloadFailed),
      );
      expect(files.isOnDevice(_shanfara), isFalse);
      fetcher.packs['$_shanfara.db.gz'] = _gz;
      await tester.tap(button(_shanfara, DownloadButton.retryKey));
      await tester.pumpAndSettle();
      expect(files.isOnDevice(_shanfara), isTrue);
    });

    testWidgets('a pack that is not what the catalog says: failed', (
      tester,
    ) async {
      final wrong = Uint8List.fromList(_gz)..[100] ^= 1;
      final files = await _start(
        tester,
        fetcher: TestFetcher({'$_shanfara.db.gz': wrong}),
      );
      await tester.ensureVisible(button(_shanfara, DownloadButton.startKey));
      await tester.tap(button(_shanfara, DownloadButton.startKey));
      await tester.pumpAndSettle();
      expect(button(_shanfara, DownloadButton.retryKey), findsOneWidget);
      expect(files.isOnDevice(_shanfara), isFalse);
    });

    testWidgets('under way: its progress, and stopped', (tester) async {
      final fetcher = _HangingFetcher();
      final files = await _start(tester, fetcher: fetcher);
      await tester.ensureVisible(button(_shanfara, DownloadButton.startKey));
      await tester.tap(button(_shanfara, DownloadButton.startKey));
      await tester.pump();
      await tester.pump();
      expect(button(_shanfara, DownloadButton.stopKey), findsOneWidget);
      expect(
        _texts(tester, find.byKey(LibraryScreen.downloadRow(_shanfara)))[2],
        startsWith(Strings.downloading),
      );
      await tester.tap(button(_shanfara, DownloadButton.stopKey));
      await tester.pumpAndSettle();
      expect(fetcher.cancelled, isTrue);
      expect(button(_shanfara, DownloadButton.startKey), findsOneWidget);
      expect(files.isOnDevice(_shanfara), isFalse);
      expect(files.temp.listSync(), isEmpty);
    });

    testWidgets('a diwan downloaded can be deleted by a long press', (
      tester,
    ) async {
      final files = await _start(
        tester,
        fetcher: TestFetcher({'$_shanfara.db.gz': _gz}),
      );
      await tester.ensureVisible(button(_shanfara, DownloadButton.startKey));
      await tester.tap(button(_shanfara, DownloadButton.startKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(LibraryScreen.diwanRow(_shanfara)));
      await tester.pumpAndSettle();
      await tester.longPress(find.byKey(LibraryScreen.diwanRow(_shanfara)));
      await tester.pumpAndSettle();
      expect(find.text(Strings.deleteDiwan), findsOneWidget);
      await tester.tap(find.byKey(LibraryScreen.deleteAction));
      await tester.pumpAndSettle();
      expect(files.isOnDevice(_shanfara), isFalse);
      expect(find.byKey(LibraryScreen.diwanRow(_shanfara)), findsNothing);
      expect(find.text(Strings.diwanDeleted), findsOneWidget);
      // A bundled diwan offers no such thing.
      await tester.ensureVisible(
        find.byKey(LibraryScreen.diwanRow('0354mutanabbi')),
      );
      await tester.pumpAndSettle();
      await tester.longPress(
        find.byKey(LibraryScreen.diwanRow('0354mutanabbi')),
      );
      await tester.pumpAndSettle();
      expect(find.text(Strings.deleteDiwan), findsNothing);
    });
  });

  group('a diwan', () {
    testWidgets('its poet, its commentary, its poems', (tester) async {
      await _start(tester, location: AppRoutes.diwan('0354mutanabbi'));
      expect(find.text('ديوان المتنبي'), findsOneWidget);
      expect(
        find.text('أبو الطيب · عباسي · ت ٣٥٤ هـ · ٥٬٢٩٣ بيتاً'),
        findsOneWidget,
      );
      final card = find.byKey(DiwanScreen.commentaryCard);
      expect(_texts(tester, card), ['مع شرح الواحدي', '٥٨٥ ك.ب']);
      expect(
        find.descendant(
          of: card,
          matching: find.byKey(DownloadButton.startKey),
        ),
        findsOneWidget,
      );
      expect(find.text(Strings.poems), findsOneWidget);
      // A poem with no title is listed by its first half.
      expect(find.byKey(DiwanScreen.poemRow(1)), findsOneWidget);
    });

    testWidgets('its commentary downloaded: on the device', (tester) async {
      final root = testLibraryFiles();
      installCommentary(root, 'built', azmComments);
      final bytes = Uint8List.fromList(
        gzip.encode(root.packFile('built').readAsBytesSync()),
      );
      root.delete('built');
      final sha = crypto.sha256.convert(bytes).toString();
      final files = await _start(
        tester,
        files: root,
        fetcher: TestFetcher({'$mutanabbiCommentary.db.gz': bytes}),
        commentary: (bytes.length, sha),
        location: AppRoutes.diwan('0354mutanabbi'),
      );
      final card = find.byKey(DiwanScreen.commentaryCard);
      await tester.tap(
        find.descendant(
          of: card,
          matching: find.byKey(DownloadButton.startKey),
        ),
      );
      await tester.pumpAndSettle();
      expect(files.isOnDevice(mutanabbiCommentary), isTrue);
      expect(_texts(tester, card), ['مع شرح الواحدي', Strings.onDevice]);
    });

    testWidgets('searched: the poems with the word', (tester) async {
      await _start(tester, location: AppRoutes.diwan('0354mutanabbi'));
      await tester.enterText(find.byKey(DiwanScreen.searchField), 'العزائم');
      await tester.pumpAndSettle();
      expect(find.byKey(DiwanScreen.poemRow(azmPoem)), findsOneWidget);
      expect(find.byKey(DiwanScreen.poemRow(1)), findsNothing);
      await tester.tap(find.byKey(DiwanScreen.poemRow(azmPoem)));
      await tester.pumpAndSettle();
      expect(find.byType(PoemScreen), findsOneWidget);
    });
  });

  group('a poem', () {
    Future<LibraryFiles> openPoem(
      WidgetTester tester, {
      bool commentary = false,
      Size size = _phone,
    }) async {
      final files = testLibraryFiles();
      if (commentary) {
        installCommentary(files, mutanabbiCommentary, azmComments);
      }
      return _start(
        tester,
        files: files,
        size: size,
        location: AppRoutes.poem('0354mutanabbi', azmPoem),
      );
    }

    testWidgets('its poet and rhyme, its verses numbered, its source', (
      tester,
    ) async {
      await openPoem(tester);
      expect(find.text('المتنبي · ميمية'), findsOneWidget);
      expect(find.text('١'), findsOneWidget);
      expect(find.text('على قدر أهل العزم تأتي العزائم'), findsOneWidget);
      // Its commentary can be downloaded from the sheet of a verse: the
      // hint names it.
      expect(
        tester.widget<Text>(find.byKey(PoemScreen.hint)).data,
        Strings.verseHintWithCommentary,
      );
      expect(
        _texts(tester, find.byKey(PoemScreen.sourceCard)).single,
        'المصدر: OpenITI، من «شرح ديوان المتنبي» للواحدي\n'
        'الرخصة: CC BY-NC-SA 4.0',
      );
    });

    testWidgets('a verse tapped: tinted, and what can be done with it', (
      tester,
    ) async {
      await openPoem(tester);
      await tester.tap(find.byKey(PoemScreen.verseKey(azmVerses[1])));
      await tester.pumpAndSettle();
      expect(find.byType(VerseSheet), findsOneWidget);
      final tile = tester.widget<Material>(
        find.byKey(PoemScreen.verseKey(azmVerses[1])),
      );
      expect(tile.color, isNot(Colors.transparent));
      expect(find.text(Strings.weighVerse), findsOneWidget);
      expect(find.text(Strings.weighVerseLine), findsOneWidget);
      // The commentary is not on the device: to download.
      expect(find.text('نزّل الشرح · ٥٨٥ ك.ب'), findsOneWidget);
      expect(find.text(Strings.copyVerse), findsOneWidget);
      expect(find.text(Strings.shareVerse), findsOneWidget);
    });

    testWidgets('weighed: in the Mizan, filled in and analyzed', (
      tester,
    ) async {
      await openPoem(tester);
      await tester.tap(find.byKey(PoemScreen.verseKey(azmVerses[0])));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(VerseSheet.weighAction));
      await tester.pumpAndSettle();
      expect(find.byType(ResultScreen), findsOneWidget);
      await goBack(tester);
      expect(find.byType(InputScreen), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(InputScreen.sadrField))
            .controller!
            .text,
        'على قدر أهل العزم تأتي العزائم',
      );
    });

    testWidgets('copied', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openPoem(tester);
      await tester.tap(find.byKey(PoemScreen.verseKey(azmVerses[0])));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(VerseSheet.copyAction));
      await tester.pumpAndSettle();
      expect(
        copied,
        'على قدر أهل العزم تأتي العزائم\nوتأتي على قدر الكرام المكارم',
      );
      expect(find.text(Strings.verseCopied), findsOneWidget);
    });

    testWidgets('its commentary: the verse explained, the next and the one '
        'before', (tester) async {
      await openPoem(tester, commentary: true);
      await tester.tap(find.byKey(PoemScreen.verseKey(azmVerses[0])));
      await tester.pumpAndSettle();
      expect(find.text('شرح الواحدي لهذا البيت'), findsOneWidget);
      await tester.tap(find.byKey(VerseSheet.commentaryAction));
      await tester.pumpAndSettle();
      expect(find.byType(CommentarySheet), findsOneWidget);
      expect(find.text('شرح الواحدي'), findsOneWidget);
      expect(find.text(azmComments[azmVerses[0]]!), findsOneWidget);
      expect(
        find.text('الواحدي، «شرح ديوان المتنبي» · OpenITI · CC BY-NC-SA 4.0'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(CommentarySheet.nextButton));
      await tester.pumpAndSettle();
      expect(find.text(azmComments[azmVerses[1]]!), findsOneWidget);
      await tester.tap(find.byKey(CommentarySheet.previousButton));
      await tester.pumpAndSettle();
      expect(find.text(azmComments[azmVerses[0]]!), findsOneWidget);
      // At the first verse there is none before.
      await tester.tap(find.byKey(CommentarySheet.previousButton));
      await tester.pumpAndSettle();
      expect(find.text(azmComments[azmVerses[0]]!), findsOneWidget);
      await tester.tap(find.byKey(CommentarySheet.closeButton));
      await tester.pumpAndSettle();
      expect(find.byType(CommentarySheet), findsNothing);
    });

    testWidgets('a verse the commentary does not explain: no «الشرح»', (
      tester,
    ) async {
      await openPoem(tester, commentary: true);
      final fourth = find.byKey(PoemScreen.verseKey(azmVerses[2] + 1));
      await tester.ensureVisible(fourth);
      await tester.tap(fourth);
      await tester.pumpAndSettle();
      expect(find.byKey(VerseSheet.weighAction), findsOneWidget);
      expect(find.byKey(VerseSheet.commentaryAction), findsNothing);
    });

    group('the hint under it promises what the sheet of a verse offers', () {
      Future<void> expectHint(
        WidgetTester tester, {
        required bool commentary,
        int? verse,
      }) async {
        expect(
          tester.widget<Text>(find.byKey(PoemScreen.hint)).data,
          commentary ? Strings.verseHintWithCommentary : Strings.verseHint,
        );
        // The verse given, or the first of the poem.
        final tile = verse != null
            ? find.byKey(PoemScreen.verseKey(verse))
            : find.byWidgetPredicate((widget) {
                final key = widget.key;
                return key is ValueKey<String> &&
                    key.value.startsWith('verse-');
              }).first;
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pumpAndSettle();
        expect(find.byKey(VerseSheet.weighAction), findsOneWidget);
        expect(
          find.byKey(VerseSheet.commentaryAction),
          commentary ? findsOneWidget : findsNothing,
        );
      }

      testWidgets('a commentary to download: named, and the sheet offers '
          'the download', (tester) async {
        await openPoem(tester);
        await expectHint(tester, verse: azmVerses[0], commentary: true);
        expect(find.textContaining(Strings.downloadCommentary), findsOneWidget);
      });

      testWidgets('a commentary on the device that explains verses of the '
          'poem: named', (tester) async {
        await openPoem(tester, commentary: true);
        await expectHint(tester, verse: azmVerses[0], commentary: true);
        expect(find.text('شرح الواحدي لهذا البيت'), findsOneWidget);
      });

      testWidgets('a commentary on the device that explains none of the '
          'poem: «المس أي بيت لتزنه.»', (tester) async {
        final files = testLibraryFiles();
        installCommentary(files, mutanabbiCommentary, azmComments);
        await _start(
          tester,
          files: files,
          location: AppRoutes.poem('0354mutanabbi', azmPoem - 1),
        );
        await expectHint(tester, commentary: false);
      });

      testWidgets('a diwan with no commentary: «المس أي بيت لتزنه.»', (
        tester,
      ) async {
        await _start(
          tester,
          location: AppRoutes.poem(_abuFiras, _detachedPoem),
        );
        expect(Strings.verseHint, 'المس أي بيت لتزنه.');
        await expectHint(tester, verse: _detachedVerse, commentary: false);
      });
    });

    group('a «و» the source sets apart from its word', () {
      testWidgets('is joined to it in the poem, in the sheet of the verse '
          'and when the verse is weighed', (tester) async {
        await _start(
          tester,
          location: AppRoutes.poem(_abuFiras, _detachedPoem),
        );
        // The pack has «و كان بدرا له ضياء».
        expect(find.text('وكان بدرا له ضياء'), findsOneWidget);
        expect(find.textContaining('و كان'), findsNothing);
        await tester.tap(find.byKey(PoemScreen.verseKey(_detachedVerse)));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(VerseSheet),
            matching: find.text('وكان بدرا له ضياء'),
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(VerseSheet.weighAction));
        await tester.pumpAndSettle();
        expect(find.byType(ResultScreen), findsOneWidget);
        await goBack(tester);
        String field(Key key) =>
            tester.widget<TextField>(find.byKey(key)).controller!.text;
        expect(field(InputScreen.sadrField), 'كان قضيبا له انثناء');
        expect(field(InputScreen.ajuzField), 'وكان بدرا له ضياء');
      });
    });

    testWidgets('on a wide screen the halves stand side by side', (
      tester,
    ) async {
      // Wide enough for the halves in the square glyphs of the test font.
      await openPoem(tester, size: const Size(1600, 900));
      final halves = find.descendant(
        of: find.byKey(PoemScreen.verseKey(azmVerses[0])),
        matching: find.byType(VerseHalves),
      );
      expect(
        find.descendant(of: halves, matching: find.byType(Row)),
        findsOneWidget,
      );
      final sadr = tester.getRect(find.text('على قدر أهل العزم تأتي العزائم'));
      final ajuz = tester.getRect(find.text('وتأتي على قدر الكرام المكارم'));
      expect(sadr.top, ajuz.top);
      expect(sadr.left, greaterThan(ajuz.right));
    });

    testWidgets('on a phone they are stacked: the first at the right, the '
        'second at the left', (tester) async {
      await openPoem(tester);
      final sadr = tester.getRect(find.text('على قدر أهل العزم تأتي العزائم'));
      final ajuz = tester.getRect(find.text('وتأتي على قدر الكرام المكارم'));
      expect(ajuz.top, greaterThan(sadr.top));
    });
  });

  group('the search', () {
    Future<void> search(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(LibrarySearchScreen.field), text);
      await tester.pump(LibrarySearchScreen.pause);
      await tester.pumpAndSettle();
    }

    String count(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(LibrarySearchScreen.countLine)).data!;

    testWidgets('the word itself, then with its particles and pronouns', (
      tester,
    ) async {
      await _start(tester, location: AppRoutes.librarySearch);
      await search(tester, 'قلب');
      expect(count(tester), endsWith(Strings.inDiwansOnDevice));
      final exact = count(tester);
      await tester.tap(find.text(Strings.withAffixes));
      await tester.pumpAndSettle();
      expect(count(tester), isNot(exact));
      // The words found are marked.
      expect(
        find.descendant(
          of: find.byKey(LibrarySearchScreen.result(0)),
          matching: find.byType(Container),
        ),
        findsWidgets,
      );
    });

    testWidgets('a result opens its poem at the verse', (tester) async {
      await _start(tester, location: AppRoutes.librarySearch);
      await search(tester, 'العزم تأتي العزائم');
      await tester.tap(find.byKey(LibrarySearchScreen.result(0)));
      await tester.pumpAndSettle();
      expect(find.byType(PoemScreen), findsOneWidget);
      final tile = tester.widget<Material>(
        find.byKey(PoemScreen.verseKey(azmVerses[0])),
      );
      expect(tile.color, isNot(Colors.transparent));
    });

    testWidgets('twenty at a time, and the line at the end', (tester) async {
      await _start(tester, location: AppRoutes.librarySearch);
      await search(tester, 'قلب');
      final scroll = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(LibrarySearchScreen.result(25)),
        400,
        scrollable: scroll,
      );
      expect(find.byKey(LibrarySearchScreen.result(25)), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(LibrarySearchScreen.endLine),
        2000,
        maxScrolls: 200,
        scrollable: scroll,
      );
      expect(find.text(Strings.downloadMoreToSearch), findsOneWidget);
    });

    testWidgets('nothing found: said so', (tester) async {
      await _start(tester, location: AppRoutes.librarySearch);
      await search(tester, 'زززز');
      expect(count(tester), '${Strings.noResults} ${Strings.inDiwansOnDevice}');
    });

    testWidgets('a «و» the source sets apart: found by the word joined or '
        'apart, shown joined, and marked on the letters asked for', (
      tester,
    ) async {
      await _start(tester, location: AppRoutes.librarySearch);
      final first = find.byKey(LibrarySearchScreen.result(0));
      Finder marked(String word) =>
          find.descendant(of: first, matching: find.text(word));
      // The pack of أبو فراس holds «و تهتز في المشي لا من طرب».
      for (final text in ['وتهتز المشي', 'و تهتز المشي']) {
        await search(tester, text);
        expect(count(tester), startsWith(resultCount.count(1)), reason: text);
        expect(marked('وتهتز'), findsOneWidget, reason: text);
        expect(marked('المشي'), findsOneWidget, reason: text);
        final texts = _texts(tester, first);
        expect(texts.any((t) => t.contains('لا من طرب')), isTrue);
        expect(texts.any((t) => t.contains('و تهتز')), isFalse);
      }
      // The word alone finds it too, as it did; its «و» is written with it
      // and left out of the mark.
      await search(tester, 'تهتز المشي');
      expect(count(tester), startsWith(resultCount.count(1)));
      expect(marked('تهتز'), findsOneWidget);
      expect(marked('وتهتز'), findsNothing);
      final texts = _texts(tester, first);
      expect(
        texts.any((t) => t.startsWith('و') && !t.startsWith('و ')),
        isTrue,
      );
      expect(texts.any((t) => t.contains('و تهتز')), isFalse);
      // With its particles, the «و» is one of them: marked whole.
      await tester.tap(find.text(Strings.withAffixes));
      await tester.pumpAndSettle();
      expect(marked('وتهتز'), findsOneWidget);
    });

    test('the count agrees with its number', () {
      expect(resultCount.count(1), 'نتيجة واحدة');
      expect(resultCount.count(2), 'نتيجتان');
      expect(resultCount.count(7), '٧ نتائج');
      expect(resultCount.count(24), '٢٤ نتيجة');
    });
  });

  group('the settings', () {
    testWidgets('the space, the downloaded diwans, the sources', (
      tester,
    ) async {
      final files = await _start(
        tester,
        fetcher: TestFetcher({'$_shanfara.db.gz': _gz}),
      );
      containerOf(tester).read(routerProvider).push(AppRoutes.settings);
      await tester.pumpAndSettle();
      expect(find.text(Strings.spaceUsed), findsOneWidget);
      expect(find.text(Strings.networkNote), findsOneWidget);
      // Nothing downloaded: nothing to delete.
      await tester.tap(find.byKey(SettingsScreen.deleteDownloadedTile));
      await tester.pumpAndSettle();
      expect(find.text(Strings.deleteDownloadedQuestion), findsNothing);

      // One diwan downloaded, then deleted from the settings.
      containerOf(tester)
          .read(downloadsProvider.notifier)
          .start(
            pack: _shanfara,
            url: 'https://example.org/$_shanfara.db.gz',
            bytes: _gz.length,
            sha256: _gzSha,
          );
      await tester.pumpAndSettle();
      expect(files.isOnDevice(_shanfara), isTrue);
      await tester.tap(find.byKey(SettingsScreen.deleteDownloadedTile));
      await tester.pumpAndSettle();
      expect(find.text(Strings.deleteDownloadedQuestion), findsOneWidget);
      await tester.tap(find.text(Strings.delete));
      await tester.pumpAndSettle();
      expect(files.isOnDevice(_shanfara), isFalse);

      await tester.tap(find.byKey(SettingsScreen.sourcesTile));
      await tester.pumpAndSettle();
      expect(find.byType(SourcesScreen), findsOneWidget);
      expect(find.textContaining('التطبيق مجاني'), findsOneWidget);
      expect(find.textContaining('CC BY-NC-SA 4.0'), findsWidgets);
      expect(find.textContaining('doi:10.5281/zenodo.17767721'), findsWidgets);
    });
  });

  testWidgets('sharing a verse goes through the share sheet of the system', (
    tester,
  ) async {
    final shared = <String>[];
    setScreen(tester, _phone);
    await pumpApp(
      tester,
      overrides: [
        shareTextProvider.overrideWithValue((text) async => shared.add(text)),
      ],
    );
    containerOf(tester)
        .read(routerProvider)
        .go(AppRoutes.poem('0354mutanabbi', azmPoem));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PoemScreen.verseKey(azmVerses[0])));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(VerseSheet.shareAction));
    await tester.pumpAndSettle();
    expect(shared, [
      'على قدر أهل العزم تأتي العزائم\nوتأتي على قدر الكرام المكارم\n— المتنبي',
    ]);
  });
}
