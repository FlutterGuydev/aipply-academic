import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../dashboard/lesson_drawer.dart';
import '../groups/academic_ui.dart';
import '../groups/groups_page.dart' show groupPath;

/// Dars tafsiloti (Darslar va Dars jadvali): ma'lumot, tayyorgarlik, hisobot
/// va holatga mos amallar. Biror amal bajarilsa — true (ro'yxatni yangilash).
Future<bool> showCalendarLessonDrawer(
  BuildContext context,
  CalendarLesson lesson,
) async {
  final user = context.read<SessionCubit>().user!;
  final now = GetIt.I<Clock>().now();
  final l = lesson.lesson;
  final changed = await showAmsDrawer<bool>(
    context,
    title: '${l.groupCode}, ${l.lessonNumber}-dars',
    subtitle: l.topic,
    width: 500,
    builder: (context) => _Details(lesson: lesson, now: now),
    footerBuilder: _actionsOf(lesson, user).isEmpty
        ? null
        : (context) => _Footer(lesson: lesson, user: user),
  );
  return changed ?? false;
}

enum _Action { substitute, move, cancel, remind, accept }

List<_Action> _actionsOf(CalendarLesson l, AppUser user) {
  final r = user.role;
  return [
    if (l.status == LessonStatus.substituteNeeded && r.canManageGroups)
      _Action.substitute,
    if (MoveLesson.canMove(l.status) && r.canManageGroups) _Action.move,
    if (l.status.canTransitionTo(LessonStatus.cancelled) && r.canCancelLessons)
      _Action.cancel,
    if (l.status == LessonStatus.awaitingReport && r.canReviewReports)
      _Action.remind,
    if (l.report != null && !l.report!.accepted && r.canReviewReports)
      _Action.accept,
  ];
}

