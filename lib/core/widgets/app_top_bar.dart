import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/app_routes.dart';
import '../strings.dart';
import '../theme/app_theme.dart';
import 'buttons.dart';

/// How far an icon button stands from the side of the screen, so that its
/// icon sits on the page padding.
const double _barInset =
    AppSpacing.page - (AppSizes.iconButton - AppSizes.icon) / 2;

/// The bar at the top of a screen that is not a tab: the way back, the title
/// of the screen and its actions.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({super.key, required this.title, this.actions = const []});

  static const Key backButton = Key('back-button');

  final String title;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(AppSizes.topBar);

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.analyzer);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.bg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: AppSizes.topBar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _barInset),
            child: Row(
              children: [
                AppIconButton(
                  key: backButton,
                  icon: Icons.arrow_back_outlined,
                  label: Strings.back,
                  onPressed: () => _back(context),
                ),
                const SizedBox(width: AppSpacing.x4),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typography.screenTitle,
                    ),
                  ),
                ),
                ...actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The first row of a tab: its name, and an action at its end if it has one.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.topBar),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: context.typography.pageTitle),
            ),
          ),
          if (action != null)
            // The icon ends on the page padding, not its tap area.
            Transform.translate(
              offset: Offset(
                (AppSizes.iconButton - AppSizes.icon) /
                    2 *
                    (Directionality.of(context) == TextDirection.rtl ? -1 : 1),
                0,
              ),
              child: action,
            ),
        ],
      ),
    );
  }
}
