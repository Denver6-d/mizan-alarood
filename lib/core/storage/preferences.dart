import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the app keeps on the device: the history, the bookmarked verses and
/// the theme mode.
///
/// Loaded once before the app starts and handed in as an override, so that
/// everything after it can read it without waiting.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('The preferences are loaded in main().'),
);

/// The names things are kept under.
abstract final class PreferenceKeys {
  static const String history = 'history.v1';
  static const String saved = 'saved.v1';
  static const String themeMode = 'theme_mode';
}
