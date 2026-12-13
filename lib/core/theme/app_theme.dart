/// The one place every color, size and text style of the app comes from.
///
/// Widgets read [AppPalette] and [AppTypography] from the theme (see
/// [AppThemeContext]) and the constants of [AppSpacing], [AppRadii],
/// [AppSizes] and [AppShadows]. Nothing else in the app names a color, a
/// font or a size.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The font families bundled with the app.
abstract final class AppFonts {
  /// The interface: IBM Plex Sans Arabic.
  static const String ui = 'IBMPlexSansArabic';

  /// Verses and arudi writing: Amiri.
  static const String verse = 'Amiri';

  /// Symbols ("/" and "0"): IBM Plex Mono. Always written left to right.
  static const String mono = 'IBMPlexMono';
}

/// Gaps and paddings, on a grid of 4 and 8.
abstract final class AppSpacing {
  static const double x2 = 2;
  static const double x4 = 4;
  static const double x8 = 8;
  static const double x12 = 12;
  static const double x16 = 16;
  static const double x20 = 20;
  static const double x24 = 24;

  /// Between the sides of the screen and its content.
  static const double page = x20;

  /// Between two sections of a screen, and under the last one.
  static const double section = x24;

  /// Between the title of a section and its content.
  static const double titleGap = x8;

  /// Between controls stacked on one another.
  static const double stack = x12;

  /// Inside a card.
  static const double card = x16;

  /// Above and below the verse in its card.
  static const double verseCard = x20;

  /// Beside the word of a chip.
  static const double chip = 14;

  /// Beside each word of a verse: two marked words side by side stay two.
  static const double wordMargin = x2;

  /// Above and below the content of a foot cell, and beside it.
  static const double cellVertical = x12;
  static const double cellHorizontal = x4;
}

/// How long the app's few motions take.
abstract final class AppMotion {
  /// A row leaving a list (a diwan downloaded, out of the list to download).
  static const Duration leave = Duration(milliseconds: 300);
}

/// Corner radii.
abstract final class AppRadii {
  static const double card = 16;

  /// Buttons and fields.
  static const double field = 12;

  /// The thumb of the segmented control.
  static const double thumb = 9;

  /// The square behind the icon of a full-screen state.
  static const double stateIcon = 14;

  /// A highlighted word of a verse.
  static const double word = 4;

  /// A word found by a search, marked in its verse.
  static const double mark = 3;

  /// The tile of a poet's letter in the library.
  static const double tile = 10;

  /// The ends of the handle at the top of a sheet.
  static const double handle = 2;

  /// Chips and pills.
  static const double pill = 999;
}

/// Fixed sizes.
abstract final class AppSizes {
  static const double primaryButton = 52;
  static const double listRow = 48;

  /// A row that carries a switch or opens a card.
  static const double cardRow = 56;

  /// The smallest side of anything that can be tapped.
  static const double iconButton = 44;
  static const double icon = 24;
  static const double smallIcon = 20;

  /// The icon of a status line.
  static const double statusIcon = 16;

  static const double topBar = 56;

  /// The bottom bar, above the system inset.
  static const double bottomBar = 56;

  static const double tashkeelKey = 48;
  static const double segmented = 40;
  static const double segmentedPadding = 3;
  static const double searchField = 44;

  /// The square behind the icon of a full-screen state.
  static const double stateIcon = 48;

  /// The column of names in the list of meters.
  static const double meterName = 72;

  static const double border = 1;

  /// The ring around a tapped foot.
  static const double ring = 1.5;

  /// The line under a broken word.
  static const double underline = 2;

  /// The dashes of an empty state: how long each is, and the gap after it.
  static const double dash = 4;
  static const double dashGap = 4;

  /// The widest the content of a screen grows on a large display.
  static const double maxContentWidth = 640;

  /// A row of the library: a diwan, with its letter and its line.
  static const double diwanRow = 64;

  /// The tile of a poet's letter.
  static const double letterTile = 40;

  /// A chip of the era filter, and a badge.
  static const double chip = 34;
  static const double badge = 22;

  /// A field to type a verse to look for.
  static const double verseField = 48;

  /// The ring of a download, with its stop square inside.
  static const double progressRing = 30;
  static const double progressStroke = 3;
  static const double stopSquare = 10;

  /// The column of a verse's number in a poem.
  static const double verseNumber = 24;

  /// The handle at the top of a sheet.
  static const double handleWidth = 36;
  static const double handleHeight = 4;

