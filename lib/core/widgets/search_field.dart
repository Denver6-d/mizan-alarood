import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/app_theme.dart';

/// A field to filter a list by.
class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.controller, required this.hint});

  final TextEditingController controller;
  final String hint;

  static const Key clearButton = Key('search-clear');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.field),
        side: BorderSide(color: palette.border, width: AppSizes.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.searchField),
        child: Row(
          children: [
            const SizedBox(width: AppSpacing.x12),
            Icon(
              Icons.search_outlined,
              size: AppSizes.smallIcon,
              color: palette.text3,
            ),
            const SizedBox(width: AppSpacing.x8),
            Expanded(
              child: TextField(
                controller: controller,
                style: typography.body,
                cursorColor: palette.primary,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: typography.body.colored(palette.text3),
                  hintMaxLines: 1,
                ),
              ),
            ),
            // Shown only once there is something to clear.
            ListenableBuilder(
              listenable: controller,
              builder: (context, _) => controller.text.isEmpty
                  ? const SizedBox(width: AppSpacing.x12)
                  : Semantics(
                      button: true,
                      label: Strings.clearSearch,
                      child: InkResponse(
                        key: clearButton,
                        onTap: controller.clear,
                        radius: AppSizes.searchField / 2,
                        child: SizedBox.square(
                          dimension: AppSizes.searchField,
                          child: Icon(
                            Icons.close_outlined,
                            size: AppSizes.smallIcon,
                            color: palette.text3,
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
