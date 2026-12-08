import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill.dart';
import 'result_models.dart';

/// One word of the verse card.
class VerseWord extends StatelessWidget {
  const VerseWord({
    super.key,
    required this.word,
    required this.highlighted,
    required this.broken,
  });

  final String word;

  /// The foot that was tapped covers this word.
  final bool highlighted;

  /// The verse leaves the meter in this word.
  final bool broken;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = context.typography.verse;
    return AnimatedContainer(
      duration: kThemeChangeDuration,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        color: highlighted ? palette.primaryTint : null,
        borderRadius: BorderRadius.circular(AppRadii.input),
      ),
      child: Text(
        word,
        style: broken
            ? style.copyWith(
                decoration: TextDecoration.underline,
                decorationColor: palette.errorStrong,
                decorationThickness: AppSizes.underlineThickness,
              )
            : style,
      ),
    );
  }
}

/// The verse, with what was found about it.
class VerseCard extends StatelessWidget {
  const VerseCard({
    super.key,
    required this.view,
    required this.highlightedHalf,
    required this.highlightedWords,
  });

  final AnalysisView view;

  /// The half of the foot that was tapped, and the words it covers.
  final int? highlightedHalf;
  final Set<int> highlightedWords;

  static Key wordKey(int half, int word) => ValueKey('word-$half-$word');

  @override
  Widget build(BuildContext context) {
    final fit = view.fit;
    final breakInfo = view.breakInfo;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var h = 0; h < view.halves.length; h++)
              Wrap(
                children: [
                  for (var w = 0; w < view.halves[h].words.length; w++)
                    VerseWord(
                      key: wordKey(h, w),
                      word: view.halves[h].words[w],
                      highlighted:
                          highlightedHalf == h && highlightedWords.contains(w),
                      broken: view.halves[h].brokenWords.contains(w),
                    ),
                ],
              ),
            const SizedBox(height: AppSpacing.md),
            if (fit != null) _FitSummary(fit: fit),
            if (breakInfo != null) _BreakSummary(info: breakInfo),
          ],
        ),
      ),
    );
  }
}

class _FitSummary extends StatelessWidget {
  const _FitSummary({required this.fit});

  final FitView fit;

  @override
  Widget build(BuildContext context) {
    final caption = context.typography.caption;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(fit.meter, style: context.textTheme.titleLarge),
            Pill(fit.form),
            if (fit.isMusarra) const Pill(Strings.musarra, tone: PillTone.warn),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${Strings.arud}: ${fit.arud}',
          style: context.textTheme.bodyMedium,
        ),
        Text(
          '${Strings.darb}: ${fit.darb}',
          style: context.textTheme.bodyMedium,
        ),
        if (fit.alternatives.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${Strings.alsoPossible}: '
            '${fit.alternatives.join(Strings.changeSeparator)}',
            style: caption,
          ),
        ],
      ],
    );
  }
}

class _BreakSummary extends StatelessWidget {
  const _BreakSummary({required this.info});

  final BreakView info;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Pill(Strings.brokenVerse, tone: PillTone.error),
        Text(
          '${Strings.nearestMeter}: ${info.nearest}',
          style: context.textTheme.titleSmall,
        ),
      ],
    );
  }
}

