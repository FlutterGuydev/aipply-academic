import 'package:material_ui/material_ui.dart';

/// space/2 … space/64.
abstract final class AmsSpace {
  static const s2 = 2.0;
  static const s4 = 4.0;
  static const s6 = 6.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s20 = 20.0;
  static const s24 = 24.0;
  static const s32 = 32.0;
  static const s40 = 40.0;
  static const s48 = 48.0;
  static const s64 = 64.0;
}

/// Radius: chip, control, card, hero, sheet, full.
/// Qiymatlar eksport rasmidan o'lchangan — Figma Dev Mode bilan tekshirish kerak.
abstract final class AmsRadius {
  static const chip = 6.0;
  static const control = 8.0;
  static const card = 12.0;
  static const hero = 16.0;
  static const sheet = 20.0;
  static const full = 999.0;

  static BorderRadius all(double r) => BorderRadius.circular(r);
}

/// Elevation/1..3.
abstract final class AmsElevation {
  static const _shadow = Color(0xFF0B1B3F);

  static final e1 = [
    BoxShadow(
      color: _shadow.withValues(alpha: 0.05),
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
  ];
  static final e2 = [
    BoxShadow(
      color: _shadow.withValues(alpha: 0.08),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
  static final e3 = [
    BoxShadow(
      color: _shadow.withValues(alpha: 0.14),
      blurRadius: 32,
      offset: const Offset(0, 12),
    ),
  ];
}

/// Tugma balandligi: veb 44, mobil 48.
enum AmsDensity {
  web(44),
  mobile(48);

  const AmsDensity(this.controlHeight);
  final double controlHeight;
}

/// Typography, Inter. Rang komponentda beriladi.
/// O'lchamlar eksportdan o'lchangan — Figma Dev Mode bilan tekshirish kerak.
abstract final class AmsText {
  static const display = TextStyle(
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );
  static const h1 = TextStyle(
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );
  static const h2 = TextStyle(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w700,
  );
  static const h3 = TextStyle(
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
  );
  static const bodySmall = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
  );
  static const bodySmallMedium = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
  );
  static const label = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
  );
  static const buttonLarge = TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
  );
  static const caption = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
  );
  static const captionStrong = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
  );
  static const tabLabel = TextStyle(
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w500,
  );
  static const metric = TextStyle(
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );
}
