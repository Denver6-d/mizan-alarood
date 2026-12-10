import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A run of "/" and "0". Always written left to right.
class MonoText extends StatelessWidget {
  const MonoText(this.symbols, {super.key, this.color});

  final String symbols;

  /// The color of the symbols; the second text color unless given.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        symbols,
        maxLines: 1,
        softWrap: false,
        style: context.typography.mono.colored(color ?? context.palette.text2),
        semanticsLabel: symbols,
      ),
    );
  }
}

/// The name of a zihaf or an illa.
class ChangePill extends StatelessWidget {
  const ChangePill(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.warnTint,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x8,
          vertical: AppSpacing.x2,
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: context.typography.tabLabel.colored(palette.warn),
        ),
      ),
    );
  }
}

/// The heading of a section of a screen, with the gap under it.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.titleGap),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: context.typography.label.colored(context.palette.text2),
        ),
      ),
    );
  }
}

/// A titled part of a screen.
class Section extends StatelessWidget {
  const Section({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [SectionTitle(title), child],
    );
  }
}

/// The gap between two sections.
class SectionGap extends StatelessWidget {
  const SectionGap({super.key});

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: AppSpacing.section);
}
