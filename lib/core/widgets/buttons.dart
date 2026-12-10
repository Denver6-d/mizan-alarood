import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The main action of a screen.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      child: Material(
        color: palette.primary,
        borderRadius: BorderRadius.circular(AppRadii.field),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          splashColor: palette.onPrimary.withValues(alpha: AppOpacity.splash),
          highlightColor: palette.onPrimary.withValues(
            alpha: AppOpacity.highlight,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.primaryButton,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x16,
                  vertical: AppSpacing.x8,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: context.typography.button.colored(palette.onPrimary),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A lesser action, written as text with an icon before it if it has one.
class AppTextButton extends StatelessWidget {
  const AppTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  /// The color of the text; the primary unless given.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.palette.primary;
    final icon = this.icon;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadii.field),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.iconButton),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x12,
              vertical: AppSpacing.x8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: AppSizes.smallIcon, color: color),
                  const SizedBox(width: AppSpacing.x8),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: context.typography.bodySmall.semiBold.colored(color),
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

/// An icon that can be tapped.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final IconData icon;

  /// What the button does, for screen readers and as a tooltip.
  final String label;
  final VoidCallback onPressed;

  /// The color of the icon; the text color unless given.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        child: InkResponse(
          onTap: onPressed,
          radius: AppSizes.iconButton / 2,
          child: SizedBox.square(
            dimension: AppSizes.iconButton,
            child: Icon(
              icon,
              size: AppSizes.icon,
              color: color ?? context.palette.text,
            ),
          ),
        ),
      ),
    );
  }
}
