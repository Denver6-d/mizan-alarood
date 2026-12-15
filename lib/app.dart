import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/strings.dart';
import 'core/theme/app_theme.dart';
import 'features/analyzer/result/analysis_providers.dart';
import 'features/settings/theme_mode.dart';

/// Root widget: an Arabic-only, right-to-left application.
class MizanAlaroodApp extends ConsumerStatefulWidget {
  const MizanAlaroodApp({super.key});

  static const Locale arabic = Locale('ar');

  @override
  ConsumerState<MizanAlaroodApp> createState() => _MizanAlaroodAppState();
}

class _MizanAlaroodAppState extends ConsumerState<MizanAlaroodApp> {
  @override
  void initState() {
    super.initState();
    // main() starts the analyzer behind the splash; where the app is built
    // without it (in the tests), it is started once the first frame is on
    // screen. Starting it again does nothing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(analyzerServiceProvider).start();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: Strings.appName,
      debugShowCheckedModeBanner: false,
      locale: MizanAlaroodApp.arabic,
      supportedLocales: const <Locale>[MizanAlaroodApp.arabic],
      // Material, Cupertino and Widgets strings, backed by flutter_localizations.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      // The system bars follow the theme on every screen.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.systemBarsFor(Theme.of(context).brightness),
        child: child!,
      ),
    );
  }
}
