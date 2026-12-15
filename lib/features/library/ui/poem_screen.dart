import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/arabic_text.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/buttons.dart';
import '../../analyzer/input/verse_draft.dart';
import '../../analyzer/result/result_share.dart';
import '../../analyzer/verse_text.dart';
import '../data/catalog.dart';
import '../data/packs.dart';
import '../library_providers.dart';
import 'commentary_text.dart';
import 'library_widgets.dart';

/// A poem of a diwan, verse by verse; a verse tapped opens what can be done
/// with it.
class PoemScreen extends ConsumerStatefulWidget {
  const PoemScreen({
    super.key,
    required this.pack,
    required this.poem,
    this.verse,
  });

  final String pack;
  final int poem;

  /// The verse to open the poem at, by its id.
  final int? verse;

  static Key verseKey(int id) => ValueKey('verse-$id');
  static const Key sourceCard = Key('poem-source');
  static const Key subtitle = Key('poem-subtitle');
  static const Key hint = Key('poem-hint');

  @override
  ConsumerState<PoemScreen> createState() => _PoemScreenState();
}

class _PoemScreenState extends ConsumerState<PoemScreen> {
  int? _tapped;
  final Map<int, GlobalKey> _keys = {};
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    _tapped = widget.verse;
  }

  GlobalKey _keyOf(int id) => _keys.putIfAbsent(id, GlobalKey.new);

  void _scrollToVerse() {
    if (_scrolled || widget.verse == null) return;
    _scrolled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[widget.verse]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(target, alignment: 0.3);
      }
    });
  }

  Future<void> _openVerse(PoemText poem, int index, LibraryDiwan diwan) async {
    setState(() => _tapped = poem.verses[index].id);
    final action = await showModalBottomSheet<_VerseAction>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (context) => VerseSheet(verse: poem.verses[index], diwan: diwan),
    );
    if (!mounted || action == null) return;
    final verse = poem.verses[index];
    switch (action) {
      case _VerseAction.weigh:
        ref
            .read(verseDraftProvider.notifier)
            .show(
              VerseDraft(
                verse: VerseText(verse.sadr, verse.ajuz),
                half: 0,
                cursor: verse.sadr.length,
                focus: false,
              ),
            );
        context.go(AppRoutes.analyzer);
        context.push(AppRoutes.result(verse.sadr, verse.ajuz));
      case _VerseAction.commentary:
        await showModalBottomSheet<void>(
          context: context,
          useRootNavigator: true,
          isScrollControlled: true,
          builder: (context) =>
              CommentarySheet(poem: poem, index: index, diwan: diwan),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final diwan = ref.watch(catalogProvider).value?.byPack(widget.pack);
    final poem = ref.watch(poemProvider((widget.pack, widget.poem))).value;
    if (diwan == null || poem == null) {
      return const Scaffold(
        appBar: AppTopBar(title: ''),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    _scrollToVerse();
    final rawi = poem.rawiName;
    final source = poem.source;
    // The hint names the commentary only where the sheet of a verse offers
    // one (see VerseSheet): the diwan has a commentary to download, or the
    // one on the device explains a verse of this poem.
    final commentaryPack = diwan.commentary?.pack;
    final bool offersCommentary;
    if (commentaryPack == null) {
      offersCommentary = false;
    } else if (ref.watch(packsOnDeviceProvider).contains(commentaryPack)) {
      final explained = ref.watch(commentedVersesProvider(commentaryPack));
      offersCommentary = poem.verses.any((v) => explained.contains(v.id));
    } else {
      offersCommentary = true;
    }
    return Scaffold(
      appBar: AppTopBar(
        title: poem.title.isNotEmpty ? poem.title : poem.opening,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // The verse takes what is left of the width beside its number.
          final verseWidth =
              constraints.maxWidth -
              2 * AppSpacing.x12 -
              AppSpacing.x8 -
              AppSpacing.x12 -
              AppSizes.verseNumber -
              AppSpacing.x4;
          final sideBySide = versesFitSideBySide(
            context,
            [for (final v in poem.verses) (v.sadr, v.ajuz)],
            typography.verseReader,
            verseWidth,
          );
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.x12,
              AppSpacing.x4,
              AppSpacing.x12,
              AppSpacing.section + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.x8,
                    0,
                    AppSpacing.x8,
                    AppSpacing.x8,
                  ),
                  child: Text(
                    rawi == null
                        ? diwan.poet.name
                        : '${diwan.poet.name} · $rawi',
                    key: PoemScreen.subtitle,
                    style: typography.label.regular.colored(palette.text2),
                  ),
                ),
                for (final (n, verse) in poem.verses.indexed) ...[
                  if (n > 0) const SizedBox(height: AppSpacing.x4),
                  _VerseTile(
                    key: _keyOf(verse.id),
                    tileKey: PoemScreen.verseKey(verse.id),
                    number: n + 1,
                    verse: verse,
                    sideBySide: sideBySide,
                    tinted: verse.id == _tapped,
                    onTap: () => _openVerse(poem, n, diwan),
                  ),
                ],
                const SizedBox(height: AppSpacing.x8),
                Text(
                  offersCommentary
                      ? Strings.verseHintWithCommentary
                      : Strings.verseHint,
                  key: PoemScreen.hint,
                  textAlign: TextAlign.center,
                  style: typography.caption.colored(palette.text2),
                ),
                const SizedBox(height: AppSpacing.x16),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x8,
                  ),
                  child: Container(
                    key: PoemScreen.sourceCard,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.card,
                      vertical: AppSpacing.x12,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surface2,
                      borderRadius: BorderRadius.circular(AppRadii.field),
                    ),
                    child: Text(
                      '${Strings.sourceLabel}: ${source.name}'
                      '${source.work.isEmpty ? '' : '، ${Strings.from} ${source.work}'}'
                      '\n${Strings.licenceLabel}: ${source.licence}',
                      style: typography.note.colored(palette.text2),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _VerseTile extends StatelessWidget {
  const _VerseTile({
    super.key,
    required this.tileKey,
    required this.number,
    required this.verse,
    required this.sideBySide,
    required this.tinted,
    required this.onTap,
  });

  final Key tileKey;
  final int number;
  final PoemVerse verse;
  final bool sideBySide;
  final bool tinted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final line =
        typography.verseReader.height! * typography.verseReader.fontSize!;
    return Material(
      key: tileKey,
      color: tinted ? palette.primaryTint : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.field),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.x8,
            AppSpacing.x8,
            AppSpacing.x12,
            AppSpacing.x8,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: AppSizes.verseNumber,
                height: MediaQuery.textScalerOf(context).scale(line),
                child: Center(
                  child: Text(
                    arabicDigits(number),
                    style: typography.tabLabel.regular.colored(palette.text3),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.x4),
              Expanded(
                child: VerseHalves(
                  sadr: verse.sadr,
                  ajuz: verse.ajuz,
                  style: typography.verseReader,
                  sideBySide: sideBySide,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _VerseAction { weigh, commentary }

/// What can be done with a verse: weigh it, read its commentary, copy it,
/// share it.
class VerseSheet extends ConsumerWidget {
  const VerseSheet({super.key, required this.verse, required this.diwan});

  final PoemVerse verse;
  final LibraryDiwan diwan;

  static const Key weighAction = Key('verse-weigh');
  static const Key commentaryAction = Key('verse-commentary');
  static const Key copyAction = Key('verse-copy');
  static const Key shareAction = Key('verse-share');

  /// The most of the screen the sheet takes before it scrolls.
  static const double maxHeightShare = 0.9;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final typography = context.typography;
    final commentary = diwan.commentary;
    final pack = commentary?.pack;
    final onDevice =
        pack != null && ref.watch(packsOnDeviceProvider).contains(pack);
    final explained =
        pack != null &&
        ref.watch(commentedVersesProvider(pack)).contains(verse.id);
    final state = pack == null ? null : ref.watch(downloadsProvider)[pack];
    final text = verse.ajuz.isEmpty
        ? verse.sadr
        : '${verse.sadr}\n${verse.ajuz}';

    String commentaryLine() {
      if (onDevice) {
        return '${Strings.commentaryOf} ${commentary!.commentator} ${Strings.forThisVerse}';
      }
      final (line, _) = downloadLine(
        context,
        state,
        '${Strings.downloadCommentary} · ${arabicFileSize(commentary!.bytes ?? 0)}',
      );
      return line;
    }

    // As tall as it needs, up to most of the screen; past that it scrolls.
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * maxHeightShare,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.x8,
            AppSpacing.page,
            AppSpacing.x8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SizedBox(height: AppSpacing.x12),
              Container(
                padding: const EdgeInsets.only(
                  top: AppSpacing.x4,
                  bottom: AppSpacing.x12,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: palette.border,
                      width: AppSizes.border,
                    ),
                  ),
                ),
                child: VerseHalves(
                  sadr: verse.sadr,
                  ajuz: verse.ajuz,
                  style: typography.verseReader,
                ),
              ),
              const SizedBox(height: AppSpacing.x4),
              _SheetAction(
                key: weighAction,
                icon: Icons.balance_outlined,
                title: Strings.weighVerse,
                line: Strings.weighVerseLine,
                onTap: () => Navigator.of(context).pop(_VerseAction.weigh),
              ),
              if (commentary != null &&
                  pack != null &&
                  (!onDevice || explained))
                _SheetAction(
                  key: commentaryAction,
                  icon: Icons.menu_book_outlined,
                  title: Strings.commentary,
                  line: commentaryLine(),
                  lineColor: state is DownloadFailed ? palette.danger : null,
                  onTap: () {
                    if (onDevice) {
                      Navigator.of(context).pop(_VerseAction.commentary);
                    } else if (state is DownloadRunning) {
                      ref.read(downloadsProvider.notifier).cancel(pack);
                    } else {
                      ref
                          .read(downloadsProvider.notifier)
                          .start(
                            pack: pack,
                            url: commentary.url!,
                            bytes: commentary.bytes!,
                            sha256: commentary.sha256!,
                          );
                    }
                  },
                ),
              _SheetAction(
                key: copyAction,
                icon: Icons.copy_outlined,
                title: Strings.copyVerse,
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: text));
                  if (!context.mounted) return;
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.of(context).pop();
                  messenger.showSnackBar(
                    const SnackBar(content: Text(Strings.verseCopied)),
                  );
                },
              ),
              _SheetAction(
                key: shareAction,
                icon: Icons.ios_share,
                title: Strings.shareVerse,
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(shareTextProvider)('$text\n— ${diwan.poet.name}');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.line,
    this.lineColor,
  });

  final IconData icon;
  final String title;
  final String? line;
  final Color? lineColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final line = this.line;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.field),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.cardRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x4,
            vertical: AppSpacing.x8,
          ),
          child: Row(
            children: [
              Icon(icon, size: AppSizes.icon, color: palette.primary),
              const SizedBox(width: AppSpacing.x12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: typography.body.medium),
                    if (line != null)
                      Text(
                        line,
                        style: typography.caption.colored(
                          lineColor ?? palette.text2,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The commentary of a verse, with the way to the verses before and after
/// it in the poem.
class CommentarySheet extends ConsumerStatefulWidget {
  const CommentarySheet({
    super.key,
    required this.poem,
    required this.index,
    required this.diwan,
  });

  final PoemText poem;
  final int index;
  final LibraryDiwan diwan;

  static const Key previousButton = Key('commentary-previous');
  static const Key nextButton = Key('commentary-next');
  static const Key closeButton = Key('commentary-close');
  static const Key text = Key('commentary-text');

  /// How much of the screen the sheet takes.
  static const double heightShare = 0.85;

  @override
  ConsumerState<CommentarySheet> createState() => _CommentarySheetState();
}

class _CommentarySheetState extends ConsumerState<CommentarySheet> {
  late int _index = widget.index;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(int index) {
    setState(() => _index = index);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final commentary = widget.diwan.commentary!;
    final verse = widget.poem.verses[_index];
    final comment = ref.watch(commentProvider((commentary.pack!, verse.id)));
    final last = widget.poem.verses.length - 1;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * CommentarySheet.heightShare,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.x8,
            AppSpacing.page,
            AppSpacing.x16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SizedBox(height: AppSpacing.x4),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        '${Strings.commentaryOf} ${commentary.commentator}',
                        style: typography.screenTitle,
                      ),
                    ),
                  ),
                  AppIconButton(
                    key: CommentarySheet.closeButton,
                    icon: Icons.close_outlined,
                    label: Strings.close,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.x8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.card,
                  vertical: AppSpacing.x8,
                ),
                decoration: BoxDecoration(
                  color: palette.surface2,
                  borderRadius: BorderRadius.circular(AppRadii.field),
                ),
                child: VerseHalves(
                  sadr: verse.sadr,
                  ajuz: verse.ajuz,
                  style: typography.verseReader,
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.only(top: AppSpacing.x16),
                  child: comment == null
                      ? Text(
                          Strings.noCommentary,
                          key: CommentarySheet.text,
                          style: typography.commentary.colored(palette.text2),
                        )
                      : CommentaryText(comment, key: CommentarySheet.text),
                ),
              ),
              const SizedBox(height: AppSpacing.x8),
              Text(
                '${commentary.commentator}، «${commentary.work}» · OpenITI · '
                'CC BY-NC-SA 4.0',
                style: typography.note.colored(palette.text2),
              ),
              const SizedBox(height: AppSpacing.x12),
              Row(
                children: [
                  Expanded(
                    child: _OutlineButton(
                      key: CommentarySheet.previousButton,
                      label: Strings.previousVerse,
                      onPressed: _index > 0 ? () => _go(_index - 1) : null,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x12),
                  Expanded(
                    child: _OutlineButton(
                      key: CommentarySheet.nextButton,
                      label: Strings.nextVerse,
                      onPressed: _index < last ? () => _go(_index + 1) : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          side: BorderSide(color: palette.border, width: AppSizes.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.sheetButton),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x8,
                  vertical: AppSpacing.x4,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: context.typography.bodySmall.medium.colored(
                    enabled ? palette.text : palette.text3,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
