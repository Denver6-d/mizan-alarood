import 'package:material_ui/material_ui.dart';

import '../../../core/arabic_text.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/texts.dart';
import 'result_models.dart';

/// One word of the verse card.
class VerseWord extends StatelessWidget {
  const VerseWord({
    super.key,
    required this.word,
    this.highlighted = false,
    this.broken = false,
    this.missing = false,
    this.spans,
  });

  final String word;

  /// The word cut into spans, when some of its letters are drawn their own
  /// way; together they spell [word].
  final List<InlineSpan>? spans;

  /// The foot that was tapped covers this word.
  final bool highlighted;

  /// The verse leaves the meter in this word.
  final bool broken;

  /// The word was written without its tashkeel.
  final bool missing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (background, foreground) = switch ((broken, missing, highlighted)) {
      (true, _, _) => (palette.dangerTint, palette.danger),
      (_, true, _) => (palette.warnTint, palette.warn),
      (_, _, true) => (palette.primaryTint, palette.text),
      _ => (null, palette.text),
    };
    const corner = Radius.circular(AppRadii.word);
    return AnimatedContainer(
      duration: kThemeChangeDuration,
      // A gap on each side keeps marked words that stand together apart.
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.wordMargin),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x4),
      decoration: BoxDecoration(
        color: background,
        // The line under a broken word runs straight to its ends.
        borderRadius: broken
            ? const BorderRadius.vertical(top: corner)
            : const BorderRadius.all(corner),
      ),
      foregroundDecoration: broken
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: palette.danger,
                  width: AppSizes.underline,
                ),
              ),
            )
          : null,
      child: spans == null
          ? Text(word, style: context.typography.verseCard.colored(foreground))
          : Text.rich(
              TextSpan(
                style: context.typography.verseCard.colored(foreground),
                children: spans,
              ),
            ),
    );
  }
}

/// The verse: each half on its own line, centered.
class VerseCard extends StatelessWidget {
  const VerseCard({
    super.key,
    required this.halves,
    this.highlightedHalf,
    this.highlightedWords = const {},
    this.showMissing = false,
  });

  /// The verse of a result: where it breaks is marked, and the words of the
  /// tapped foot.
  const VerseCard.result({
    Key? key,
    required List<HalfView> halves,
    int? highlightedHalf,
    Set<int> highlightedWords = const {},
  }) : this(
         key: key,
         halves: halves,
         highlightedHalf: highlightedHalf,
         highlightedWords: highlightedWords,
       );

  /// The verse of one that has to be vowelled first: only the words without
  /// tashkeel are marked. Nothing is called broken before the verse can be
  /// weighed.
  const VerseCard.missing({Key? key, required List<HalfView> halves})
    : this(key: key, halves: halves, showMissing: true);

  final List<HalfView> halves;

  /// The half of the foot that was tapped, and the words it covers.
  final int? highlightedHalf;
  final Set<int> highlightedWords;

  /// Whether the words written without tashkeel are marked, in place of
  /// the words where the verse breaks.
  final bool showMissing;

  static Key wordKey(int half, int word) => ValueKey('word-$half-$word');

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.verseCard,
        horizontal: AppSpacing.card,
      ),
      child: Column(
        children: [
          for (final (h, half) in halves.indexed)
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final (w, word) in half.words.indexed)
                  VerseWord(
                    key: wordKey(h, w),
                    word: word,
                    highlighted:
                        highlightedHalf == h && highlightedWords.contains(w),
                    broken: !showMissing && half.brokenWords.contains(w),
                    missing: showMissing && half.missingWords.contains(w),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Whether the verse (or the half weighed on its own) is sound or broken,
/// on one line.
class StatusLine extends StatelessWidget {
  const StatusLine({super.key, required this.sound, this.half = false});

  final bool sound;

  /// One half on its own: «شطر سليم الوزن», «في الشطر كسر».
  final bool half;

  static const Key text = Key('status-line');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = sound ? palette.primary : palette.danger;
    return Row(
      children: [
        Icon(
          sound
              ? Icons.check_circle_outline_outlined
              : Icons.warning_amber_outlined,
          size: AppSizes.statusIcon,
          color: color,
        ),
        const SizedBox(width: AppSpacing.x8),
        Flexible(
          child: Text(
            switch ((sound, half)) {
              (true, false) => Strings.soundVerse,
              (false, false) => Strings.brokenVerse,
              (true, true) => Strings.soundHalf,
              (false, true) => Strings.brokenHalf,
            },
            key: text,
            style: context.typography.label.colored(color),
          ),
        ),
      ],
    );
  }
}

/// What was found of a verse, in a line: an icon and a few words, in the
/// colour of the verdict.
class VerdictStatus extends StatelessWidget {
  const VerdictStatus({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: AppSizes.statusIcon, color: color),
        const SizedBox(width: AppSpacing.x8),
        Flexible(
          child: Text(text, style: context.typography.label.colored(color)),
        ),
      ],
    );
  }
}

