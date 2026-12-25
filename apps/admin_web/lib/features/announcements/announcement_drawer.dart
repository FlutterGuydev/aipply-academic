import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../comms_common/comms_widgets.dart';
import '../shell/shell_cubit.dart';
import 'announcements_page.dart';

/// E'lon tafsiloti: matn, kim tasdiqladi, eslatma va arxiv. O'zgarsa — true.
Future<bool?> showAnnouncementDrawer(
  BuildContext context,
  AnnouncementPost post,
) {
  final user = context.read<SessionCubit>().user!;
  final now = GetIt.I<Clock>().now();
  final state = post.stateAt(now);
  final canRemind =
      user.role.canPublishAnnouncements &&
      state == AnnouncementState.active &&
      post.requiresConfirmation &&
      post.pending.isNotEmpty;
  final canArchive = user.role.canPublishAnnouncements && !post.archived;
  // Dialog ShellCubit'dan tashqarida quriladi — filiallar oldindan olinadi.
  final branches = context.read<ShellCubit>().state.branches;

  Future<void> remind(BuildContext ctx) async {
    final r = await GetIt.I<SendAnnouncementReminder>()(post.id, by: user);
    if (!ctx.mounted) return;
    r.fold((f) => showAmsToast(ctx, f.message, success: false), (_) {
      Navigator.of(ctx).pop(true);
      showAmsToast(
        context,
        'Eslatma ${post.pending.length} ta ustozga yuborildi',
      );
    });
  }

  Future<void> archive(BuildContext ctx) async {
    final ok = await showAmsConfirm(
      ctx,
      title: "E'lon arxivlansinmi?",
      message: "Ustoz ilovasida ko'rinmay qoladi. Tasdiqlar tarixi saqlanadi.",
      confirmLabel: 'Arxivlash',
    );
    if (!ok || !ctx.mounted) return;
    final r = await GetIt.I<ArchiveAnnouncement>()(post.id, by: user);
    if (!ctx.mounted) return;
    r.fold((f) => showAmsToast(ctx, f.message, success: false), (_) {
      Navigator.of(ctx).pop(true);
      showAmsToast(context, "E'lon arxivlandi");
    });
  }

  return showAmsDrawer<bool>(
    context,
    title: post.title,
    subtitle: '${post.authorName}, ${UzFormat.dateTime(post.createdAt)}',
    width: 520,
    builder: (_) => _Details(post: post, now: now, branches: branches),
    footerBuilder: canRemind || canArchive
        ? (ctx) => Wrap(
            alignment: WrapAlignment.end,
            spacing: AmsSpace.s12,
            runSpacing: AmsSpace.s8,
            children: [
              if (canArchive)
                AmsButton(
                  key: const ValueKey('announcement-archive'),
                  label: 'Arxivlash',
                  icon: LucideIcons.archive,
                  variant: AmsButtonVariant.secondary,
                  onPressed: () => archive(ctx),
                ),
              if (canRemind)
                AmsButton(
                  key: const ValueKey('announcement-remind'),
                  label: 'Eslatma yuborish',
                  icon: LucideIcons.bellRing,
                  onPressed: () => remind(ctx),
                ),
            ],
          )
        : null,
  );
}

class _Details extends StatelessWidget {
  const _Details({
    required this.post,
    required this.now,
    required this.branches,
  });

  final AnnouncementPost post;
  final DateTime now;
  final List<Branch> branches;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final p = post;
    final state = p.stateAt(now);
    final acked = p.recipients.where((r) => r.acknowledged).toList()
      ..sort((a, b) => b.acknowledgedAt!.compareTo(a.acknowledgedAt!));
    final pending = p.pending;
    final h = context.style(AmsText.h3);

    Widget person(AnnouncementRecipient r) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AmsSpace.s4),
      child: Row(
        children: [
          Icon(
            r.acknowledged ? LucideIcons.circleCheck : LucideIcons.clock,
            size: 16,
            color: r.acknowledged ? c.successText : c.textSecondary,
          ),
          const SizedBox(width: AmsSpace.s8),
          Expanded(
            child: Text(r.name, style: context.style(AmsText.bodySmall)),
          ),
          if (r.acknowledgedAt != null)
            Text(
              UzFormat.dateTime(r.acknowledgedAt!),
              style: context.style(AmsText.caption, color: c.textSecondary),
            ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(AmsSpace.s24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AmsBadge(state.label, tone: state.tone),
        ),
        const SizedBox(height: AmsSpace.s16),
        Text(p.body, style: context.style(AmsText.body)),
        const SizedBox(height: AmsSpace.s16),
        KvRow(
          'Kimga',
          '${audienceLabel(p.audience, branches)}, '
              '${p.total} ta ustoz',
        ),
        KvRow(
          'Tasdiq',
          p.requiresConfirmation
              ? '${UzFormat.date(p.confirmBy!)} gacha'
              : 'Talab qilinmaydi',
        ),
        if (p.lastReminderAt != null)
          KvRow('Oxirgi eslatma', UzFormat.dateTime(p.lastReminderAt!)),
        if (p.requiresConfirmation) ...[
          const SizedBox(height: AmsSpace.s16),
          AmsProgressBar(value: p.ratio, tone: AmsTone.success, height: 8),
          const SizedBox(height: AmsSpace.s4),
          Text(
            '${p.total} tadan ${p.acknowledgedCount} tasi tasdiqladi',
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
          if (state == AnnouncementState.expired && pending.isNotEmpty) ...[
            const SizedBox(height: AmsSpace.s16),
            AmsAlert(
              tone: AmsTone.warning,
              title: "Muddat o'tdi",
              body:
                  '${pending.length} kishi tasdiqlamadi. Kerak bo\'lsa, '
                  "yangi e'lon chiqaring.",
            ),
          ],
          const SizedBox(height: AmsSpace.s20),
          Text('Tasdiqlamaganlar · ${pending.length}', style: h),
          const SizedBox(height: AmsSpace.s8),
          if (pending.isEmpty)
            Text(
              'Hamma tasdiqlagan.',
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            )
          else
            for (final r in pending) person(r),
          const SizedBox(height: AmsSpace.s20),
          Text('Tasdiqlaganlar · ${acked.length}', style: h),
          const SizedBox(height: AmsSpace.s8),
          for (final r in acked) person(r),
        ],
      ],
    );
  }
}
