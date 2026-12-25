import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'ams_colors.dart';
import 'ams_tokens.dart';

abstract final class AmsTheme {
  static ThemeData light() => _build(AmsColors.light, Brightness.light);
  static ThemeData dark() => _build(AmsColors.dark, Brightness.dark);

  /// Shisha uslubidagi tungi mavzu (ustoz ilovasi). Orqa fonni
  /// `AmsBackdrop` chizadi, shuning uchun Scaffold shaffof.
  static ThemeData night() => _build(AmsColors.night, Brightness.dark);

  static ThemeData _build(AmsColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.brandPrimary,
      onPrimary: c.textOnBrand,
      primaryContainer: c.brandSubtle,
      onPrimaryContainer: c.brandText,
      secondary: c.accentDefault,
      onSecondary: c.textOnBrand,
      secondaryContainer: c.accentSubtle,
      onSecondaryContainer: c.accentDefault,
      error: c.dangerText,
      onError: c.textOnBrand,
      errorContainer: c.dangerSubtle,
      onErrorContainer: c.dangerText,
      surface: c.bgSurface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerHighest: c.bgSubtle,
      outline: c.borderStrong,
      outlineVariant: c.borderDefault,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
    );
    final textTheme = GoogleFonts.interTextTheme(base.textTheme)
        .apply(bodyColor: c.textPrimary, displayColor: c.textPrimary);
    return base.copyWith(
      extensions: [c],
      textTheme: textTheme,
      scaffoldBackgroundColor: c.glass ? Colors.transparent : c.bgCanvas,
      dividerColor: c.borderDefault,
      dividerTheme: DividerThemeData(
        color: c.borderDefault,
        space: 1,
        thickness: 1,
      ),
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: c.glass ? Colors.transparent : c.bgCanvas,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: c.glass
            ? GoogleFonts.cormorantGaramond(
                fontSize: 24,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFF3E3BE),
              )
            : AmsText.h3.copyWith(
                color: c.textPrimary,
                fontFamily: textTheme.bodyMedium?.fontFamily,
              ),
      ),
      dialogTheme: DialogThemeData(backgroundColor: c.bgSurface),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bgSurface,
        modalBackgroundColor: c.bgSurface,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.bgNav,
          borderRadius: AmsRadius.all(AmsRadius.chip),
        ),
        textStyle: AmsText.caption.copyWith(color: c.textOnNavStrong),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.bgNav,
        contentTextStyle: AmsText.bodySmallMedium.copyWith(
          color: c.textOnNavStrong,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AmsRadius.all(AmsRadius.card),
        ),
      ),
    );
  }
}

extension AmsContext on BuildContext {
  AmsColors get ams => Theme.of(this).extension<AmsColors>()!;

  /// Joriy shrift oilasi bilan uslub (Inter).
  TextStyle style(TextStyle s, {Color? color}) => s.copyWith(
    color: color ?? ams.textPrimary,
    fontFamily: Theme.of(this).textTheme.bodyMedium?.fontFamily,
  );

  /// Ko'rkam sarlavha: shisha mavzuda oltin Cormorant Garamond,
  /// oddiy mavzuda Inter.
  TextStyle display(TextStyle s, {Color? color}) => ams.glass
      ? GoogleFonts.cormorantGaramond(
          textStyle: s.copyWith(
            color: color ?? const Color(0xFFF3E3BE),
            fontWeight: FontWeight.w700,
            fontSize: (s.fontSize ?? 17) + 4,
          ),
        )
      : style(s, color: color);
}
