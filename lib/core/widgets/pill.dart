import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The colors a [Pill] can take.
enum PillTone { primary, warn, error, neutral }

/// A small rounded label: a meter, a kind, a letter of the rhyme.
class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.tone = PillTone.primary});

  final String label;
  final PillTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (background, foreground) = switch (tone) {
      PillTone.primary => (palette.primaryTint, palette.primary),
      PillTone.warn => (palette.warnBg, palette.warnText),
      PillTone.error => (palette.errorBg, palette.errorText),
      PillTone.neutral => (palette.toolbar, palette.text),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Text(
        label,
        style: context.typography.label.copyWith(color: foreground),
      ),
    );
  }
}

/// A run of "/" and "0". Always written left to right.
class SymbolsText extends StatelessWidget {
  const SymbolsText(this.symbols, {super.key, this.color, this.large = false});

  final String symbols;
  final Color? color;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final style = large ? typography.symbolsLarge : typography.symbols;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        symbols,
        style: color == null ? style : style.copyWith(color: color),
        semanticsLabel: symbols,
      ),
    );
  }
}

/// The heading of a section of a screen.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: AppSpacing.sm,
        left: AppSpacing.xs,
        right: AppSpacing.xs,
      ),
      child: Text(title, style: context.typography.sectionTitle),
    );
  }
}

/// A scrolling column of cards, kept to a readable width on wide screens.
class ContentList extends StatelessWidget {
  const ContentList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        // The lists here are short: every child is built, none lazily.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const SizedBox(height: AppSpacing.md),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
