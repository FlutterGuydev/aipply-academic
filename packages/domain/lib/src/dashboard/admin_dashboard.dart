import 'package:equatable/equatable.dart';

import '../core/clock.dart';
import '../core/result.dart';
import '../lessons/lesson.dart';
import '../performance/performance.dart';

/// Boshqaruv panelidagi 8 ta ko'rsatkich uchun xom raqamlar.
/// Matn ("5 tasi tugadi, 1 tasi ketmoqda") taqdimot qatlamida yig'iladi.
final class DashboardMetrics extends Equatable {
  const DashboardMetrics({
    required this.lessonsToday,
    required this.lessonsFinished,
    required this.lessonsInProgress,
    required this.overdueTasks,
    required this.overdueMoreThanDay,
    required this.reviewQueue,
    required this.oldestReviewWaitingDays,
    required this.levelApplications,
    required this.applicationsAtFinalDecision,
    required this.activeTeachers,
    required this.teachersOnLeave,
    required this.activeGroups,
    required this.highRiskGroups,
    required this.pendingTasks,
    required this.tasksDueToday,
    required this.reportsSubmitted,
    required this.reportsExpected,
  });

  final int lessonsToday;
  final int lessonsFinished;
  final int lessonsInProgress;
  final int overdueTasks;
  final int overdueMoreThanDay;
  final int reviewQueue;
  final int oldestReviewWaitingDays;
  final int levelApplications;
  final int applicationsAtFinalDecision;
  final int activeTeachers;
  final int teachersOnLeave;
  final int activeGroups;
  final int highRiskGroups;
  final int pendingTasks;
  final int tasksDueToday;
  final int reportsSubmitted;
  final int reportsExpected;

  double get reportRate =>
      reportsExpected == 0 ? 1 : reportsSubmitted / reportsExpected;

  @override
  List<Object?> get props => [
    lessonsToday,
    lessonsFinished,
    lessonsInProgress,
    overdueTasks,
    overdueMoreThanDay,
    reviewQueue,
    oldestReviewWaitingDays,
    levelApplications,
    applicationsAtFinalDecision,
    activeTeachers,
    teachersOnLeave,
    activeGroups,
    highRiskGroups,
    pendingTasks,
    tasksDueToday,
    reportsSubmitted,
    reportsExpected,
  ];
}

/// Qizil ogohlantirish: "SIP-21 guruhiga o'rinbosar topilmagan".
final class UrgentAlert extends Equatable {
  const UrgentAlert({required this.lesson});

  final Lesson lesson;

  Duration timeLeft(DateTime now) => lesson.startsAt.difference(now);

  @override
  List<Object?> get props => [lesson];
}

enum DecisionKind {
  levelApplication,
  onboarding,
  curriculumVersion,
  appeal,
  kpiSettings,
}

/// "Qaror kutmoqda" ro'yxati: har bir ishning egasi va keyingi qadami bor.
final class PendingDecision extends Equatable {
  const PendingDecision({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.createdAt,
    this.dueAt,
  });

  final String id;
  final DecisionKind kind;
  final String title;
  final String subtitle;
  final DateTime createdAt;
  final DateTime? dueAt;

  @override
  List<Object?> get props => [id, kind, title, subtitle, createdAt, dueAt];
}

final class TeacherWorkload extends Equatable {
  const TeacherWorkload({
    required this.teacherId,
    required this.teacherName,
    required this.workload,
  });

  final String teacherId;
  final String teacherName;
  final Workload workload;

  @override
  List<Object?> get props => [teacherId, teacherName, workload];
}

enum WarningSeverity { high, medium, low }

enum WarningKind { roomConflict, overload, curriculumBehind }

final class AcademicWarning extends Equatable {
  const AcademicWarning({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.severity,
  });

  final String id;
  final WarningKind kind;
  final String title;
  final String subtitle;
  final WarningSeverity severity;

  @override
  List<Object?> get props => [id, kind, title, subtitle, severity];
}

/// Audit jurnalidan yozuv: kim, nima, qachon.
final class ActivityEntry extends Equatable {
  const ActivityEntry({
    required this.id,
    required this.at,
    required this.title,
    required this.subtitle,
  });

  final String id;
  final DateTime at;
  final String title;
  final String subtitle;

  @override
  List<Object?> get props => [id, at, title, subtitle];
}

final class AdminDashboard extends Equatable {
  const AdminDashboard({
    required this.generatedAt,
    required this.metrics,
    required this.urgentAlerts,
    required this.todayLessons,
    required this.pendingDecisions,
    required this.workloads,
    required this.warnings,
    required this.recentActivity,
  });

  final DateTime generatedAt;
  final DashboardMetrics metrics;
  final List<UrgentAlert> urgentAlerts;
  final List<Lesson> todayLessons;
  final List<PendingDecision> pendingDecisions;
  final List<TeacherWorkload> workloads;
  final List<AcademicWarning> warnings;
  final List<ActivityEntry> recentActivity;

  /// Yangi filialda hali hech narsa yo'q — bo'sh holat ko'rsatiladi.
  bool get isEmpty =>
      metrics.lessonsToday == 0 &&
      metrics.activeTeachers == 0 &&
      metrics.activeGroups == 0;

  @override
  List<Object?> get props => [
    generatedAt,
    metrics,
    urgentAlerts,
    todayLessons,
    pendingDecisions,
    workloads,
    warnings,
    recentActivity,
  ];
}

abstract interface class DashboardRepository {
  /// [branchId] null — barcha filiallar.
  Future<Result<AdminDashboard>> dashboard({String? branchId});
}

final class GetAdminDashboard {
  const GetAdminDashboard(this._repo, this._clock);

  final DashboardRepository _repo;
  final Clock _clock;

  /// Ma'lumot har 60 soniyada yangilanadi.
  static const refreshInterval = Duration(seconds: 60);

  Future<Result<AdminDashboard>> call({String? branchId}) async {
    final result = await _repo.dashboard(branchId: branchId);
    final now = _clock.now();
    return result.map(
      (d) => AdminDashboard(
        generatedAt: d.generatedAt,
        metrics: d.metrics,
        // Eng yaqin boshlanadigan ogohlantirish birinchi.
        urgentAlerts: [...d.urgentAlerts]
          ..sort((a, b) => a.timeLeft(now).compareTo(b.timeLeft(now))),
        todayLessons: [...d.todayLessons]
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt)),
        pendingDecisions: d.pendingDecisions,
        // Eng ko'p yuklangan ustoz tepada.
        workloads: [...d.workloads]
          ..sort((a, b) => b.workload.ratio.compareTo(a.workload.ratio)),
        warnings: [...d.warnings]
          ..sort((a, b) => a.severity.index.compareTo(b.severity.index)),
        recentActivity: [...d.recentActivity]
          ..sort((a, b) => b.at.compareTo(a.at)),
      ),
    );
  }
}
