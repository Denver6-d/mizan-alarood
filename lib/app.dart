import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/strings.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/theme_mode.dart';

/// Root widget: an Arabic-only, right-to-left application.
class MizanAlaroodApp extends ConsumerWidget {
  const MizanAlaroodApp({super.key});

  static const Locale arabic = Locale('ar');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: Strings.appName,
      debugShowCheckedModeBanner: false,
      locale: arabic,
      supportedLocales: const <Locale>[arabic],
      // Material, Cupertino and Widgets strings, backed by flutter_localizations.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