  /// A button at the foot of a sheet.
  static const double sheetButton = 44;

  /// The focused field's border.
  static const double focusBorder = 1.5;
}

/// How strongly a press shows on what is pressed.
abstract final class AppOpacity {
  /// The ripple of a press, and the tint that stays while it is held.
  static const double splash = 0.12;
  static const double highlight = 0.08;

  /// The same on a surface: fainter, as the primary color is strong there.
  static const double surfaceSplash = 0.06;
  static const double surfaceHighlight = 0.04;
}

/// The only shadow of the design.
abstract final class AppShadows {
  /// Under the selected thumb of the segmented control.
  static const List<BoxShadow> thumb = [
    BoxShadow(color: Color(0x14000000), offset: Offset(0, 1), blurRadius: 2),
  ];
}

/// The colors of the design, for one brightness.
///
/// What a color means: [danger] marks what is broken and nothing else,
/// [warn] a zihaf, an illa or missing tashkeel and nothing else. What is
/// sound has no color.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.text,
    required this.text2,
    required this.text3,
    required this.primary,
    required this.onPrimary,
    required this.primaryTint,
    required this.danger,
    required this.dangerTint,
    required this.warn,
    required this.warnTint,
    required this.scrim,
  });

  static const AppPalette light = AppPalette(
    bg: Color(0xFFF7F6F2),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF0EEE8),
    border: Color(0xFFE3E0D7),
    text: Color(0xFF1C1F1D),
    text2: Color(0xFF5B5F5C),
    text3: Color(0xFF6F736F),
    primary: Color(0xFF0F5132),
    onPrimary: Color(0xFFFFFFFF),
    primaryTint: Color(0xFFE5EFE9),
    danger: Color(0xFFB42318),
    dangerTint: Color(0xFFFCEBE9),
    warn: Color(0xFF875800),
    warnTint: Color(0xFFFAF0DA),
    scrim: Color(0x661C1F1D),
  );

  static const AppPalette dark = AppPalette(
    bg: Color(0xFF141516),
    surface: Color(0xFF1C1D1F),
    surface2: Color(0xFF25262A),
    border: Color(0xFF313337),
    text: Color(0xFFECEDEE),
    text2: Color(0xFFA6A9AD),
    text3: Color(0xFF8C8F93),
    primary: Color(0xFF6CC497),
    onPrimary: Color(0xFF0B1F14),
    primaryTint: Color(0xFF1C3026),
    danger: Color(0xFFFF8A80),
    dangerTint: Color(0xFF3A1F1D),
    warn: Color(0xFFF2C26B),
    warnTint: Color(0xFF372C16),
    scrim: Color(0x99000000),
  );

  /// The screen behind everything.
  final Color bg;

  /// Cards, bars and sheets.
  final Color surface;

  /// A header row inside a card, the track of a control.
  final Color surface2;

  final Color border;

  /// Text, in three strengths.
  final Color text;
  final Color text2;
  final Color text3;

  final Color primary;
  final Color onPrimary;
  final Color primaryTint;

  final Color danger;
  final Color dangerTint;

  final Color warn;
  final Color warnTint;

  /// What dims the screen behind a dialog or a sheet.
  final Color scrim;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      bg: mix(bg, other.bg),
      surface: mix(surface, other.surface),
      surface2: mix(surface2, other.surface2),
      border: mix(border, other.border),
      text: mix(text, other.text),
      text2: mix(text2, other.text2),
      text3: mix(text3, other.text3),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      primaryTint: mix(primaryTint, other.primaryTint),
      danger: mix(danger, other.danger),
      dangerTint: mix(dangerTint, other.dangerTint),
      warn: mix(warn, other.warn),
      warnTint: mix(warnTint, other.warnTint),
      scrim: mix(scrim, other.scrim),
    );
  }
}

