import 'package:material_ui/material_ui.dart';

import '../../../core/prosody_words.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/page_scroll.dart';
import '../suggest/repair.dart';
import 'result_models.dart';
import 'result_widgets.dart';

/// الوزن مختلّ في التشكيل: a verse marked in full that does not scan as it
/// is marked, but would if the marks of a few of its words were changed.
/// It shows those words, then, when asked, the verse with them corrected,
/// to adopt or to leave.
class MarkErrorView extends StatefulWidget {
  const MarkErrorView({
    super.key,
    required this.view,
    required this.repair,
    required this.onAdopt,
  });

  /// The verse as it was typed.
  final AnalysisView view;

  /// The marking that scans.
  final RepairView repair;

  /// The corrected verse is adopted: it goes to the input and is analyzed.
  final VoidCallback onAdopt;

  static const Key status = Key('mark-error-status');
  static const Key lead = Key('mark-error-lead');
  static const Key repairButton = Key('repair-marks');
  static const Key adoptButton = Key('adopt-repair');
  static const Key undoButton = Key('undo-repair');
  static const Key actions = Key('mark-error-actions');
  static const Key alternative = Key('mark-error-alternative');

  /// What else may be wrong with the verse, when the repair is not a sure
  /// one: the break, as it would be said of the verse were its marks right.
  /// Only a break in the meter of the repair is said; none when the repair
  /// is sure.
  static String? alternativeOf(BreakView? breakInfo, RepairView repair) {
    if (repair.confident ||
        breakInfo == null ||
        breakInfo.isFar ||
        breakInfo.meter != repair.meter ||
        breakInfo.mismatches.isEmpty) {
      return null;
    }
    final plain = breakInfo.mismatches.first.plain;
    return plain.isEmpty ? null : plain;
  }

  @override
  State<MarkErrorView> createState() => _MarkErrorViewState();
}

class _MarkErrorViewState extends State<MarkErrorView> {
  /// Whether the corrected verse is shown in place of the typed one.
  bool _corrected = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final view = widget.view;
    final repair = widget.repair;
    final alternative = _corrected
        ? null
        : MarkErrorView.alternativeOf(view.breakInfo, repair);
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
                // Before the correction, what is wrong; after it, what was
                // done.
                if (_corrected)
                  VerdictStatus(
                    key: MarkErrorView.status,
                    icon: Icons.check_circle_outline_outlined,
                    color: palette.primary,
                    text: Strings.marksRepaired,
                  )
                else
                  VerdictStatus(
                    key: MarkErrorView.status,
                    icon: Icons.info_outlined,
                    color: palette.warn,
                    text: Strings.markError,
                  ),
                const SizedBox(height: AppSpacing.x4),
                MeterHeading(
                  key: MarkErrorView.lead,
                  title: _corrected
                      ? '${Strings.scansAs} ${repair.meter}'
                      : '${Strings.nearestMeter} ${repair.meter}',
                  lines: [
                    '${_corrected ? Strings.repairedLead : Strings.repairLead} '
                        '${wordsToRepair(repair.wordCount)}:',
                  ],
                ),
                const SizedBox(height: AppSpacing.section),
                MarkedVerseCard(
                  halves: _corrected
                      ? [
                          (repair.sadr, repair.sadrWords),
                          if (repair.ajuz.isNotEmpty)
                            (repair.ajuz, repair.ajuzWords),
                        ]
                      : [
                          (view.sadr, repair.sadrWords),
                          if (view.ajuz.isNotEmpty)
                            (view.ajuz, repair.ajuzWords),
                        ],
                  corrected: _corrected,
                ),
                if (alternative != null) ...[
                  const SizedBox(height: AppSpacing.stack),
                  AlternativeCard(
                    key: MarkErrorView.alternative,
                    sentence: alternative,
                  ),
                ],
                if (_corrected) ...[
                  const SizedBox(height: AppSpacing.titleGap),
                  Text(
                    Strings.suggestionCaption,
                    style: context.typography.caption.colored(palette.text2),
                  ),
                ],
              ],
            ),
          ),
        ),
        BottomActions(
          actionsKey: MarkErrorView.actions,
          primary: _corrected
              ? PrimaryButton(
                  key: MarkErrorView.adoptButton,
                  label: Strings.adoptRepair,
                  onPressed: widget.onAdopt,
                )
              : PrimaryButton(
                  key: MarkErrorView.repairButton,
                  label: Strings.repairMarks,
                  onPressed: () => setState(() => _corrected = true),
                ),
          secondary: _corrected
              ? AppTextButton(
                  key: MarkErrorView.undoButton,
                  label: Strings.undoRepair,
                  onPressed: () => setState(() => _corrected = false),
                )
              : null,
        ),
      ],
    );
  }
}

/// The other explanation of a verse that does not scan, under a repair of
/// its marks that is not a sure one: if the marks are right, the verse is
/// broken there. Quiet: on the second surface, in no colour of its own.
class AlternativeCard extends StatelessWidget {
  const AlternativeCard({super.key, required this.sentence});

  /// What is wrong and where, as the break says it.
  final String sentence;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Strings.ifMarksRight,
              style: typography.bodySmall.colored(palette.text2),
            ),
            const SizedBox(height: AppSpacing.x4),
            Text(sentence, style: typography.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// A verse, each half on its own line, with some of its words marked out:
/// in amber the words whose marks are at fault, on the primary tint the
/// words whose marks were corrected.
class MarkedVerseCard extends StatelessWidget {
  const MarkedVerseCard({
    super.key,
    required this.halves,
    required this.corrected,
  });

  /// Each half, and the words of it to mark out, by their place between the
  /// spaces of the half.
  final List<(String, List<int>)> halves;

  /// Whether the marked words are corrected ones, and not ones at fault.
  final bool corrected;

  static Key wordKey(int half, int word) => ValueKey('marked-$half-$word');

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.verseCard,
        horizontal: AppSpacing.card,
      ),
      child: Column(
        children: [
          for (final (h, (text, marked)) in halves.indexed)
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final (w, word) in text.split(' ').indexed)
                  if (word.isNotEmpty)
                    VerseWord(
                      key: wordKey(h, w),
                      word: word,
                      missing: !corrected && marked.contains(w),
                      highlighted: corrected && marked.contains(w),
                    ),
              ],
            ),
        ],
      ),
    );
  }
}

/// البيت غير موزون: a verse marked in full that is near no meter at all.
/// No meter is shown for it.
class UnmeteredView extends StatelessWidget {
  const UnmeteredView({super.key, required this.view, required this.onMeters});

  final AnalysisView view;

  /// To the meters.
  final VoidCallback onMeters;

  static const Key status = Key('unmetered-status');
  static const Key metersLink = Key('unmetered-meters');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return PageScroll(
      children: [
        MarkedVerseCard(
          halves: [
            (view.sadr, const []),
            if (view.ajuz.isNotEmpty) (view.ajuz, const []),
          ],
          corrected: false,
        ),
        const SizedBox(height: AppSpacing.x16),
        VerdictStatus(
          key: status,
          icon: Icons.warning_amber_outlined,
          color: palette.danger,
          text: view.isHalf ? Strings.unmeteredHalf : Strings.unmetered,
        ),
        const SizedBox(height: AppSpacing.x8),
        Text(
          Strings.unmeteredBody,
          style: context.typography.bodySmall.colored(palette.text2),
        ),
        const SizedBox(height: AppSpacing.x8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppTextButton(
            key: metersLink,
            label: Strings.learnMeters,
            onPressed: onMeters,
          ),
        ),
      ],
    );
  }
}
