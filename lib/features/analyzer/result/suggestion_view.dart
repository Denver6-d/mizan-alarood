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
                  Strings.suggestionCaption,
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

/// The suggested verse, each half on its own line, centered. The letters
/// whose marks the suggestion added have the primary tint behind them; the
/// marks the user typed are drawn as they are.
class SuggestedVerseCard extends StatelessWidget {
  const SuggestedVerseCard({super.key, required this.reading});

  final SuggestedReading reading;

  static Key wordKey(int half, int word) => ValueKey('suggested-$half-$word');

  @override
  Widget build(BuildContext context) {
    final halves = [
      (reading.sadr, reading.addedSadr),
      if (reading.ajuz.isNotEmpty) (reading.ajuz, reading.addedAjuz),
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.verseCard,
        horizontal: AppSpacing.card,
      ),
      child: Column(
        children: [
          for (final (h, (text, added)) in halves.indexed)
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final (w, word) in _words(text, added).indexed)
                  Padding(
                    key: wordKey(h, w),
                    // As far apart as the words of the other verse cards.
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.wordMargin + AppSpacing.x4,
                    ),
                    child: Text.rich(
                      TextSpan(
                        style: context.typography.verseCard,
                        children: [
                          for (final run in word)
                            TextSpan(
                              text: run.text,
                              style: run.added
                                  ? TextStyle(
                                      backgroundColor:
                                          context.palette.primaryTint,
                                    )
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  /// The words of [text], each cut into runs of letters (with their marks)
  /// whose marks were all added, or none of them: one tint behind each run
  /// leaves no seam between its letters.
  static List<List<({String text, bool added})>> _words(
    String text,
    List<bool> added,
  ) {
    final (:base, :classes) = TashkeelClass.split(text);
    final words = <List<({String text, bool added})>>[[]];
    for (var i = 0; i < base.length; i++) {
      if (base[i] == ' ') {
        if (words.last.isNotEmpty) words.add([]);
        continue;
      }
      final letter = base[i] + classes[i].marks;
      final isAdded = i < added.length && added[i];
      final word = words.last;
      if (word.isNotEmpty && word.last.added == isAdded) {
        word.last = (text: word.last.text + letter, added: isAdded);
      } else {
        word.add((text: letter, added: isAdded));
      }
    }
    if (words.last.isEmpty) words.removeLast();
    return words;
  }
}
