import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/page_scroll.dart';
import 'result_models.dart';
import 'result_widgets.dart';

/// What stands in place of a result when too much of the tashkeel of the
/// verse is missing: which words, and the way back to finish them.
class UndiacritizedView extends StatelessWidget {
  const UndiacritizedView({
    super.key,
    required this.view,
    required this.onComplete,
  });

  final AnalysisView view;

  /// Back to the input, to finish the tashkeel.
  final VoidCallback onComplete;

  static const Key completeButton = Key('complete-tashkeel');
  static const Key whyButton = Key('why-tashkeel');
  static const Key actions = Key('undiacritized-actions');

  void _explain(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _WhyTashkeelSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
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
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    width: AppSizes.stateIcon,
                    height: AppSizes.stateIcon,
                    decoration: BoxDecoration(
                      color: palette.warnTint,
                      borderRadius: BorderRadius.circular(AppRadii.stateIcon),
                    ),
                    child: Icon(
                      Icons.edit_note_outlined,
                      size: AppSizes.icon,
                      color: palette.warn,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.x16),
                Semantics(
                  header: true,
                  child: Text(
                    Strings.missingTitle,
                    style: typography.pageTitle,
                  ),
                ),
                const SizedBox(height: AppSpacing.x8),
                Text(
                  Strings.missingExplanation,
                  style: typography.bodySmall.colored(palette.text2),
                ),
                const SizedBox(height: AppSpacing.section),
                VerseCard.missing(halves: view.halves),
                const SizedBox(height: AppSpacing.titleGap),
                Text(
                  view.missingSentence,
                  style: typography.caption.colored(palette.text2),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: Padding(
              key: actions,
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.stack,
                AppSpacing.page,
                AppSpacing.stack + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  PrimaryButton(
                    key: completeButton,
                    label: Strings.completeTashkeel,
                    onPressed: onComplete,
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Center(
                    child: AppTextButton(
                      key: whyButton,
                      label: Strings.whyTashkeel,
                      onPressed: () => _explain(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Why a verse has to be vowelled, in three sentences.
class _WhyTashkeelSheet extends StatelessWidget {
  const _WhyTashkeelSheet();

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.section,
          AppSpacing.page,
          AppSpacing.section,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(Strings.whyTashkeel, style: typography.screenTitle),
            ),
            for (final sentence in Strings.whyTashkeelAnswer) ...[
              const SizedBox(height: AppSpacing.stack),
              Text(sentence, style: typography.body),
            ],
          ],
        ),
      ),
    );
  }
}
