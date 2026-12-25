import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'lesson_parts.dart';
import 'lesson_work_cubit.dart';

/// Darsga tayyorgarlik (Jarayon 03): 5 bandlik ro'yxat, muddat — darsdan
/// 2 soat oldin. Muddatdan keyin ham belgilash mumkin, band "kech" bo'ladi.
class LessonPrepPage extends StatelessWidget {
  const LessonPrepPage({super.key, required this.lessonId, this.reportPath});

  final String lessonId;

  /// Dars boshlangan bo'lsa — davomat sahifasiga o'tish manzili.
  final String? reportPath;

  @override
  Widget build(BuildContext context) => LessonWorkScaffold(
    lessonId: lessonId,
    title: 'Darsga tayyorgarlik',
    builder: (context, state, work, now) => _PrepContent(
      state: state,
      work: work,
      now: now,
      reportPath: reportPath,
    ),
  );
}

class _PrepContent extends StatelessWidget {
  const _PrepContent({
    required this.state,
    required this.work,
    required this.now,
    this.reportPath,
  });

  final LessonWorkState state;
  final LessonWork work;
  final DateTime now;
  final String? reportPath;

  static const _gap = SizedBox(height: AmsSpace.s16);

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final checklist = work.checklist;
    final overdue = now.isAfter(checklist.deadline);
    final done = state.doneCount;
    final complete = done >= checklist.total;
    final cubit = context.read<LessonWorkCubit>();
    final planned = work.status == LessonStatus.planned;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AmsSpace.s16,
        AmsSpace.s8,
        AmsSpace.s16,
        AmsSpace.s32,
      ),
      children: [
        LessonHeader(lesson: work.lesson),
        const SizedBox(height: AmsSpace.s12),
        LessonLine(
          icon: LucideIcons.clock,
          text: overdue
              ? "Muddat o'tdi: ${UzFormat.dateTime(checklist.deadline)}"
              : 'Muddat: ${UzFormat.until(now, checklist.deadline)} '
                    '(darsdan ${PreparationChecklist.leadTime.inHours} soat '
                    'oldin)',
          color: overdue && !complete ? c.dangerText : null,
        ),
        if (_alert(overdue, complete) case final alert?) ...[_gap, alert],
        if (state.syncFailure != null) ...[
          _gap,
          AmsAlert(
            key: const ValueKey('prep-sync-failed'),
            tone: AmsTone.warning,
            title: 'Qoralama saqlandi',
            body:
                "Belgilar telefonda saqlandi, lekin serverga yetib bormadi. "
                'Internet tiklangach qayta yuboring.',
            actionLabel: 'Qayta yuborish',
            onAction: cubit.syncPending,
          ),
        ],
        _gap,
        LessonSection(
          title: 'Tayyorgarlik bandlari',
          trailing: Text(
            '$done/${checklist.total}',
            key: const ValueKey('prep-progress'),
            style: context.style(AmsText.label, color: c.textSecondary),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AmsProgressBar(
                value: checklist.total == 0 ? 1 : done / checklist.total,
                tone: complete ? AmsTone.success : AmsTone.brand,
              ),
              const SizedBox(height: AmsSpace.s12),
              for (final item in checklist.items)
                _ItemRow(
                  item: item,
                  done: state.isDone(item.id),
                  late: _late(item.id),
                  unsynced: state.pending.containsKey(item.id),
                  onChanged: work.canPrepare
                      ? (v) => _toggle(context, item.id, v)
                      : null,
                ),
              if (state.pending.isNotEmpty && state.syncFailure == null) ...[
                const SizedBox(height: AmsSpace.s4),
                const DraftSavedHint(text: 'Qoralama saqlandi, yuborilmoqda'),
              ],
            ],
          ),
        ),
        if (planned) ...[
          _gap,
          AmsButton(
            key: const ValueKey('prep-start'),
            label: 'Tayyorgarlikni boshlash',
            icon: LucideIcons.play,
            expand: true,
            density: AmsDensity.mobile,
            loading: state.busy,
            onPressed: state.busy ? null : () => _start(context),
          ),
        ],
        if (work.canMarkAttendance && reportPath != null) ...[
          _gap,
          AmsButton(
            key: const ValueKey('prep-to-report'),
            label: work.canSubmitReport
                ? 'Hisobot yuborish'
                : 'Davomatni belgilash',
            icon: LucideIcons.clipboardCheck,
            expand: true,
            density: AmsDensity.mobile,
            onPressed: () => context.pushReplacement(reportPath!),
          ),
        ],
      ],
    );
  }

  /// Telefonda saqlangan, hali yuborilmagan belgi ham vaqtga qarab "kech".
  bool _late(String id) {
    if (state.pending[id] case final done?) {
      return done &&
          (work.checklist.done[id] ?? now).isAfter(work.checklist.deadline);
    }
    return work.checklist.isLate(id);
  }

  Widget? _alert(bool overdue, bool complete) {
    if (!work.canPrepare) {
      return AmsAlert(
        tone: AmsTone.info,
        title: 'Tayyorgarlik yopilgan',
        body: work.lesson.status.isFinal
            ? 'Dars yakunlangan.'
            : "Dars boshlangan — endi davomat va hisobot bosqichi.",
      );
    }
    if (complete) {
      final late = work.checklist.anyLate;
      return AmsAlert(
        key: const ValueKey('prep-complete'),
        tone: late ? AmsTone.warning : AmsTone.success,
        title: 'Tayyorgarlik yakunlandi',
        body: late
            ? "Ba'zi bandlar muddatdan keyin belgilandi."
            : 'Hamma bandlar muddatida bajarildi.',
      );
    }
    if (overdue) {
      return const AmsAlert(
        tone: AmsTone.danger,
        title: "Muddat o'tdi",
        body:
            "Bandlarni hali belgilash mumkin, lekin ular \"kech\" deb "
            "ko'rsatiladi.",
      );
    }
    if (work.status == LessonStatus.planned) {
      return const AmsAlert(
        tone: AmsTone.info,
        title: 'Tayyorgarlik boshlanmagan',
        body:
            "Boshlash tugmasini bosing yoki birinchi bandni belgilang — dars "
            '"Tayyorlanmoqda" holatiga o\'tadi.',
      );
    }
    return null;
  }

  Future<void> _start(BuildContext context) async {
    final r = await context.read<LessonWorkCubit>().startPreparation();
    if (!context.mounted) return;
    if (r.ok) {
      showAmsToast(context, 'Tayyorgarlik boshlandi');
    } else if (r.message case final m?) {
      showAmsToast(context, m, success: false);
    }
  }

  Future<void> _toggle(BuildContext context, String id, bool done) async {
    final r = await context.read<LessonWorkCubit>().toggle(id, done);
    if (!context.mounted) return;
    if (r.message case final m?) showAmsToast(context, m, success: false);
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.item,
    required this.done,
    required this.late,
    required this.unsynced,
    required this.onChanged,
  });

  final PrepItem item;
  final bool done;
  final bool late;
  final bool unsynced;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final checkbox = AmsCheckbox(
      key: ValueKey('prep-item-${item.id}'),
      label: item.title,
      value: done,
      onChanged: onChanged ?? (_) {},
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AmsSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onChanged == null) IgnorePointer(child: checkbox) else checkbox,
          Padding(
            padding: const EdgeInsets.only(left: 48),
            child: Wrap(
              spacing: AmsSpace.s8,
              runSpacing: AmsSpace.s4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  item.hint,
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
                if (late)
                  AmsBadge(
                    'Kech',
                    tone: AmsTone.warning,
                    key: ValueKey('prep-late-${item.id}'),
                  ),
                if (unsynced)
                  const AmsBadge('Yuborilmagan', tone: AmsTone.neutral),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
