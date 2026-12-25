import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../comms_common/comms_widgets.dart';
import 'meeting_forms.dart';

/// Uchrashuv tafsiloti. O'zgarish bo'lsa — true qaytaradi.
Future<bool?> showMeetingDrawer(
  BuildContext context,
  Meeting meeting,
  MeetingBoard board,
) {
  final user = context.read<SessionCubit>().user!;
  final now = board.now;
  final canManage =
      meeting.canBeManagedBy(user) && meeting.status == MeetingStatus.scheduled;

  Future<void> run(BuildContext ctx, Future<String?> Function() action) async {
    final toast = await action();
    if (toast == null || !ctx.mounted) return;
    Navigator.of(ctx).pop(true);
    showAmsToast(context, toast);
  }

  return showAmsDrawer<bool>(
    context,
    title: meeting.title,
    subtitle: meeting.kind.label,
    width: 520,
    builder: (_) => _Details(meeting: meeting, now: now, user: user),
    footerBuilder: canManage
        ? (ctx) => Wrap(
            alignment: WrapAlignment.end,
            spacing: AmsSpace.s12,
            runSpacing: AmsSpace.s8,
            children: [
              if (!meeting.hasStarted(now))
                AmsButton(
                  key: const ValueKey('meeting-cancel'),
                  label: 'Bekor qilish',
                  variant: AmsButtonVariant.danger,
                  onPressed: () => run(
                    ctx,
                    () async => await showCancelMeetingModal(ctx, meeting)
                        ? 'Uchrashuv bekor qilindi'
                        : null,
                  ),
                ),
              AmsButton(
                key: const ValueKey('meeting-reschedule'),
                label: "Ko'chirish",
                variant: AmsButtonVariant.secondary,
                onPressed: () => run(
                  ctx,
                  () async =>
                      await showRescheduleMeetingModal(ctx, meeting, board)
                      ? "Uchrashuv ko'chirildi"
                      : null,
                ),
              ),
              if (meeting.hasStarted(now))
                AmsButton(
                  key: const ValueKey('meeting-outcome'),
                  label: 'Natijani yozish',
                  icon: LucideIcons.clipboardPen,
                  onPressed: () => run(
                    ctx,
                    () async => await showMeetingOutcomeModal(ctx, meeting)
                        ? 'Natija saqlandi'
                        : null,
                  ),
                ),
            ],
          )
        : null,
  );
}

class _Details extends StatelessWidget {
  const _Details({
    required this.meeting,
    required this.now,
    required this.user,
  });

  final Meeting meeting;
  final DateTime now;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final m = meeting;
    final (label, tone) = m.stateAt(now);
    final outcome = m.outcome;
    final h = context.style(AmsText.h3);
    final rsvp = [
      for (final r in Rsvp.values)
        if (m.countOf(r) > 0) '${m.countOf(r)} — ${r.label.toLowerCase()}',
    ].join(', ');

    return ListView(
      padding: const EdgeInsets.all(AmsSpace.s24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AmsBadge(label, tone: tone),
        ),
        const SizedBox(height: AmsSpace.s16),
        if (m.status == MeetingStatus.cancelled && m.cancelReason != null) ...[
          AmsAlert(
            tone: AmsTone.neutral,
            title: 'Bekor qilingan',
            body: m.cancelReason,
          ),
          const SizedBox(height: AmsSpace.s16),
        ],
        if (m.awaitsOutcome(now)) ...[
          AmsAlert(
            tone: AmsTone.warning,
            title: 'Natija yozilmagan',
            body:
                "Qarorlar va topshiriqlarni yozing — ular mas'ullarga boradi.",
          ),
          const SizedBox(height: AmsSpace.s16),
        ],
        KvRow(
          'Vaqt',
          '${UzFormat.date(m.startsAt)}, '
              '${UzFormat.timeRange(m.startsAt, m.endsAt)}',
        ),
        KvRow('Davomiyligi', '${m.durationMinutes} daqiqa'),
        KvRow(m.isOnline ? 'Havola' : 'Joy', m.place),
        KvRow('Tashkilotchi', m.organizerName),
        const SizedBox(height: AmsSpace.s20),
        Text('Kun tartibi', style: h),
        const SizedBox(height: AmsSpace.s8),
        for (final (i, a) in m.agenda.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AmsSpace.s4),
            child: Text(
              '${i + 1}. $a',
              style: context.style(AmsText.bodySmall),
            ),
          ),
        const SizedBox(height: AmsSpace.s20),
        Text('Ishtirokchilar', style: h),
        Text(
          rsvp,
          style: context.style(AmsText.caption, color: c.textSecondary),
        ),
        const SizedBox(height: AmsSpace.s8),
        for (final p in m.participants)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AmsSpace.s4),
            child: Row(
              children: [
                AmsAvatar(_initials(p.name), size: 32),
                const SizedBox(width: AmsSpace.s12),
                Expanded(
                  child: Text(
                    p.name,
                    style: context.style(AmsText.bodySmallMedium),
                  ),
                ),
                AmsBadge(p.rsvp.label, tone: p.rsvp.tone),
              ],
            ),
          ),
        if (outcome != null) ...[
          const SizedBox(height: AmsSpace.s20),
          Text('Natija', style: h),
          Text(
            '${outcome.recordedBy}, ${UzFormat.dateTime(outcome.recordedAt)}',
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
          const SizedBox(height: AmsSpace.s8),
          Text(outcome.decisions, style: context.style(AmsText.bodySmall)),
          if (outcome.actionItems.isNotEmpty) ...[
            const SizedBox(height: AmsSpace.s16),
            Text('Topshiriqlar', style: context.style(AmsText.label)),
            const SizedBox(height: AmsSpace.s8),
            for (final a in outcome.actionItems)
              AmsListRow(
                icon: LucideIcons.listTodo,
                title: a.title,
                subtitle: "${a.ownerName}, ${UzFormat.date(a.dueDate)} gacha",
                badge: a.dueDate.isBefore(now.dateOnly)
                    ? const AmsBadge("Muddati o'tgan", tone: AmsTone.danger)
                    : AmsBadge(
                        UzFormat.dueBadge(now, a.dueDate),
                        tone: AmsTone.neutral,
                      ),
              ),
          ],
        ],
        if (m.status == MeetingStatus.scheduled && !m.canBeManagedBy(user)) ...[
          const SizedBox(height: AmsSpace.s20),
          Text(
            "Uchrashuvni tashkilotchi yoki rahbar o'zgartira oladi.",
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
        ],
      ],
    );
  }
}

String _initials(String name) => name
    .split(' ')
    .where((p) => p.isNotEmpty)
    .take(2)
    .map((p) => p[0])
    .join()
    .toUpperCase();
