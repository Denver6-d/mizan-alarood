import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import 'tashkeel_editor.dart';

/// The row of diacritics docked above the keyboard while a verse is typed:
/// eight keys of equal width.
class TashkeelToolbar extends StatelessWidget {
  const TashkeelToolbar({
    super.key,
    required this.onMark,
    required this.active,
  });

  /// Called with the mark of the key that was tapped.
  final ValueChanged<TashkeelMark> onMark;

  /// The marks the letter before the cursor carries: their keys are lit.
  final Set<TashkeelMark> active;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // Taps here belong to the text field: it keeps its focus and keyboard.
    return TextFieldTapRegion(
      child: Semantics(
        container: true,
        label: Strings.tashkeelToolbar,
        child: Material(
          color: palette.surface,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: palette.border, width: AppSizes.border),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: AppSizes.tashkeelKey,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final mark in TashkeelMark.values)
                      Expanded(
                        child: _MarkKey(
                          mark: mark,
                          active: active.contains(mark),
                          onTap: () => onMark(mark),
                        ),
                      ),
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

class _MarkKey extends StatelessWidget {
  const _MarkKey({
    required this.mark,
    required this.active,
    required this.onTap,
  });

  final TashkeelMark mark;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: active,
      label: mark.label,
      excludeSemantics: true,
      child: Ink(
        color: active ? palette.primaryTint : null,
        child: InkWell(
          key: ValueKey(mark),
          onTap: onTap,
          canRequestFocus: false,
          child: Center(
            child: Text(
              mark.sample,
              style: context.typography.tashkeelKey.colored(
                active ? palette.primary : palette.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
