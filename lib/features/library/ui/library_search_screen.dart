import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/page_scroll.dart';
import '../../../core/widgets/segmented_control.dart';
import '../data/arabic_search.dart';
import '../data/catalog.dart';
import '../data/packs.dart';
import '../library_providers.dart';
import 'library_widgets.dart';

/// The search over the verses of the diwans on the device.
class LibrarySearchScreen extends ConsumerStatefulWidget {
  const LibrarySearchScreen({super.key});

  static const Key field = Key('library-search-field');
  static const Key countLine = Key('library-search-count');
  static const Key endLine = Key('library-search-end');
  static Key result(int n) => ValueKey('result-$n');

  /// How many results are shown at a time, and how long the typing must
  /// pause before the search runs.
  static const int page = 20;
  static const Duration pause = Duration(milliseconds: 250);

  @override
  ConsumerState<LibrarySearchScreen> createState() =>
      _LibrarySearchScreenState();
}

class _LibrarySearchScreenState extends ConsumerState<LibrarySearchScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  WordMatch _match = WordMatch.exact;
  Timer? _timer;
  SearchResults _results = SearchResults.none;
  SearchQuery? _query;
  int _shown = LibrarySearchScreen.page;
  int _runs = 0;

  @override
  void initState() {
    super.initState();
    _text.addListener(_schedule);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(LibrarySearchScreen.pause, _run);
  }

  Future<void> _run() async {
    final run = ++_runs;
    final query = SearchQuery(_text.text, _match);
    if (query.isEmpty) {
      setState(() {
        _query = null;
        _results = SearchResults.none;
      });
      return;
    }
    final catalog = await ref.read(catalogProvider.future);
    final packs = ref.read(packsOnDeviceProvider);
    final paths = <(String, String)>[];
    for (final d in catalog.diwans) {
      if (!d.isOnDevice(packs)) continue;
      paths.add((d.pack, await ref.read(packPathProvider(d.pack).future)));
    }
    final results = await ref.read(searchRunnerProvider)(
      SearchJob(packs: paths, text: _text.text, match: _match),
    );
    if (!mounted || run != _runs) return;
    setState(() {
      _query = query;
      _results = results;
      _shown = LibrarySearchScreen.page;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final catalog = ref.watch(catalogProvider).value;
    final query = _query;
    final hits = _results.hits;
    final shown = hits.take(_shown).toList();
    final more = _shown < hits.length;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              sliver: SliverList.list(
                children: [
                  const PageHeader(title: Strings.libraryTitle),
                  const SizedBox(height: AppSpacing.x8),
                  VerseSearchField(
                    key: LibrarySearchScreen.field,
                    hint: Strings.searchVerses,
                    controller: _text,
                    focusNode: _focus,
                    autofocus: true,
                  ),
                  const SizedBox(height: AppSpacing.x12),
                  SegmentedControl<WordMatch>(
                    segments: const [
                      (WordMatch.exact, Strings.exactWord),
                      (WordMatch.withAffixes, Strings.withAffixes),
                    ],
                    selected: _match,
                    onChanged: (match) {
                      setState(() => _match = match);
                      _run();
                    },
                  ),
                  if (query != null) ...[
                    const SizedBox(height: AppSpacing.x16),
                    Text(
                      _results.total == 0
                          ? '${Strings.noResults} ${Strings.inDiwansOnDevice}'
                          : '${resultCount.count(_results.total)} '
                                '${Strings.inDiwansOnDevice}',
                      key: LibrarySearchScreen.countLine,
                      style: typography.label.regular.colored(palette.text2),
                    ),
                    const SizedBox(height: AppSpacing.x12),
                  ],
                ],
              ),
            ),
            if (query != null)
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                sliver: SliverList.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, n) {
                    // The end of what is shown: the next page comes.
                    if (more && n == shown.length - 1) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          setState(() => _shown += LibrarySearchScreen.page);
                        }
                      });
                    }
                    return CardSegment(
                      place: cardPlace(n, shown.length),
                      child: _Result(
                        key: LibrarySearchScreen.result(n),
                        hit: shown[n],
                        diwan: catalog?.byPack(shown[n].pack),
                        query: query,
                      ),
                    );
                  },
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.x12,
                AppSpacing.page,
                PageScroll.bottomPaddingOf(context),
              ),
              sliver: SliverToBoxAdapter(
                child: query == null || more
                    ? const SizedBox.shrink()
                    : Text(
                        Strings.downloadMoreToSearch,
                        key: LibrarySearchScreen.endLine,
                        textAlign: TextAlign.center,
                        style: typography.caption.colored(palette.text2),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({
    super.key,
    required this.hit,
    required this.diwan,
    required this.query,
  });

  final SearchHit hit;
  final LibraryDiwan? diwan;
  final SearchQuery query;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final diwan = this.diwan;
    return InkWell(
      onTap: () =>
          context.go(AppRoutes.poem(hit.pack, hit.poemId, verse: hit.verseId)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.card,
          vertical: AppSpacing.x12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VerseHalves(
              sadr: hit.sadr,
              ajuz: hit.ajuz,
              style: typography.verseResult,
              highlight: query.matches,
            ),
            if (diwan != null) ...[
              const SizedBox(height: AppSpacing.x2),
              Text(
                '${diwan.poet.name} · ${diwan.title}',
                style: typography.caption.colored(palette.text2),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