class _Details extends StatelessWidget {
  const _Details({required this.lesson, required this.now});
  final CalendarLesson lesson;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final cl = lesson;
    final l = cl.lesson;
    final report = cl.report;
    final prep = l.preparation;
    return ListView(
      padding: const EdgeInsets.all(AmsSpace.s24),
      children: [
        Wrap(
          spacing: AmsSpace.s8,
          runSpacing: AmsSpace.s8,
          children: [
            AmsBadge(
              l.status.label,
              tone: l.status.tone,
              key: const ValueKey('lesson-status'),
            ),
            if (cl.movedFrom != null)
              const AmsBadge("Ko'chirilgan", tone: AmsTone.info),
          ],
        ),
        const SizedBox(height: AmsSpace.s16),
        KeyValue(
          'Vaqt',
          '${UzFormat.dayHeader(l.startsAt)}, '
              '${UzFormat.timeRange(l.startsAt, l.endsAt)}',
        ),
        if (cl.movedFrom != null)
          KeyValue('Asl vaqti', UzFormat.dateTime(cl.movedFrom!)),
        KeyValue('Xona', l.room),
        KeyValue('Ustoz', l.teacherName),
        if (l.studentCount != null)
          KeyValue("O'quvchilar", '${l.studentCount} nafar'),
        if (l.absenceNote != null) KeyValue('Sabab', l.absenceNote!),
        if (cl.cancelReason != null)
          KeyValue('Bekor qilish sababi', cl.cancelReason!),
        const SizedBox(height: AmsSpace.s8),
        Align(
          alignment: Alignment.centerLeft,
          child: AmsLinkButton(
            label: 'Guruh sahifasi',
            onPressed: () {
              Navigator.of(context).pop();
              context.go(groupPath(cl.groupId));
            },
          ),
        ),
        if (prep != null) ...[
          const SizedBox(height: AmsSpace.s20),
          Text('Tayyorgarlik', style: context.style(AmsText.h3)),
          const SizedBox(height: AmsSpace.s8),
          AmsProgressBar(
            value: prep.progress,
            tone: prep.isComplete ? AmsTone.success : AmsTone.warning,
          ),
          const SizedBox(height: AmsSpace.s6),
          Text(
            '${prep.total} banddan ${prep.done} tasi bajarilgan, muddat '
            '${UzFormat.time(prep.deadline)}',
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
        ],
        if (l.status == LessonStatus.awaitingReport) ...[
          const SizedBox(height: AmsSpace.s20),
          AmsAlert(
            tone: AmsTone.warning,
            title: 'Hisobot kutilmoqda',
            body:
                'Muddat — ${UzFormat.dayHeader(l.reportDeadline)}, '
                '${UzFormat.time(l.reportDeadline)}. '
                '${cl.reminderAt == null ? "Eslatma hali yuborilmagan." : "Eslatma ${UzFormat.time(cl.reminderAt!)} da yuborilgan."}',
          ),
        ],
        if (report != null) ...[
          const SizedBox(height: AmsSpace.s20),
          Row(
            children: [
              Expanded(
                child: Text('Dars hisoboti', style: context.style(AmsText.h3)),
              ),
              if (report.isLate(l.reportDeadline)) ...[
                const AmsBadge(
                  'Kechikkan',
                  tone: AmsTone.danger,
                  key: ValueKey('report-late'),
                ),
                const SizedBox(width: AmsSpace.s6),
              ],
              AmsBadge(
                report.accepted ? 'Qabul qilingan' : 'Tekshiruv kutmoqda',
                tone: report.accepted ? AmsTone.success : AmsTone.warning,
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          KeyValue('Davomat', '${report.attended}/${report.total} nafar'),
          AmsProgressBar(
            value: report.attendance,
            tone: report.attendance < GroupAssessment.highAttendance
                ? AmsTone.danger
                : AmsTone.success,
          ),
          const SizedBox(height: AmsSpace.s6),
          KeyValue("O'tilgan mavzu", report.coveredTopic),
          if (report.homework case final h?) KeyValue('Uy vazifasi', h),
          KeyValue('Topshirilgan', UzFormat.dateTime(report.submittedAt)),
          if (report.note != null) KeyValue('Izoh', report.note!),
        ],
        if (l.status == LessonStatus.cancelled && cl.cancelReason == null) ...[
          const SizedBox(height: AmsSpace.s16),
          Text(
            'Dars bekor qilingan, yuklamaga kirmaydi.',
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _Footer extends StatefulWidget {
  const _Footer({required this.lesson, required this.user});
  final CalendarLesson lesson;
  final AppUser user;

  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer> {
  _Action? _busy;

  Future<void> _run(
    _Action a,
    Future<Result<CalendarLesson>> Function() call,
    String success,
  ) async {
    setState(() => _busy = a);
    final r = await call();
    if (!mounted) return;
    setState(() => _busy = null);
    r.fold((f) => showAmsToast(context, f.message, success: false), (_) {
      Navigator.of(context).pop(true);
      showAmsToast(context, success);
    });
  }

  Future<void> _onTap(_Action a) async {
    final l = widget.lesson;
    final by = widget.user;
    switch (a) {
      case _Action.substitute:
        final nav = Navigator.of(context);
        final root = nav.context;
        nav.pop(false);
        await showLessonDrawer(root, l.lesson, GetIt.I<Clock>().now());
      case _Action.move:
        final ok = await showMoveLessonModal(context, l);
        if (ok && mounted) {
          Navigator.of(context).pop(true);
          showAmsToast(context, "Dars ko'chirildi");
        }
      case _Action.cancel:
        final ok = await _showCancelModal(context, l);
        if (ok && mounted) {
          Navigator.of(context).pop(true);
          showAmsToast(context, 'Dars bekor qilindi');
        }
      case _Action.remind:
        await _run(
          a,
          () => GetIt.I<RemindLessonReport>()(l, by: by),
          '${l.lesson.teacherName}ga eslatma yuborildi',
        );
      case _Action.accept:
        await _run(
          a,
          () => GetIt.I<AcceptLessonReport>()(l, by: by),
          'Hisobot qabul qilindi',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = _actionsOf(widget.lesson, widget.user);
    (String, AmsButtonVariant, IconData) spec(_Action a) => switch (a) {
      _Action.substitute => (
        "O'rinbosar tanlash",
        AmsButtonVariant.primary,
        LucideIcons.userPlus,
      ),
      _Action.move => (
        "Darsni ko'chirish",
        AmsButtonVariant.secondary,
        LucideIcons.calendarClock,
      ),
      _Action.cancel => (
        'Bekor qilish',
        AmsButtonVariant.danger,
        LucideIcons.ban,
      ),
      _Action.remind => (
        'Eslatma yuborish',
        AmsButtonVariant.primary,
        LucideIcons.bellRing,
      ),
      _Action.accept => (
        'Hisobotni qabul qilish',
        AmsButtonVariant.primary,
        LucideIcons.check,
      ),
    };
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: AmsSpace.s12,
      runSpacing: AmsSpace.s8,
      children: [
        for (final a in actions)
          AmsButton(
            key: ValueKey('lesson-${a.name}'),
            label: spec(a).$1,
            variant: spec(a).$2,
            icon: spec(a).$3,
            loading: _busy == a,
            onPressed: _busy != null ? null : () => _onTap(a),
          ),
      ],
    );
  }
}

/// Bekor qilish oynasi: sabab majburiy.
Future<bool> _showCancelModal(BuildContext context, CalendarLesson l) async {
  final user = context.read<SessionCubit>().user!;
  final reason = TextEditingController();
  var errors = const <String, ValidationReason>{};
  var busy = false;
  final tick = ValueNotifier(0);
  final ok = await showAmsModal<bool>(
    context,
    title: 'Darsni bekor qilish',
    subtitle:
        '${l.lesson.groupCode}, ${l.lesson.lessonNumber}-dars, '
        '${UzFormat.dateTime(l.lesson.startsAt)}',
    builder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsTextField(
            key: const ValueKey('cancel-reason'),
            label: 'Sabab',
            controller: reason,
            maxLines: 3,
            minLines: 2,
            helper:
                "Majburiy, kamida ${CancelLesson.reasonMin} belgi. "
                "Ustoz va o'quvchilarga ko'rinadi",
            error: errorOf(errors, CancelLesson.reasonField),
          ),
          const SizedBox(height: AmsSpace.s16),
          const AmsAlert(
            tone: AmsTone.warning,
            title: 'Bekor qilingan dars yuklamaga kirmaydi',
            body:
                "Qaytarib bo'lmaydi. Kerak bo'lsa, qo'shimcha dars belgilang.",
          ),
        ],
      ),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AmsButton(
            label: 'Ortga',
            variant: AmsButtonVariant.secondary,
            onPressed: busy ? null : () => Navigator.of(context).pop(false),
          ),
          const SizedBox(width: AmsSpace.s12),
          AmsButton(
            key: const ValueKey('cancel-confirm'),
            label: 'Bekor qilish',
            variant: AmsButtonVariant.danger,
            loading: busy,
            onPressed: () async {
              busy = true;
              tick.value++;
              final r = await GetIt.I<CancelLesson>()(l, reason.text, by: user);
              busy = false;
              if (!context.mounted) return;
              switch (r) {
                case Ok():
                  Navigator.of(context).pop(true);
                case Err(failure: InvalidFormFailure(:final fields)):
                  errors = fields;
                case Err(:final failure):
                  showAmsToast(context, failure.message, success: false);
              }
              tick.value++;
            },
          ),
        ],
      ),
    ),
  );
  return ok ?? false;
}

/// Darsni ko'chirish oynasi. Ko'chirilsa — true.
Future<bool> showMoveLessonModal(BuildContext context, CalendarLesson l) async {
  final user = context.read<SessionCubit>().user!;
  final options = await GetIt.I<GetGroupFormOptions>()();
  if (!context.mounted) return false;
  final rooms = options.valueOrNull?.rooms[l.branchId] ?? [l.lesson.room];
  final now = GetIt.I<Clock>().now();
  final start = l.lesson.startsAt;
  var date = start.isBefore(now) ? now.dateOnly : start.dateOnly;
  var minute = start.hour * 60 + start.minute;
  if (!lessonStartMinutes.contains(minute)) minute = lessonStartMinutes.first;
  var room = rooms.contains(l.lesson.room) ? l.lesson.room : rooms.first;
  var errors = const <String, ValidationReason>{};
  Failure? failure;
  var busy = false;
  final tick = ValueNotifier(0);
  final ok = await showAmsModal<bool>(
    context,
    title: "Darsni ko'chirish",
    subtitle:
        '${l.lesson.groupCode}, ${l.lesson.lessonNumber}-dars · hozir: '
        '${UzFormat.dateTime(start)}, ${l.lesson.room}',
    builder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsDateField(
            label: 'Sana',
            value: date,
            firstDate: now.dateOnly,
            lastDate: now.dateOnly.add(const Duration(days: 60)),
            error: errorOf(errors, MoveLesson.dateField),
            onChanged: (v) {
              date = v;
              tick.value++;
            },
          ),
          const SizedBox(height: AmsSpace.s16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AmsSelectField<int>(
                  label: 'Boshlanish vaqti',
                  value: minute,
                  options: lessonStartMinutes,
                  optionLabel: UzFormat.minuteOfDay,
                  error: errorOf(errors, MoveLesson.timeField),
                  onChanged: (v) {
                    minute = v;
                    tick.value++;
                  },
                ),
              ),
              const SizedBox(width: AmsSpace.s12),
              Expanded(
                child: AmsSelectField<String>(
                  key: const ValueKey('move-room'),
                  label: 'Xona',
                  value: room,
                  options: rooms,
                  optionLabel: (r) => r,
                  error: errorOf(errors, MoveLesson.roomField),
                  onChanged: (v) {
                    room = v;
                    tick.value++;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s16),
          if (failure != null)
            AmsAlert(
              tone: AmsTone.danger,
              title: "Ko'chirib bo'lmadi",
              body: failure!.message,
            )
          else
            const AmsAlert(
              tone: AmsTone.info,
              title: 'Xona va ustoz bandligi tekshiriladi',
              body: "Ustoz va o'quvchilarga yangi vaqt haqida xabar boradi.",
            ),
        ],
      ),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AmsButton(
            label: 'Bekor qilish',
            variant: AmsButtonVariant.secondary,
            onPressed: busy ? null : () => Navigator.of(context).pop(false),
          ),
          const SizedBox(width: AmsSpace.s12),
          AmsButton(
            key: const ValueKey('move-save'),
            label: "Ko'chirish",
            loading: busy,
            onPressed: () async {
              busy = true;
              failure = null;
              tick.value++;
              final r = await GetIt.I<MoveLesson>()(
                l,
                LessonMove(date: date, startMinute: minute, room: room),
                by: user,
              );
              busy = false;
              if (!context.mounted) return;
              switch (r) {
                case Ok():
                  Navigator.of(context).pop(true);
                case Err(failure: InvalidFormFailure(:final fields)):
                  errors = fields;
                case Err(failure: final f):
                  errors = const {};
                  failure = f;
              }
              tick.value++;
            },
          ),
        ],
      ),
    ),
  );
  return ok ?? false;
}
