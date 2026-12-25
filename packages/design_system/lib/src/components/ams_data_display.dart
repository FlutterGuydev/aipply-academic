import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/ams_colors.dart';
import '../tokens/ams_theme.dart';
import 'ams_glass.dart';
import '../tokens/ams_tokens.dart';

/// Data/Badge — 7 ton.
class AmsBadge extends StatelessWidget {
  const AmsBadge(
    this.label, {
    super.key,
    this.tone = AmsTone.neutral,
    this.icon,
  });

  final String label;
  final AmsTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.ams.tone(tone);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AmsSpace.s8,
        vertical: AmsSpace.s2,
      ),
      decoration: BoxDecoration(
        color: t.bg,
        borderRadius: AmsRadius.all(AmsRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: t.fg),
            const SizedBox(width: AmsSpace.s4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.style(AmsText.captionStrong, color: t.fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Data/Avatar — 24, 32, 40, 64.
class AmsAvatar extends StatelessWidget {
  const AmsAvatar(this.initials, {super.key, this.size = 40});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.brandSubtle, shape: BoxShape.circle),
      child: Text(
        initials,
        style: context.style(
          AmsText.captionStrong.copyWith(fontSize: size * 0.34),
          color: c.brandText,
        ),
      ),
    );
  }
}

/// Data/Progress Bar — 4 ton.
class AmsProgressBar extends StatelessWidget {
  const AmsProgressBar({
    super.key,
    required this.value,
    this.tone = AmsTone.brand,
    this.height = 6,
  });

  /// 0..1 (1 dan katta bo'lsa to'liq ko'rsatiladi).
  final double value;
  final AmsTone tone;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return ClipRRect(
      borderRadius: AmsRadius.all(AmsRadius.full),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: height,
        backgroundColor: c.bgSubtle,
        color: c.strong(tone),
      ),
    );
  }
}

/// Segmentli progress: "5 banddan 3 tasi" — mobil keyingi dars kartasida.
class AmsSegmentedProgress extends StatelessWidget {
  const AmsSegmentedProgress({
    super.key,
    required this.done,
    required this.total,
    required this.color,
    required this.trackColor,
  });

  final int done;
  final int total;
  final Color color;
  final Color trackColor;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < total; i++) ...[
        if (i > 0) const SizedBox(width: AmsSpace.s4),
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: i < done ? color : trackColor,
              borderRadius: AmsRadius.all(AmsRadius.full),
            ),
          ),
        ),
      ],
    ],
  );
}

/// Chart/Ring — raqam doim belgi yonida (markazda).
class AmsRing extends StatelessWidget {
  const AmsRing({
    super.key,
    required this.value,
    this.size = 72,
    this.stroke = 7,
    this.label,
    this.tone,
  });

  final double value;
  final double size;
  final double stroke;

  /// Markazdagi matn; berilmasa — foiz.
  final String? label;

  /// Berilmasa — grafik asosiy rangi.
  final AmsTone? tone;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          value.clamp(0, 1),
          tone == null ? c.chartPrimary : c.strong(tone!),
          c.bgSubtle,
          stroke,
        ),
        child: Center(
          child: Text(
            label ?? '${(value * 100).round()}%',
            style: context.style(AmsText.h3.copyWith(fontSize: size * 0.24)),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.track, this.stroke);
  final double value;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final deflated = rect.deflate(stroke / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(deflated, 0, math.pi * 2, false, p..color = track);
    canvas.drawArc(
      deflated,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      p..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color || old.track != track;
}

/// Oq kartochka, chegara bilan.
class AmsCard extends StatelessWidget {
  const AmsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AmsSpace.s16),
    this.onTap,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final radius = AmsRadius.all(AmsRadius.card);
    if (c.glass) {
      return DecoratedBox(
        decoration: AmsGlass.card(
          radius: radius,
          tint: color,
          borderColor: borderColor,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      );
    }
    return Material(
      color: color ?? c.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor ?? c.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Bo'lim sarlavhasi: "Bugungi jadval ............ Jadval >".
class AmsSectionHeader extends StatelessWidget {
  const AmsSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: context.style(
              AmsText.h3,
              color: c.glass ? AmsGlass.goldLight : null,
            ),
          ),
        ),
        if (actionLabel != null)
          InkWell(
            onTap: onAction,
            borderRadius: AmsRadius.all(AmsRadius.chip),
            child: Padding(
              padding: const EdgeInsets.all(AmsSpace.s4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    maxLines: 1,
                    style: context.style(AmsText.label, color: c.brandText),
                  ),
                  Icon(LucideIcons.chevronRight, size: 16, color: c.brandText),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Data/KPI Card — raqam, kontekst va bitta harakat.
class AmsKpiCard extends StatelessWidget {
  const AmsKpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    this.tone = AmsTone.brand,
    this.actionLabel,
    this.onAction,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final AmsTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final t = c.tone(tone);
    return AmsCard(
      onTap: onAction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: context.style(
                    AmsText.bodySmall,
                    color: c.textSecondary,
                  ),
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: t.bg,
                  borderRadius: AmsRadius.all(AmsRadius.control),
                ),
                child: Icon(icon, size: 16, color: t.fg),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          Text(value, style: context.style(AmsText.metric)),
          const SizedBox(height: AmsSpace.s4),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: AmsSpace.s12),
            AmsLinkButtonInline(label: actionLabel!),
          ],
        ],
      ),
    );
  }
}

/// Kartochka ichidagi bosiladigan bo'lmagan havola ko'rinishi (bosish kartaga tegishli).
class AmsLinkButtonInline extends StatelessWidget {
  const AmsLinkButtonInline({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.style(AmsText.label, color: c.brandText),
          ),
        ),
        const SizedBox(width: AmsSpace.s4),
        Icon(LucideIcons.arrowRight, size: 14, color: c.brandText),
      ],
    );
  }
}

/// Data/List Row — ikon, sarlavha, izoh, badge va strelka.
class AmsListRow extends StatelessWidget {
  const AmsListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.badge,
    this.onTap,
    this.iconTone = AmsTone.brand,
    this.dense = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? badge;
  final VoidCallback? onTap;
  final AmsTone iconTone;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final t = c.tone(iconTone);
    return InkWell(
      onTap: onTap,
      borderRadius: AmsRadius.all(AmsRadius.control),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AmsSpace.s12,
          vertical: dense ? AmsSpace.s8 : AmsSpace.s12,
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: t.bg,
                borderRadius: AmsRadius.all(AmsRadius.control),
              ),
              child: Icon(icon, size: 16, color: t.fg),
            ),
            const SizedBox(width: AmsSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.style(AmsText.label),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.style(
                        AmsText.caption,
                        color: c.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: AmsSpace.s8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: badge,
              ),
            ],
            if (onTap != null) ...[
              const SizedBox(width: AmsSpace.s4),
              Icon(LucideIcons.chevronRight, size: 18, color: c.textSecondary),
            ],
          ],
        ),
      ),
    );
  }
}
