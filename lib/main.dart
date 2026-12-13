import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/storage/preferences.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/font_licenses.dart';
import 'features/analyzer/suggest/model_licenses.dart';
import 'features/library/data/library_files.dart';
import 'features/library/library_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  registerModelLicenses();
  await AppTheme.drawBehindSystemBars();
  final preferences = await SharedPreferences.getInstance();
  final storage = await getApplicationSupportDirectory();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        libraryFilesProvider.overrideWithValue(
          LibraryFiles(Directory('${storage.path}/library'), rootBundle.load),
        ),
      ],
      child: const MizanAlaroodApp(),
    ),
  );
}
