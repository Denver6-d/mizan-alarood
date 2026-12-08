import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pill.dart';
import '../history/history.dart';
import 'theme_mode.dart';

/// الإعدادات: the look of the app, the history, and what the app is.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const Key clearHistoryTile = Key('clear-history');
  static const Key licensesTile = Key('licenses');

  Future<void> _clearHistory(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: const Text(Strings.clearHistoryQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(Strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(Strings.clear),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    ref.read(historyProvider.notifier).clear();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(Strings.historyCleared)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final hasHistory = ref.watch(historyProvider).isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text(Strings.settings)),
      body: ContentList(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    Strings.appearance,
                    style: context.typography.sectionTitle,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(Strings.themeSystem),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text(Strings.themeLight),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text(Strings.themeDark),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (selection) => ref
                        .read(themeModeProvider.notifier)
                        .set(selection.first),
                  ),
                ],
              ),
            ),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              key: clearHistoryTile,
              leading: const Icon(Icons.delete_sweep_outlined),
              title: const Text(Strings.clearHistory),
              enabled: hasHistory,
              onTap: () => _clearHistory(context, ref),
            ),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    Strings.about,
                    style: context.typography.sectionTitle,
                  ),
                ),
                const ListTile(
                  leading: Icon(Icons.balance_outlined),
                  title: Text(Strings.appName),
                  subtitle: Text('${Strings.version} ${Strings.appVersion}'),
                ),
                const Divider(),
                ListTile(
                  key: licensesTile,
                  leading: const Icon(Icons.description_outlined),
                  title: const Text(Strings.licenses),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: Strings.appName,
                    applicationVersion: Strings.appVersion,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
