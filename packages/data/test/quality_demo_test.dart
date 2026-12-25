import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

AppUser _staff(String id, String first, String last, UserRole role) => AppUser(
  id: id,
  firstName: first,
  lastName: last,
  phone: PhoneNumber.parse('900000000').valueOrNull!,
  role: role,
);

void main() {
  // Chorshanba.
  final now = DateTime(2026, 12, 23, 11, 50);
  final clock = FixedClock(now);
  late DemoBackend backend;

  final sardor = _staff('u_sardor', 'Sardor', 'Umarov', UserRole.manager);
  final nilufar = _staff('u_nilufar', 'Nilufar', 'Saidova', UserRole.methodist);
  final shahnoza = _staff(
    'u_shahnoza',
    'Shahnoza',
    'Yusupova',
    UserRole.academicLead,
  );

  setUp(() => backend = DemoBackend(clock: clock));

  Future<List<String>> activityTitles(String id) async =>
      (await backend.teacherRecords.activity(
        id,
        since: now.subtract(const Duration(days: 1)),
      )).valueOrNull!.map((a) => a.title).toList();

  group('Vazifalar, admin (demo)', () {
    test("ko'rsatkichlar dashboard bilan bir xil", () async {
      final o = (await GetTaskOverview(
        backend.quality.taskAdmin,
        clock,
      )()).valueOrNull!;
      expect(o.count(AdminTaskTab.overdue), 6);
      expect(o.overdueOverDay(), 4);
      expect(o.pending(), 18);
      expect(o.dueToday(), 7);
      expect(o.count(AdminTaskTab.inReview), 4);
      expect(o.of(AdminTaskTab.all).first.task.id, 't_x1');
      // Filial filtri: 2-filial ustozlari.
      final b2 = o.of(AdminTaskTab.all, const AdminTaskFilter(branchId: 'b2'));
      expect(b2.every((r) => r.branchId == 'b2'), isTrue);
    });

    test("yaratilgan vazifa ustoz ilovasida ko'rinadi", () async {
      final created = (await CreateTasks(backend.quality.taskAdmin, clock)(
        NewTask(
          title: 'Yangi yil uchun dars rejasi',
          description: 'Yanvar oyi rejasi.',
          requirements: const ['Har bir guruh uchun', ''],
          assigneeIds: const ['u_madina', 'u_rustam'],
          deadline: now.add(const Duration(days: 2)),
          priority: TaskPriority.high,
        ),
        by: nilufar,
      )).valueOrNull!;
      expect(created, hasLength(2));

      final mine = (await backend.tasks.tasksForTeacher('u_madina'))
          .valueOrNull!;
      final t = mine.firstWhere(
        (t) => t.title == 'Yangi yil uchun dars rejasi',
      );
      final d = (await backend.tasks.task(t.id)).valueOrNull!;
      expect(d.assignedByName, 'Nilufar Saidova');
      expect(d.requirements, ['Har bir guruh uchun']);
      expect(d.history.single.kind, TaskEventKind.assigned);
      expect(
        await activityTitles('u_rustam'),
        contains('Yangi vazifa berildi'),
      );
      final n = (await backend.notifications.notificationsFor('u_madina'))
          .valueOrNull!;
      expect(n.first.title, 'Yangi vazifa');
    });

    test('tasdiqlash va qaytarish tarixga yoziladi; takror rad', () async {
      final review = ReviewTask(backend.quality.taskAdmin, clock);
      final t = (await backend.tasks.task('t_review')).valueOrNull!.task;
      final ok = (await review.approve(
        t,
        by: nilufar,
        comment: 'Rahmat',
      )).valueOrNull!;
      expect(ok.task.status, TaskStatus.approved);
      expect(ok.history.last.kind, TaskEventKind.approved);
      expect(ok.history.last.byName, 'Nilufar Saidova');
      expect(
        (await review.approve(ok.task, by: nilufar)).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );

      final x10 = (await backend.tasks.task('t_x10')).valueOrNull!.task;
      final back = (await review.returnForRework(
        x10,
        by: sardor,
        comment: "Uy vazifalariga javob namunalarini qo'shing.",
      )).valueOrNull!;
      expect(back.task.status, TaskStatus.rework);
      expect(back.lastReturn?.comment, contains('javob namunalarini'));
      expect(
        await activityTitles('u_rustam'),
        contains('Vazifasi qayta ishlashga qaytarildi'),
      );
    });

    test("muddat uzaytirilsa vazifa muddati o'tgan emas", () async {
      final t = (await backend.tasks.task('t_overdue')).valueOrNull!.task;
      expect(t.effectiveStatus(now), TaskStatus.overdue);
      final d = (await ExtendTaskDeadline(backend.quality.taskAdmin, clock)(
        t,
        by: sardor,
        deadline: now.add(const Duration(days: 2)),
        reason: "Guruh ma'lumotlari kechikdi",
      )).valueOrNull!;
      expect(d.task.effectiveStatus(now), TaskStatus.inProgress);
    });
  });

  group('Sifat nazorati (demo)', () {
    Future<ObservationBoard> board() async => (await GetObservationBoard(
      backend.quality.observations,
      clock,
    )()).valueOrNull!;

    test('navbat: 3 ta dars baho kutmoqda, eng eskisi 2 kun', () async {
      final b = await board();
      expect(b.awaiting().map((o) => o.id), ['o_q1', 'o_q2', 'o_q3']);
      expect(b.queue(), hasLength(4));
      expect(b.oldestWaitingDays(), 2);
      expect(b.openAppeals(), 1);
      final r = b.results().firstWhere((o) => o.id == 'e1');
      expect(r.score, 86);
      expect(observationScore(r.marks), 86);
    });

    test("baholash: natija ustoz profiliga tushadi", () async {
      final o = (await board()).awaiting().first;
      final marks = {for (final c in ObservationCriterion.values) c: 4};
      final res = (await EvaluateLesson(backend.quality.observations, clock)(
        o,
        marks: marks,
        comment: 'Dars tuzilishi aniq, guruh bilan ishlashni kuchaytiring.',
        by: nilufar,
      )).valueOrNull!;
      expect(res.status, ObservationStatus.newResult);
      expect(res.score, 80);
      final evals = (await backend.teacherRecords.evaluations(o.teacherId))
          .valueOrNull!;
      expect(evals.any((e) => e.id == o.id && e.score == 80), isTrue);
      expect((await board()).awaiting(), hasLength(2));
    });

    test(
      "Rustam e'tirozi: baholovchi rad, akademik rahbar ballni o'zgartiradi",
      () async {
        final appeal = (await board()).appeals().first;
        expect(appeal.teacherId, 'u_rustam');
        expect(appeal.groupCode, 'PE-08');
        final resolve = ResolveEvaluationAppeal(backend.quality.observations);
        const comment =
            "Amaliy qism ko'rilmagani tasdiqlandi, ball qayta ko'rildi.";
        expect(
          (await resolve(
            appeal,
            decision: AppealDecision.upheld,
            comment: comment,
            by: nilufar,
          )).failureOrNull,
          const RuleFailure(QualityRule.ownEvaluation),
        );
        final done = (await resolve(
          appeal,
          decision: AppealDecision.revised,
          newScore: appeal.score! + 4,
          comment: comment,
          by: shahnoza,
        )).valueOrNull!;
        expect(done.status, ObservationStatus.finalized);
        expect(done.appeal!.previousScore, appeal.score);
        final evals = (await backend.teacherRecords.evaluations('u_rustam'))
            .valueOrNull!;
        final e = evals.firstWhere((e) => e.id == appeal.id);
        expect(e.status, EvaluationStatus.finalized);
        expect(e.score, appeal.score! + 4);
        expect((await board()).openAppeals(), 0);
      },
    );

    test('kuzatuv belgilash navbatga qo\'shadi', () async {
      final opts = (await backend.quality.observations.options()).valueOrNull!;
      final t = opts.teachers.firstWhere((t) => t.id == 'u_madina');
      final o = (await ScheduleObservation(backend.quality.observations, clock)(
        NewObservation(
          teacher: t,
          groupCode: 'PE-11',
          evaluator: opts.evaluators.first,
          scheduledAt: now.add(const Duration(days: 2)),
        ),
        by: sardor,
      )).valueOrNull!;
      expect(o.lessonNumber, 13);
      expect((await board()).queue().last.id, o.id);
    });
  });

  group('KPI (demo)', () {
    test('oy natijalari: Madina 85,9, Jasur — kam ma\'lumot', () async {
      final o = (await GetKpiOverview(backend.quality.kpi)()).valueOrNull!;
      expect(o.months, hasLength(6));
      expect(o.selected.month, DateTime(2026, 11));
      final madina = o.selected.rows.firstWhere(
        (r) => r.teacherId == 'u_madina',
      );
      expect(madina.total, 85.9);
      expect(madina.delta, 2.8);
      expect(KpiWeights.standard.total(madina.scores), 85.9);
      final jasur = o.selected.rows.firstWhere((r) => r.teacherId == 'u_jasur');
      expect(jasur.band, KpiBand.insufficient);
      expect(o.selected.rows.last.total, isNull);
      // Oldingi oy: ballar oy natijasiga mos.
      final prev = (await GetKpiOverview(backend.quality.kpi)(
        month: DateTime(2026, 10),
      )).valueOrNull!;
      final m10 = prev.selected.rows.firstWhere(
        (r) => r.teacherId == 'u_madina',
      );
      expect(m10.total, 83.1);
    });

    test(
      'vaznlar: taklif kutmoqda → rahbar tasdiqlaydi → yangi taklif',
      () async {
        final repo = backend.quality.kpi;
        final s = (await repo.settings()).valueOrNull!;
        expect(s.pending?.weights.of(KpiComponent.development), 15);
        expect(s.nextMonth, DateTime(2027));
        final approved = (await DecideKpiWeights(repo)(
          s.pending!,
          approve: true,
          by: shahnoza,
        )).valueOrNull!;
        expect(approved.status, KpiProposalStatus.approved);
        final after = (await repo.settings()).valueOrNull!;
        expect(after.pending, isNull);
        expect(after.upcoming?.id, approved.id);
        expect(
          (await ProposeKpiWeights(repo)(
            approved.weights,
            by: sardor,
          )).failureOrNull,
          const RuleFailure(QualityRule.weightsUnchanged),
        );
        final again = await ProposeKpiWeights(repo)(
          KpiWeights.standard,
          note: 'Avvalgi vaznlarga qaytamiz',
          by: sardor,
        );
        expect(again.valueOrNull?.status, KpiProposalStatus.pending);
      },
    );

    test("e'tiroz qabul qilinsa KPI qayta hisoblanadi", () async {
      final repo = backend.quality.kpi;
      final a = (await GetKpiAppeals(repo)()).valueOrNull!.first;
      expect(a.teacherName, 'Rustam Qodirov');
      expect(a.isOpen, isTrue);
      final before = (await GetKpiOverview(repo)()).valueOrNull!.selected.rows
          .firstWhere((r) => r.teacherId == 'u_rustam');
      expect(before.openAppeals, 1);
      final done = (await ResolveKpiAppeal(repo)(
        a,
        accept: true,
        newScore: 93.1,
        comment: "Texnik bo'lim tasdig'i bor, kechikish hisoblanmaydi.",
        by: shahnoza,
      )).valueOrNull!;
      expect(done.status, KpiAppealStatus.accepted);
      final row = (await GetKpiOverview(repo)()).valueOrNull!.selected.rows
          .firstWhere((r) => r.teacherId == 'u_rustam');
      expect(row.total, closeTo(before.total! + 2, 0.05));
      expect(row.openAppeals, 0);
    });
  });
}
