import 'dart:async';

import 'package:domain/domain.dart';

import 'demo_onboarding.dart';
import 'demo_store.dart';
import 'demo_teachers.dart';

Future<T> _delay<T>(T Function() body) =>
    Future.delayed(DemoStore.latency, body);

final class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this._store);

  final DemoStore _store;
  final _session = StreamController<AppUser?>.broadcast();
  AppUser? _current;

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> watchSession() async* {
    yield _current;
    yield* _session.stream;
  }

  /// Serverdagi kabi cheklovlar, demo uchun xotirada.
  final _pending =
      <
        String,
        ({
          DateTime expiresAt,
          DateTime resendAt,
          AppAudience audience,
          int attempts,
        })
      >{};

  static const codeTtl = Duration(minutes: 5);
  static const resendAfter = Duration(seconds: 60);
  static const maxAttempts = 5;

  @override
  Future<Result<LoginCodeChallenge>> requestLoginCode({
    required PhoneNumber phone,
    required AppAudience audience,
  }) => _delay(() {
    final user = _store.usersByPhone[phone.digits];
    if (user == null) {
      return const Result.err(
        LoginCodeFailure(LoginCodeProblem.accountNotFound),
      );
    }
    if (!user.role.canAccess(audience)) {
      return const Result.err(PermissionDeniedFailure());
    }
    final now = _store.now;
    final p = _pending[phone.digits];
    if (p != null && now.isBefore(p.resendAt)) {
      // Server bilan bir xil: amaldagi kod qaytadi, boshqa ilova uchun — rad.
      if (p.audience != audience || p.attempts >= maxAttempts) {
        return Result.err(
          LoginCodeFailure(
            LoginCodeProblem.tooManyRequests,
            retryAt: p.resendAt,
          ),
        );
      }
      return Result.ok(_challenge(phone, p.expiresAt, p.resendAt));
    }
    final next = (
      expiresAt: now.add(codeTtl),
      resendAt: now.add(resendAfter),
      audience: audience,
      attempts: 0,
    );
    _pending[phone.digits] = next;
    return Result.ok(_challenge(phone, next.expiresAt, next.resendAt));
  });

  static LoginCodeChallenge _challenge(
    PhoneNumber phone,
    DateTime expiresAt,
    DateTime resendAt,
  ) => LoginCodeChallenge(
    phone: phone,
    expiresAt: expiresAt,
    resendAt: resendAt,
    recipientHint: 'demo',
  );

  @override
  Future<Result<AppUser>> verifyLoginCode({
    required PhoneNumber phone,
    required String code,
    required AppAudience audience,
  }) => _delay(() {
    final pending = _pending[phone.digits];
    final user = _store.usersByPhone[phone.digits];
    if (pending == null ||
        user == null ||
        pending.audience != audience ||
        _store.now.isAfter(pending.expiresAt)) {
      return const Result.err(LoginCodeFailure(LoginCodeProblem.expired));
    }
    if (pending.attempts >= maxAttempts) {
      return const Result.err(
        LoginCodeFailure(LoginCodeProblem.tooManyAttempts),
      );
    }
    if (code != DemoStore.loginCode) {
      final attempts = pending.attempts + 1;
      _pending[phone.digits] = (
        expiresAt: pending.expiresAt,
        resendAt: pending.resendAt,
        audience: pending.audience,
        attempts: attempts,
      );
      return Result.err(
        attempts >= maxAttempts
            ? const LoginCodeFailure(LoginCodeProblem.tooManyAttempts)
            : LoginCodeFailure(
                LoginCodeProblem.invalidCode,
                attemptsLeft: maxAttempts - attempts,
              ),
      );
    }
    _pending.remove(phone.digits);
    _current = user;
    _session.add(user);
    return Result.ok(user);
  });

  @override
  Future<void> signOut() async {
    _current = null;
    _session.add(null);
  }
}

final class DemoBranchRepository implements BranchRepository {
  DemoBranchRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<List<Branch>>> branches() =>
      _delay(() => Result.ok(_store.branches));
}

