import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A card: a surface with a border, no shadow.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding, this.color});

  final Widget child;

  /// The space inside the border; none unless given.
  final EdgeInsetsGeometry? padding;

  /// The fill; the surface unless given.
  final Color? color;

  /// The corners of a card, inside its border.
  static const double innerRadius = AppRadii.card - AppSizes.border;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final padding = this.padding;
    return Material(
      color: color ?? palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(color: palette.border, width: AppSizes.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: padding == null ? child : Padding(padding: padding, child: child),
    );
  }
}

/// The line between two rows of a card.
class CardDivider extends StatelessWidget {
  const CardDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.border,
      child: ColoredBox(color: context.palette.border),
    );
  }
}

/// The line between two columns of a card.
class CardVerticalDivider extends StatelessWidget {
  const CardVerticalDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSizes.border,
      child: ColoredBox(color: context.palette.border),
    );
  }
}

/// Rows stacked in one card, with a line between each two.
class RowsCard extends StatelessWidget {
  const RowsCard({super.key, required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) const CardDivider(),
            row,
          ],
        ],
      ),
    );
  }
}

/// The frame of an empty state: a dashed border around a line of text.
class DashedCard extends StatelessWidget {
  const DashedCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(context.palette.border),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.card,
          vertical: AppSpacing.section,
        ),
        child: child,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.border;
    const inset = AppSizes.border / 2;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            inset,
            inset,
            size.width - AppSizes.border,
            size.height - AppSizes.border,
          ),
          const Radius.circular(AppRadii.card - inset),
        ),
      );
    const step = AppSizes.dash + AppSizes.dashGap;
    for (final metric in outline.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += step) {
        canvas.drawPath(
          metric.extractPath(start, start + AppSizes.dash),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}
