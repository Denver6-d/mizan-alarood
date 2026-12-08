import 'package:material_ui/material_ui.dart';

void main() {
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
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.teal)),
      home: const HomeScreen(),
    );
  }
}

/// Empty home screen; the analyzer UI will be built here.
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
