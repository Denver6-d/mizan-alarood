import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/arabic_text.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/page_scroll.dart';
import '../../../core/widgets/texts.dart';
import '../data/arabic_search.dart';
import '../data/catalog.dart';
import '../data/packs.dart';
import '../library_providers.dart';
import 'library_widgets.dart';

/// A diwan: its poet, its commentary, and its poems.
class DiwanScreen extends ConsumerStatefulWidget {
  const DiwanScreen({super.key, required this.pack});

  final String pack;

  static const Key commentaryCard = Key('diwan-commentary');
  static const Key searchField = Key('diwan-search');
  static Key poemRow(int id) => ValueKey('poem-$id');

  @override
  ConsumerState<DiwanScreen> createState() => _DiwanScreenState();
}

class _DiwanScreenState extends ConsumerState<DiwanScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();

  /// The poems the search finds; null with nothing searched.
  Set<int>? _found;

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearch);
  }

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _onSearch() async {
    final query = SearchQuery(_search.text, WordMatch.withAffixes);
    if (query.isEmpty) {
      if (_found != null) setState(() => _found = null);
      return;
    }
    final path = await ref.read(packPathProvider(widget.pack).future);
    final found = poemsMatching(path, query);
    if (mounted && _search.text.isNotEmpty) setState(() => _found = found);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final catalog = ref.watch(catalogProvider).value;
    final diwan = catalog?.byPack(widget.pack);
    if (diwan == null) {
      return Scaffold(
        appBar: const AppTopBar(title: Strings.libraryTitle),
        body: catalog == null
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: Text(
                  Strings.noPoemFound,
                  style: context.typography.body.colored(palette.text2),
                ),
              ),
      );
    }
    final poems = ref.watch(poemsProvider(widget.pack));
    final found = _found;
    final shown = [
      for (final poem in poems.value ?? const <PoemSummary>[])
        if (found == null || found.contains(poem.id)) poem,
    ];
    return Scaffold(
      appBar: AppTopBar(title: '${Strings.diwanOf} ${diwan.poet.name}'),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.x8,
              AppSpacing.page,
              0,
            ),
            sliver: SliverList.list(
              children: [
                _Heading(diwan: diwan),
                if (diwan.commentary case final commentary?) ...[
                  const SizedBox(height: AppSpacing.x20),
                  CommentaryCard(
                    key: DiwanScreen.commentaryCard,
                    commentary: commentary,
                  ),
                ],
                const SizedBox(height: AppSpacing.x20),
                VerseSearchField(
                  key: DiwanScreen.searchField,
                  hint: Strings.searchDiwan,
                  controller: _search,
                  focusNode: _focus,
                ),
                const SizedBox(height: AppSpacing.x20),
                const SectionTitle(Strings.poems),
                if (poems.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.section),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (shown.isEmpty)
                  Text(
                    Strings.noPoemFound,
                    textAlign: TextAlign.center,
                    style: context.typography.bodySmall.colored(palette.text2),
                  ),
              ],
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              PageScroll.bottomPaddingOf(context),
            ),
            sliver: SliverList.builder(
              itemCount: shown.length,
              itemBuilder: (context, n) => CardSegment(
                place: cardPlace(n, shown.length),
                child: _PoemRow(
                  key: DiwanScreen.poemRow(shown[n].id),
                  poem: shown[n],
                  onTap: () =>
                      context.go(AppRoutes.poem(widget.pack, shown[n].id)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.diwan});

  final LibraryDiwan diwan;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final poet = diwan.poet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(poet.name, style: typography.meterTitle),
        ),
        const SizedBox(height: AppSpacing.x2),
        Text(
          [
            ?poet.kunya,
            poet.era,
            ?diedLine(poet),
            verseCount.count(diwan.verses),
          ].join(' · '),
          style: typography.bodySmall.colored(palette.text2),
        ),
      ],
    );
  }
}

/// The commentary of a diwan: who wrote it, and whether it is on the
/// device, with the way to download it if not.
class CommentaryCard extends ConsumerWidget {
  const CommentaryCard({super.key, required this.commentary});

  final LibraryCommentary commentary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final typography = context.typography;
    final pack = commentary.pack!;
    final onDevice = ref.watch(packsOnDeviceProvider).contains(pack);
    final state = ref.watch(downloadsProvider)[pack];
    void start() => ref
        .read(downloadsProvider.notifier)
        .start(
          pack: pack,
          url: commentary.url!,
          bytes: commentary.bytes!,
          sha256: commentary.sha256!,
        );
    final Widget line;
    if (onDevice) {
      line = Row(
        children: [
          Icon(
            Icons.check_circle_outline,
            size: AppSizes.statusIcon,
            color: palette.primary,
          ),
          const SizedBox(width: AppSpacing.x4),
          Text(
            Strings.onDevice,
            style: typography.caption.colored(palette.primary),
          ),
        ],
      );
    } else {
      final (text, color) = downloadLine(
        context,
        state,
        arabicFileSize(commentary.bytes ?? 0),
      );
      line = Text(
        text,
        style: typography.caption.colored(color ?? palette.text2),
      );
    }
    return AppCard(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.card,
        AppSpacing.x12,
        AppSpacing.card,
        AppSpacing.x12,
      ),
      child: Row(
        children: [
          Icon(
            Icons.menu_book_outlined,
            size: AppSizes.icon,
            color: palette.primary,
          ),
          const SizedBox(width: AppSpacing.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Strings.commentaryBy} ${commentary.commentator}',
                  style: typography.body.semiBold,
                ),
                line,
              ],
            ),
          ),
          if (!onDevice)
            DownloadButton(
              state: state,
              what: '${Strings.commentaryOf} ${commentary.commentator}',
              onStart: start,
              onCancel: () => ref.read(downloadsProvider.notifier).cancel(pack),
            ),
        ],
      ),
    );
  }
}

class _PoemRow extends StatelessWidget {
  const _PoemRow({super.key, required this.poem, required this.onTap});

  final PoemSummary poem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final titled = poem.title.isNotEmpty;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.cardRow),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.x12,
            AppSpacing.x12,
            AppSpacing.x16,
            AppSpacing.x12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  titled ? poem.title : poem.firstSadr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: titled ? typography.body : typography.verseRow,
                ),
              ),
              const SizedBox(width: AppSpacing.x12),
              const OnwardArrow(),
            ],
          ),
        ),
      ),
    );
  }
}