final class DemoLessonRepository implements LessonRepository {
  DemoLessonRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<List<Lesson>>> lessonsForTeacher(
    String teacherId,
    DateTime day,
  ) => _delay(
    () => Result.ok(
      _store.lessons.where((l) => l.teacherId == teacherId).toList(),
    ),
  );

  @override
  Future<Result<List<Lesson>>> lessonsForTeacherBetween(
    String teacherId,
    DateTime from,
    DateTime to,
  ) => _delay(
    () => Result.ok(_store.schedule.lessonsBetween(teacherId, from, to)),
  );

  @override
  Future<Result<List<Lesson>>> lessonsOn(DateTime day, {String? branchId}) =>
      _delay(() => Result.ok(branchId == 'b3' ? const [] : _store.lessons));
}

final class DemoTaskRepository implements TaskRepository {
  DemoTaskRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<List<AcademicTask>>> tasksForTeacher(String teacherId) =>
      _delay(
        () => Result.ok(
          _store.tasks.where((t) => t.assigneeId == teacherId).toList(),
        ),
      );

  @override
  Future<Result<TaskDetail>> task(String taskId) =>
      _foundOr(() => _store.taskBook.detail(taskId));

  @override
  Future<Result<TaskDetail>> start(String taskId, {required AppUser by}) =>
      _delay(
        () => _store.taskBook.transition(
          taskId,
          TaskStatus.inProgress,
          TaskEvent(
            kind: TaskEventKind.started,
            byName: by.fullName,
            at: _store.now,
          ),
        ),
      );

  @override
  Future<Result<TaskDetail>> submit(
    String taskId, {
    required AppUser by,
    required List<TaskFile> files,
    String? comment,
  }) => _delay(
    () => _store.taskBook.transition(
      taskId,
      TaskStatus.inReview,
      TaskEvent(
        kind: TaskEventKind.submitted,
        byName: by.fullName,
        at: _store.now,
        comment: comment,
        files: files,
      ),
    ),
  );
}

final class DemoNotificationRepository implements NotificationRepository {
  DemoNotificationRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<List<AppNotification>>> notificationsFor(String userId) =>
      _delay(
        () => Result.ok(List.unmodifiable(_store.notificationsOf(userId))),
      );

  @override
  Future<Result<void>> markRead(String userId, String notificationId) =>
      _delay(() {
        final list = _store.notificationsOf(userId);
        final i = list.indexWhere((n) => n.id == notificationId);
        if (i < 0) return const Result.err(NotFoundFailure());
        list[i] = list[i].markRead();
        return const Result.ok(null);
      });
}

final class DemoAnnouncementRepository implements AnnouncementRepository {
  DemoAnnouncementRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<List<Announcement>>> announcementsFor(String userId) =>
      _delay(() => Result.ok(_store.announcementBoard.forTeacher(userId)));

  @override
  Future<Result<void>> acknowledge(String userId, String announcementId) =>
      _delay(
        () => _store.announcementBoard.acknowledge(userId, announcementId),
      );
}

final class DemoPerformanceRepository implements PerformanceRepository {
  DemoPerformanceRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<WeeklySummary>> weeklySummary(String teacherId) => _delay(() {
    // Demo haftalik natija va yuklama — Madinaniki; boshqa ustozlar
    // (masalan, kandidat) bo'sh hafta bilan boshlaydi.
    if (teacherId != _store.madina.id) {
      return Result.ok(
        const WeeklySummary(
          lessonsDone: 0,
          lessonsTotal: 0,
          reportsDone: 0,
          reportsTotal: 0,
          tasksDone: 0,
          tasksTotal: 0,
        ),
      );
    }
    // Ilovadan yuborilgan hisobotlar haftalik natijaga qo'shiladi.
    final w = _store.weekly;
    final done =
        w.reportsDone + _store.lessonWork.reportsSubmittedBy(teacherId);
    return Result.ok(
      WeeklySummary(
        lessonsDone: w.lessonsDone,
        lessonsTotal: w.lessonsTotal,
        reportsDone: done > w.reportsTotal ? w.reportsTotal : done,
        reportsTotal: w.reportsTotal,
        tasksDone: w.tasksDone,
        tasksTotal: w.tasksTotal,
      ),
    );
  });

