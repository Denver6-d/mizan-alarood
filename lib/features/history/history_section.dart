import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/texts.dart';
import 'history.dart';

/// «آخر ما وزنت»: the verses analyzed last, or a word on what will be here.
class HistorySection extends ConsumerWidget {
  const HistorySection({super.key});

  static const Key emptyState = Key('history-empty');

  static Key rowKey(HistoryEntry entry) => ValueKey(
    'history-${entry.sadr}|${entry.ajuz}${entry.isHalf ? '|half' : ''}',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(historyProvider);
    return Section(
      title: Strings.history,
      child: entries.isEmpty
          ? DashedCard(
              key: emptyState,
              child: Text(
                Strings.historyEmpty,
                textAlign: TextAlign.center,
                style: context.typography.bodySmall.colored(
                  context.palette.text2,
                ),
              ),
            )
          : RowsCard(
              rows: [
                for (final entry in entries)
                  _HistoryRow(
                    key: HistorySection.rowKey(entry),
                    entry: entry,
                    onOpen: () =>
                        // In the meter it was shown in, and as a half if it
                        // was weighed as one.
                        context.push(
                          AppRoutes.result(
                            entry.sadr,
                            entry.ajuz,
                            meter: entry.shownIn,
                            half: entry.isHalf,
                          ),
                        ),
                    onDelete: () =>
                        ref.read(historyProvider.notifier).remove(entry),
                  ),
              ],
            ),
    );
  }
}

/// One verse: its first half, and what was found at the end of the row.
/// Swiping it away or holding it deletes it.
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
    final confirmed = await confirmDestructive(
      context,
      question: Strings.deleteEntryQuestion,
      confirmLabel: Strings.delete,
    );
    if (confirmed) onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    return Dismissible(
      key: ValueKey(
        'dismiss-${entry.sadr}|${entry.ajuz}${entry.isHalf ? '|half' : ''}',
      ),
      onDismissed: (_) => onDelete(),
      background: ColoredBox(
        color: palette.dangerTint,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.card),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(Icons.delete_outline_outlined, color: palette.danger),
              Icon(Icons.delete_outline_outlined, color: palette.danger),
            ],
          ),
        ),
      ),
      child: InkWell(
        onTap: onOpen,
        onLongPress: () => _confirmDelete(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.listRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.card,
              vertical: AppSpacing.x8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.sadr,
                    style: typography.verseList,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.x12),
                Text(
                  entry.headline,
                  // Only what is broken takes a color.
                  style: typography.caption.colored(
                    entry.fits ? palette.text2 : palette.danger,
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
