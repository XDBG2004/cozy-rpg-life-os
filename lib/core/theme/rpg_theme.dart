import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_constants.dart';
import 'rpg_palette.dart';

/// Builds Cozy Pixel RPG themes (Parchment Day & Tavern Night).
///
/// Display/HUD typography uses pixel font `Silkscreen`, while dense prose
/// (Diary 复盘, Health notes, Calendar descriptions) uses clean readable sans
/// (`Plus Jakarta Sans` + system CJK fallback).
abstract final class RpgTheme {
  /// Disable remote GoogleFonts loading in headless tests if desired.
  static bool useGoogleFonts = true;

  static List<String>? _cjkFallback() {
    if (!useGoogleFonts) return const ['Noto Sans SC', 'PingFang SC', 'Microsoft YaHei'];
    final noto = GoogleFonts.notoSansSc().fontFamily;
    return [
      ?noto,
      'Noto Sans SC',
      'PingFang SC',
      'Microsoft YaHei',
    ];
  }

  static TextStyle pixelDisplay({
    required Color color,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = 0.6,
    double height = 1.25,
  }) {
    final fallback = _cjkFallback();
    final base = TextStyle(
      fontFamily: 'monospace',
      fontFamilyFallback: fallback,
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
    if (!useGoogleFonts) return base;
    return GoogleFonts.silkscreen(textStyle: base).copyWith(
      fontFamilyFallback: fallback,
    );
  }

  static TextStyle bodyText({
    required Color color,
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.5,
  }) {
    final fallback = _cjkFallback();
    final base = TextStyle(
      fontFamilyFallback: fallback,
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
    );
    if (!useGoogleFonts) return base;
    return GoogleFonts.plusJakartaSans(textStyle: base).copyWith(
      fontFamilyFallback: fallback,
    );
  }

  static ThemeData get parchmentDay =>
      _buildTheme(brightness: Brightness.light, palette: RpgPalette.parchmentDay);

  static ThemeData get tavernNight =>
      _buildTheme(brightness: Brightness.dark, palette: RpgPalette.tavernNight);

  static ThemeData _buildTheme({
    required Brightness brightness,
    required RpgPalette palette,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.gold,
      onPrimary: palette.onAccent,
      secondary: palette.vit,
      onSecondary: palette.onAccent,
      tertiary: palette.wis,
      onTertiary: palette.onAccent,
      error: palette.danger,
      onError: palette.onAccent,
      surface: palette.surface,
      onSurface: palette.ink,
      surfaceContainerHighest: palette.surfaceAlt,
      onSurfaceVariant: palette.inkMuted,
      outline: palette.border,
      outlineVariant: palette.borderSubtle,
    );

    final textTheme = TextTheme(
      headlineLarge: pixelDisplay(color: palette.ink, fontSize: 22),
      headlineMedium: pixelDisplay(color: palette.ink, fontSize: 18),
      headlineSmall: pixelDisplay(color: palette.ink, fontSize: 15),
      titleLarge: pixelDisplay(color: palette.ink, fontSize: 16),
      titleMedium: bodyText(
        color: palette.ink,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      titleSmall: pixelDisplay(color: palette.inkMuted, fontSize: 12),
      bodyLarge: bodyText(color: palette.ink, fontSize: 16, height: 1.55),
      bodyMedium: bodyText(color: palette.ink, fontSize: 14, height: 1.5),
      bodySmall: bodyText(color: palette.inkMuted, fontSize: 12, height: 1.45),
      labelLarge: pixelDisplay(color: palette.ink, fontSize: 13),
      labelMedium: pixelDisplay(color: palette.inkMuted, fontSize: 11),
      labelSmall: pixelDisplay(color: palette.inkMuted, fontSize: 10),
    );

    final pixelOutline = OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(
        color: palette.border,
        width: AppConstants.pixelBorderWidth,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.canvas,
      canvasColor: palette.canvas,
      textTheme: textTheme,
      dividerTheme: DividerThemeData(
        color: palette.borderSubtle,
        thickness: 2,
        space: AppConstants.spaceLg,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.surface,
        foregroundColor: palette.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: pixelDisplay(color: palette.ink, fontSize: 16),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spaceMd,
          vertical: AppConstants.spaceMd,
        ),
        labelStyle: bodyText(
          color: palette.inkMuted,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: bodyText(color: palette.inkMuted, fontSize: 14),
        errorStyle: bodyText(
          color: palette.danger,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        border: pixelOutline,
        enabledBorder: pixelOutline,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: palette.focusRing, width: 2.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: palette.danger, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: palette.danger, width: 2.5),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: palette.ink,
          border: Border.all(color: palette.border, width: 2),
        ),
        textStyle: bodyText(color: palette.surface, fontSize: 12),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.ink,
        contentTextStyle: bodyText(color: palette.surface, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: Border.all(color: palette.goldFill, width: 2),
      ),
      extensions: <ThemeExtension<dynamic>>[palette],
    );
  }
}

extension RpgThemeContext on BuildContext {
  RpgPalette get rpg =>
      Theme.of(this).extension<RpgPalette>() ?? RpgPalette.parchmentDay;

  bool get isTavernNight => Theme.of(this).brightness == Brightness.dark;

  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);
}