/// The type scale. Each style is written as size / line height / weight.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.pageTitle,
    required this.screenTitle,
    required this.meterTitle,
    required this.button,
    required this.body,
    required this.bodySmall,
    required this.label,
    required this.caption,
    required this.tabLabel,
    required this.mono,
    required this.verseCard,
    required this.verseInput,
    required this.verseList,
    required this.verseCell,
    required this.mnemonic,
    required this.tashkeelKey,
    required this.verseReader,
    required this.verseRow,
    required this.verseResult,
    required this.verseField,
    required this.letterTile,
    required this.commentary,
    required this.verseQuote,
    required this.quran,
    required this.note,
  });

  factory AppTypography.of(AppPalette palette) {
    TextStyle style(
      String family,
      double size,
      double lineHeight, [
      FontWeight weight = FontWeight.w400,
    ]) => TextStyle(
      fontFamily: family,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: 0,
      color: palette.text,
    );
    TextStyle ui(double size, double lineHeight, FontWeight weight) =>
        style(AppFonts.ui, size, lineHeight, weight);
    TextStyle verse(double size, double lineHeight) =>
        style(AppFonts.verse, size, lineHeight);

    return AppTypography(
      pageTitle: ui(24, 32, FontWeight.w600),
      screenTitle: ui(17, 24, FontWeight.w600),
      meterTitle: ui(26, 32, FontWeight.w600),
      button: ui(16, 24, FontWeight.w600),
      body: ui(15, 24, FontWeight.w400),
      bodySmall: ui(14, 22, FontWeight.w400),
      label: ui(13, 18, FontWeight.w500),
      caption: ui(12, 16, FontWeight.w400),
      tabLabel: ui(11, 14, FontWeight.w500),
      mono: style(AppFonts.mono, 11, 16),
      verseCard: verse(21, 38),
      verseInput: verse(20, 34),
      verseList: verse(19, 32),
      verseCell: verse(16, 26),
      mnemonic: verse(20, 36),
      tashkeelKey: verse(26, 32),
      verseReader: verse(19, 34),
      verseRow: verse(18, 30),
      verseResult: verse(18, 32),
      verseField: verse(18, 24),
      letterTile: verse(22, 22),
      commentary: ui(16, 30, FontWeight.w400),
      verseQuote: verse(17, 28),
      quran: verse(17, 30),
      note: ui(12, 18, FontWeight.w400),
    );
  }

  /// The name of a tab root: الميزان، البحور.
  final TextStyle pageTitle;

  /// The title in a top bar.
  final TextStyle screenTitle;

  /// The meter a verse is in.
  final TextStyle meterTitle;

  final TextStyle button;
  final TextStyle body;
  final TextStyle bodySmall;
  final TextStyle label;
  final TextStyle caption;

  /// Under an icon of the bottom bar, and in a change pill.
  final TextStyle tabLabel;

  /// A run of "/" and "0".
  final TextStyle mono;

  /// A verse on its card.
  final TextStyle verseCard;

  /// A verse being typed.
  final TextStyle verseInput;

  /// A verse in a list row.
  final TextStyle verseList;

  /// The letters of a foot.
  final TextStyle verseCell;

  /// The verse a meter is remembered by.
  final TextStyle mnemonic;

  /// A mark on a key of the tashkeel bar.
  final TextStyle tashkeelKey;

  /// A verse of a poem being read.
  final TextStyle verseReader;

  /// The first half of a poem, in the list of a diwan's poems.
  final TextStyle verseRow;

  /// A verse found by a search.
  final TextStyle verseResult;

  /// What is typed to look for in the verses.
  final TextStyle verseField;

  /// The letter of a poet, on its tile.
  final TextStyle letterTile;

  /// The text of a commentary.
  final TextStyle commentary;

  /// A verse quoted in a commentary: a step below the verse it explains.
  final TextStyle verseQuote;

  /// The Qur'an quoted in a commentary, within its line.
  final TextStyle quran;

  /// The source and licence of a text.
  final TextStyle note;

  @override
  AppTypography copyWith() => this;

  @override
  AppTypography lerp(AppTypography? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// The weights and colors a style of the scale is used in.
extension AppTextStyle on TextStyle {
  TextStyle get regular => copyWith(fontWeight: FontWeight.w400);
  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);
  TextStyle get semiBold => copyWith(fontWeight: FontWeight.w600);

  TextStyle colored(Color color) => copyWith(color: color);
}

/// Short ways to the tokens from a widget.
extension AppThemeContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
  AppTypography get typography => Theme.of(this).extension<AppTypography>()!;
}

/// The light and dark themes.
///
/// The screens are built from the widgets of core/widgets, which read the
/// tokens themselves. What is set here covers the Material pieces still in
/// use: dialogs, sheets, the switch, the text selection, the license page.
abstract final class AppTheme {
  static final ThemeData light = _build(AppPalette.light, Brightness.light);
  static final ThemeData dark = _build(AppPalette.dark, Brightness.dark);

  static const Color _none = Color(0x00000000);

