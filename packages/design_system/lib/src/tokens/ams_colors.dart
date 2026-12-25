import 'package:material_ui/material_ui.dart';

/// Figma "Design tokens" → Color. Light va Dark bir xil nomlar bilan.
@immutable
final class AmsColors extends ThemeExtension<AmsColors> {
  const AmsColors({
    this.glass = false,
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgSubtle,
    required this.bgNav,
    required this.bgNavSelected,
    required this.borderDefault,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textOnBrand,
    required this.textOnNav,
    required this.textOnNavStrong,
    required this.brandPrimary,
    required this.brandHover,
    required this.brandPressed,
    required this.brandSubtle,
    required this.brandText,
    required this.accentDefault,
    required this.accentSubtle,
    required this.successText,
    required this.successSubtle,
    required this.warningText,
    required this.warningSubtle,
    required this.dangerText,
    required this.dangerSubtle,
    required this.infoText,
    required this.infoSubtle,
    required this.chartPrimary,
    required this.chartAccent,
    required this.chartSuccess,
    required this.chartWarning,
    required this.chartDanger,
  });

  final Color bgCanvas;
  final Color bgSurface;
  final Color bgSubtle;
  final Color bgNav;
  final Color bgNavSelected;
  final Color borderDefault;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textOnBrand;
  final Color textOnNav;
  final Color textOnNavStrong;
  final Color brandPrimary;
  final Color brandHover;
  final Color brandPressed;
  final Color brandSubtle;
  final Color brandText;
  final Color accentDefault;
  final Color accentSubtle;
  final Color successText;
  final Color successSubtle;
  final Color warningText;
  final Color warningSubtle;
  final Color dangerText;
  final Color dangerSubtle;
  final Color infoText;
  final Color infoSubtle;
  final Color chartPrimary;
  final Color chartAccent;
  final Color chartSuccess;
  final Color chartWarning;
  final Color chartDanger;

  /// Shisha (glassmorphism) uslubi: kartochkalar shaffof, chegarasi nurli.
  final bool glass;

  static const light = AmsColors(
    bgCanvas: Color(0xFFF4F6FB),
    bgSurface: Color(0xFFFFFFFF),
    bgSubtle: Color(0xFFEBF0F8),
    bgNav: Color(0xFF0B1B3F),
    bgNavSelected: Color(0xFF24407F),
    borderDefault: Color(0xFFD8E0EC),
    borderStrong: Color(0xFF75839E),
    textPrimary: Color(0xFF0B1B3F),
    textSecondary: Color(0xFF4A5875),
    textOnBrand: Color(0xFFFFFFFF),
    textOnNav: Color(0xFFC3CEE6),
    textOnNavStrong: Color(0xFFFFFFFF),
    brandPrimary: Color(0xFF1F4FE0),
    brandHover: Color(0xFF1A43C2),
    brandPressed: Color(0xFF16389F),
    brandSubtle: Color(0xFFE6EDFF),
    brandText: Color(0xFF1B43BD),
    accentDefault: Color(0xFF0E7490),
    accentSubtle: Color(0xFFDDF2F7),
    successText: Color(0xFF0F7A4D),
    successSubtle: Color(0xFFDFF4E9),
    warningText: Color(0xFF8F5200),
    warningSubtle: Color(0xFFFFF0D2),
    dangerText: Color(0xFFB42318),
    dangerSubtle: Color(0xFFFDE8E5),
    infoText: Color(0xFF1D5FA8),
    infoSubtle: Color(0xFFE1EEFC),
    chartPrimary: Color(0xFF1F4FE0),
    chartAccent: Color(0xFF0E9CB8),
    chartSuccess: Color(0xFF14955E),
    chartWarning: Color(0xFFD98200),
    chartDanger: Color(0xFFD0382B),
  );

