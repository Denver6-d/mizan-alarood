import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import 'tashkeel_editor.dart';

/// The row of diacritics shown above the keyboard while a verse is typed.
class TashkeelToolbar extends StatelessWidget {
  const TashkeelToolbar({super.key, required this.onMark});

  /// Called with the mark of the button that was tapped.
  final ValueChanged<TashkeelMark> onMark;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // Taps here belong to the text field: it keeps its focus and keyboard.
    return TextFieldTapRegion(
      child: Material(
        color: palette.toolbar,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: AppSizes.toolbarHeight,
            child: Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  children: [
                    for (final mark in TashkeelMark.values)
                      _MarkButton(mark: mark, onTap: () => onMark(mark)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MarkButton extends StatelessWidget {
  const _MarkButton({required this.mark, required this.onTap});

  final TashkeelMark mark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: mark.label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs / 2),
        child: InkWell(
          key: ValueKey(mark),
          onTap: onTap,
          canRequestFocus: false,
          borderRadius: BorderRadius.circular(AppRadii.input),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.minTapTarget,
              minHeight: AppSizes.minTapTarget,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(mark.sample, style: context.typography.tashkeel),
            ),
          ),
        ),
      ),
    );
  }
}