  /// The system bars over a screen of [brightness]: transparent, with no
  /// scrim of their own, and icons that read on the screen behind them. What
  /// is under the navigation bar is the app's to paint: the surface of the
  /// bottom bar, or a strip of the background (see SystemInsetStrip).
  static SystemUiOverlayStyle systemBarsFor(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final icons = dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: _none,
      statusBarIconBrightness: icons,
      // iOS names the brightness of the bar, not of its icons.
      statusBarBrightness: brightness,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: _none,
      systemNavigationBarDividerColor: _none,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarContrastEnforced: false,
    );
  }

  /// Lets the app draw behind the system bars. Call once, before the app
  /// starts.
  static Future<void> drawBehindSystemBars() =>
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  static ThemeData _build(AppPalette p, Brightness brightness) {
    final t = AppTypography.of(p);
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
      error: p.danger,
      onError: p.surface,
      errorContainer: p.dangerTint,
      onErrorContainer: p.danger,
      surface: p.surface,
      onSurface: p.text,
      onSurfaceVariant: p.text2,
      outline: p.border,
      outlineVariant: p.border,
      surfaceTint: _none,
      shadow: _none,
      scrim: p.scrim,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppFonts.ui,
    );
    final textTheme = base.textTheme
        .copyWith(
          displaySmall: t.meterTitle,
          headlineSmall: t.pageTitle,
          titleLarge: t.screenTitle,
          titleMedium: t.button,
          titleSmall: t.label,
          bodyLarge: t.body,
          bodyMedium: t.bodySmall,
          bodySmall: t.caption,
          labelLarge: t.bodySmall.semiBold,
          labelMedium: t.label,
          labelSmall: t.tabLabel,
        )
        .apply(
          fontFamily: AppFonts.ui,
          bodyColor: p.text,
          displayColor: p.text,
        );

    final border = BorderSide(color: p.border, width: AppSizes.border);
    final fieldShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.field),
    );
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.card),
      side: border,
    );

    return base.copyWith(
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      dividerColor: p.border,
      shadowColor: _none,
      splashFactory: InkRipple.splashFactory,
      splashColor: p.primary.withValues(alpha: AppOpacity.surfaceSplash),
      highlightColor: p.primary.withValues(alpha: AppOpacity.surfaceHighlight),
      hoverColor: p.primary.withValues(alpha: AppOpacity.surfaceHighlight),
      focusColor: p.primary.withValues(alpha: AppOpacity.highlight),
      textTheme: textTheme,
      iconTheme: IconThemeData(color: p.text, size: AppSizes.icon),
      extensions: [p, t],
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.primary,
        selectionColor: p.primaryTint,
        selectionHandleColor: p.primary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        foregroundColor: p.text,
        surfaceTintColor: _none,
        shadowColor: _none,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: AppSizes.topBar,
        titleTextStyle: t.screenTitle,
        iconTheme: IconThemeData(color: p.text, size: AppSizes.icon),
        systemOverlayStyle: systemBarsFor(brightness),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: _none,
        shadowColor: _none,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: cardShape,
      ),
      dividerTheme: DividerThemeData(
        color: p.border,
        thickness: AppSizes.border,
        space: AppSizes.border,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          minimumSize: const Size(AppSizes.iconButton, AppSizes.iconButton),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x12),
          shape: fieldShape,
          textStyle: t.bodySmall.semiBold,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.text,
          iconSize: AppSizes.icon,
          minimumSize: const Size(AppSizes.iconButton, AppSizes.iconButton),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.text2,
        textColor: p.text,
        titleTextStyle: t.body,
        subtitleTextStyle: t.caption.colored(p.text2),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.onPrimary : p.text3,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.primary : p.surface2,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.primary : p.border,
        ),
        trackOutlineWidth: const WidgetStatePropertyAll(AppSizes.border),
        overlayColor: const WidgetStatePropertyAll(_none),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: _none,
        shadowColor: _none,
        elevation: 0,
        barrierColor: p.scrim,
        shape: cardShape,
        titleTextStyle: t.screenTitle,
        contentTextStyle: t.body,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        surfaceTintColor: _none,
        shadowColor: _none,
        elevation: 0,
        modalElevation: 0,
        modalBarrierColor: p.scrim,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadii.card),
          ),
          side: border,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.text,
        contentTextStyle: t.bodySmall.colored(p.bg),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: fieldShape,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
    );
  }
}
