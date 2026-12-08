import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pill.dart';
import 'history.dart';

/// «آخر ما وزنت»: the verses analyzed last. Shows nothing while there are
/// none.
class HistorySection extends ConsumerWidget {
  const HistorySection({super.key});

  static Key rowKey(HistoryEntry entry) =>
      ValueKey('history-${entry.sadr}|${entry.ajuz}');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(historyProvider);
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle(Strings.history),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (index, entry) in entries.indexed) ...[
                if (index > 0) const Divider(),
                _HistoryRow(
                  key: HistorySection.rowKey(entry),
                  entry: entry,
                  onOpen: () =>
                      context.push(AppRoutes.result(entry.sadr, entry.ajuz)),
                  onDelete: () =>
                      ref.read(historyProvider.notifier).remove(entry),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One verse: its first half and what was found. Swiping it away or holding
/// it deletes it.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    super.key,
    required this.entry,
    required this.onOpen,
    required this.onDelete,
  });

  final HistoryEntry entry;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: const Text(Strings.deleteEntryQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(Strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(Strings.delete),
          ),
        ],
      ),
    );
    if (confirmed ?? false) onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Dismissible(
      key: ValueKey('dismiss-${entry.sadr}|${entry.ajuz}'),
      onDismissed: (_) => onDelete(),
      background: ColoredBox(
        color: palette.errorBg,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(Icons.delete_outline, color: palette.errorText),
              Icon(Icons.delete_outline, color: palette.errorText),
            ],
          ),
        ),
      ),
      child: InkWell(
        onTap: onOpen,
        onLongPress: () => _confirmDelete(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.sadr,
                    style: context.typography.verseSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Pill(
                  entry.headline,
                  tone: entry.fits ? PillTone.primary : PillTone.error,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
