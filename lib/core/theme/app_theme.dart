/// The one place every color, size and text style of the app comes from.
///
/// Widgets read [AppPalette] and [AppTypography] from the theme (see
/// [AppThemeContext]) and the constants of [AppRadii], [AppSpacing] and
/// [AppSizes]. Nothing else in the app names a color or a font.
library;

import 'package:material_ui/material_ui.dart';

/// The font families bundled with the app.
abstract final class AppFonts {
  /// Verses and arudi writing.
  static const String verse = 'Amiri';

  /// The interface.
  static const String ui = 'IBMPlexSansArabic';

  /// Symbols ("/" and "0"). Not bundled: each platform has its own.
  static const String mono = 'monospace';
  static const List<String> monoFallback = ['Roboto Mono', 'Menlo', 'Courier'];
}

/// Corner radii.
abstract final class AppRadii {
  static const double card = 16;
  static const double input = 10;
  static const double chip = 20;
  static const double cell = 10;
}

/// Gaps and paddings.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

/// Fixed sizes.
abstract final class AppSizes {
  /// The smallest side of anything that can be tapped.
  static const double minTapTarget = 44;

  static const double buttonHeight = 48;
  static const double toolbarHeight = 56;
  static const double borderWidth = 1;
  static const double focusBorderWidth = 1.5;
  static const double underlineThickness = 2;

  /// The widest the content of a screen grows on a large display.
  static const double maxContentWidth = 640;
}

/// The colors of the design, for one brightness.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.border,
    required this.text,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.primaryTint,
    required this.warnBg,
    required this.warnText,
    required this.errorBg,
    required this.errorText,
    required this.errorStrong,
    required this.toolbar,
  });

  static const AppPalette light = AppPalette(
    background: Color(0xFFFBF8F2),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFE6DFCF),
    text: Color(0xFF1F2A24),
    muted: Color(0xFF5F5E5A),
    primary: Color(0xFF0F5132),
    onPrimary: Color(0xFFFFFFFF),
    primaryTint: Color(0xFFE3EFE7),
    warnBg: Color(0xFFFAEEDA),
    warnText: Color(0xFF633806),
    errorBg: Color(0xFFFCEBEB),
    errorText: Color(0xFF791F1F),
    errorStrong: Color(0xFFB42318),
    toolbar: Color(0xFFEDE7DA),
  );

  static const AppPalette dark = AppPalette(
    background: Color(0xFF111814),
    surface: Color(0xFF1A231E),
    border: Color(0xFF2C3A32),
    text: Color(0xFFE9E4D8),
    muted: Color(0xFFA8A398),
    primary: Color(0xFF7CC79B),
    onPrimary: Color(0xFF0B1F14),
    primaryTint: Color(0xFF1F3A2B),
    warnBg: Color(0xFF3A2A10),
    warnText: Color(0xFFF2C77A),
    errorBg: Color(0xFF3A1A1A),
    errorText: Color(0xFFF4B4B4),
    errorStrong: Color(0xFFF09595),
    toolbar: Color(0xFF1F2A24),
  );

  final Color background;
  final Color surface;
  final Color border;
  final Color text;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color primaryTint;
  final Color warnBg;
  final Color warnText;
  final Color errorBg;
  final Color errorText;
  final Color errorStrong;
  final Color toolbar;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      border: Color.lerp(border, other.border, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryTint: Color.lerp(primaryTint, other.primaryTint, t)!,
      warnBg: Color.lerp(warnBg, other.warnBg, t)!,
      warnText: Color.lerp(warnText, other.warnText, t)!,
      errorBg: Color.lerp(errorBg, other.errorBg, t)!,
      errorText: Color.lerp(errorText, other.errorText, t)!,
      errorStrong: Color.lerp(errorStrong, other.errorStrong, t)!,
      toolbar: Color.lerp(toolbar, other.toolbar, t)!,
    );
  }
}

