import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill.dart';
import '../../history/history.dart';
import '../verse_text.dart';
import 'analysis_providers.dart';
import 'result_models.dart';
import 'result_widgets.dart';

/// النتيجة: what was found about one verse.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key, required this.verse});

  final VerseText verse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(analysisProvider(verse));
    // Every verse that gets analyzed goes to the top of the history.
    ref.listen(analysisProvider(verse), (_, next) {
      final view = next.value;
      if (view == null || view.halves.every((half) => half.words.isEmpty)) {
        return;
      }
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
    return Scaffold(
      appBar: AppBar(title: const Text(Strings.resultTitle)),
      body: result.when(
        data: (view) => ResultView(view: view),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy) ...[
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.lg),
          ],
          Text(text, style: context.textTheme.bodyLarge),
        ],
      ),
    );
  }
}

/// The result of one analysis, laid out.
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
    final breakInfo = view.breakInfo;
    final qafiya = view.qafiya;
    return ContentList(
      children: [
        if (view.hasMissingHarakat)
          const WarnBanner(Strings.incompleteTashkeel),
        VerseCard(
          view: view,
          highlightedHalf: selected?.half,
          highlightedWords: selected == null
              ? const {}
              : view.halves[selected.half].feet[selected.foot].wordIndexes,
        ),
        if (breakInfo != null && breakInfo.mismatches.isNotEmpty)
          MismatchCard(mismatches: breakInfo.mismatches),
        for (var h = 0; h < view.halves.length; h++)
          if (view.halves[h].feet.isNotEmpty)
            FeetSection(
              halfIndex: h,
              half: view.halves[h],
              selectedFoot: selected?.half == h ? selected!.foot : null,
              onFootTap: (foot) => _onFootTap(h, foot),
            ),
        ArudiWritingCard(
          halves: view.halves,
          expanded: _showArudiWriting,
          onChanged: (value) => setState(() => _showArudiWriting = value),
        ),
        if (qafiya != null) QafiyaCard(qafiya: qafiya),
        if (view.notes.isNotEmpty) NotesCard(notes: view.notes),
      ],
    );
  }
}
