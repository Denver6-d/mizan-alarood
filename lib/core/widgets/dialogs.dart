import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/app_theme.dart';
import 'buttons.dart';

/// Asks before something that cannot be undone. True when it was confirmed.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String question,
  required String confirmLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(question),
      contentPadding: const EdgeInsets.fromLTRB(
        AppSpacing.x24,
        AppSpacing.x24,
        AppSpacing.x24,
        AppSpacing.x8,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.x12,
        0,
        AppSpacing.x12,
        AppSpacing.x12,
      ),
      actions: [
        AppTextButton(
          label: Strings.cancel,
          color: context.palette.text2,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AppTextButton(
          label: confirmLabel,
          color: context.palette.danger,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
