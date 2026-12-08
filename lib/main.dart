import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/font_licenses.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  runApp(const MizanAlaroodApp());
}

/// Root widget: an Arabic-only, right-to-left application.
class MizanAlaroodApp extends StatelessWidget {
  const MizanAlaroodApp({super.key});

  static const String appTitle = 'ميزان العروض';
  static const Locale arabic = Locale('ar');

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      locale: arabic,
      supportedLocales: const <Locale>[arabic],
      // Material, Cupertino and Widgets strings, backed by flutter_localizations.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const HomeScreen(),
    );
  }
}

/// Empty home screen; the analyzer UI is built on top of this.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(MizanAlaroodApp.appTitle)),
      body: const SizedBox.expand(),
    );
  }
}