  @override
  Future<Result<Workload>> workload(String teacherId) =>
      _delay(
        () => Result.ok(
          teacherId == _store.madina.id
              ? _store.workload
              : const Workload(bookedHours: 0, limitHours: 40),
        ),
      );

  @override
  Future<Result<LevelProgress>> levelProgress(String teacherId) => _delay(() {
    // Madina — dizayndagi holat (ariza ko'rilmoqda); qolganlar o'z
    // darajasida, arizasiz.
    if (teacherId == _store.madina.id) return Result.ok(_store.levelProgress);
    final level = _store.teachers.teachers
        .where((t) => t.id == teacherId)
        .firstOrNull
        ?.level;
    return level == null
        ? Result.ok(_store.levelProgress)
        : Result.ok(
            LevelProgress(
              current: level,
              application: LevelApplicationStatus.none,
            ),
          );
  });

  @override
  Future<Result<List<UpcomingDeadline>>> upcomingDeadlines(String teacherId) =>
      _delay(
        // Bajarilgan tayyorgarlik va topshirilgan hisobot ro'yxatdan chiqadi.
        // Demo muddatlar Madinaning darslariga tegishli.
        () => Result.ok([
          if (teacherId == _store.madina.id)
            for (final d in _store.deadlines)
              if (!_store.lessonWork.deadlineDone(d.id)) d,
        ]),
      );
}

final class DemoDashboardRepository implements DashboardRepository {
  DemoDashboardRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<AdminDashboard>> dashboard({String? branchId}) =>
      _delay(() => Result.ok(_store.dashboard(branchId: branchId)));
}

final class DemoSubstitutionRepository implements SubstitutionRepository {
  DemoSubstitutionRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<List<SubstituteCandidate>>> candidatesFor(String lessonId) =>
      _delay(() => Result.ok(_store.substituteCandidates));

  @override
  Future<Result<void>> sendOffer({
    required String lessonId,
    required String teacherId,
  }) => _delay(() {
    _store.offers[lessonId] = teacherId;
    return const Result.ok(null);
  });
}

final class DemoTeacherRepository implements TeacherRepository {
  DemoTeacherRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<List<TeacherSummary>>> teachers() =>
      _delay(() => Result.ok(List.unmodifiable(_store.teachers.teachers)));

  @override
  Future<Result<TeacherProfile>> profile(String teacherId) => _delay(() {
    final p = _store.teachers.profile(teacherId);
    return p == null ? const Result.err(NotFoundFailure()) : Result.ok(p);
  });

  @override
  Future<Result<List<String>>> directions() =>
      _delay(() => const Result.ok(DemoTeachers.directions));

  @override
  Future<Result<TeacherSummary>> addCandidate(
    NewCandidate candidate, {
    required AppUser by,
  }) => _delay(() => _store.teachers.addCandidate(candidate, by));

  @override
  Future<Result<TeacherSummary>> updateProfile(
    String teacherId,
    ProfileChanges changes, {
    double? requestedLimitHours,
    required AppUser by,
  }) => _delay(
    () => _store.teachers.updateProfile(
      teacherId,
      changes,
      requestedLimitHours,
      by,
    ),
  );
}

final class DemoTeacherRecordsRepository implements TeacherRecordsRepository {
  DemoTeacherRecordsRepository(this._store);
  final DemoStore _store;

  DemoTeachers get _t => _store.teachers;

  Future<Result<T>> _found<T>(T? Function() body) => _delay(() {
    final v = body();
    return v == null ? Result<T>.err(const NotFoundFailure()) : Result.ok(v);
  });

