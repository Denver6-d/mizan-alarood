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
import '../input/verse_draft.dart';
import '../suggest/repair.dart';
import '../suggest/suggestion.dart';
import '../verse_text.dart';
import 'analysis_providers.dart';
import 'result_models.dart';
import 'result_share.dart';
import 'result_widgets.dart';
import 'suggestion_view.dart';
import 'undiacritized_view.dart';
import 'verdict_views.dart';

/// النتيجة: what was found about one verse.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key, required this.verse});

  final VerseText verse;

  static const Key shareButton = Key('share-button');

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
            VerseText(view.sadr, view.ajuz, isHalf: view.isHalf),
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

  /// The suggested reading goes to the input, and is analyzed in place of
  /// this verse. It reaches the history only then, as any analyzed verse.
  void _adopt(BuildContext context, WidgetRef ref, SuggestedReading reading) {
    ref
        .read(verseDraftProvider.notifier)
        .show(
          VerseDraft(
            verse: VerseText(reading.sadr, reading.ajuz, isHalf: verse.isHalf),
            half: 0,
            cursor: reading.sadr.length,
            focus: false,
          ),
        );
    // In the meter of the reading adopted, even where the text scans in
    // another the engine would rank first.
    context.pushReplacement(
      AppRoutes.result(
        reading.sadr,
        reading.ajuz,
        meter: reading.meter,
        half: verse.isHalf,
      ),
    );
  }

  /// The corrected verse goes to the input, and is analyzed in place of
  /// the one typed.
  void _adoptRepair(BuildContext context, WidgetRef ref, RepairView repair) {
    ref
        .read(verseDraftProvider.notifier)
        .show(
          VerseDraft(
            verse: VerseText(repair.sadr, repair.ajuz, isHalf: verse.isHalf),
            half: 0,
            cursor: repair.sadr.length,
            focus: false,
          ),
        );
    context.pushReplacement(
      AppRoutes.result(
        repair.sadr,
        repair.ajuz,
        meter: repair.meter,
        half: verse.isHalf,
      ),
    );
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
              meter: view.fit?.meter,
              isHalf: view.isHalf,
            ),
          );
    });

    final view = result.value;
    // A verse typed without its marks: a diacritization is suggested.
    final suggestion = view?.state == ResultState.undiacritized
        ? ref.watch(
            suggestionProvider(
              VerseText(view!.sadr, view.ajuz, isHalf: view.isHalf),
            ),
          )
        : null;
    final suggests = suggestion?.value?.found ?? false;
    // A verse marked in full that does not scan: is it its marks?
    final repair = view?.state == ResultState.broken
        ? ref.watch(
            repairProvider(
              VerseText(view!.sadr, view.ajuz, isHalf: view.isHalf),
            ),
          )
        : null;
    return Scaffold(
      appBar: AppTopBar(
        title: suggests ? Strings.suggestionTitle : Strings.resultTitle,
        actions: [
          if (view != null && _isResult(view)) ...[
            AppIconButton(
              key: shareButton,
              icon: Icons.ios_share_outlined,
              label: Strings.share,
              onPressed: () => ref.read(shareTextProvider)(shareTextOf(view)),
            ),
            // The bookmark comes with the library, where kept verses are
            // found again; savedVersesProvider already keeps them.
          ],
        ],
      ),
      bottomNavigationBar: const SystemInsetStrip(),
      body: result.when(
        data: (view) => switch (view.state) {
          ResultState.undiacritized => switch (suggestion!) {
            AsyncData(value: final s) when s.found => SuggestedTashkeelView(
              suggestion: s,
              onAdopt: (reading) => _adopt(context, ref, reading),
              onMarkMyself: () => _completeTashkeel(context, ref, view),
            ),
            AsyncData(value: final s) => UndiacritizedView(
              view: view,
              onComplete: () => _completeTashkeel(context, ref, view),
              noMeterFound: s.state == SuggestionState.none,
            ),
            // No model, or it failed: the verse has to be marked by hand.
            AsyncError() => UndiacritizedView(
              view: view,
              onComplete: () => _completeTashkeel(context, ref, view),
            ),
            _ => const _Message(Strings.suggesting, busy: true),
          },
          ResultState.empty => const _Message(Strings.nothingToScan),
          ResultState.valid => ResultView(view: view),
          ResultState.broken => switch (repair!) {
            // Its marks: a few words marked otherwise, and it scans.
            AsyncData(value: final r) when r.found => MarkErrorView(
              view: view,
              repair: r,
              onAdopt: () => _adoptRepair(context, ref, r),
            ),
            AsyncLoading() => const _Message(Strings.analyzing, busy: true),
            // Its words. Near a meter: where it leaves it. Near none: no
            // meter is named. (So too when the model could not be asked.)
            _ =>
              view.breakInfo?.isFar ?? false
                  ? UnmeteredView(
                      view: view,
                      onMeters: () => context.go(AppRoutes.meters),
                    )
                  : ResultView(view: view),
          },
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
        StatusLine(sound: fit != null, half: view.isHalf),
        const SizedBox(height: AppSpacing.x4),
        if (fit != null)
          MeterHeading(
            title: fit.title,
            lines: [
              fit.summary,
              if (fit.alternatives.isNotEmpty)
                '${Strings.alsoPossible}: '
                    '${fit.alternatives.join(Strings.changeSeparator)}',
              if (fit.halfOf.isNotEmpty)
                '${Strings.alsoHalfOf}: '
                    '${fit.halfOf.join(Strings.changeSeparator)}',
            ],
          ),
        if (breakInfo != null) ...[
          MeterHeading(
            title: '${Strings.nearestMeter} ${breakInfo.meter}',
            lines: [
              // One half: the status has said where the break is.
              if (!view.isHalf) breakInfo.summary,
              // A half as near to other meters: they are named as well.
              if (breakInfo.tied.isNotEmpty)
                '${Strings.mayAlsoBe}: '
                    '${breakInfo.tied.join(Strings.changeSeparator)}',
              // What is wrong and where, in plain words.
              if (breakInfo.mismatches.isNotEmpty)
                breakInfo.mismatches.first.plain,
            ],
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
