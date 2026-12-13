import 'package:arood_engine/arood_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/page_scroll.dart';
import '../../../core/widgets/segmented_control.dart';
import '../suggest/suggestion.dart';
import 'result_widgets.dart';

/// اقتراح تشكيل: what stands in place of a result when a verse typed without
/// its marks can be read in a meter. The suggested reading, the marks it
/// added shaded, and the choice to adopt it or to mark the verse oneself.
class SuggestedTashkeelView extends StatefulWidget {
  const SuggestedTashkeelView({
    super.key,
    required this.suggestion,
    required this.onAdopt,
    required this.onMarkMyself,
  });

  final SuggestionView suggestion;

  /// The reading shown is adopted: it goes to the input and is analyzed.
  final ValueChanged<SuggestedReading> onAdopt;

  /// Back to the input, to mark the verse by hand.
  final VoidCallback onMarkMyself;

  static const Key status = Key('suggestion-status');
  static const Key readingSwitch = Key('suggestion-readings');
  static const Key adoptButton = Key('adopt-suggestion');
  static const Key markMyselfButton = Key('mark-myself');
  static const Key actions = Key('suggestion-actions');
  static const Key caption = Key('suggestion-caption');

  @override
  State<SuggestedTashkeelView> createState() => _SuggestedTashkeelViewState();
}

class _SuggestedTashkeelViewState extends State<SuggestedTashkeelView> {
  /// Which of the readings is shown.
  int _shown = 0;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final readings = widget.suggestion.readings;
    // Likely with one reading only: what the wider second search found for
    // a verse the first one could not read. Never shown as certain.
    final likely = widget.suggestion.state == SuggestionState.likely;
    final two = likely && readings.length > 1;
    final reading = readings[_shown.clamp(0, readings.length - 1)];
    return Column(
      children: [
        Expanded(
          // The actions under the content keep the bottom padding to
          // themselves.
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: PageScroll(
              children: [
                _Status(key: SuggestedTashkeelView.status, likely: likely),
                const SizedBox(height: AppSpacing.x4),
                MeterHeading(
                  title: likely
                      ? '${Strings.mostLikely}: ${readings[0].meter}'
                      : '${Strings.meterPrefix} ${readings[0].meter}',
                  lines: [
                    if (two) '${Strings.alsoPossible}: ${readings[1].meter}',
                  ],
                ),
                if (two) ...[
                  const SizedBox(height: AppSpacing.stack),
                  SegmentedControl<int>(
                    key: SuggestedTashkeelView.readingSwitch,
                    segments: [
                      for (final (n, r) in readings.take(2).indexed)
                        (n, r.meter),
                    ],
                    selected: _shown,
                    onChanged: (n) => setState(() => _shown = n),
                  ),
                ],
                const SizedBox(height: AppSpacing.section),
                SuggestedVerseCard(reading: reading),
                const SizedBox(height: AppSpacing.titleGap),
                Text(
                  widget.suggestion.widerSearch
                      ? Strings.suggestionCaptionWider
                      : Strings.suggestionCaption,
                  key: SuggestedTashkeelView.caption,
                  style: typography.caption.colored(palette.text2),
                ),
              ],
            ),
          ),
        ),
        BottomActions(
          actionsKey: SuggestedTashkeelView.actions,
          primary: PrimaryButton(
            key: SuggestedTashkeelView.adoptButton,
            label: Strings.adoptSuggestion,
            onPressed: () => widget.onAdopt(reading),
          ),
          secondary: AppTextButton(
            key: SuggestedTashkeelView.markMyselfButton,
            label: Strings.markMyself,
            onPressed: widget.onMarkMyself,
          ),
        ),
      ],
    );
  }
}

/// Whether the suggested reading is the one meter, or only the likelier of
/// two.
class _Status extends StatelessWidget {
  const _Status({super.key, required this.likely});

  final bool likely;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = likely ? palette.warn : palette.primary;
    return Row(
      children: [
        Icon(
          likely ? Icons.info_outlined : Icons.check_circle_outline_outlined,
          size: AppSizes.statusIcon,
          color: color,
        ),
        const SizedBox(width: AppSpacing.x8),
        Flexible(
          child: Text(
            likely ? Strings.suggestionLikely : Strings.suggestionCertain,
            style: context.typography.label.colored(color),
          ),
        ),
      ],
    );
  }
}

/// The suggested verse, each half on its own line, centered.
///
/// A word the suggestion gave marks to stands on the primary tint, whole:
/// it says which marks came from the app. A letter the suggestion wrote
/// differently from what was typed (a hamza on a bare alif, an alif maqsura
/// for a ya) has a thin line under it. A word the user marked in full is
/// drawn as it is.
class SuggestedVerseCard extends StatelessWidget {
  const SuggestedVerseCard({super.key, required this.reading});

  final SuggestedReading reading;

  static Key wordKey(int half, int word) => ValueKey('suggested-$half-$word');

  @override
  Widget build(BuildContext context) {
    final halves = [
      (reading.sadr, reading.addedSadr, reading.rewrittenSadr),
      if (reading.ajuz.isNotEmpty)
        (reading.ajuz, reading.addedAjuz, reading.rewrittenAjuz),
    ];
    final rewritten = TextStyle(
      decoration: TextDecoration.underline,
      decorationColor: context.palette.primary,
      decorationThickness: 1,
    );
    return AppCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.verseCard,
        horizontal: AppSpacing.card,
      ),
      child: Column(
        children: [
          for (final (h, (text, added, changed)) in halves.indexed)
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final (w, word) in _words(text, added, changed).indexed)
                  VerseWord(
                    key: wordKey(h, w),
                    word: word.runs.map((r) => r.text).join(),
                    highlighted: word.added,
                    spans: [
                      for (final run in word.runs)
                        TextSpan(
                          text: run.text,
                          style: run.rewritten ? rewritten : null,
                        ),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }

  /// The words of [text]: whether the suggestion gave each any mark, and
  /// its letters (with their marks) in runs of rewritten letters and of
  /// letters kept as typed.
  static List<({bool added, List<({String text, bool rewritten})> runs})>
  _words(String text, List<bool> added, List<bool> rewritten) {
    final (:base, :classes) = TashkeelClass.split(text);
    final words =
        <({bool added, List<({String text, bool rewritten})> runs})>[];
    var runs = <({String text, bool rewritten})>[];
    var any = false;
    void close() {
      if (runs.isNotEmpty) words.add((added: any, runs: runs));
      runs = [];
      any = false;
    }

    for (var i = 0; i < base.length; i++) {
      if (base[i] == ' ') {
        close();
        continue;
      }
      final letter = base[i] + classes[i].marks;
      final changed = i < rewritten.length && rewritten[i];
      if (i < added.length && added[i]) any = true;
      if (runs.isNotEmpty && runs.last.rewritten == changed) {
        runs.last = (text: runs.last.text + letter, rewritten: changed);
      } else {
        runs.add((text: letter, rewritten: changed));
      }
    }
    close();
    return words;
  }
}
