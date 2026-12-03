import 'package:material_ui/material_ui.dart';

/// Semantic Cozy Pixel RPG color tokens supporting both Parchment Day (light)
/// and Tavern Night (dark). Every text/surface pair maintains >= 4.5:1 contrast.
@immutable
class RpgPalette extends ThemeExtension<RpgPalette> {
  const RpgPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceHighlight,
    required this.ink,
    required this.inkMuted,
    required this.border,
    required this.borderSubtle,
    required this.shadow,
    required this.gold,
    required this.goldFill,
    required this.goldSurface,
    required this.vit,
    required this.wis,
    required this.intStat,
    required this.str,
    required this.syncOk,
    required this.syncQueued,
    required this.syncOffline,
    required this.danger,
    required this.onAccent,
    required this.focusRing,
  });

  /// Outer parchment / hearthstone backdrop.
  final Color canvas;

  /// Primary card & panel surface.
  final Color surface;

  /// Secondary inset surface (sidebars, inputs, bars).
  final Color surfaceAlt;

  /// Top-left inner pixel bevel highlight.
  final Color surfaceHighlight;

  /// Primary high-contrast body & heading ink.
  final Color ink;

  /// Secondary ink (metadata, subtitles) — still >= 4.5:1 on surface/canvas.
  final Color inkMuted;

  /// Crisp 2px pixel outline for cards and controls.
  final Color border;

  /// Subtle divider line visible in both light & dark modes.
  final Color borderSubtle;

  /// Hard 0-blur pixel drop shadow color.
  final Color shadow;

  /// Accent gold for readable labels, active badges, and primary actions.
  final Color gold;

  /// Brighter coin / XP bar fill gold.
  final Color goldFill;

  /// Tinted warm surface behind gold chips and active states.
  final Color goldSurface;

  /// Stat semantic colors (zero violet/lavender clichés).
  final Color vit;
  final Color wis;
  final Color intStat;
  final Color str;

  /// Sync status gem states.
  final Color syncOk;
  final Color syncQueued;
  final Color syncOffline;

  /// Destructive / error semantic color.
  final Color danger;

  /// Foreground color on filled accent buttons.
  final Color onAccent;

  /// Visible keyboard focus indicator.
  final Color focusRing;

  /// Parchment Day (Warm Light Theme).
  static const RpgPalette parchmentDay = RpgPalette(
    canvas: Color(0xFFF3E9D2),
    surface: Color(0xFFFBF5E6),
    surfaceAlt: Color(0xFFEADBC0),
    surfaceHighlight: Color(0xFFFFFCF3),
    ink: Color(0xFF2A1D15),
    inkMuted: Color(0xFF5A4536),
    border: Color(0xFF4A3325),
    borderSubtle: Color(0xFFCBB898),
    shadow: Color(0xFF3A271B),
    gold: Color(0xFF96620C),
    goldFill: Color(0xFFDBA027),
    goldSurface: Color(0xFFF6E3B6),
    vit: Color(0xFF266F45),
    wis: Color(0xFF1A6B70),
    intStat: Color(0xFF285896),
    str: Color(0xFFA83A2D),
    syncOk: Color(0xFF266F45),
    syncQueued: Color(0xFFA66B10),
    syncOffline: Color(0xFF9F362C),
    danger: Color(0xFFA32B25),
    onAccent: Color(0xFFFFFAF0),
    focusRing: Color(0xFF1F5C99),
  );

  /// Tavern Night (Warm Candlelight Dark Theme).
  static const RpgPalette tavernNight = RpgPalette(
    canvas: Color(0xFF191310),
    surface: Color(0xFF261E19),
    surfaceAlt: Color(0xFF332821),
    surfaceHighlight: Color(0xFF42342B),
    ink: Color(0xFFF5EAD6),
    inkMuted: Color(0xFFC9B79E),
    border: Color(0xFF83654B),
    borderSubtle: Color(0xFF4B3B2E),
    shadow: Color(0xFF0C0806),
    gold: Color(0xFFF2B944),
    goldFill: Color(0xFFE5A42B),
    goldSurface: Color(0xFF3E301B),
    vit: Color(0xFF56BD7D),
    wis: Color(0xFF4EC2C8),
    intStat: Color(0xFF6BA8EE),
    str: Color(0xFFE87362),
    syncOk: Color(0xFF56BD7D),
    syncQueued: Color(0xFFF2B944),
    syncOffline: Color(0xFFE87362),
    danger: Color(0xFFEB6559),
    onAccent: Color(0xFF1F160D),
    focusRing: Color(0xFFF2B944),
  );

  @override
  RpgPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? surfaceHighlight,
    Color? ink,
    Color? inkMuted,
    Color? border,
    Color? borderSubtle,
    Color? shadow,
    Color? gold,
    Color? goldFill,
    Color? goldSurface,
    Color? vit,
    Color? wis,
    Color? intStat,
    Color? str,
    Color? syncOk,
    Color? syncQueued,
    Color? syncOffline,
    Color? danger,
    Color? onAccent,
    Color? focusRing,
  }) {
    return RpgPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      surfaceHighlight: surfaceHighlight ?? this.surfaceHighlight,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      border: border ?? this.border,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      shadow: shadow ?? this.shadow,
      gold: gold ?? this.gold,
      goldFill: goldFill ?? this.goldFill,
      goldSurface: goldSurface ?? this.goldSurface,
      vit: vit ?? this.vit,
      wis: wis ?? this.wis,
      intStat: intStat ?? this.intStat,
      str: str ?? this.str,
      syncOk: syncOk ?? this.syncOk,
      syncQueued: syncQueued ?? this.syncQueued,
      syncOffline: syncOffline ?? this.syncOffline,
      danger: danger ?? this.danger,
      onAccent: onAccent ?? this.onAccent,
      focusRing: focusRing ?? this.focusRing,
    );
  }

  @override
  RpgPalette lerp(covariant ThemeExtension<RpgPalette>? other, double t) {
    if (other is! RpgPalette) return this;
    return RpgPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      surfaceHighlight: Color.lerp(
        surfaceHighlight,
        other.surfaceHighlight,
        t,
      )!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldFill: Color.lerp(goldFill, other.goldFill, t)!,
      goldSurface: Color.lerp(goldSurface, other.goldSurface, t)!,
      vit: Color.lerp(vit, other.vit, t)!,
      wis: Color.lerp(wis, other.wis, t)!,
      intStat: Color.lerp(intStat, other.intStat, t)!,
      str: Color.lerp(str, other.str, t)!,
      syncOk: Color.lerp(syncOk, other.syncOk, t)!,
      syncQueued: Color.lerp(syncQueued, other.syncQueued, t)!,
      syncOffline: Color.lerp(syncOffline, other.syncOffline, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
    );
  }
}