/// A notice that the result may be off.
class WarnBanner extends StatelessWidget {
  const WarnBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.warnBg,
        borderRadius: BorderRadius.circular(AppRadii.input),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: palette.warnText),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: context.textTheme.bodyMedium?.copyWith(
                color: palette.warnText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the verse breaks, in plain words.
class MismatchCard extends StatelessWidget {
  const MismatchCard({super.key, required this.mismatches});

  final List<MismatchView> mismatches;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final body = context.textTheme.bodyMedium?.copyWith(
      color: palette.errorText,
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.errorBg,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, mismatch) in mismatches.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.md),
            Text(
              mismatch.sentence,
              style: body?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('${Strings.expected}: ${mismatch.footName}', style: body),
                SymbolsText(
                  mismatch.expectedSymbols,
                  color: palette.errorText,
                  large: true,
                ),
              ],
            ),
            Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('${Strings.found}:', style: body),
                SymbolsText(
                  mismatch.actualSymbols.isEmpty
                      ? Strings.noLetters
                      : mismatch.actualSymbols,
                  color: palette.errorText,
                  large: true,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The feet of one half, side by side.
class FeetSection extends StatelessWidget {
  const FeetSection({
    super.key,
    required this.halfIndex,
    required this.half,
    required this.selectedFoot,
    required this.onFootTap,
  });

  final int halfIndex;
  final HalfView half;

  /// The foot of this half that was tapped, if any.
  final int? selectedFoot;
  final ValueChanged<int> onFootTap;

  static Key footKey(int half, int foot) => ValueKey('foot-$half-$foot');

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle('${Strings.scansionOf} ${half.title}'),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var f = 0; f < half.feet.length; f++) ...[
                if (f > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FootCell(
                    key: footKey(halfIndex, f),
                    foot: half.feet[f],
                    selected: selectedFoot == f,
                    onTap: () => onFootTap(f),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One foot: its letters, its symbols, its name and its changes.
class FootCell extends StatelessWidget {
  const FootCell({
    super.key,
    required this.foot,
    required this.selected,
    required this.onTap,
  });

  final FootView foot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final (background, foreground, edge) = switch (foot.tone) {
      FootTone.plain => (palette.surface, palette.text, palette.border),
      FootTone.changed => (palette.warnBg, palette.warnText, palette.warnBg),
      FootTone.broken => (
        palette.errorBg,
        palette.errorText,
        palette.errorStrong,
      ),
    };
    Widget fitted(Widget child) =>
        FittedBox(fit: BoxFit.scaleDown, child: child);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.cell),
          side: BorderSide(
            color: selected ? palette.primary : edge,
            width: selected ? AppSizes.focusBorderWidth : AppSizes.borderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                fitted(
                  Text(
                    foot.arudiText.isEmpty ? Strings.noLetters : foot.arudiText,
                    style: typography.foot.copyWith(color: foreground),
                  ),
                ),
                fitted(
                  SymbolsText(
                    foot.symbols.isEmpty ? Strings.noLetters : foot.symbols,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                fitted(
                  Text(
                    foot.name,
                    style: typography.label.copyWith(color: foreground),
                  ),
                ),
                if (foot.changes.isNotEmpty)
                  fitted(
                    Text(
                      foot.changes.join(Strings.changeSeparator),
                      style: typography.caption.copyWith(color: foreground),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The whole of each half in arudi writing.
class ArudiWritingCard extends StatelessWidget {
  const ArudiWritingCard({
    super.key,
    required this.halves,
    required this.expanded,
    required this.onChanged,
  });

  final List<HalfView> halves;
  final bool expanded;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            title: Text(
              Strings.arudiWriting,
              style: context.typography.sectionTitle,
            ),
            value: expanded,
            onChanged: onChanged,
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final half in halves) ...[
                    Text(half.title, style: context.typography.caption),
                    Text(half.arudiText, style: context.typography.verseSmall),
                    SymbolsText(half.symbols, large: true),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The قافية and its letters.
class QafiyaCard extends StatelessWidget {
  const QafiyaCard({super.key, required this.qafiya});

  final QafiyaView qafiya;

  @override
  Widget build(BuildContext context) {
    final type = qafiya.type;
    final alternative = qafiya.alternativeRawi;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Strings.qafiya, style: context.typography.sectionTitle),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.md,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(qafiya.text, style: context.typography.verse),
                Text(qafiya.label, style: context.textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final (index, letter) in qafiya.letters.indexed) ...[
                  Pill('${letter.role}: ${letter.letter}'),
                  if (index == 0 && alternative != null)
                    Pill('${Strings.or}: $alternative', tone: PillTone.warn),
                ],
                if (type != null) Pill(type, tone: PillTone.neutral),
                Pill(qafiya.binding, tone: PillTone.neutral),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What the analysis had to choose, in plain words.
class NotesCard extends StatelessWidget {
  const NotesCard({super.key, required this.notes});

  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        title: Text(
          '${Strings.notes} (${notes.length})',
          style: context.typography.sectionTitle,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(note, style: context.textTheme.bodyMedium),
            ),
        ],
      ),
    );
  }
}
