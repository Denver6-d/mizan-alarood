import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/theme/font_licenses.dart';
import 'package:mizan_alarood/core/widgets/app_bottom_bar.dart';
import 'package:mizan_alarood/core/widgets/app_top_bar.dart';
import 'package:mizan_alarood/core/widgets/segmented_control.dart';
import 'package:mizan_alarood/core/widgets/system_inset_strip.dart';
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

      await goBack(tester);
      expect(find.byKey(HistorySection.emptyState), findsOneWidget);
    });

    testWidgets('is a row in the danger color, at rest when there is nothing '
        'to clear', (tester) async {
      await pumpApp(tester, stored: saved);
      await openSettings(tester);
      Color? colorOf() =>
          tester.widget<Text>(find.text(Strings.clearHistory)).style!.color;
      expect(find.text(Strings.historySection), findsOneWidget);
      expect(Strings.clearHistory, 'مسح سجل الأبيات');
      expect(colorOf(), AppPalette.light.danger);
      expect(
        tester.getSize(find.byKey(SettingsScreen.clearHistoryTile)).height,
        48,
      );

      await tester.tap(find.byKey(SettingsScreen.clearHistoryTile));
      await tester.pumpAndSettle();
      // The dialog: no shadow, the confirming word in the danger color.
      final dialog = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(dialog.elevation, 0);
      expect(
        tester.widget<Text>(find.text(Strings.clear)).style!.color,
        AppPalette.light.danger,
      );
      await tester.tap(find.text(Strings.clear));
      await tester.pumpAndSettle();

      expect(colorOf(), AppPalette.light.text3);
      await tester.tap(find.byKey(SettingsScreen.clearHistoryTile));
      await tester.pumpAndSettle();
      expect(find.text(Strings.clearHistoryQuestion), findsNothing);
    });
  });

  group('the look of the screen', () {
    testWidgets('a bar with the way back and the title', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      final bar = find.byType(AppTopBar);
      expect(tester.getSize(bar).height, 56);
      expect(
        find.descendant(of: bar, matching: find.text(Strings.settings)),
        findsOneWidget,
      );
      expect(find.byKey(AppTopBar.backButton), findsOneWidget);
      // Above the bottom bar: the settings fill the screen.
      expect(find.byType(AppBottomBar), findsNothing);
    });

    testWidgets('the appearance is a segmented control of three', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 915));
      await pumpApp(tester);
      await openSettings(tester);
      expect(find.text(Strings.appearance), findsOneWidget);
      final control = find.byType(SegmentedControl<ThemeMode>);
      expect(tester.getSize(control), const Size(412 - 40, 40));
      expect(
        tester.widget<SegmentedControl<ThemeMode>>(control).segments,
        const [
          (ThemeMode.system, 'حسب الهاتف'),
          (ThemeMode.light, 'فاتح'),
          (ThemeMode.dark, 'داكن'),
        ],
      );
      final track = tester.widget<Container>(
        find.descendant(of: control, matching: find.byType(Container)).first,
      );
      expect(track.padding, const EdgeInsets.all(3));
      expect(
        (track.decoration! as BoxDecoration).color,
        AppPalette.light.surface2,
      );

      BoxDecoration thumb(ThemeMode mode) =>
          tester
                  .widget<AnimatedContainer>(
                    find.descendant(
                      of: find.byKey(ValueKey(mode)),
                      matching: find.byType(AnimatedContainer),
                    ),
                  )
                  .decoration!
              as BoxDecoration;
      // The chosen one alone is a thumb, and the thumb alone has a shadow.
      expect(thumb(ThemeMode.system).color, AppPalette.light.surface);
      expect(thumb(ThemeMode.system).borderRadius, BorderRadius.circular(9));
      expect(thumb(ThemeMode.system).boxShadow, AppShadows.thumb);
      expect(thumb(ThemeMode.light).color, isNull);
      expect(thumb(ThemeMode.light).boxShadow, isNull);
      // Each segment is a third of what the padding leaves.
      expect(
        tester.getSize(find.byKey(const ValueKey(ThemeMode.light))),
        const Size((412 - 40 - 6) / 3, 34),
      );
    });

    testWidgets('ends with who made it and what it does on the network', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 915));
      await pumpApp(tester);
      await openSettings(tester);
      for (final line in [
        'ميزان العروض · © ٢٠٢٦ Denver',
        'يعمل على هاتفك دون حساب، ولا يتصل بالإنترنت إلا لتنزيل دواوين المكتبة.',
      ]) {
        final text = tester.widget<Text>(find.text(line));
        expect(text.textAlign, TextAlign.center);
        expect(text.style!.fontSize, 12);
      }
      expect(Strings.copyright, 'ميزان العروض · © ٢٠٢٦ Denver');
      // Nothing but the library's downloads goes on the network.
      expect(
        Strings.offlineNote,
        'يعمل على هاتفك دون حساب، ولا يتصل بالإنترنت إلا لتنزيل دواوين المكتبة.',
      );
    });
  });

  group('about', () {
    testWidgets('shows the version in mono', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      expect(find.text(Strings.about), findsOneWidget);
      expect(Strings.about, 'حول التطبيق');
      final row = find.byKey(SettingsScreen.versionTile);
      expect(
        find.descendant(of: row, matching: find.text(Strings.version)),
        findsOneWidget,
      );
      final value = tester.widget<Text>(
        find.descendant(of: row, matching: find.text(Strings.appVersion)),
      );
      expect(value.style!.fontFamily, AppFonts.mono);
    });

    testWidgets('opens the licenses page, with the three fonts on it', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 3000));
      // main() does this before the app starts.
      registerFontLicenses();
      await pumpApp(tester);
      await openSettings(tester);
      expect(find.text('رخص الخطوط'), findsOneWidget);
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
      expect(find.byKey(SystemInsetStrip.stripKey), findsWidgets);
      expect(find.text('Amiri'), findsOneWidget);
      expect(find.text('IBM Plex Sans Arabic'), findsOneWidget);
      expect(find.text('IBM Plex Mono'), findsOneWidget);
    });

    testWidgets('opens the privacy policy, a page of the app', (tester) async {
      setScreen(tester, const Size(412, 915));
      await pumpApp(tester);
      await openSettings(tester);
      await tester.ensureVisible(find.byKey(SettingsScreen.privacyTile));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(SettingsScreen.privacyTile));
      await tester.pumpAndSettle();

      expect(find.byType(PrivacyScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppTopBar),
          matching: find.text('سياسة الخصوصية'),
        ),
        findsOneWidget,
      );
      // No data, no account, no network.
      final page = Strings.privacyParagraphs.join(' ');
      expect(page, contains('لا يجمع'));
      expect(page, contains('لا يحتاج إلى حساب'));
      expect(page, contains('ولا يتصل بالإنترنت إلا حين تطلب تنزيل ديوان'));
      expect(page, contains('دون أن يرسل شيئاً عنك'));
      for (final paragraph in Strings.privacyParagraphs) {
        expect(find.text(paragraph), findsOneWidget);
      }

      await goBack(tester);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byType(PrivacyScreen), findsNothing);
    });
  });
}
