import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/theme/font_licenses.dart';

void main() {
  group('design tokens', () {
    test('light', () {
      const p = AppPalette.light;
      expect(p.background, const Color(0xFFFBF8F2));
      expect(p.surface, const Color(0xFFFFFFFF));
      expect(p.border, const Color(0xFFE6DFCF));
      expect(p.text, const Color(0xFF1F2A24));
      expect(p.muted, const Color(0xFF5F5E5A));
      expect(p.primary, const Color(0xFF0F5132));
      expect(p.onPrimary, const Color(0xFFFFFFFF));
      expect(p.primaryTint, const Color(0xFFE3EFE7));
      expect(p.warnBg, const Color(0xFFFAEEDA));
      expect(p.warnText, const Color(0xFF633806));
      expect(p.errorBg, const Color(0xFFFCEBEB));
      expect(p.errorText, const Color(0xFF791F1F));
      expect(p.errorStrong, const Color(0xFFB42318));
      expect(p.toolbar, const Color(0xFFEDE7DA));
    });

    test('dark', () {
      const p = AppPalette.dark;
      expect(p.background, const Color(0xFF111814));
      expect(p.surface, const Color(0xFF1A231E));
      expect(p.border, const Color(0xFF2C3A32));
      expect(p.text, const Color(0xFFE9E4D8));
      expect(p.muted, const Color(0xFFA8A398));
      expect(p.primary, const Color(0xFF7CC79B));
      expect(p.onPrimary, const Color(0xFF0B1F14));
      expect(p.primaryTint, const Color(0xFF1F3A2B));
      expect(p.warnBg, const Color(0xFF3A2A10));
      expect(p.warnText, const Color(0xFFF2C77A));
      expect(p.errorBg, const Color(0xFF3A1A1A));
      expect(p.errorText, const Color(0xFFF4B4B4));
      expect(p.errorStrong, const Color(0xFFF09595));
      expect(p.toolbar, const Color(0xFF1F2A24));
    });

    test('radii', () {
      expect(AppRadii.card, 16);
      expect(AppRadii.input, 10);
      expect(AppRadii.chip, 20);
    });
  });

  group('themes', () {
    test('each carries its palette and is Material 3', () {
      expect(AppTheme.light.extension<AppPalette>(), AppPalette.light);
      expect(AppTheme.dark.extension<AppPalette>(), AppPalette.dark);
      expect(AppTheme.light.useMaterial3, isTrue);
      expect(AppTheme.light.brightness, Brightness.light);
      expect(AppTheme.dark.brightness, Brightness.dark);
      expect(
        AppTheme.light.scaffoldBackgroundColor,
        AppPalette.light.background,
      );
      expect(AppTheme.dark.scaffoldBackgroundColor, AppPalette.dark.background);
    });

    test('the interface is set in IBM Plex Sans Arabic, verses in Amiri', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        expect(theme.textTheme.bodyMedium!.fontFamily, AppFonts.ui);
        final typography = theme.extension<AppTypography>()!;
        expect(typography.verse.fontFamily, AppFonts.verse);
        expect(typography.verseInput.fontFamily, AppFonts.verse);
        expect(typography.verseInput.fontSize, 20);
      }
    });
  });

  group('fonts', () {
    test('every font file and license named in the pubspec is in the repo', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final assets = RegExp(r'assets/fonts/\S+').allMatches(pubspec);
      expect(assets.length, 7);
      for (final match in assets) {
        expect(
          File(match.group(0)!).existsSync(),
          isTrue,
          reason: match.group(0),
        );
      }
      for (final family in [AppFonts.verse, AppFonts.ui]) {
        expect(pubspec, contains('family: $family'));
      }
    });

    testWidgets('both font licenses are registered', (tester) async {
      registerFontLicenses();
      final entries = await tester.runAsync(
        () => LicenseRegistry.licenses.toList(),
      );
      final packages = {for (final entry in entries!) ...entry.packages};
      expect(packages, containsAll(fontLicenseAssets.keys));
      final amiri = entries.firstWhere((e) => e.packages.contains('Amiri'));
      final text = amiri.paragraphs.map((p) => p.text).join(' ');
      expect(text, contains('SIL Open Font License'));
    });
  });
}
