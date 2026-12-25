import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../home/home_cubit.dart';
import 'schedule_cubit.dart';
import '../exams/check_in_panel.dart';

/// Dars kartasi (jadval va Bosh sahifa uchun bir xil ko'rinish).
class LessonTile extends StatelessWidget {
  const LessonTile({super.key, required this.lesson, required this.now});

  final Lesson lesson;
  final DateTime now;

  @override
  Widget build(BuildContext context) => AmsLessonCard(
    key: ValueKey('lesson-${lesson.id}'),
    start: UzFormat.time(lesson.startsAt),
    end: UzFormat.time(lesson.endsAt),
    title: lesson.topic,
    subtitle:
        '${lesson.groupCode}, ${lesson.lessonNumber}-dars, '
        '${lesson.isOnline ? 'onlayn' : lesson.room}',
    statusLabel: lesson.status.label,
    tone: lesson.status.tone,
    onTap: () => showLessonSheet(context, lesson, now),
  );
}

/// Dars tafsiloti — pastdan chiqadigan oyna. Asosiy harakat tayyorgarlik
/// yoki hisobot sahifasini ochadi; qaytgach Bosh sahifa va jadval yangilanadi.
Future<void> showLessonSheet(
  BuildContext context,
  Lesson lesson,
  DateTime now,
) async {
  final target = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.ams.bgSurface,
    builder: (_) => _LessonSheet(lesson: lesson, now: now),
  );
  if (target == null || !context.mounted) return;
  await context.push(target);
  if (!context.mounted) return;
  // Sahifa qaysi bo'limda ochilgan bo'lsa, o'sha yangilanadi.
  context.read<HomeCubit?>()?.load();
  context.read<ScheduleCubit?>()?.load();
}

class _LessonSheet extends StatelessWidget {
  const _LessonSheet({required this.lesson, required this.now});

  final Lesson lesson;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final prep = lesson.preparation;
    final action = _action(lesson);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AmsSpace.s16,
        0,
        AmsSpace.s16,
        AmsSpace.s24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AmsBadge(lesson.status.label, tone: lesson.status.tone),
          const SizedBox(height: AmsSpace.s8),
          Text(lesson.topic, style: context.style(AmsText.h2)),
          const SizedBox(height: AmsSpace.s4),
          Text(
            '${lesson.groupCode}, ${lesson.lessonNumber}-dars',
            style: context.style(AmsText.body, color: c.textSecondary),
          ),
          const SizedBox(height: AmsSpace.s16),
          _Fact(
            icon: LucideIcons.calendarDays,
            text: UzFormat.dayHeader(lesson.startsAt),
          ),
          _Fact(
            icon: LucideIcons.clock,
            text:
                '${UzFormat.timeRange(lesson.startsAt, lesson.endsAt)}, '
                '${lesson.duration().inMinutes} daqiqa',
          ),
          _Fact(
            icon: lesson.isOnline ? LucideIcons.video : LucideIcons.mapPin,
            text: lesson.room,
          ),
          if (lesson.studentCount case final n?)
            _Fact(icon: LucideIcons.users, text: "$n ta o'quvchi"),
          if (lesson.absenceNote case final note?)
            _Fact(icon: LucideIcons.userX, text: note, color: c.dangerText),
          // Dars intizomi: "Darsga keldim" belgisi.
          CheckInPanel(lesson: lesson),
          if (prep != null && !lesson.status.isFinal) ...[
            const SizedBox(height: AmsSpace.s12),
            Text(
              'Tayyorgarlik: ${prep.total} banddan ${prep.done} tasi',
              style: context.style(AmsText.label),
            ),
            const SizedBox(height: AmsSpace.s6),
            AmsProgressBar(
              value: prep.progress,
              tone: prep.isComplete ? AmsTone.success : AmsTone.brand,
            ),
            const SizedBox(height: AmsSpace.s4),
            Text(
              UzFormat.until(now, prep.deadline),
              style: context.style(AmsText.caption, color: c.textSecondary),
            ),
          ],
          if (lesson.status == LessonStatus.awaitingReport) ...[
            const SizedBox(height: AmsSpace.s16),
            AmsAlert(
              tone: AmsTone.warning,
              title: 'Hisobot kutilmoqda',
              body: UzFormat.until(now, lesson.reportDeadline),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AmsSpace.s20),
            AmsButton(
              label: action.$1,
              expand: true,
              density: AmsDensity.mobile,
              key: const ValueKey('lesson-action'),
              onPressed: () => Navigator.of(context).pop(action.$2),
            ),
          ],
        ],
      ),
    );
  }

  /// Holatga mos asosiy harakat (Jarayon 03): matn va ochiladigan sahifa.
  static (String, String)? _action(Lesson l) => switch (l.status) {
    LessonStatus.preparing => (
      'Tayyorgarlikni davom ettirish',
      Routes.lessonPrep(l.id),
    ),
    LessonStatus.planned => (
      'Tayyorgarlikni boshlash',
      Routes.lessonPrep(l.id),
    ),
    LessonStatus.inProgress => (
      'Davomatni belgilash',
      Routes.lessonReport(l.id),
    ),
    LessonStatus.awaitingReport => (
      'Hisobot yuborish',
      Routes.lessonReport(l.id),
    ),
    LessonStatus.finished => ('Hisobotni ko\'rish', Routes.lessonReport(l.id)),
    _ => null,
  };
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.ams.textPrimary;
    return Padding(
      padding: const EdgeInsets.only(bottom: AmsSpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color ?? context.ams.textSecondary),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Text(text, style: context.style(AmsText.body, color: fg)),
          ),
        ],
      ),
    );
  }
}
