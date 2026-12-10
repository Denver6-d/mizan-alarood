import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/page_scroll.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/texts.dart';
import '../history/history.dart';
import 'theme_mode.dart';

/// الإعدادات: the look of the app, the history, and what the app is.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const Key clearHistoryTile = Key('clear-history');
  static const Key versionTile = Key('version');
  static const Key licensesTile = Key('licenses');
  static const Key privacyTile = Key('privacy');

  Future<void> _clearHistory(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmDestructive(
      context,
      question: Strings.clearHistoryQuestion,
      confirmLabel: Strings.clear,
    );
    if (!confirmed) return;
    ref.read(historyProvider.notifier).clear();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(Strings.historyCleared)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final typography = context.typography;
    final hasHistory = ref.watch(historyProvider).isNotEmpty;
    final caption = typography.caption.colored(palette.text2);
    return Scaffold(
      appBar: const AppTopBar(title: Strings.settings),
      body: PageScroll(
        children: [
          Section(
            title: Strings.appearance,
            child: SegmentedControl<ThemeMode>(
              segments: const [
                (ThemeMode.system, Strings.themeSystem),
                (ThemeMode.light, Strings.themeLight),
                (ThemeMode.dark, Strings.themeDark),
              ],
              selected: ref.watch(themeModeProvider),
              onChanged: ref.read(themeModeProvider.notifier).set,
            ),
          ),
          const SectionGap(),
          Section(
            title: Strings.historySection,
            child: RowsCard(
              rows: [
                _Row(
                  key: clearHistoryTile,
                  label: Strings.clearHistory,
                  // With nothing to clear the row is at rest.
                  color: hasHistory ? palette.danger : palette.text3,
                  onTap: hasHistory ? () => _clearHistory(context, ref) : null,
                ),
              ],
            ),
          ),
          const SectionGap(),
          Section(
            title: Strings.about,
            child: RowsCard(
              rows: [
                _Row(
                  key: versionTile,
                  label: Strings.version,
                  trailing: const MonoText(Strings.appVersion),
                ),
                _Row(
                  key: licensesTile,
                  label: Strings.fontLicenses,
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: Strings.appName,
                    applicationVersion: Strings.appVersion,
                  ),
                ),
                _Row(
                  key: privacyTile,
                  label: Strings.privacyPolicy,
                  onTap: () => context.push(AppRoutes.privacy),
                ),
              ],
            ),
          ),
          const SectionGap(),
          Text(Strings.copyright, textAlign: TextAlign.center, style: caption),
          const SizedBox(height: AppSpacing.x4),
          Text(
            Strings.offlineNote,
            textAlign: TextAlign.center,
            style: caption,
          ),
        ],
      ),
    );
  }
}

/// A row of a settings card: what it is and, at its end, its value or the
/// way onward.
class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.label,
    this.trailing,
    this.color,
    this.onTap,
  });

  final String label;

  /// What stands at the end of the row; the arrow onward when the row can
  /// be tapped and nothing else is given.
  final Widget? trailing;

  /// The color of the label; the text color unless given.
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final onward = trailing == null && onTap != null && color == null;
    return Semantics(
      button: onTap != null,
      enabled: onTap != null || trailing != null,
      child: InkWell(
        onTap: onTap,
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
                    label,
                    style: context.typography.body.colored(
                      color ?? palette.text,
                    ),
                  ),
                ),
                if (trailing case final trailing?) ...[
                  const SizedBox(width: AppSpacing.x12),
                  trailing,
                ],
                if (onward) ...[
                  const SizedBox(width: AppSpacing.x8),
                  // The arrow points onward: to the left in Arabic.
                  Icon(
                    Icons.chevron_right_outlined,
                    size: AppSizes.smallIcon,
                    color: palette.text3,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// سياسة الخصوصية: what the app does with what is typed into it. Nothing.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    return Scaffold(
      appBar: const AppTopBar(title: Strings.privacyPolicy),
      body: PageScroll(
        children: [
          for (final (index, paragraph)
              in Strings.privacyParagraphs.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.stack),
            Text(paragraph, style: typography.body),
          ],
        ],
      ),
    );
  }
}
