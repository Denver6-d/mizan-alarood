import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../widgets/app_bottom_bar.dart';

/// The frame of the main places of the app, with the bar that switches
/// between them.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// The places of the bar, in order.
  static const List<BottomBarItem> items = [
    BottomBarItem(icon: Icons.balance_outlined, label: Strings.analyzerTab),
    BottomBarItem(icon: Icons.menu_book_outlined, label: Strings.libraryTab),
    BottomBarItem(
      icon: Icons.format_list_bulleted_outlined,
      label: Strings.metersTab,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // While the keyboard is up the bar makes room for what is being typed.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: shell,
      bottomNavigationBar: keyboardOpen
          ? null
          : AppBottomBar(
              items: items,
              currentIndex: shell.currentIndex,
              onTap: (index) => shell.goBranch(
                index,
                // Tapping the place one is in goes back to its start.
                initialLocation: index == shell.currentIndex,
              ),
            ),
    );
  }
}