/// The meter of the verse, with a line or two on what was found.
class MeterHeading extends StatelessWidget {
  const MeterHeading({super.key, required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: typography.meterTitle),
        ),
        for (final line in lines) ...[
          const SizedBox(height: AppSpacing.x4),
          Text(
            line,
            style: typography.bodySmall.colored(context.palette.text2),
          ),
        ],
      ],
    );
  }
}

/// A notice that some words lack tashkeel, naming them.
class MissingBanner extends StatelessWidget {
  const MissingBanner({super.key, required this.words});

  final List<String> words;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final lead = words.length == 1
        ? Strings.missingBannerOne
        : Strings.missingBannerMany;
    final named = [for (final word in words) '«$word»']
        .join(Strings.changeSeparator);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.warnTint,
        borderRadius: BorderRadius.circular(AppRadii.field),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.card,
          vertical: AppSpacing.x12,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outlined,
              size: AppSizes.smallIcon,
              color: palette.warn,
            ),
            const SizedBox(width: AppSpacing.x8),
            Expanded(
              child: Text(
                '$lead: $named. ${Strings.missingBannerTail}',
                style: context.typography.bodySmall.colored(palette.warn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where a half breaks, in plain words.
class BreakCard extends StatelessWidget {
  const BreakCard({super.key, required this.mismatch});

  final MismatchView mismatch;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final body = typography.bodySmall;
    // Each run of symbols is a left-to-right island of its own, set exactly
    // as in the cells: the Arabic around it cannot reorder it.
    InlineSpan symbols(String value) => WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Padding(
        // A gap before the symbols; the comma after them stands close.
        padding: const EdgeInsetsDirectional.only(start: AppSpacing.x4),
        child: MonoText(value.isEmpty ? Strings.noLetters : value),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.dangerTint,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(mismatch.title, style: body.semiBold.colored(palette.danger)),
            const SizedBox(height: AppSpacing.x4),
            Text.rich(
              TextSpan(
                style: body,
                children: [
                  TextSpan(
                    text: '${Strings.expectedHere} «${mismatch.footName}»',
                  ),
                  symbols(mismatch.expectedSymbols),
                  const TextSpan(text: '، ${Strings.foundHere}'),
                  symbols(mismatch.actualSymbols),
                  TextSpan(text: ': ${mismatch.kind}.'),
                ],
              ),
              semanticsLabel: mismatch.sentence,
            ),
            const SizedBox(height: AppSpacing.x8),
            Text(
              Strings.breakHint,
              style: typography.caption.colored(palette.text2),
            ),
          ],
        ),
      ),
    );
  }
}

