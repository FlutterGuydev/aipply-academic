import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../tokens/ams_theme.dart';
import '../tokens/ams_tokens.dart';

/// Shisha uslubi uchun umumiy bezaklar.
abstract final class AmsGlass {
  static const border = Color(0x3882BEFF);
  static const borderBright = Color(0x6682BEFF);
  static const fillTop = Color(0x1F78A8FF);
  static const fillBottom = Color(0x0A78A8FF);
  static const glow = Color(0x333AA6EC);
  static const gold = Color(0xFFE6C27A);
  static const goldLight = Color(0xFFF3E3BE);

  static BoxDecoration card({
    BorderRadius? radius,
    Color? tint,
    Color? borderColor,
  }) => BoxDecoration(
    borderRadius: radius ?? AmsRadius.all(AmsRadius.card),
    gradient: tint != null
        ? null
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [fillTop, fillBottom],
          ),
    color: tint,
    border: Border.all(color: borderColor ?? border),
    boxShadow: const [
      BoxShadow(color: glow, blurRadius: 28, spreadRadius: -10),
      BoxShadow(color: Color(0x66020614), blurRadius: 18, offset: Offset(0, 8)),
    ],
  );
}

/// Shisha mavzuda butun ilova orqasidagi fon: to'q ko'k + nurli dog'lar.
/// Oddiy mavzuda bolasini o'zgartirmasdan qaytaradi.
class AmsBackdrop extends StatelessWidget {
  const AmsBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    if (!c.glass) return child;
    return DecoratedBox(
      decoration: BoxDecoration(color: c.bgCanvas),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const _Glow(
            alignment: Alignment(-1.1, -0.95),
            color: Color(0x553A7BEC),
            size: 1.1,
          ),
          const _Glow(
            alignment: Alignment(1.2, -0.2),
            color: Color(0x332AA6EC),
            size: 0.9,
          ),
          const _Glow(
            alignment: Alignment(-0.6, 1.15),
            color: Color(0x2CC48A2A),
            size: 0.9,
          ),
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({
    required this.alignment,
    required this.color,
    required this.size,
  });

  final Alignment alignment;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: alignment,
          radius: size,
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    ),
  );
}

/// Orqadagi kontentni xiralashtiruvchi shisha panel (pastki menyu va h.k.).
class AmsFrostedPanel extends StatelessWidget {
  const AmsFrostedPanel({
    super.key,
    required this.child,
    this.border = const Border(top: BorderSide(color: AmsGlass.border)),
  });

  final Widget child;
  final BoxBorder border;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xC70A1530),
          border: border,
        ),
        child: child,
      ),
    ),
  );
}
