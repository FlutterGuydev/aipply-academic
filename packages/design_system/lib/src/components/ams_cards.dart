import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/ams_colors.dart';
import '../tokens/ams_theme.dart';
import '../tokens/ams_tokens.dart';
import 'ams_data_display.dart';

/// Card/Lesson — 7 holat; chap chiziq rangi holat toniga bog'liq.
class AmsLessonCard extends StatelessWidget {
  const AmsLessonCard({
    super.key,
    required this.start,
    required this.end,
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    required this.tone,
    this.onTap,
  });

  final String start;
  final String end;
  final String title;
  final String subtitle;
  final String statusLabel;
  final AmsTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return AmsCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AmsSpace.s12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: c.strong(tone),
                borderRadius: AmsRadius.all(AmsRadius.full),
              ),
            ),
            const SizedBox(width: AmsSpace.s12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(start, style: context.style(AmsText.label)),
                Text(
                  end,
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
              ],
            ),
            const SizedBox(width: AmsSpace.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.style(AmsText.label)),
                  const SizedBox(height: AmsSpace.s2),
                  Text(
                    subtitle,
                    style: context.style(
                      AmsText.caption,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AmsSpace.s6),
                  AmsBadge(statusLabel, tone: tone),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card/Task — 6 holat, ikkala mahsulotda bir xil so'zlar.
class AmsTaskCard extends StatelessWidget {
  const AmsTaskCard({
    super.key,
    required this.statusLabel,
    required this.statusTone,
    required this.priorityLabel,
    required this.title,
    required this.deadlineLabel,
    this.overdue = false,
    this.onTap,
  });

  final String statusLabel;
  final AmsTone statusTone;
  final String priorityLabel;
  final String title;
  final String deadlineLabel;
  final bool overdue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final deadlineColor = overdue ? c.dangerText : c.textSecondary;
    return AmsCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AmsSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AmsBadge(statusLabel, tone: statusTone),
                ),
              ),
              const SizedBox(width: AmsSpace.s8),
              Text(
                priorityLabel,
                style: context.style(AmsText.caption, color: c.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          Text(
            title,
            style: context.style(AmsText.label.copyWith(fontSize: 14)),
          ),
          const SizedBox(height: AmsSpace.s6),
          Row(
            children: [
              Icon(LucideIcons.clock, size: 14, color: deadlineColor),
              const SizedBox(width: AmsSpace.s6),
              Expanded(
                child: Text(
                  deadlineLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.style(AmsText.caption, color: deadlineColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
