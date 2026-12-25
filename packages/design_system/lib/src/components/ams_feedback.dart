import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/ams_colors.dart';
import '../tokens/ams_theme.dart';
import '../tokens/ams_tokens.dart';
import 'ams_button.dart';

/// Feedback/Alert — info, success, warning, danger + "Hal qilish →".
class AmsAlert extends StatelessWidget {
  const AmsAlert({
    super.key,
    required this.tone,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  final AmsTone tone;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  IconData get _icon => switch (tone) {
    AmsTone.success => LucideIcons.circleCheck,
    AmsTone.warning => LucideIcons.triangleAlert,
    AmsTone.danger => LucideIcons.siren,
    _ => LucideIcons.info,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.ams.tone(tone);
    return Container(
      padding: const EdgeInsets.all(AmsSpace.s16),
      decoration: BoxDecoration(
        color: t.bg,
        borderRadius: AmsRadius.all(AmsRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icon, size: 18, color: t.fg),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.style(AmsText.label, color: t.fg)),
                if (body != null) ...[
                  const SizedBox(height: AmsSpace.s2),
                  Text(body!, style: context.style(AmsText.bodySmall)),
                ],
              ],
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(width: AmsSpace.s12),
            InkWell(
              onTap: onAction,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: context.style(AmsText.label, color: t.fg),
                  ),
                  const SizedBox(width: AmsSpace.s4),
                  Icon(LucideIcons.arrowRight, size: 14, color: t.fg),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Feedback/Toast — qora fon, ikon va qisqa matn.
void showAmsToast(BuildContext context, String message, {bool success = true}) {
  final c = context.ams;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              success ? LucideIcons.circleCheck : LucideIcons.circleX,
              size: 18,
              color: c.textOnNavStrong,
            ),
            const SizedBox(width: AmsSpace.s12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

enum AmsStateKind { empty, error, offline, locked, forbidden, success }

/// Feedback/State — har bir ro'yxat va sahifa shu holatlardan foydalanadi.
class AmsStateView extends StatelessWidget {
  const AmsStateView({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.boxed = true,
  });

  final AmsStateKind kind;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final (icon, tone) = switch (kind) {
      AmsStateKind.empty => (LucideIcons.inbox, AmsTone.brand),
      AmsStateKind.error => (LucideIcons.triangleAlert, AmsTone.danger),
      AmsStateKind.offline => (LucideIcons.wifiOff, AmsTone.warning),
      AmsStateKind.locked => (LucideIcons.lock, AmsTone.neutral),
      AmsStateKind.forbidden => (LucideIcons.lock, AmsTone.danger),
      AmsStateKind.success => (LucideIcons.circleCheck, AmsTone.success),
    };
    final t = c.tone(tone);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(color: t.bg, shape: BoxShape.circle),
          child: Icon(icon, size: 24, color: t.fg),
        ),
        const SizedBox(height: AmsSpace.s16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.style(AmsText.h3),
        ),
        const SizedBox(height: AmsSpace.s6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.style(AmsText.bodySmall, color: c.textSecondary),
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: AmsSpace.s16),
          AmsButton(
            label: actionLabel!,
            onPressed: onAction,
            variant: AmsButtonVariant.secondary,
          ),
        ],
      ],
    );
    if (!boxed) return Center(child: content);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AmsSpace.s24,
        vertical: AmsSpace.s32,
      ),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: AmsRadius.all(AmsRadius.card),
        border: Border.all(color: c.borderDefault),
      ),
      child: content,
    );
  }
}

/// Skeleton — yuklanish vaqtida kontent shakli.
class AmsSkeleton extends StatelessWidget {
  const AmsSkeleton({
    super.key,
    this.width,
    required this.height,
    this.radius = AmsRadius.card,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: context.ams.bgSubtle,
      borderRadius: AmsRadius.all(radius),
    ),
  );
}

/// Feedback/Notification Row — o'qilmagan bo'lsa fon va nuqta.
class AmsNotificationRow extends StatelessWidget {
  const AmsNotificationRow({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.time,
    required this.unread,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final String time;
  final bool unread;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Material(
      color: unread ? c.brandSubtle : c.bgSurface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AmsSpace.s16),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.borderDefault)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: c.brandText),
              const SizedBox(width: AmsSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.style(AmsText.label)),
                    const SizedBox(height: AmsSpace.s2),
                    Text(
                      body,
                      style: context.style(
                        AmsText.bodySmall,
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AmsSpace.s4),
                    Text(
                      time,
                      style: context.style(
                        AmsText.caption,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (unread)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(
                    left: AmsSpace.s8,
                    top: AmsSpace.s4,
                  ),
                  decoration: BoxDecoration(
                    color: c.brandPrimary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
