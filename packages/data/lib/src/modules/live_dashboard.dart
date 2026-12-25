import 'package:domain/domain.dart';

import '../demo/demo_store.dart';
import 'academic_backend.dart';
import 'comms_backend.dart';
import 'growth_backend.dart';
import 'quality_backend.dart';

/// Boshqaruv paneli — modullardagi haqiqiy (demo) ma'lumotdan hisoblanadi:
/// darsni bekor qilish, vazifani tasdiqlash, arizaga qaror va h.k. darhol
/// raqamlarga ta'sir qiladi. Production'da bu hisob serverda bo'ladi.
final class DemoLiveDashboardRepository implements DashboardRepository {
  DemoLiveDashboardRepository(
    this._store, {
    required this._academic,
    required this._quality,
    required this._growth,
    required this._comms,
    required this._onboarding,
  });

  final DemoStore _store;
  final AcademicBackend _academic;
  final QualityBackend _quality;
  final GrowthBackend _growth;
  final CommsBackend _comms;
  final OnboardingRepository _onboarding;

  /// Hisobot ulushi shu davr bo'yicha.
  static const reportWindowDays = 30;

  @override
  Future<Result<AdminDashboard>> dashboard({String? branchId}) async {
    final now = _store.now;
    final today = now.dateOnly;
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final weekAhead = DateTime(today.year, today.month, today.day + 8);
    final monthAgo = DateTime(
      today.year,
      today.month,
      today.day - reportWindowDays,
    );

    // Ikkala to'plam bir vaqtda ketadi (record .wait ≤ 9 element).
    final first = (
      _academic.calendar.between(today, tomorrow, branchId: branchId),
      _academic.calendar.between(today, weekAhead, branchId: branchId),
      _academic.calendar.between(monthAgo, tomorrow, branchId: branchId),
      _academic.groups.groups(),
      _quality.taskAdmin.allTasks(),
      _quality.observations.observations(),
    ).wait;
    final second = (
      _growth.promotion.applications(),
      _quality.kpi.settings(),
      _academic.curricula.courses(),
      _comms.audit.entries(),
      _onboarding.candidates(),
    ).wait;
    final (todayR, aheadR, pastR, groupsR, tasksR, obsR) = await first;
    final (appsR, kpiR, coursesR, auditR, candR) = await second;

    // Asosiy manbalardan biri ishlamasa — xato (panel "Qayta urinish" ko'rsatadi).
    final failure =
        todayR.failureOrNull ?? groupsR.failureOrNull ?? tasksR.failureOrNull;
    if (failure != null) return Result.err(failure);

    bool inBranch(String b) => branchId == null || b == branchId;

    // ------------------------------------------------------------- darslar
    final todayLessons = [
      for (final l in todayR.valueOrNull!)
        if (l.status != LessonStatus.cancelled) l.lesson,
    ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final finished = todayLessons
        .where(
          (l) =>
              l.status == LessonStatus.finished ||
              l.status == LessonStatus.awaitingReport,
        )
        .length;
    final running = todayLessons
        .where((l) => l.status == LessonStatus.inProgress)
        .length;

    final past = [
      for (final l in pastR.valueOrNull ?? const <CalendarLesson>[])
        if (l.lesson.startsAt.isBefore(now) &&
            (l.status == LessonStatus.finished ||
                l.status == LessonStatus.awaitingReport))
          l,
    ];
    final reported = past
        .where((l) => l.report != null || l.status == LessonStatus.finished)
        .length;

    // ------------------------------------------------------------ vazifalar
    final tasks = [
      for (final r in tasksR.valueOrNull!)
        if (inBranch(r.branchId)) r.task,
    ];
    final overdue = tasks
        .where((t) => t.effectiveStatus(now) == TaskStatus.overdue)
        .toList();
    final pending = tasks.where((t) {
      final s = t.effectiveStatus(now);
      return s != TaskStatus.overdue && s != TaskStatus.approved;
    }).toList();

    // ------------------------------------------------------- baholash navbati
    final observations = [
      for (final o in obsR.valueOrNull ?? const <Observation>[])
        if (inBranch(o.branchId)) o,
    ];
    final queue = [
      for (final o in observations)
        if (o.status == ObservationStatus.scheduled &&
            !o.scheduledAt.isAfter(now))
          o,
    ];
    final oldestWait = queue.fold<int>(
      0,
      (m, o) => now.difference(o.scheduledAt).inDays > m
          ? now.difference(o.scheduledAt).inDays
          : m,
    );

    // ------------------------------------------------------- arizalar, guruhlar
    final apps = [
      for (final a in appsR.valueOrNull ?? const <PromotionApplication>[])
        if (inBranch(a.branchId) && a.isOpen) a,
    ];
    final groups = [
      for (final g in groupsR.valueOrNull!.groups)
        if (inBranch(g.branchId) && !g.isFinished) g,
    ];
    final teachers = [
      for (final t in _store.teachers.teachers)
        if (inBranch(t.branchId)) t,
    ];

    final metrics = DashboardMetrics(
      lessonsToday: todayLessons.length,
      lessonsFinished: finished,
      lessonsInProgress: running,
      overdueTasks: overdue.length,
      overdueMoreThanDay: overdue
          .where((t) => now.difference(t.deadline) > const Duration(hours: 24))
          .length,
      reviewQueue: queue.length,
      oldestReviewWaitingDays: oldestWait,
      levelApplications: apps.length,
      applicationsAtFinalDecision: apps
          .where((a) => a.stage == PromotionStage.awaitingDecision)
          .length,
      activeTeachers: teachers
          .where((t) => t.status == TeacherStatus.active)
          .length,
      teachersOnLeave: teachers
          .where((t) => t.status == TeacherStatus.inactive)
          .length,
      activeGroups: groups.length,
      highRiskGroups: groups
          .where((g) => g.assess(now).risk == GroupRisk.high)
          .length,
      pendingTasks: pending.length,
      tasksDueToday: pending.where((t) => t.deadline.isSameDay(now)).length,
      reportsSubmitted: reported,
      reportsExpected: past.length,
    );

    return Result.ok(
      AdminDashboard(
        generatedAt: now,
        metrics: metrics,
        urgentAlerts: [
          // Hal qilinmaguncha dolzarb — vaqti o'tgan bo'lsa ham.
          for (final l in todayLessons)
            if (l.status == LessonStatus.substituteNeeded)
              UrgentAlert(lesson: l),
        ],
        todayLessons: todayLessons,
        pendingDecisions: _decisions(
          now: now,
          apps: apps,
          observations: observations,
          kpi: kpiR.valueOrNull,
          courses: coursesR.valueOrNull ?? const [],
          candidates: candR.valueOrNull ?? const [],
          inBranch: inBranch,
        ),
        workloads: _workloads(teachers),
        warnings: _warnings(
          now: now,
          lessons: aheadR.valueOrNull ?? const [],
          teachers: teachers,
          groups: groups,
        ),
        recentActivity: [
          for (final e in (auditR.valueOrNull ?? const <AuditEntry>[]).take(4))
            ActivityEntry(
              id: e.id,
              at: e.at,
              title: '${e.actorName}: ${_lower(e.action)}',
              subtitle: e.details == null
                  ? e.target
                  : '${e.target}, ${e.details}',
            ),
        ],
      ),
    );
  }

  static String _lower(String s) =>
      s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

  /// "Qaror kutmoqda": har bir yozuvning id'si — ochiladigan obyekt id'si.
  List<PendingDecision> _decisions({
    required DateTime now,
    required List<PromotionApplication> apps,
    required List<Observation> observations,
    required KpiSettings? kpi,
    required List<CourseOverview> courses,
    required List<CandidateOnboarding> candidates,
    required bool Function(String) inBranch,
  }) => [
    for (final a in apps)
      if (a.stage == PromotionStage.awaitingDecision)
        PendingDecision(
          id: a.id,
          kind: DecisionKind.levelApplication,
          title: a.teacherName,
          subtitle: '${_levelName(a.target)} darajasiga ariza',
          createdAt: a.submittedAt,
        ),
    for (final c in candidates)
      if (inBranch(c.candidate.branchId) &&
          c.stages.isNotEmpty &&
          c.stages.last.status == StageStatus.inReview)
        PendingDecision(
          id: c.id,
          kind: DecisionKind.onboarding,
          title: c.candidate.fullName,
          subtitle:
              'Onbording, ${c.stages.length} bosqichdan ${c.approvedCount} tasi',
          createdAt: c.lastActivity ?? c.startDate,
        ),
    for (final c in courses)
      if (c.working case final v? when v.status == VersionStatus.inReview)
        PendingDecision(
          id: c.course.id,
          kind: DecisionKind.curriculumVersion,
          title: '${c.course.name} ${v.version}',
          subtitle: "O'quv dasturi versiyasi",
          createdAt: v.updatedAt,
        ),
    for (final o in observations)
      if (o.status == ObservationStatus.appealed && o.appeal != null)
        PendingDecision(
          id: o.id,
          kind: DecisionKind.appeal,
          title: "Baholashga e'tiroz",
          subtitle: '${o.groupCode}, ${o.teacherName}',
          createdAt: o.appeal!.filedAt,
          dueAt: o.appeal!.filedAt.add(const Duration(days: 5)),
        ),
    if (kpi?.pending case final p?)
      PendingDecision(
        id: p.id,
        kind: DecisionKind.kpiSettings,
        title: 'KPI sozlamasi',
        subtitle: 'Keyingi oy uchun vaznlar',
        createdAt: p.proposedAt,
        dueAt: kpi!.nextMonth,
      ),
  ];

  static String _levelName(TeacherLevel l) => l.title;

  /// Eng ko'p yuklangan 4 ustoz.
  static List<TeacherWorkload> _workloads(List<TeacherSummary> teachers) {
    final list = [
      for (final t in teachers)
        if (t.status == TeacherStatus.active && t.workload != null)
          TeacherWorkload(
            teacherId: t.id,
            teacherName: t.fullName,
            workload: t.workload!,
          ),
    ]..sort((a, b) => b.workload.ratio.compareTo(a.workload.ratio));
    return list.take(4).toList();
  }

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  static String _hhmm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  List<AcademicWarning> _warnings({
    required DateTime now,
    required List<CalendarLesson> lessons,
    required List<TeacherSummary> teachers,
    required List<AcademicGroup> groups,
  }) => [
    for (final c in ConflictDetector.detect(
      lessons.where((l) => !l.lesson.startsAt.isBefore(now)),
    ))
      AcademicWarning(
        id: 'w_${c.first.id}_${c.second.id}',
        kind: WarningKind.roomConflict,
        title: c.kind == ConflictKind.room
            ? '${c.first.lesson.room} ikki marta band'
            : '${c.first.lesson.teacherName} ikki darsda',
        subtitle:
            '${_date(c.first.lesson.startsAt)}, '
            '${_hhmm(c.first.lesson.startsAt)}, '
            '${c.first.lesson.groupCode} va ${c.second.lesson.groupCode}',
        severity: WarningSeverity.high,
      ),
    for (final t in teachers)
      if (t.status == TeacherStatus.active &&
          t.workload?.level == WorkloadLevel.over)
        AcademicWarning(
          id: 'w_load_${t.id}',
          kind: WarningKind.overload,
          title:
              '${t.fullName} yuklamasi ${(t.workload!.ratio * 100).round()}%',
          subtitle: 'Haftalik chegaradan yuqori',
          severity: WarningSeverity.high,
        ),
    for (final g in groups)
      if (g.assess(now) case final a when a.risk == GroupRisk.high)
        AcademicWarning(
          id: 'w_grp_${g.id}',
          kind: WarningKind.curriculumBehind,
          title: '${g.code} dasturdan orqada',
          subtitle: 'Davomat ${(g.attendance * 100).round()}%',
          severity: a.reasons.length > 1
              ? WarningSeverity.high
              : WarningSeverity.medium,
        ),
  ];
}
