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
      PillTone.warn => (palette.warnTint, palette.warn),
      PillTone.error => (palette.dangerTint, palette.danger),
      PillTone.neutral => (palette.surface2, palette.text),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x12,
        vertical: AppSpacing.x4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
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
    final style = large ? typography.mono : typography.mono;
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
        top: AppSpacing.x8,
        bottom: AppSpacing.x8,
        left: AppSpacing.x4,
        right: AppSpacing.x4,
      ),
      child: Text(title, style: context.typography.label),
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
          padding: const EdgeInsets.all(AppSpacing.x16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const SizedBox(height: AppSpacing.x12),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
