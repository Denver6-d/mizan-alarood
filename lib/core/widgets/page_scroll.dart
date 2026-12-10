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
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: SingleChildScrollView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            top,
            AppSpacing.page,
            bottomPaddingOf(context),
          ),
          // The screens are short: every child is built, none lazily.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}
