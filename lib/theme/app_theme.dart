import 'package:flutter/material.dart';

/// Font family names bundled in pubspec.yaml.
const String kFontUi = 'HindSiliguri';
const String kFontArabic = 'Amiri';

/// Strict monochrome palette tokens matching kaziazim.com/zikr.
@immutable
class ZikrColors extends ThemeExtension<ZikrColors> {
  const ZikrColors({
    required this.outerBg,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.borderStrong,
    required this.divider,
    required this.text,
    required this.textMuted,
    required this.textSubtle,
    required this.accent,
    required this.accentText,
    required this.track,
    required this.barMid,
    required this.barLow,
    required this.overlay,
    required this.isDark,
  });

  final Color outerBg;
  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color borderStrong;
  final Color divider;
  final Color text;
  final Color textMuted;
  final Color textSubtle;
  final Color accent;
  final Color accentText;
  final Color track;
  final Color barMid;
  final Color barLow;
  final Color overlay;
  final bool isDark;

  static const light = ZikrColors(
    outerBg: Color(0xFFE8E8E8),
    bg: Color(0xFFFAFAFA),
    surface: Color(0xFFF2F2F2),
    surfaceAlt: Color(0xFFE8E8E8),
    border: Color(0xFFE0E0E0),
    borderStrong: Color(0xFF262626),
    divider: Color.fromRGBO(0, 0, 0, 0.055),
    text: Color(0xFF222222),
    textMuted: Color(0xFF636363),
    textSubtle: Color(0xFF828282),
    accent: Color(0xFF262626),
    accentText: Color(0xFFF7F7F7),
    track: Color(0xFFE6E6E6),
    barMid: Color(0xFF8A8A8A),
    barLow: Color(0xFFD0D0D0),
    overlay: Color.fromRGBO(0, 0, 0, 0.36),
    isDark: false,
  );

  static const dark = ZikrColors(
    outerBg: Color(0xFF141414),
    bg: Color(0xFF1C1C1C),
    surface: Color(0xFF262626),
    surfaceAlt: Color(0xFF313131),
    border: Color(0xFF383838),
    borderStrong: Color(0xFFDCDCDC),
    divider: Color.fromRGBO(255, 255, 255, 0.08),
    text: Color(0xFFE5E5E5),
    textMuted: Color(0xFFA6A6A6),
    textSubtle: Color(0xFF828282),
    accent: Color(0xFFDCDCDC),
    accentText: Color(0xFF1F1F1F),
    track: Color(0xFF303030),
    barMid: Color(0xFF949494),
    barLow: Color(0xFF4A4A4A),
    overlay: Color.fromRGBO(0, 0, 0, 0.62),
    isDark: true,
  );

  /// Pure Black OLED dark palette (`#000000` background for pixel-off power saving).
  static const oled = ZikrColors(
    outerBg: Color(0xFF000000),
    bg: Color(0xFF000000),
    surface: Color(0xFF0C0C0C),
    surfaceAlt: Color(0xFF161616),
    border: Color(0xFF242424),
    borderStrong: Color(0xFFE8E8E8),
    divider: Color.fromRGBO(255, 255, 255, 0.11),
    text: Color(0xFFF0F0F0),
    textMuted: Color(0xFFA2A2A2),
    textSubtle: Color(0xFF767676),
    accent: Color(0xFFE8E8E8),
    accentText: Color(0xFF000000),
    track: Color(0xFF1A1A1A),
    barMid: Color(0xFF8C8C8C),
    barLow: Color(0xFF333333),
    overlay: Color.fromRGBO(0, 0, 0, 0.80),
    isDark: true,
  );

  @override
  ZikrColors copyWith({
    Color? outerBg,
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? borderStrong,
    Color? divider,
    Color? text,
    Color? textMuted,
    Color? textSubtle,
    Color? accent,
    Color? accentText,
    Color? track,
    Color? barMid,
    Color? barLow,
    Color? overlay,
    bool? isDark,
  }) {
    return ZikrColors(
      outerBg: outerBg ?? this.outerBg,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      divider: divider ?? this.divider,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      textSubtle: textSubtle ?? this.textSubtle,
      accent: accent ?? this.accent,
      accentText: accentText ?? this.accentText,
      track: track ?? this.track,
      barMid: barMid ?? this.barMid,
      barLow: barLow ?? this.barLow,
      overlay: overlay ?? this.overlay,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  ZikrColors lerp(ThemeExtension<ZikrColors>? other, double t) {
    if (other is! ZikrColors) return this;
    return ZikrColors(
      outerBg: Color.lerp(outerBg, other.outerBg, t)!,
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textSubtle: Color.lerp(textSubtle, other.textSubtle, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      track: Color.lerp(track, other.track, t)!,
      barMid: Color.lerp(barMid, other.barMid, t)!,
      barLow: Color.lerp(barLow, other.barLow, t)!,
      overlay: Color.lerp(overlay, other.overlay, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension ZikrColorsContext on BuildContext {
  ZikrColors get zikrColors =>
      Theme.of(this).extension<ZikrColors>() ?? ZikrColors.light;
}

/// Builds light or dark Material [ThemeData] using the monochrome Zikr palette.
ThemeData buildZikrTheme(ZikrColors colors) {
  final brightness = colors.isDark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: colors.accent,
    onPrimary: colors.accentText,
    secondary: colors.surfaceAlt,
    onSecondary: colors.text,
    error: colors.text,
    onError: colors.bg,
    surface: colors.bg,
    onSurface: colors.text,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: kFontUi,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.outerBg,
    dividerColor: colors.divider,
    splashColor: colors.text.withValues(alpha: 0.06),
    highlightColor: colors.text.withValues(alpha: 0.04),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.accent,
      selectionColor: colors.accent.withValues(alpha: 0.2),
      selectionHandleColor: colors.accent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      hintStyle: TextStyle(color: colors.textSubtle, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.borderStrong, width: 1.4),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.bg,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.bg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),
    extensions: [colors],
  );
}
