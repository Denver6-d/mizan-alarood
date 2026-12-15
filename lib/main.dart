import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/startup/splash_hold.dart';
import 'core/storage/preferences.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/font_licenses.dart';
import 'features/analyzer/result/analysis_providers.dart';
import 'features/analyzer/suggest/model_licenses.dart';
import 'features/library/data/library_files.dart';
import 'features/library/library_providers.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // The splash stays until the first frame: at least SplashHold.minimum
  // from the start of the process, and until the analyzer is warm, but
  // never past SplashHold.maximum, whatever fails below.
  final age = await SplashHold.processAge();
  final allowFirstFrame = SplashHold.holdFirstFrame(binding, age: age);
  try {
    registerFontLicenses();
    registerModelLicenses();
    await AppTheme.drawBehindSystemBars();
    final preferences = await SharedPreferences.getInstance();
    final storage = await getApplicationSupportDirectory();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        libraryFilesProvider.overrideWithValue(
          LibraryFiles(Directory('${storage.path}/library'), rootBundle.load),
        ),
      ],
    );
    // The analyzer is spawned and warmed behind the splash, so that the
    // first verse weighed is answered at once.
    final analyzer = container.read(analyzerServiceProvider)..start();
    unawaited(
      SplashHold.wait(
        age: age,
        ready: analyzer.ready,
      ).whenComplete(allowFirstFrame),
    );
    runApp(
      UncontrolledProviderScope(
        container: container,
        child: const MizanAlaroodApp(),
      ),
    );
  } on Object {
    allowFirstFrame();
    rethrow;
  }
}
