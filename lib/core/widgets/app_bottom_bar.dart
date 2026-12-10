import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// One place of the bottom bar.
class BottomBarItem {
  const BottomBarItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// The bar that switches between the main places of the app: an icon and a
/// label for each, the current one in the primary color.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<BottomBarItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  static Key itemKey(int index) => ValueKey('bottom-bar-$index');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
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
            height: AppSizes.bottomBar,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, item) in items.indexed)
                  Expanded(
                    child: _Item(
                      key: itemKey(index),
                      item: item,
                      selected: index == currentIndex,
                      onTap: () => onTap(index),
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

class _Item extends StatelessWidget {
  const _Item({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final BottomBarItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.primary : palette.text2;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, size: AppSizes.icon, color: color),
            const SizedBox(height: AppSpacing.x2),
            Text(
              item.label,
              maxLines: 1,
              style: context.typography.tabLabel.colored(color),
            ),
          ],
        ),
      ),
    );
  }
}