/// The text styles the screens use beyond the Material text theme.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.verse,
    required this.verseInput,
    required this.verseSmall,
    required this.foot,
    required this.symbols,
    required this.symbolsLarge,
    required this.tashkeel,
    required this.sectionTitle,
    required this.label,
    required this.caption,
  });

  factory AppTypography.of(AppPalette palette) {
    const verseHeight = 1.9;
    final verse = TextStyle(
      fontFamily: AppFonts.verse,
      fontSize: 22,
      height: verseHeight,
      color: palette.text,
    );
    final mono = TextStyle(
      fontFamily: AppFonts.mono,
      fontFamilyFallback: AppFonts.monoFallback,
      fontSize: 13,
      height: 1.3,
      letterSpacing: 1,
      color: palette.muted,
    );
    final ui = TextStyle(fontFamily: AppFonts.ui, color: palette.text);
    return AppTypography(
      verse: verse,
      verseInput: verse.copyWith(fontSize: 20),
      verseSmall: verse.copyWith(fontSize: 18, height: 1.6),
      foot: verse.copyWith(fontSize: 18, height: 1.5),
      symbols: mono,
      symbolsLarge: mono.copyWith(fontSize: 15),
      tashkeel: verse.copyWith(fontSize: 26, height: 1.2),
      sectionTitle: ui.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      label: ui.copyWith(fontSize: 13, fontWeight: FontWeight.w500),
      caption: ui.copyWith(fontSize: 12, color: palette.muted),
    );
  }

  /// A verse on a result card.
  final TextStyle verse;

  /// A verse being typed: Amiri 20.
  final TextStyle verseInput;

  /// A verse in a list row.
  final TextStyle verseSmall;

  /// The arudi text of a foot.
  final TextStyle foot;

  /// A run of "/" and "0".
  final TextStyle symbols;
  final TextStyle symbolsLarge;

  /// A mark on a button of the tashkeel toolbar.
  final TextStyle tashkeel;

  final TextStyle sectionTitle;
  final TextStyle label;
  final TextStyle caption;

  @override
  AppTypography copyWith() => this;

  @override
  AppTypography lerp(AppTypography? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// Short ways to the tokens from a widget.
extension AppThemeContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
  AppTypography get typography => Theme.of(this).extension<AppTypography>()!;
  TextTheme get textTheme => Theme.of(this).textTheme;
}

/// The light and dark themes.
abstract final class AppTheme {
  static final ThemeData light = _build(AppPalette.light, Brightness.light);
  static final ThemeData dark = _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette p, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primaryTint,
      onPrimaryContainer: p.primary,
      secondary: p.primary,
      onSecondary: p.onPrimary,
      secondaryContainer: p.primaryTint,
      onSecondaryContainer: p.primary,
      error: p.errorStrong,
      onError: p.onPrimary,
      errorContainer: p.errorBg,
      onErrorContainer: p.errorText,
      surface: p.surface,
      onSurface: p.text,
      onSurfaceVariant: p.muted,
      outline: p.border,
      outlineVariant: p.border,
      surfaceTint: p.surface,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppFonts.ui,
    );
    final textTheme = base.textTheme
        .apply(bodyColor: p.text, displayColor: p.text)
        .copyWith(
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: p.text,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: p.text,
          ),
          titleSmall: base.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w500,
            color: p.text,
          ),
          bodySmall: base.textTheme.bodySmall?.copyWith(color: p.muted),
          labelLarge: base.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        );

    final border = BorderSide(color: p.border, width: AppSizes.borderWidth);
    OutlineInputBorder inputBorder(Color color, [double? width]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(
            color: color,
            width: width ?? AppSizes.borderWidth,
          ),
        );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.input),
    );

    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      dividerColor: p.border,
      textTheme: textTheme,
      extensions: [p, AppTypography.of(p)],
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.text,
        surfaceTintColor: p.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 19),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: border,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: inputBorder(p.border),
        enabledBorder: inputBorder(p.border),
        focusedBorder: inputBorder(p.primary, AppSizes.focusBorderWidth),
        errorBorder: inputBorder(p.errorStrong),
        focusedErrorBorder: inputBorder(
          p.errorStrong,
          AppSizes.focusBorderWidth,
        ),
        labelStyle: TextStyle(color: p.muted),
        floatingLabelStyle: TextStyle(color: p.primary),
        errorStyle: TextStyle(color: p.errorStrong),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          shape: buttonShape,
          textStyle: textTheme.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          minimumSize: const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.text,
          minimumSize: const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.primaryTint,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.chip),
        ),
        labelStyle: textTheme.labelLarge?.copyWith(color: p.primary),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: p.surface,
        indicatorColor: p.primaryTint,
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? p.primary : p.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected) ? p.primary : p.muted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.border,
        thickness: AppSizes.borderWidth,
        space: AppSizes.borderWidth,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.muted,
        textColor: p.text,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: p.primary,
        collapsedIconColor: p.muted,
        textColor: p.text,
        collapsedTextColor: p.text,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: p.surface,
          foregroundColor: p.text,
          selectedBackgroundColor: p.primaryTint,
          selectedForegroundColor: p.primary,
          side: border,
          minimumSize: const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.onPrimary : p.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.primary : p.surface,
        ),
        trackOutlineColor: WidgetStateProperty.all(p.border),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.text,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.background),
        behavior: SnackBarBehavior.floating,
        shape: buttonShape,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
    );
  }
}
