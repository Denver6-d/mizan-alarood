import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/theme/font_licenses.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/history/history.dart';
import 'package:mizan_alarood/features/history/history_section.dart';
import 'package:mizan_alarood/features/settings/settings_screen.dart';
import 'package:mizan_alarood/features/settings/theme_mode.dart';

import 'helpers.dart';

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byKey(InputScreen.settingsButton));
  await tester.pumpAndSettle();
  expect(find.byType(SettingsScreen), findsOneWidget);
}

Brightness brightnessOf(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

void main() {
  test('the version shown is the version of the pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version: ([\d.]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(Strings.appVersion, version);
  });

  group('the theme mode', () {
    testWidgets('follows the system by default', (tester) async {
      await pumpApp(tester);
      expect(containerOf(tester).read(themeModeProvider), ThemeMode.system);
      expect(brightnessOf(tester), Brightness.light);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpAndSettle();
      expect(brightnessOf(tester), Brightness.dark);
    });

    testWidgets('is switched in the settings, and saved', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);

      await tester.tap(find.text(Strings.themeDark));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(themeModeProvider), ThemeMode.dark);
      expect(brightnessOf(tester), Brightness.dark);
      final preferences = containerOf(tester).read(sharedPreferencesProvider);
      expect(preferences.getString(PreferenceKeys.themeMode), 'dark');
      expect(
        Theme.of(tester.element(find.byType(SettingsScreen)))
            .scaffoldBackgroundColor,
        AppPalette.dark.bg,
      );

      await tester.tap(find.text(Strings.themeLight));
      await tester.pumpAndSettle();
      expect(brightnessOf(tester), Brightness.light);
      expect(preferences.getString(PreferenceKeys.themeMode), 'light');

      await tester.tap(find.text(Strings.themeSystem));
      await tester.pumpAndSettle();
      expect(preferences.getString(PreferenceKeys.themeMode), 'system');
    });

    testWidgets('the saved mode is used at the next start', (tester) async {
      await pumpApp(tester, stored: {PreferenceKeys.themeMode: 'dark'});
      expect(containerOf(tester).read(themeModeProvider), ThemeMode.dark);
      expect(brightnessOf(tester), Brightness.dark);
    });

    testWidgets('a saved value that is no mode falls back to the system', (
      tester,
    ) async {
      await pumpApp(tester, stored: {PreferenceKeys.themeMode: 'purple'});
      expect(containerOf(tester).read(themeModeProvider), ThemeMode.system);
    });
  });

  group('clearing the history', () {
    final saved = {
      PreferenceKeys.history: jsonEncode([
        const HistoryEntry(
          sadr: qifaSadr,
          ajuz: qifaAjuz,
          headline: 'الطويل',
          fits: true,
        ).toJson(),
      ]),
    };

    testWidgets('asks first, and does nothing on cancel', (tester) async {
      await pumpApp(tester, stored: saved);
      await openSettings(tester);
      await tester.tap(find.byKey(SettingsScreen.clearHistoryTile));
      await tester.pumpAndSettle();
      expect(find.text(Strings.clearHistoryQuestion), findsOneWidget);

      await tester.tap(find.text(Strings.cancel));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(historyProvider), hasLength(1));
    });

    testWidgets('empties it once confirmed', (tester) async {
      await pumpApp(tester, stored: saved);
      await openSettings(tester);
      await tester.tap(find.byKey(SettingsScreen.clearHistoryTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.clear));
      await tester.pumpAndSettle();

      expect(containerOf(tester).read(historyProvider), isEmpty);
      expect(find.text(Strings.historyCleared), findsOneWidget);
      final preferences = containerOf(tester).read(sharedPreferencesProvider);
      expect(preferences.getString(PreferenceKeys.history), isNull);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byKey(HistorySection.emptyState), findsOneWidget);
    });

    testWidgets('is disabled when there is nothing to clear', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      final tile = tester.widget<ListTile>(
        find.byKey(SettingsScreen.clearHistoryTile),
      );
      expect(tile.enabled, isFalse);
    });
  });

  group('about', () {
    testWidgets('shows the name and the version', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      expect(find.text(Strings.appName), findsOneWidget);
      expect(find.text('الإصدار 1.0.0'), findsOneWidget);
    });

    testWidgets('opens the licenses page, with the fonts on it', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 3000));
      // main() does this before the app starts.
      registerFontLicenses();
      await pumpApp(tester);
      await openSettings(tester);
      await tester.tap(find.byKey(SettingsScreen.licensesTile));
      // The licenses are read from the assets and sorted in idle time, off
      // the fake clock of the test.
      for (var i = 0; i < 20 && find.text('Amiri').evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();

      expect(find.byType(LicensePage), findsOneWidget);
      expect(find.text('Amiri'), findsOneWidget);
      expect(find.text('IBM Plex Sans Arabic'), findsOneWidget);
    });
  });
}