  @override
  Future<Result<WorkloadBreakdown>> workload(String teacherId) =>
      _found(() => _t.workload(teacherId));

  @override
  Future<Result<KpiReport>> kpi(String teacherId) =>
      _found(() => _t.kpi(teacherId));

  @override
  Future<Result<List<LessonEvaluation>>> evaluations(String teacherId) =>
      _delay(() => Result.ok(_t.evaluations(teacherId)));

  @override
  Future<Result<DevelopmentPlan>> developmentPlan(String teacherId) =>
      _found(() => _t.developmentPlan(teacherId));

  @override
  Future<Result<List<LevelMilestone>>> levelHistory(String teacherId) =>
      _delay(() => Result.ok(_t.levelHistory(teacherId)));

  @override
  Future<Result<List<ActivityRecord>>> activity(
    String teacherId, {
    required DateTime since,
  }) => _delay(
    () => Result.ok(
      _t.activity(teacherId).where((a) => !a.at.isBefore(since)).toList(),
    ),
  );
}

Future<Result<T>> _foundOr<T>(T? Function() body) => _delay(() {
  final v = body();
  return v == null ? Result<T>.err(const NotFoundFailure()) : Result.ok(v);
});

final class DemoOnboardingRepository implements OnboardingRepository {
  DemoOnboardingRepository(this._store);
  final DemoStore _store;

  DemoOnboarding get _o => _store.onboarding;

  @override
  Future<Result<ProgramSet>> program() => _delay(() => Result.ok(_o.program));

  @override
  Future<Result<ProgramSet>> saveDraft(
    OnboardingProgram draft, {
    required AppUser by,
  }) => _delay(() => Result.ok(_o.saveDraft(draft, by)));

  @override
  Future<Result<ProgramSet>> publishDraft({required AppUser by}) =>
      _delay(() => Result.ok(_o.publish(by)));

  @override
  Future<Result<List<CandidateOnboarding>>> candidates() =>
      _delay(() => Result.ok(_o.candidates()));

  @override
  Future<Result<CandidateOnboarding>> candidate(String id) =>
      _foundOr(() => _o.candidate(id));

  @override
  Future<Result<List<int>>> recentDurations() =>
      _delay(() => Result.ok(_o.recentDurations));

  @override
  Future<Result<CandidateOnboarding>> changeMentor(
    String id,
    String mentorId, {
    required AppUser by,
  }) => _delay(() => _o.changeMentor(id, mentorId, by));

  @override
  Future<Result<CandidateOnboarding>> decide(
    String id,
    OnboardingDecision decision, {
    required AppUser by,
  }) => _delay(() => _o.decide(id, decision, by));
}

final class DemoOnboardingReviewRepository
    implements OnboardingReviewRepository {
  DemoOnboardingReviewRepository(this._store);
  final DemoStore _store;

  DemoOnboarding get _o => _store.onboarding;

  @override
  Future<Result<List<VideoProgress>>> videos(String id) =>
      _foundOr(() => _o.videos(id));

  @override
  Future<Result<TestReport>> test(String id) => _foundOr(() => _o.test(id));

  @override
  Future<Result<PracticalTask>> practical(String id) =>
      _foundOr(() => _o.practical(id));

  @override
  Future<Result<DemoLesson>> demoLesson(String id) =>
      _foundOr(() => _o.demoLesson(id));

  @override
  Future<Result<PracticalTask>> reviewPractical(
    String id,
    PracticalReview review, {
    required AppUser by,
  }) => _delay(() => _o.reviewPractical(id, review, by));

  @override
  Future<Result<DemoLesson>> submitDemoEvaluation(
    String id,
    DemoEvaluation evaluation, {
    required AppUser by,
  }) => _delay(() => _o.submitDemo(id, evaluation, by));

  @override
  Future<Result<DemoLesson>> rescheduleDemo(
    String id,
    DateTime at, {
    required AppUser by,
  }) => _delay(() => _o.rescheduleDemo(id, at, by));
}
