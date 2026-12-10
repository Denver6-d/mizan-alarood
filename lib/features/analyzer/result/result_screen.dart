import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/page_scroll.dart';
import '../../../core/widgets/system_inset_strip.dart';
import '../../../core/widgets/texts.dart';
import '../../history/history.dart';
import '../../saved/saved_verses.dart';
import '../input/verse_draft.dart';
import '../verse_text.dart';
import 'analysis_providers.dart';
import 'result_models.dart';
import 'result_share.dart';
import 'result_widgets.dart';
import 'undiacritized_view.dart';

/// النتيجة: what was found about one verse.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key, required this.verse});

  final VerseText verse;

  static const Key shareButton = Key('share-button');
  static const Key saveButton = Key('save-button');

  /// Whether [view] is a result: a verse that was weighed, sound or broken.
  static bool _isResult(AnalysisView view) =>
      view.state == ResultState.valid || view.state == ResultState.broken;

  /// Back to the input with the verse in its fields and the cursor in the
  /// first word that lacks tashkeel.
  void _completeTashkeel(
    BuildContext context,
    WidgetRef ref,
    AnalysisView view,
  ) {
    final first = view.firstMissing;
    ref
        .read(verseDraftProvider.notifier)
        .show(
          VerseDraft.atWord(
            VerseText(view.sadr, view.ajuz),
            half: first?.half ?? 0,
            word: first?.word,
          ),
        );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.analyzer);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(analysisProvider(verse));
    // Every verse that was weighed goes to the top of the history.
    ref.listen(analysisProvider(verse), (_, next) {
      final view = next.value;
      if (view == null || !_isResult(view)) return;
      ref
          .read(historyProvider.notifier)
          .record(
            HistoryEntry(
              sadr: view.sadr,
              ajuz: view.ajuz,
              headline: view.headline,
              fits: view.fits,
            ),
          );
    });

    final view = result.value;
    final saved = ref.watch(savedVersesProvider).contains(verse);
    return Scaffold(
      appBar: AppTopBar(
        title: Strings.resultTitle,
        actions: [
          if (view != null && _isResult(view)) ...[
            AppIconButton(
              key: shareButton,
              icon: Icons.ios_share_outlined,
              label: Strings.share,
              onPressed: () => ref.read(shareTextProvider)(shareTextOf(view)),
            ),
            AppIconButton(
              key: saveButton,
              icon: saved
                  ? Icons.bookmark_added_outlined
                  : Icons.bookmark_border_outlined,
              label: saved ? Strings.unsave : Strings.save,
              color: saved ? context.palette.primary : null,
              onPressed: () =>
                  ref.read(savedVersesProvider.notifier).toggle(verse),
            ),
          ],
        ],
      ),
      bottomNavigationBar: const SystemInsetStrip(),
      body: result.when(
        data: (view) => switch (view.state) {
          ResultState.undiacritized => UndiacritizedView(
            view: view,
            onComplete: () => _completeTashkeel(context, ref, view),
          ),
          ResultState.empty => const _Message(Strings.nothingToScan),
          ResultState.valid || ResultState.broken => ResultView(view: view),
        },
        loading: () => const _Message(Strings.analyzing, busy: true),
        error: (_, _) => const _Message(Strings.analysisFailed),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.busy = false});

  final String text;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy) ...[
              const CircularProgressIndicator(),
              const SizedBox(height: AppSpacing.x16),
            ],
            Text(
              text,
              textAlign: TextAlign.center,
              style: context.typography.body.colored(context.palette.text2),
            ),
          ],
        ),
      ),
    );
  }
}

/// The result of one analysis, laid out: a sound verse or a broken one.
class ResultView extends StatefulWidget {
  const ResultView({super.key, required this.view});

  final AnalysisView view;

  @override
  State<ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends State<ResultView> {
  /// The foot that was tapped: its half and its place in it.
  ({int half, int foot})? _selected;
  bool _showArudiWriting = false;

  void _onFootTap(int half, int foot) {
    final tapped = (half: half, foot: foot);
    setState(() => _selected = _selected == tapped ? null : tapped);
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final selected = _selected;
    final fit = view.fit;
    final breakInfo = view.breakInfo;
    final qafiya = view.qafiya;
    final scanned = [
      for (final (index, half) in view.halves.indexed)
        if (half.feet.isNotEmpty) index,
    ];
    return PageScroll(
      children: [
        if (view.hasMissingBanner) ...[
          MissingBanner(words: view.missingWords),
          const SizedBox(height: AppSpacing.stack),
        ],
        VerseCard.result(
          halves: view.halves,
          highlightedHalf: selected?.half,
          highlightedWords: selected == null
              ? const {}
              : view.halves[selected.half].feet[selected.foot].wordIndexes,
        ),
        const SizedBox(height: AppSpacing.x16),
        StatusLine(sound: fit != null),
        const SizedBox(height: AppSpacing.x4),
        if (fit != null)
          MeterHeading(
            title: '${Strings.meterPrefix} ${fit.meter}',
            lines: [
              fit.summary,
              if (fit.alternatives.isNotEmpty)
                '${Strings.alsoPossible}: '
                    '${fit.alternatives.join(Strings.changeSeparator)}',
            ],
          ),
        if (breakInfo != null) ...[
          MeterHeading(
            title: '${Strings.nearestMeter}: ${breakInfo.meter}',
            lines: [breakInfo.summary],
          ),
          for (final mismatch in breakInfo.mismatches) ...[
            const SizedBox(height: AppSpacing.stack),
            BreakCard(mismatch: mismatch),
          ],
        ],
        for (final h in scanned) ...[
          const SectionGap(),
          FeetSection(
            halfIndex: h,
            half: view.halves[h],
            selectedFoot: selected?.half == h ? selected!.foot : null,
            onFootTap: (foot) => _onFootTap(h, foot),
          ),
        ],
        if (scanned.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.titleGap),
          Text(
            Strings.tapFootHint,
            style: context.typography.caption.colored(context.palette.text2),
          ),
        ],
        const SectionGap(),
        ArudiWritingCard(
          halves: view.halves,
          expanded: _showArudiWriting,
          onChanged: (value) => setState(() => _showArudiWriting = value),
        ),
        if (qafiya != null) ...[
          const SectionGap(),
          Section(
            title: Strings.qafiya,
            child: QafiyaCard(qafiya: qafiya),
          ),
        ],
        if (view.notes.isNotEmpty) ...[
          const SectionGap(),
          NotesCard(notes: view.notes),
        ],
      ],
    );
  }
}
