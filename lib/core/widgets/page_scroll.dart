import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The scrolling content of a screen.
///
/// It starts at the top, keeps the page padding at its sides and ends with
/// the section gap and the system inset under it, so that nothing is left
/// under the system navigation bar. On a wide screen it stays readable.
class PageScroll extends StatelessWidget {
  const PageScroll({
    super.key,
    required this.children,
    this.top = AppSpacing.x8,
    this.controller,
  });

  final List<Widget> children;

  /// The gap above the first child.
  final double top;

  final ScrollController? controller;

  /// The padding under the content of a screen: the section gap and whatever
  /// the system keeps for itself at the bottom.
  static double bottomPaddingOf(BuildContext context) =>
      AppSpacing.section + MediaQuery.paddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    // The scroll view fills the space it is given, however short its
    // content, so that it can be dragged from anywhere; only the content is
    // kept to a readable width.
    return SizedBox.expand(
      child: SingleChildScrollView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          top,
          AppSpacing.page,
          bottomPaddingOf(context),
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth - 2 * AppSpacing.page,
            ),
            // The screens are short: every child is built, none lazily.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