/// The feet of one half: one card, a column for each foot.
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
    final last = half.feet.length - 1;
    return Section(
      title: '${Strings.scansionOf} ${half.title}',
      child: AppCard(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (f, foot) in half.feet.indexed) ...[
                if (f > 0) const CardVerticalDivider(),
                Expanded(
                  child: FootCell(
                    key: footKey(halfIndex, f),
                    foot: foot,
                    selected: selectedFoot == f,
                    isFirst: f == 0,
                    isLast: f == last,
                    onTap: () => onFootTap(f),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One foot: its letters, its symbols, its name, and its change if it has
/// one.
class FootCell extends StatelessWidget {
  const FootCell({
    super.key,
    required this.foot,
    required this.selected,
    required this.onTap,
    this.isFirst = false,
    this.isLast = false,
  });

  final FootView foot;
  final bool selected;
  final VoidCallback onTap;

  /// Whether the cell stands at the start or the end of its card, where the
  /// ring follows the corners of the card.
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    final broken = foot.tone == FootTone.broken;
    final foreground = broken ? palette.danger : palette.text;
    Widget fitted(Widget child) =>
        FittedBox(fit: BoxFit.scaleDown, child: child);

    const corner = Radius.circular(AppCard.innerRadius);
    return Semantics(
      button: true,
      selected: selected,
      child: Ink(
        color: selected
            ? palette.primaryTint
            : (broken ? palette.dangerTint : null),
        child: InkWell(
          onTap: onTap,
          child: Container(
            foregroundDecoration: selected
                ? BoxDecoration(
                    border: Border.all(
                      color: palette.primary,
                      width: AppSizes.ring,
                    ),
                    borderRadius: BorderRadiusDirectional.horizontal(
                      start: isFirst ? corner : Radius.zero,
                      end: isLast ? corner : Radius.zero,
                    ),
                  )
                : null,
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.cellVertical,
              horizontal: AppSpacing.cellHorizontal,
            ),
            // From the top, so that letters, symbols and names line up
            // across the feet whether or not one carries a change.
            child: Column(
              children: [
                fitted(
                  Text(
                    foot.arudiText.isEmpty ? Strings.noLetters : foot.arudiText,
                    style: typography.verseCell.colored(foreground),
                  ),
                ),
                fitted(
                  MonoText(
                    foot.symbols.isEmpty ? Strings.noLetters : foot.symbols,
                    color: broken ? palette.danger : palette.text2,
                  ),
                ),
                const SizedBox(height: AppSpacing.x4),
                fitted(
                  Text(
                    broken ? Strings.brokenFoot : foot.name,
                    style: typography.label.semiBold.colored(foreground),
                  ),
                ),
                if (!broken && foot.changes.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.x4),
                  fitted(
                    ChangePill(foot.changes.join(Strings.changeSeparator)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row that opens what is under it: a title, and a control at its end.
class _CardRow extends StatelessWidget {
  const _CardRow({
    required this.title,
    required this.trailing,
    required this.onTap,
  });

  final String title;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.cardRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.card,
            vertical: AppSpacing.x4,
          ),
          child: Row(
            children: [
              Expanded(child: Text(title, style: context.typography.body)),
              const SizedBox(width: AppSpacing.x12),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// The whole of each half in arudi writing, with its symbols.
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
    final typography = context.typography;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardRow(
            title: Strings.arudiWriting,
            onTap: () => onChanged(!expanded),
            trailing: ExcludeSemantics(
              child: Switch(value: expanded, onChanged: onChanged),
            ),
          ),
          if (expanded)
            for (final half in halves) ...[
              const CardDivider(),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.card,
                  vertical: AppSpacing.x12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      half.title,
                      style: typography.caption.colored(context.palette.text2),
                    ),
                    Text(half.arudiText, style: typography.verseList),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: MonoText(half.symbols),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

/// The قافية as a list of what each of its letters is.
class QafiyaCard extends StatelessWidget {
  const QafiyaCard({super.key, required this.qafiya});

  final QafiyaView qafiya;

  static Key rowKey(String label) => ValueKey('qafiya-$label');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    return RowsCard(
      rows: [
        for (final row in qafiya.rows)
          ConstrainedBox(
            key: rowKey(row.label),
            constraints: const BoxConstraints(minHeight: AppSizes.listRow),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.card,
                vertical: AppSpacing.x8,
              ),
              child: Row(
                // The value ends at the end of the row however short its
                // label is.
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    flex: 2,
                    child: Text(
                      row.label,
                      style: typography.bodySmall.colored(palette.text2),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x16),
                  Expanded(
                    flex: 3,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          row.value,
                          textAlign: TextAlign.end,
                          style: row.isVerse
                              ? typography.verseList
                              : typography.body,
                        ),
                        if (row.note case final note?)
                          Text(
                            note,
                            textAlign: TextAlign.end,
                            style: typography.caption.colored(palette.text2),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// What the analysis had to choose, in plain words. Closed until tapped.
class NotesCard extends StatefulWidget {
  const NotesCard({super.key, required this.notes});

  final List<String> notes;

  @override
  State<NotesCard> createState() => _NotesCardState();
}

class _NotesCardState extends State<NotesCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: _CardRow(
              title: Strings.notes,
              onTap: () => setState(() => _open = !_open),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    arabicDigits(widget.notes.length),
                    style: typography.caption.colored(palette.text2),
                  ),
                  const SizedBox(width: AppSpacing.x4),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: kThemeChangeDuration,
                    child: Icon(
                      Icons.expand_more_outlined,
                      size: AppSizes.icon,
                      color: palette.text3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_open) ...[
            const CardDivider(),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.card),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, note) in widget.notes.indexed) ...[
                    if (index > 0) const SizedBox(height: AppSpacing.x8),
                    Text(note, style: typography.bodySmall),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The actions at the bottom of a full-screen state: a primary button and,
/// under it, a text button. They stay in view while the content above them
/// scrolls.
class BottomActions extends StatelessWidget {
  const BottomActions({
    super.key,
    this.actionsKey,
    required this.primary,
    this.secondary,
  });

  /// Given to the padded box that holds the two.
  final Key? actionsKey;
  final Widget primary;

  /// Null when there is the one action.
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: Padding(
          key: actionsKey,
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
              primary,
              if (secondary != null) ...[
                const SizedBox(height: AppSpacing.x4),
                Center(child: secondary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
