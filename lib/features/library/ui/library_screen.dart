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
import '../data/catalog.dart';
import '../library_providers.dart';
import 'library_widgets.dart';

/// المكتبة: the diwans on the device and those to download, by era.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  static const Key searchLauncher = Key('library-search');
  static const Key onDeviceCard = Key('library-on-device');
  static const Key showAllLink = Key('library-show-all');
  static const Key deleteAction = Key('library-delete');

  static Key eraChip(String? era) => ValueKey('era-${era ?? 'all'}');
  static Key diwanRow(String pack) => ValueKey('diwan-$pack');
  static Key downloadRow(String pack) => ValueKey('download-$pack');

  /// How many diwans on the device are shown before «الكل».
  static const int firstFew = 4;

  /// The bundled diwans shown first, before the others by date.
  static const List<String> featured = [
    '0354mutanabbi',
    '0001imruqaysibnhujr',
    '0231abutamam',
    '0449abucalamacarri',
  ];

  /// The diwans on the device in the order shown: those downloaded, the
  /// featured ones, then the rest by date.
  static List<LibraryDiwan> onDeviceOrder(Iterable<LibraryDiwan> diwans) {
    int rank(LibraryDiwan d) {
      if (!d.core) return -1;
      final n = featured.indexOf(d.pack);
      return n < 0 ? featured.length : n;
    }

    final list = diwans.toList();
    final order = {for (final (n, d) in list.indexed) d.pack: n};
    return list..sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : order[a.pack]!.compareTo(order[b.pack]!);
    });
  }

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String? _era;
  bool _showAll = false;

  Future<void> _offerDelete(LibraryDiwan diwan) async {
    final delete = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      builder: (context) {
        final palette = context.palette;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.x8,
              AppSpacing.page,
              AppSpacing.x16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: AppSpacing.x12),
                Text(
                  '${Strings.diwanOf} ${diwan.poet.name}',
                  style: context.typography.label.colored(palette.text2),
                ),
                const SizedBox(height: AppSpacing.x4),
                InkWell(
                  key: LibraryScreen.deleteAction,
                  onTap: () => Navigator.of(context).pop(true),
                  borderRadius: BorderRadius.circular(AppRadii.field),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.cardRow,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: AppSizes.icon,
                          color: palette.danger,
                        ),
                        const SizedBox(width: AppSpacing.x12),
                        Expanded(
                          child: Text(
                            Strings.deleteDiwan,
                            style: context.typography.body.medium.colored(
                              palette.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (delete != true || !mounted) return;
    final packs = ref.read(packsOnDeviceProvider.notifier);
    packs.delete(diwan.pack);
    final commentary = diwan.commentary?.pack;
    if (commentary != null) packs.delete(commentary);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(Strings.diwanDeleted)));
  }

  void _download(LibraryDiwan diwan) {
    final url = diwan.url;
    if (url == null) return;
    ref
        .read(downloadsProvider.notifier)
        .start(
          pack: diwan.pack,
          url: url,
          bytes: diwan.bytes,
          sha256: diwan.sha256,
        );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final catalog = ref.watch(catalogProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: catalog.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Text(
              '$error',
              style: typography.bodySmall.colored(palette.text2),
            ),
          ),
          data: _content,
        ),
      ),
    );
  }

  Widget _content(LibraryCatalog catalog) {
    final palette = context.palette;
    final typography = context.typography;
    final packs = ref.watch(packsOnDeviceProvider);
    final downloads = ref.watch(downloadsProvider);
    bool shown(LibraryDiwan d) => _era == null || d.poet.era == _era;
    final onDevice = LibraryScreen.onDeviceOrder([
      for (final d in catalog.diwans)
        if (d.isOnDevice(packs) && shown(d)) d,
    ]);
    final toDownload = [
      for (final d in catalog.diwans)
        if (!d.isOnDevice(packs) && shown(d)) d,
    ];
    final listed = _showAll
        ? onDevice
        : onDevice.take(LibraryScreen.firstFew).toList();

    String deviceLine(LibraryDiwan d) =>
        [d.poet.era, ?diedLine(d.poet), verseCount.count(d.verses)].join(' · ');
    String downloadIdleLine(LibraryDiwan d) =>
        '${diedLine(d.poet) ?? d.poet.era} · ${arabicFileSize(d.bytes)}';

    return PageScroll(
      top: 0,
      children: [
        const PageHeader(title: Strings.libraryTitle),
        Text(
          '${diwanCount.count(catalog.diwans.length)} من الشعر العربي القديم',
          style: typography.label.regular.colored(palette.text2),
        ),
        const SizedBox(height: AppSpacing.x16),
        VerseSearchField(
          key: LibraryScreen.searchLauncher,
          hint: Strings.searchVerses,
          onTap: () => context.go(AppRoutes.librarySearch),
        ),
        const SizedBox(height: AppSpacing.x16),
        _EraChips(
          eras: catalog.eras,
          selected: _era,
          onSelected: (era) => setState(() => _era = era),
        ),
        if (onDevice.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.x16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Expanded(child: SectionTitle(Strings.onDevice)),
              if (!_showAll && onDevice.length > LibraryScreen.firstFew)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.titleGap),
                  child: InkWell(
                    key: LibraryScreen.showAllLink,
                    onTap: () => setState(() => _showAll = true),
                    child: Text(
                      '${Strings.showAll} (${arabicNumber(onDevice.length)})',
                      style: typography.label.colored(palette.primary),
                    ),
                  ),
                ),
            ],
          ),
          RowsCard(
            key: LibraryScreen.onDeviceCard,
            rows: [
              for (final d in listed)
                DiwanRow(
                  key: LibraryScreen.diwanRow(d.pack),
                  letter: poetLetter(d.poet.name),
                  name: d.poet.name,
                  line: deviceLine(d),
                  trailing: [
                    if (d.commentary != null) const CommentaryBadge(),
                    const OnwardArrow(),
                  ],
                  onTap: () => context.go(AppRoutes.diwan(d.pack)),
                  onLongPress: d.core ? null : () => _offerDelete(d),
                ),
            ],
          ),
        ],
        if (toDownload.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.x16),
          const SectionTitle(Strings.toDownload),
          Text(
            Strings.downloadOnce,
            style: typography.caption.colored(palette.text2),
          ),
          for (final era in catalog.eras)
            if (toDownload.any((d) => d.poet.era == era)) ...[
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.x12,
                  bottom: AppSpacing.x8,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    era,
                    style: typography.caption.medium.colored(palette.text3),
                  ),
                ),
              ),
              RowsCard(
                rows: [
                  for (final d in toDownload)
                    if (d.poet.era == era)
                      _downloadRow(d, downloads[d.pack], downloadIdleLine(d)),
                ],
              ),
            ],
        ],
      ],
    );
  }

  Widget _downloadRow(LibraryDiwan d, DownloadState? state, String idle) {
    final (line, color) = downloadLine(context, state, idle);
    return DiwanRow(
      key: LibraryScreen.downloadRow(d.pack),
      letter: poetLetter(d.poet.name),
      name: d.poet.name,
      line: line,
      lineColor: color,
      muted: true,
      onTap: state is DownloadFailed ? () => _download(d) : null,
      trailing: [
        DownloadButton(
          state: state,
          what: '${Strings.diwanOf} ${d.poet.name}',
          onStart: () => _download(d),
          onCancel: () => ref.read(downloadsProvider.notifier).cancel(d.pack),
        ),
      ],
    );
  }
}

/// The eras to choose from: all, or one.
class _EraChips extends StatelessWidget {
  const _EraChips({
    required this.eras,
    required this.selected,
    required this.onSelected,
  });

  final List<String> eras;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    Widget chip(String? era) {
      final on = era == selected;
      return Semantics(
        button: true,
        selected: on,
        child: InkWell(
          key: LibraryScreen.eraChip(era),
          onTap: () => onSelected(era),
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.chip),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.chip),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? palette.primaryTint : palette.surface,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: on ? palette.primary : palette.border,
                width: AppSizes.border,
              ),
            ),
            child: Text(
              era ?? Strings.allEras,
              maxLines: 1,
              style: on
                  ? typography.label.semiBold.colored(palette.primary)
                  : typography.label.regular.colored(palette.text),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (n, era) in [null, ...eras].indexed) ...[
            if (n > 0) const SizedBox(width: AppSpacing.x8),
            chip(era),
          ],
        ],
      ),
    );
  }
}
