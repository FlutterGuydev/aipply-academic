import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../lessons/lesson.dart';
import '../lessons/lesson_repository.dart';
import '../lessons/lesson_status.dart';
import '../notifications/notifications.dart';
import '../performance/performance.dart';
import '../tasks/academic_task.dart';
import '../tasks/task_repository.dart';

/// Ustoz ilovasi Bosh sahifasi uchun barcha ma'lumot.
final class TeacherHome extends Equatable {
  const TeacherHome({
    required this.user,
    required this.nextLesson,
    required this.todayLessons,
    required this.pendingReport,
    required this.openTasks,
    required this.deadlines,
    required this.weekly,
    required this.workload,
    required this.levelProgress,
    required this.announcements,
    required this.unreadNotifications,
  });

  final AppUser user;

  /// Eng yaqin hali tugamagan dars — sahifa tepasida ko'rsatiladi.
  final Lesson? nextLesson;
  final List<Lesson> todayLessons;

  /// Hisoboti kutilayotgan eng birinchi dars ("SIP-24 hisobotini yuboring").
  final Lesson? pendingReport;
  final List<AcademicTask> openTasks;
  final List<UpcomingDeadline> deadlines;
  final WeeklySummary weekly;
  final Workload workload;
  final LevelProgress levelProgress;
  final List<Announcement> announcements;
  final int unreadNotifications;

  bool get hasLessonsToday => todayLessons.isNotEmpty;

  @override
  List<Object?> get props => [
    user,
    nextLesson,
    todayLessons,
    pendingReport,
    openTasks,
    deadlines,
    weekly,
    workload,
    levelProgress,
    announcements,
    unreadNotifications,
  ];
}

/// Bosh sahifani yig'adi. Har bir manba alohida repository (ISP), use case
/// faqat ularni birlashtiradi va tartiblaydi (SRP).
final class GetTeacherHome {
  const GetTeacherHome({
    required this._lessons,
    required this._tasks,
    required this._performance,
    required this._notifications,
    required this._announcements,
    required this._clock,
  });

  final LessonRepository _lessons;
  final TaskRepository _tasks;
  final PerformanceRepository _performance;
  final NotificationRepository _notifications;
  final AnnouncementRepository _announcements;
  final Clock _clock;

  static const maxTasksOnHome = 2;

  Future<Result<TeacherHome>> call(AppUser user) async {
    final now = _clock.now();
    final (
      lessonsR,
      tasksR,
      weeklyR,
      workloadR,
      levelR,
      deadlinesR,
      notifR,
      annR,
    ) = await (
      _lessons.lessonsForTeacher(user.id, now),
      _tasks.tasksForTeacher(user.id),
      _performance.weeklySummary(user.id),
      _performance.workload(user.id),
      _performance.levelProgress(user.id),
      _performance.upcomingDeadlines(user.id),
      _notifications.notificationsFor(user.id),
      _announcements.announcementsFor(user.id),
    ).wait;

    final failure = [
      lessonsR,
      tasksR,
      weeklyR,
      workloadR,
      levelR,
      deadlinesR,
      notifR,
      annR,
    ].map((r) => r.failureOrNull).whereType<Failure>().firstOrNull;
    if (failure != null) return Result.err(failure);

    final lessons = [...lessonsR.valueOrNull!]
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final upcoming = lessons.where(
      (l) =>
          !l.status.isFinal &&
          l.status != LessonStatus.awaitingReport &&
          l.endsAt.isAfter(now),
    );

    final openTasks =
        tasksR.valueOrNull!
            .where((t) => !t.effectiveStatus(now).isClosed)
            .toList()
          ..sort((a, b) => a.deadline.compareTo(b.deadline));

    final deadlines = [...deadlinesR.valueOrNull!]
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

    return Result.ok(
      TeacherHome(
        user: user,
        nextLesson: upcoming.firstOrNull,
        todayLessons: lessons,
        pendingReport: lessons
            .where((l) => l.status == LessonStatus.awaitingReport)
            .firstOrNull,
        openTasks: openTasks.take(maxTasksOnHome).toList(),
        deadlines: deadlines,
        weekly: weeklyR.valueOrNull!,
        workload: workloadR.valueOrNull!,
        levelProgress: levelR.valueOrNull!,
        announcements: annR.valueOrNull!,
        unreadNotifications: notifR.valueOrNull!.where((n) => !n.isRead).length,
      ),
    );
  }
}

final class GetNotifications {
  const GetNotifications(this._repo);
  final NotificationRepository _repo;

  Future<Result<List<AppNotification>>> call(String userId) async =>
      (await _repo.notificationsFor(userId)).map(
        (list) => [...list]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );
}

final class MarkNotificationRead {
  const MarkNotificationRead(this._repo);
  final NotificationRepository _repo;

  Future<Result<void>> call(String userId, String id) =>
      _repo.markRead(userId, id);
}
