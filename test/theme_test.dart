import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/theme/font_licenses.dart';

/// A style of the scale as size / line height / weight.
(double, double, FontWeight) scaleOf(TextStyle style) => (
  style.fontSize!,
  (style.fontSize! * style.height!).roundToDouble(),
  style.fontWeight!,
);

void main() {
  group('colors', () {
    test('light', () {
      const p = AppPalette.light;
      expect(p.bg, const Color(0xFFF7F6F2));
      expect(p.surface, const Color(0xFFFFFFFF));
      expect(p.surface2, const Color(0xFFF0EEE8));
      expect(p.border, const Color(0xFFE3E0D7));
      expect(p.text, const Color(0xFF1C1F1D));
      expect(p.text2, const Color(0xFF5B5F5C));
      expect(p.text3, const Color(0xFF6F736F));
      expect(p.primary, const Color(0xFF0F5132));
      expect(p.onPrimary, const Color(0xFFFFFFFF));
      expect(p.primaryTint, const Color(0xFFE5EFE9));
      expect(p.danger, const Color(0xFFB42318));
      expect(p.dangerTint, const Color(0xFFFCEBE9));
      expect(p.warn, const Color(0xFF875800));
      expect(p.warnTint, const Color(0xFFFAF0DA));
    });

    test('dark', () {
      const p = AppPalette.dark;
      expect(p.bg, const Color(0xFF141516));
      expect(p.surface, const Color(0xFF1C1D1F));
      expect(p.surface2, const Color(0xFF25262A));
      expect(p.border, const Color(0xFF313337));
      expect(p.text, const Color(0xFFECEDEE));
      expect(p.text2, const Color(0xFFA6A9AD));
      expect(p.text3, const Color(0xFF8C8F93));
      expect(p.primary, const Color(0xFF6CC497));
      expect(p.onPrimary, const Color(0xFF0B1F14));
      expect(p.primaryTint, const Color(0xFF1C3026));
      expect(p.danger, const Color(0xFFFF8A80));
      expect(p.dangerTint, const Color(0xFF3A1F1D));
      expect(p.warn, const Color(0xFFF2C26B));
      expect(p.warnTint, const Color(0xFF372C16));
    });
  });

  group('type scale', () {
    for (final (name, palette) in [
      ('light', AppPalette.light),
      ('dark', AppPalette.dark),
    ]) {
      final t = AppTypography.of(palette);

      test('$name: the interface, as size / line height / weight', () {
        const regular = FontWeight.w400;
        const medium = FontWeight.w500;
        const semiBold = FontWeight.w600;
        expect(scaleOf(t.pageTitle), (24, 32, semiBold));
        expect(scaleOf(t.screenTitle), (17, 24, semiBold));
        expect(scaleOf(t.meterTitle), (26, 32, semiBold));
        expect(scaleOf(t.button), (16, 24, semiBold));
        expect(scaleOf(t.body), (15, 24, regular));
        expect(scaleOf(t.bodySmall), (14, 22, regular));
        expect(scaleOf(t.label), (13, 18, medium));
        expect(scaleOf(t.caption), (12, 16, regular));
        expect(scaleOf(t.tabLabel), (11, 14, medium));
        expect(scaleOf(t.mono), (11, 16, regular));
        for (final style in [
          t.pageTitle,
          t.screenTitle,
          t.meterTitle,
          t.button,
          t.body,
          t.bodySmall,
          t.label,
          t.caption,
          t.tabLabel,
        ]) {
          expect(style.fontFamily, AppFonts.ui);
          expect(style.color, palette.text);
        }
        expect(t.mono.fontFamily, AppFonts.mono);
      });

      test('$name: verses, as size / line height', () {
        (double, double) verse(TextStyle style) {
          expect(style.fontFamily, AppFonts.verse);
          final (size, lineHeight, _) = scaleOf(style);
          return (size, lineHeight);
        }

        expect(verse(t.verseCard), (21, 38));
        expect(verse(t.verseInput), (20, 34));
        expect(verse(t.verseList), (19, 32));
        expect(verse(t.verseCell), (16, 26));
        expect(verse(t.mnemonic), (20, 36));
        expect(verse(t.tashkeelKey).$1, 26);
      });
    }
  });

  group('spacing, radii and sizes', () {
    test('spacing', () {
      expect(AppSpacing.page, 20);
      expect(AppSpacing.section, 24);
      expect(AppSpacing.titleGap, 8);
      expect(AppSpacing.stack, 12);
      expect(AppSpacing.card, 16);
      expect(AppSpacing.verseCard, 20);
      expect(AppSpacing.cellVertical, 12);
      expect(AppSpacing.cellHorizontal, 4);
      expect(AppSpacing.wordMargin, 2);
    });

    test('radii', () {
      expect(AppRadii.card, 16);
      expect(AppRadii.field, 12);
      expect(AppRadii.thumb, 9);
      expect(AppRadii.pill, 999);
      expect(AppRadii.stateIcon, 14);
      expect(AppRadii.word, 4);
    });

    test('heights', () {
      expect(AppSizes.primaryButton, 52);
      expect(AppSizes.listRow, 48);
      expect(AppSizes.iconButton, 44);
      expect(AppSizes.icon, inInclusiveRange(22, 24));
      expect(AppSizes.topBar, 56);
      expect(AppSizes.bottomBar, 56);
      expect(AppSizes.tashkeelKey, 48);
      expect(AppSizes.segmented, 40);
      expect(AppSizes.segmentedPadding, 3);
      expect(AppSizes.searchField, 44);
      expect(AppSizes.cardRow, 56);
      expect(AppSizes.meterName, 72);
      expect(AppSizes.stateIcon, 48);
      expect(AppSizes.border, 1);
      expect(AppSizes.ring, 1.5);
      expect(AppSizes.underline, 2);
    });

    test('the one shadow is the thumb of the segmented control', () {
      final shadow = AppShadows.thumb.single;
      expect(shadow.offset, const Offset(0, 1));
      expect(shadow.blurRadius, 2);
      expect(shadow.color, const Color(0x14000000));
      expect(shadow.color.a, closeTo(0.08, 0.005));
    });
  });

  group('themes', () {
    test('each carries its palette and its type scale', () {
      expect(AppTheme.light.extension<AppPalette>(), AppPalette.light);
      expect(AppTheme.dark.extension<AppPalette>(), AppPalette.dark);
      expect(AppTheme.light.brightness, Brightness.light);
      expect(AppTheme.dark.brightness, Brightness.dark);
      expect(AppTheme.light.scaffoldBackgroundColor, AppPalette.light.bg);
      expect(AppTheme.dark.scaffoldBackgroundColor, AppPalette.dark.bg);
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final palette = theme.extension<AppPalette>()!;
        expect(theme.extension<AppTypography>()!.body.color, palette.text);
        expect(theme.textTheme.bodyMedium!.fontFamily, AppFonts.ui);
      }
    });

    test('nothing casts a shadow or carries a tint', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        expect(theme.shadowColor.a, 0);
        expect(theme.colorScheme.shadow.a, 0);
        expect(theme.colorScheme.surfaceTint.a, 0);
        expect(theme.cardTheme.elevation, 0);
        expect(theme.dialogTheme.elevation, 0);
        expect(theme.bottomSheetTheme.elevation, 0);
        expect(theme.bottomSheetTheme.modalElevation, 0);
        expect(theme.appBarTheme.elevation, 0);
        expect(theme.appBarTheme.scrolledUnderElevation, 0);
        expect(theme.snackBarTheme.elevation, 0);
      }
    });
  });

  group('fonts', () {
    test('every font file and license named in the pubspec is in the repo', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final assets = RegExp(r'assets/fonts/\S+').allMatches(pubspec);
      // Seven font files and three licenses.
      expect(assets.length, 10);
      for (final match in assets) {
        expect(
          File(match.group(0)!).existsSync(),
          isTrue,
          reason: match.group(0),
        );
      }
      for (final family in [AppFonts.verse, AppFonts.ui, AppFonts.mono]) {
        expect(pubspec, contains('family: $family'));
      }
    });

    test('IBM Plex Mono comes in Regular and Medium', () {
      for (final weight in ['Regular', 'Medium']) {
        final file = File('assets/fonts/ibm_plex_mono/IBMPlexMono-$weight.ttf');
        expect(file.existsSync(), isTrue, reason: weight);
        // A TrueType file opens with the version 1.0.
        expect(file.readAsBytesSync().take(4), [0, 1, 0, 0]);
      }
    });

    testWidgets('the license of each font is registered', (tester) async {
      registerFontLicenses();
      final entries = await tester.runAsync(
        () => LicenseRegistry.licenses.toList(),
      );
      final packages = {for (final entry in entries!) ...entry.packages};
      expect(fontLicenseAssets.keys, [
        'Amiri',
        'IBM Plex Sans Arabic',
        'IBM Plex Mono',
      ]);
      expect(packages, containsAll(fontLicenseAssets.keys));
      for (final font in fontLicenseAssets.keys) {
        final entry = entries.firstWhere((e) => e.packages.contains(font));
        final text = entry.paragraphs.map((p) => p.text).join(' ');
        expect(text, contains('SIL Open Font License'), reason: font);
      }
    });
  });
}
