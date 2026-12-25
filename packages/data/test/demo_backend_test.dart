import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime(2026, 12, 23, 11, 50);
  late DemoBackend backend;

  setUp(() => backend = DemoBackend(clock: FixedClock(now)));

  final madina = PhoneNumber.parse('901234567').valueOrNull!;

  test("ro'yxatda yo'q raqamga kod yuborilmaydi", () async {
    final r = await RequestLoginCode(
      backend.auth,
      audience: AppAudience.teacherApp,
    )('991112233');
    expect(
      r.failureOrNull,
      const LoginCodeFailure(LoginCodeProblem.accountNotFound),
    );
  });

  test("ustoz raqamiga admin panel kodi yuborilmaydi", () async {
    final r = await RequestLoginCode(
      backend.auth,
      audience: AppAudience.adminPanel,
    )('901234567');
    expect(r.failureOrNull, const PermissionDeniedFailure());
  });

  test("60 soniya ichida qayta so'rov — o'sha kod sahifasi qaytadi", () async {
    final request = RequestLoginCode(
      backend.auth,
      audience: AppAudience.teacherApp,
    );
    final first = await request('901234567');
    final again = await request('901234567');
    expect(again.valueOrNull, first.valueOrNull);
    expect(again.valueOrNull?.resendAt, now.add(const Duration(seconds: 60)));
  });

  test("noto'g'ri kod: urinishlar sanaladi, 5-dan keyin bloklanadi", () async {
    await RequestLoginCode(backend.auth, audience: AppAudience.teacherApp)(
      '901234567',
    );
    final verify = VerifyLoginCode(
      backend.auth,
      audience: AppAudience.teacherApp,
    );
    final first = await verify(phone: madina, code: '000000');
    expect(
      first.failureOrNull,
      const LoginCodeFailure(LoginCodeProblem.invalidCode, attemptsLeft: 4),
    );
    for (var i = 0; i < 3; i++) {
      await verify(phone: madina, code: '000000');
    }
    final fifth = await verify(phone: madina, code: '000000');
    expect(
      fifth.failureOrNull,
      const LoginCodeFailure(LoginCodeProblem.tooManyAttempts),
    );
    final correctTooLate = await verify(
      phone: madina,
      code: DemoStore.loginCode,
    );
    expect(correctTooLate.isOk, isFalse);
    expect(backend.auth.currentUser, isNull);
  });

  test('ustoz kiradi va Bosh sahifa dizayndagidek yig\'iladi', () async {
    await RequestLoginCode(backend.auth, audience: AppAudience.teacherApp)(
      '+998 90 123 45 67',
    );
    final user = (await VerifyLoginCode(
      backend.auth,
      audience: AppAudience.teacherApp,
    )(phone: madina, code: DemoStore.loginCode)).valueOrNull!;
    expect(user.fullName, 'Madina Karimova');

    final home = (await GetTeacherHome(
      lessons: backend.lessons,
      tasks: backend.tasks,
      performance: backend.performance,
      notifications: backend.notifications,
      announcements: backend.announcements,
      clock: FixedClock(now),
    )(user)).valueOrNull!;

    expect(home.nextLesson?.groupCode, 'PE-11');
    expect(
      home.nextLesson?.startsAt.difference(now),
      const Duration(hours: 2, minutes: 10),
    );
    expect(home.pendingReport?.groupCode, 'SIP-24');
    expect(home.todayLessons.map((l) => l.groupCode), [
      'SIP-24',
      'PE-11',
      'AIF-07',
    ]);
    // Muddati o'tgan vazifa birinchi.
    expect(home.openTasks.map((t) => t.title), [
      'SIP-24 oraliq hisoboti',
      'Haftalik bilim testi',
    ]);
    expect(home.unreadNotifications, 3);
    expect(home.weekly.completion, closeTo(11 / 15, 1e-9));
  });

  test("o'qilgan bildirishnoma sanoqdan chiqadi", () async {
    await backend.notifications.markRead('u_madina', 'n1');
    final list = (await backend.notifications.notificationsFor('u_madina'))
        .valueOrNull!;
    expect(list.where((n) => !n.isRead).length, 2);
  });

  test("admin paneli: yangi filial bo'sh, asosiysi to'liq", () async {
    final get = GetAdminDashboard(backend.dashboard, FixedClock(now));
    expect((await get(branchId: 'b3')).valueOrNull!.isEmpty, isTrue);
    final d = (await get()).valueOrNull!;
    expect(d.metrics.lessonsToday, d.todayLessons.length);
    expect(d.workloads.first.teacherName, 'Rustam Qodirov');
    expect(d.urgentAlerts.single.lesson.groupCode, 'SIP-21');
    final candidates = (await GetSubstituteCandidates(backend.substitutions)(
      d.urgentAlerts.single.lesson,
    )).valueOrNull!;
    expect(candidates.first.teacherName, 'Nilufar Saidova');
    expect(candidates.last.isEligible, isFalse);
  });

  group('Ustozlar (demo)', () {
    final manager = AppUser(
      id: 'u_sardor',
      firstName: 'Sardor',
      lastName: 'Umarov',
      phone: PhoneNumber.parse('907654321').valueOrNull!,
      role: UserRole.manager,
    );

    test(
      "dizayndagi sonlar: 20 ustoz, 16 faol, 9 ta faol o'qituvchi (mentorlar ham o'qituvchi etapida)",
      () async {
        final all = (await backend.teachers.teachers()).valueOrNull!;
        expect(all, hasLength(20));
        expect(countByStatus(all), {
          TeacherStatus.active: 16,
          TeacherStatus.onboarding: 3,
          TeacherStatus.inactive: 1,
        });
        expect(
          TeacherFilter(
            statuses: {TeacherStatus.active},
            levels: {TeacherLevel.teacher},
          ).apply(all),
          hasLength(9),
        );
      },
    );

    test("Madina: KPI 85,9 va daraja yo'li", () async {
      final kpi = (await backend.teacherRecords.kpi('u_madina')).valueOrNull!;
      expect(kpi.total, 85.9);
      expect(kpi.latest!.month, DateTime(2026, 11));
      final profile = (await backend.teachers.profile('u_madina')).valueOrNull!;
      final path = (await GetLevelPath(backend.teacherRecords)(profile))
          .valueOrNull!;
      expect(path[3].application?.requirementsMet, 7);
    });

    test("nomzodda yuklama yo'q — NotFound", () async {
      expect(
        (await backend.teacherRecords.workload('u_bekzod')).failureOrNull,
        const NotFoundFailure(),
      );
    });

    test("nomzod qo'shish: takroriy raqam rad, yangisi ro'yxatda", () async {
      final add = AddCandidate(backend.teachers, FixedClock(now));
      CandidateDraft draft(String phone) => CandidateDraft(
        firstName: 'Sevara',
        lastName: 'Qodirova',
        phone: phone,
        branchId: 'b1',
        direction: 'AI asoslari',
        startDate: now,
      );
      expect(
        (await add(draft('901234567'), by: manager)).failureOrNull,
        const AlreadyExistsFailure('phone', 'u_madina'),
      );
      final created = (await add(draft('909998877'), by: manager)).valueOrNull!;
      expect(created.status, TeacherStatus.onboarding);
      expect(
        (await backend.teachers.teachers()).valueOrNull!.last.id,
        created.id,
      );
    });

    test("tahrir faoliyat tarixiga muallif bilan yoziladi", () async {
      final madinaT = (await backend.teachers.profile('u_madina'))
          .valueOrNull!
          .summary;
      await UpdateTeacherProfile(backend.teachers)(
        madinaT,
        ProfileChanges.of(madinaT)
            .copyWith(branchId: 'b2', weeklyLimitHours: 44),
        by: manager,
      );
      final p = (await backend.teachers.profile('u_madina')).valueOrNull!;
      expect(p.summary.branchId, 'b2');
      expect(p.summary.weeklyLimitHours, 40);
      expect(p.pendingLimitHours, 44);
      final log = (await GetTeacherActivity(
        backend.teacherRecords,
        FixedClock(now),
      )('u_madina', ActivityPeriod.week)).valueOrNull!;
      expect(log.first.title, 'Profil tahrirlandi');
      expect(log.first.details, contains('Sardor Umarov: filial'));
    });
  });

  group('Onbording (demo)', () {
    AppUser user(UserRole role, String first, String last) => AppUser(
      id: 'u_${first.toLowerCase()}',
      firstName: first,
      lastName: last,
      phone: PhoneNumber.parse('909990011').valueOrNull!,
      role: role,
    );
    final methodist = user(UserRole.methodist, 'Nilufar', 'Saidova');
    final lead = user(UserRole.academicLead, 'Shahnoza', 'Yusupova');

    test(
      '3 nomzod: Bekzod 6-kun testda, Sevara va Zarina tekshiruvda',
      () async {
        final o = (await GetOnboardingOverview(
          backend.onboarding,
        )()).valueOrNull!;
        expect(o.program.version.toString(), '1.2');
        expect(
          [for (final c in o.candidates) c.candidate.firstName],
          ['Bekzod', 'Zarina', 'Sevara'],
        );
        final bekzod = o.candidates.first;
        expect(bekzod.dayOf(now), 6);
        expect(bekzod.approvedCount, 5);
        expect(bekzod.current!.stage.title, 'Bilim testi');
        expect(bekzod.statusAt(now), CandidateStatus.inProgress);
        expect(o.awaitingReview, hasLength(2));
        expect(o.averageDays, 13);
        final draft = (await backend.onboarding.program()).valueOrNull!.draft;
        expect(draft!.version.toString(), '1.3');
      },
    );

    test(
      'Sevara: qayta ishlash → bosqich "Qayta ishlash", muddat yangi',
      () async {
        final r =
            await ReviewPracticalTask(
              backend.onboarding,
              backend.onboardingReview,
              FixedClock(now),
            )(
              'u_sevara',
              scores: const {'structure': 2, 'practice': 3, 'rubric': 4},
              outcome: ReviewOutcome.rework,
              comment: "Amaliy mashg'ulotga kamida 50 daqiqa ajrating",
              newDeadline: now.add(const Duration(days: 3)),
              by: methodist,
            );
        expect(r.valueOrNull!.latest!.review!.score, 57);
        final c = (await backend.onboarding.candidate('u_sevara')).valueOrNull!;
        expect(c.current!.status, StageStatus.rework);
        expect(c.statusAt(now), CandidateStatus.rework);
      },
    );

    test(
      'Zarina: demo 78 → rahbar tasdiqlaydi → Faol, Assistent',
      () async {
        final demo =
            await SubmitDemoEvaluation(
              backend.onboarding,
              backend.onboardingReview,
            )(
              'u_zarina',
              const DemoEvaluation(
                scores: {
                  'explain': 5,
                  'structure': 4,
                  'group': 3,
                  'practice': 4,
                  'time': 3,
                },
                conclusion: 'Mavzuni aniq tushuntiradi. Mentor kuzatuvi kerak.',
                recommendation: DemoRecommendation.approve,
              ),
              by: methodist,
            );
        expect(demo.valueOrNull!.score, 78);

        var c = (await backend.onboarding.candidate('u_zarina')).valueOrNull!;
        expect(c.statusAt(now), CandidateStatus.awaitingDecision);
        final evidence = (await GetDecisionEvidence(backend.onboardingReview)(
          c,
        )).valueOrNull!;
        expect(evidence.readyForApproval, isTrue);
        expect(evidence.approvedTask!.review!.score, 85);

        final r = await DecideOnboarding(backend.onboarding, FixedClock(now))(
          c,
          OnboardingDecisionKind.approve,
          position: FirstPosition.juniorMentorAssistant,
          mentorId: 'u_dilnoza',
          mentorName: 'Dilnoza Rahimova',
          comment: 'Birinchi oy mentor kuzatuvida ishlaydi',
          by: lead,
        );
        c = r.valueOrNull!;
        expect(c.statusAt(now), CandidateStatus.approved);
        expect(c.candidate.status, TeacherStatus.active);
        expect(c.candidate.level, TeacherLevel.assistant);
        expect(c.mentorName, 'Dilnoza Rahimova');

        final list = (await backend.onboarding.candidates()).valueOrNull!;
        expect(list.map((c) => c.id), isNot(contains('u_zarina')));
        final activity = (await backend.teacherRecords.activity(
          'u_zarina',
          since: now.subtract(const Duration(days: 1)),
        )).valueOrNull!;
        expect(activity.map((a) => a.title), contains('Onbording yakunlandi'));
      },
    );

    test("yangi nomzod 1-bosqichdan, joriy versiyada boshlaydi", () async {
      final added = await AddCandidate(backend.teachers, FixedClock(now))(
        CandidateDraft(
          firstName: 'Sevara',
          lastName: 'Qodirova',
          phone: '90 222 33 44',
          branchId: 'b1',
          direction: 'AI asoslari',
          startDate: now,
        ),
        by: user(UserRole.manager, 'Sardor', 'Umarov'),
      );
      final id = added.valueOrNull!.id;
      final c = (await backend.onboarding.candidate(id)).valueOrNull!;
      expect(c.currentOrder, 1);
      expect(c.current!.status, StageStatus.open);
      expect(c.programVersion.toString(), '1.2');
      expect(c.dayOf(now), 1);
    });
  });

  group('Vazifalar (demo)', () {
    final clock = FixedClock(now);
    late AppUser user;

    setUp(() async {
      await backend.auth.requestLoginCode(
        phone: madina,
        audience: AppAudience.teacherApp,
      );
      user = (await backend.auth.verifyLoginCode(
        phone: madina,
        code: DemoStore.loginCode,
        audience: AppAudience.teacherApp,
      )).valueOrNull!;
    });

    test("bo'limlar: muddati o'tgani birinchi", () async {
      final board = (await GetTaskBoard(backend.tasks, clock)('u_madina'))
          .valueOrNull!;
      expect(board.active.map((t) => t.id), [
        't_overdue',
        't_test',
        't_rework',
        't_video',
      ]);
      expect(board.inReview.map((t) => t.id), ['t_review']);
      expect(board.done.map((t) => t.id), ['t_old', 't_offer']);
      expect(board.overdueCount, 1);
    });

    test(
      'boshlash → faylsiz topshirish rad → topshirish → takror rad',
      () async {
        final start = StartTask(backend.tasks, clock);
        final submit = SubmitTask(backend.tasks, clock);
        var d = (await GetTaskDetail(backend.tasks)('t_test')).valueOrNull!;
        expect(d.task.status, TaskStatus.newTask);

        d = (await start(d.task, by: user)).valueOrNull!;
        expect(d.task.status, TaskStatus.inProgress);
        expect(d.history.last.kind, TaskEventKind.started);

        final empty = await submit(d.task, by: user, files: [], comment: '');
        expect(
          empty.failureOrNull,
          const InvalidFormFailure({
            SubmitTask.filesField: ValidationReason.empty,
          }),
        );

        const file = TaskFile('test_natija.pdf', 120);
        d = (await submit(
          d.task,
          by: user,
          files: [file],
          comment: '',
        )).valueOrNull!;
        expect(d.task.status, TaskStatus.inReview);
        expect(d.lastSubmission?.files, [file]);
        expect(d.lastSubmission?.comment, isNull);

        // Ikkinchi bosish yangi topshiriq yaratmaydi.
        final again = await backend.tasks.submit(
          't_test',
          by: user,
          files: [file],
        );
        expect(again.failureOrNull, isA<InvalidTransitionFailure>());
        final after = (await backend.tasks.task('t_test')).valueOrNull!;
        expect(after.submissionCount, 1);
      },
    );

    test("qayta ishlash: nima tuzatilgani izohda yoziladi", () async {
      final submit = SubmitTask(backend.tasks, clock);
      final d = (await backend.tasks.task('t_rework')).valueOrNull!;
      expect(d.lastReturn?.byName, 'Nilufar Saidova');
      expect(d.submissionCount, 1);

      const files = [TaskFile('PE-11_uy_vazifa_v2.docx', 70)];
      final noComment = await submit(
        d.task,
        by: user,
        files: files,
        comment: ' ',
      );
      expect(
        noComment.failureOrNull,
        const InvalidFormFailure({
          SubmitTask.commentField: ValidationReason.empty,
        }),
      );
      final short = await submit(d.task, by: user, files: files, comment: 'ok');
      expect(
        short.failureOrNull,
        const InvalidFormFailure({
          SubmitTask.commentField: ValidationReason.tooShort,
        }),
      );
      final ok = (await submit(
        d.task,
        by: user,
        files: files,
        comment: "3- va 5-topshiriqlarga namunalar qo'shildi.",
      )).valueOrNull!;
      expect(ok.task.status, TaskStatus.inReview);
      expect(ok.submissionCount, 2);
    });
  });

  group('Jadval (demo)', () {
    final clock = FixedClock(now); // chorshanba, 23.12.2026

    test('joriy hafta: dushanbadan, yakshanba bo\'sh', () async {
      final week = (await GetTeacherWeek(backend.lessons, clock)('u_madina'))
          .valueOrNull!;
      expect(week.start, DateTime(2026, 12, 21));
      expect(week.days, hasLength(7));
      expect(week.indexOf(now), 2);
      expect(week.days.map((d) => d.lessons.length), [2, 0, 3, 0, 2, 1, 0]);
      expect(week.lessonCount, 8);
      expect(week.hours, 12);
      expect(week.pendingReports, 1);

      final pe11 = [
        for (final d in week.days)
          ...d.lessons.where((l) => l.groupCode == 'PE-11'),
      ];
      expect(pe11.map((l) => l.lessonNumber), [11, 12, 13]);
      expect(pe11.first.status, LessonStatus.finished);
      expect(pe11.last.status, LessonStatus.planned);
    });

    test('tunda ham kechagi hisobotsiz dars haftada qoladi', () async {
      final night = DateTime(2026, 12, 24, 2, 50);
      final b = DemoBackend(clock: FixedClock(night));
      final week = (await GetTeacherWeek(b.lessons, FixedClock(night))(
        'u_madina',
      )).valueOrNull!;
      final sip = week.days
          .expand((d) => d.lessons)
          .where((l) => l.status == LessonStatus.awaitingReport)
          .single;
      expect(sip.groupCode, 'SIP-24');
      expect(sip.startsAt.day, 23);
      expect(week.pendingReports, 1);
    });

    test("o'tgan hafta: bekor qilingan dars yuklamaga kirmaydi", () async {
      final week = (await GetTeacherWeek(backend.lessons, clock)(
        'u_madina',
        offset: -1,
      )).valueOrNull!;
      expect(week.start, DateTime(2026, 12, 14));
      expect(week.containsToday, isFalse);
      final all = week.days.expand((d) => d.lessons).toList();
      final cancelled = all.where((l) => l.status == LessonStatus.cancelled);
      expect(cancelled.map((l) => l.groupCode), ['AIF-07']);
      expect(week.lessonCount, all.length - 1);
      expect(
        all.every(
          (l) =>
              l.status == LessonStatus.finished ||
              l.status == LessonStatus.cancelled,
        ),
        isTrue,
      );
    });
  });
}