  static const dark = AmsColors(
    bgCanvas: Color(0xFF0A1124),
    bgSurface: Color(0xFF121C36),
    bgSubtle: Color(0xFF1C2847),
    bgNav: Color(0xFF070D1D),
    bgNavSelected: Color(0xFF1D3169),
    borderDefault: Color(0xFF2D3B61),
    borderStrong: Color(0xFF7B8BB0),
    textPrimary: Color(0xFFEEF2FB),
    textSecondary: Color(0xFFAAB7D4),
    textOnBrand: Color(0xFF0A1124),
    textOnNav: Color(0xFFAAB7D4),
    textOnNavStrong: Color(0xFFFFFFFF),
    brandPrimary: Color(0xFF86A8FF),
    brandHover: Color(0xFFA3BDFF),
    brandPressed: Color(0xFFB4C9FF),
    brandSubtle: Color(0xFF1D3169),
    brandText: Color(0xFFB4C9FF),
    accentDefault: Color(0xFF5CC8DF),
    accentSubtle: Color(0xFF123C4A),
    successText: Color(0xFF5FD39C),
    successSubtle: Color(0xFF123D2C),
    warningText: Color(0xFFF2BC5C),
    warningSubtle: Color(0xFF44300C),
    dangerText: Color(0xFFFF9B8F),
    dangerSubtle: Color(0xFF4B1D1A),
    infoText: Color(0xFF8CC0F7),
    infoSubtle: Color(0xFF17355A),
    chartPrimary: Color(0xFF86A8FF),
    chartAccent: Color(0xFF5CC8DF),
    chartSuccess: Color(0xFF5FD39C),
    chartWarning: Color(0xFFF2BC5C),
    chartDanger: Color(0xFFFF9B8F),
  );

  /// Tungi "shisha" mavzu: to'q ko'k fon, nurli shaffof kartochkalar,
  /// oltin urg'u. Ustoz ilovasi uchun.
  static const night = AmsColors(
    glass: true,
    bgCanvas: Color(0xFF070F24),
    bgSurface: Color(0xFF0E1A36),
    bgSubtle: Color(0xFF16264A),
    bgNav: Color(0xFF050B1C),
    bgNavSelected: Color(0xFF173257),
    borderDefault: Color(0xFF24385F),
    borderStrong: Color(0xFF6F86AD),
    textPrimary: Color(0xFFEAF2FF),
    textSecondary: Color(0xFF9FB3D1),
    textOnBrand: Color(0xFF061024),
    textOnNav: Color(0xFF9FB3D1),
    textOnNavStrong: Color(0xFFFFFFFF),
    brandPrimary: Color(0xFF3AA6EC),
    brandHover: Color(0xFF5BB6F0),
    brandPressed: Color(0xFF7CC6F5),
    brandSubtle: Color(0xFF113458),
    brandText: Color(0xFF7CC6F5),
    accentDefault: Color(0xFFE6C27A),
    accentSubtle: Color(0xFF3A2E14),
    successText: Color(0xFF5FD39C),
    successSubtle: Color(0xFF113A2B),
    warningText: Color(0xFFF2BC5C),
    warningSubtle: Color(0xFF3F2D0C),
    dangerText: Color(0xFFFF9B8F),
    dangerSubtle: Color(0xFF47201D),
    infoText: Color(0xFF8CC0F7),
    infoSubtle: Color(0xFF14325A),
    chartPrimary: Color(0xFF3AA6EC),
    chartAccent: Color(0xFFC48A2A),
    chartSuccess: Color(0xFF3FBF86),
    chartWarning: Color(0xFFE0A040),
    chartDanger: Color(0xFFF07F72),
  );

  /// Badge, alert va holatlar uchun (matn rangi, fon rangi).
  ({Color fg, Color bg}) tone(AmsTone tone) => switch (tone) {
    AmsTone.neutral => (fg: textSecondary, bg: bgSubtle),
    AmsTone.brand => (fg: brandText, bg: brandSubtle),
    AmsTone.info => (fg: infoText, bg: infoSubtle),
    AmsTone.success => (fg: successText, bg: successSubtle),
    AmsTone.warning => (fg: warningText, bg: warningSubtle),
    AmsTone.danger => (fg: dangerText, bg: dangerSubtle),
    AmsTone.accent => (fg: accentDefault, bg: accentSubtle),
  };

  /// Progress bar, chiziqlar va grafiklar uchun to'q rang.
  Color strong(AmsTone tone) => switch (tone) {
    AmsTone.neutral => borderStrong,
    AmsTone.brand || AmsTone.info => chartPrimary,
    AmsTone.success => chartSuccess,
    AmsTone.warning => chartWarning,
    AmsTone.danger => chartDanger,
    AmsTone.accent => chartAccent,
  };

  @override
  AmsColors copyWith() => this;

  @override
  AmsColors lerp(AmsColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

/// Figma'dagi 7 ta badge toni.
enum AmsTone { neutral, brand, info, success, warning, danger, accent }
