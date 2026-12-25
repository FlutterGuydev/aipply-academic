import 'package:domain/domain.dart';
import 'package:test/test.dart';

AppUser _user(UserRole role, String id) => AppUser(
  id: id,
  firstName: 'A',
  lastName: 'B',
  phone: PhoneNumber.parse('901234567').valueOrNull!,
  role: role,
);

/// O'zgartiruvchi chaqiruvlarni sanaydi.
mixin _Calls {
  final calls = <String>[];
}

final class _Evaluations with _Calls implements MyEvaluationsRepository {
  _Evaluations(this.list);
  List<Observation> list;

  @override
  Future<Result<List<Observation>>> evaluationsOf(String teacherId) async =>
      Result.ok(list);

  @override
  dynamic noSuchMethod(Invocation i) {
    calls.add(i.memberName.toString());
    return Future.value(Result.ok(list.first));
  }
}

final class _Plans with _Calls implements DevelopmentRepository {
  _Plans(this.p);
  PlanOverview p;

  @override
  Future<Result<PlanOverview>> plan(String teacherId) async =>
      teacherId == p.teacherId
      ? Result.ok(p)
      : const Result.err(NotFoundFailure());

  @override
  dynamic noSuchMethod(Invocation i) {
    calls.add(i.memberName.toString());
    return Future.value(Result.ok(p));
  }
}

final class _Evidence with _Calls implements GoalEvidenceRepository {
  _Evidence(this.p);
  final PlanOverview p;

  @override
  Future<Result<PlanOverview>> submitEvidence(
    String teacherId,
    String goalId,
    String note, {
    required AppUser by,
  }) async {
    calls.add('submit:$teacherId:$goalId:$note');
    return Result.ok(p);
  }
}

final class _Cases with _Calls implements DisciplineRepository {
  _Cases(this.list);
  List<DisciplineCase> list;

  @override
  Future<Result<List<DisciplineCase>>> cases() async => Result.ok(list);

  @override
  Future<Result<DisciplineCase>> caseById(String id) async =>
      Result.ok(list.firstWhere((c) => c.id == id));

  @override
  dynamic noSuchMethod(Invocation i) {
    calls.add(i.memberName.toString());
    return Future.value(Result.ok(list.first));
  }
}

void main() {
  // Chorshanba.
  final now = DateTime(2026, 12, 23, 11, 50);
  final clock = FixedClock(now);
  final madina = _user(UserRole.teacher, 'u_madina');
  final rustam = _user(UserRole.teacher, 'u_rustam');

  Observation obs(
    String id, {
    String teacherId = 'u_madina',
    ObservationStatus status = ObservationStatus.newResult,
    DateTime? published,
    DateTime? at,
  }) => Observation(
    id: id,
    teacherId: teacherId,
    teacherName: 'Madina Karimova',
    branchId: 'b1',
    groupCode: 'PE-11',
    lessonNumber: 11,
    scheduledAt: at ?? now.subtract(const Duration(days: 2)),
    evaluatorId: 'u_nilufar',
    evaluatorName: 'Nilufar Saidova',
    status: status,
    score: status == ObservationStatus.scheduled ? null : 86,
    publishedAt: status == ObservationStatus.scheduled
        ? null
        : published ?? now.subtract(const Duration(days: 1)),
  );

  group('Baholashlar (ustoz)', () {
    test("faqat o'z natijalari; javob kutayotgani tepada", () async {
      final repo = _Evaluations([
        obs(
          'old',
          status: ObservationStatus.finalized,
          at: now.subtract(const Duration(days: 1)),
        ),
        obs('new', at: now.subtract(const Duration(days: 9))),
        obs('queued', status: ObservationStatus.scheduled),
        obs('other', teacherId: 'u_rustam'),
      ]);
      final list = (await GetMyEvaluations(repo)(madina)).valueOrNull!;
      expect(list.map((o) => o.id), ['new', 'old']);
    });

    test("qabul qilish: faqat o'z va yangi natija", () async {
      final repo = _Evaluations([obs('e1')]);
      final accept = AcceptEvaluation(repo);
      expect(
        (await accept(obs('e1'), by: rustam)).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
      expect(
        (await accept(
          obs('e1', status: ObservationStatus.finalized),
          by: madina,
        )).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );
      expect(repo.calls, isEmpty);
      expect((await accept(obs('e1'), by: madina)).isOk, isTrue);
      expect(repo.calls, ['Symbol("accept")']);
    });

    test("e'tiroz: muddat, matn va egasi tekshiriladi", () async {
      final repo = _Evaluations([obs('e1')]);
      final appeal = AppealEvaluation(repo, clock);
      const reason =
          "Amaliy qism kuzatilmadi, guruh bilan ishlash bahosini qayta ko'ring.";

      expect(
        (await appeal(obs('e1'), reason, by: rustam)).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
      final late = obs(
        'e1',
        published: now.subtract(
          const Duration(days: evaluationAppealDays, minutes: 1),
        ),
      );
      expect(
        (await appeal(late, reason, by: madina)).failureOrNull,
        const RuleFailure(QualityRule.appealWindowClosed),
      );
      final short = await appeal(obs('e1'), 'Rozi emasman', by: madina);
      expect((short.failureOrNull! as InvalidFormFailure).fields, {
        AppealEvaluation.reasonField: ValidationReason.tooShort,
      });
      expect(repo.calls, isEmpty);

      expect((await appeal(obs('e1'), reason, by: madina)).isOk, isTrue);
      expect(repo.calls, ['Symbol("appeal")']);
    });

    test("e'tiroz muddati e'lon qilingandan $evaluationAppealDays kun", () {
      final o = obs('e1', published: DateTime(2026, 12, 21, 16));
      expect(o.appealDue, DateTime(2026, 12, 26, 16));
      expect(o.appealOpen(DateTime(2026, 12, 26, 16)), isTrue);
      expect(o.appealOpen(DateTime(2026, 12, 26, 16, 1)), isFalse);
    });
  });

  group('Reja (ustoz)', () {
    DevelopmentGoal goal(String id, GoalStatus s, [String? note]) =>
        DevelopmentGoal(
          id: id,
          title: 'Maqsad $id',
          evidence: 'Sertifikat',
          dueDate: DateTime(2026, 12, 28),
          status: s,
          evidenceNote: note,
        );
    final plan = PlanOverview(
      teacherId: 'u_madina',
      teacherName: 'Madina Karimova',
      initials: 'MK',
      branchId: 'b1',
      plan: DevelopmentPlan(
        year: 2026,
        quarter: 4,
        goals: [
          goal('g3', GoalStatus.inProgress),
          goal('g4', GoalStatus.notStarted),
          goal('g5', GoalStatus.inProgress, 'Sertifikat №1, 20.12.2026'),
          goal('g1', GoalStatus.approved, 'Hisobot'),
        ],
      ),
    );

    test("o'z maqsadini boshlaydi; boshqasini emas", () async {
      final repo = _Plans(plan);
      final start = StartOwnGoal(repo);
      expect(
        (await start('g4', by: rustam)).failureOrNull,
        isA<NotFoundFailure>(),
      );
      expect(
        (await start('g3', by: madina)).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );
      expect((await start('g4', by: madina)).isOk, isTrue);
      expect(repo.calls, ['Symbol("setGoalStatus")']);
    });

    test('dalil: bajarilmoqda, hali yuborilmagan, kamida 10 belgi', () async {
      final evidence = _Evidence(plan);
      final submit = SubmitGoalEvidence(_Plans(plan), evidence);

      expect(
        (await submit('g4', 'Sertifikat №2', by: madina)).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );
      expect(
        (await submit('g5', 'Sertifikat №2', by: madina)).failureOrNull,
        const RuleFailure(GrowthRule.evidenceAlreadySent),
      );
      expect(
        ((await submit('g3', 'Tayyor', by: madina)).failureOrNull!
                as InvalidFormFailure)
            .fields,
        {SubmitGoalEvidence.noteField: ValidationReason.tooShort},
      );
      expect(evidence.calls, isEmpty);
      expect(
        (await submit('g3', '  Sertifikat №112  ', by: madina)).isOk,
        isTrue,
      );
      expect(evidence.calls, ['submit:u_madina:g3:Sertifikat №112']);
      // Tasdiqlash huquqi ustozda yo'q.
      expect(madina.role.canApproveGoals, isFalse);
    });

    test('dalil yuborilgan maqsad — tasdiq kutmoqda', () {
      expect(goal('a', GoalStatus.inProgress, 'x').evidenceSubmitted, isTrue);
      expect(goal('b', GoalStatus.inProgress).evidenceSubmitted, isFalse);
      expect(goal('c', GoalStatus.approved, 'x').evidenceSubmitted, isFalse);
    });
  });

  group('Intizom (ustoz)', () {
    DisciplineCase dc(
      String id,
      DisciplineStatus status, {
      String teacherId = 'u_madina',
      DateTime? due,
      DisciplineMeasure? measure,
      DateTime? decidedAt,
    }) => DisciplineCase(
      id: id,
      teacherId: teacherId,
      teacherName: 'Madina Karimova',
      initials: 'MK',
      branchId: 'b1',
      type: DisciplineType.lateReport,
      incidentDate: DateTime(2026, 12, 19),
      description: 'PE-11, 9-dars hisoboti kech topshirilgan.',
      status: status,
      history: [
        DisciplineEvent(
          kind: DisciplineEventKind.opened,
          at: DateTime(2026, 12, 20),
          byName: 'Sardor Umarov',
        ),
      ],
      explanationDue: due,
      measure: measure,
      decidedAt: decidedAt,
    );
    const text = "Internet uzilib qoldi, hisobotni ertalab yubordim.";

    test("faqat o'z ishlari, javob kutayotgani tepada", () async {
      final repo = _Cases([
        dc('closed', DisciplineStatus.closed),
        dc('other', DisciplineStatus.opened, teacherId: 'u_rustam'),
        dc(
          'asked',
          DisciplineStatus.explanationRequested,
          due: now.add(const Duration(days: 1)),
        ),
      ]);
      final list = (await GetMyDisciplineCases(repo)(madina)).valueOrNull!;
      expect(list.map((c) => c.id), ['asked', 'closed']);
    });

    test('tushuntirish: egasi, muddat va kamida 20 belgi', () async {
      final repo = _Cases([
        dc(
          'ok',
          DisciplineStatus.explanationRequested,
          due: now.add(const Duration(days: 1)),
        ),
        dc(
          'late',
          DisciplineStatus.explanationRequested,
          due: now.subtract(const Duration(minutes: 1)),
        ),
        dc('decided', DisciplineStatus.decided),
      ]);
      final submit = SubmitOwnExplanation(repo, clock);

      expect(
        (await submit('ok', text, by: rustam)).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
      expect(
        (await submit('late', text, by: madina)).failureOrNull,
        const RuleFailure(DisciplineRule.explanationDeadlinePassed),
      );
      expect(
        (await submit('decided', text, by: madina)).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );
      expect(
        ((await submit('ok', 'Uzr, kechikdim', by: madina)).failureOrNull!
                as InvalidFormFailure)
            .fields,
        {SubmitOwnExplanation.field: ValidationReason.tooShort},
      );
      expect(repo.calls, isEmpty);
      expect((await submit('ok', text, by: madina)).isOk, isTrue);
      expect(repo.calls, ['Symbol("recordExplanation")']);
    });

    test("qarorga e'tiroz: 5 ish kuni, \"Chora yo'q\" emas", () async {
      final yesterday = now.subtract(const Duration(days: 1));
      final repo = _Cases([
        dc(
          'open',
          DisciplineStatus.decided,
          measure: DisciplineMeasure.verbalWarning,
          decidedAt: yesterday,
        ),
        dc(
          'none',
          DisciplineStatus.decided,
          measure: DisciplineMeasure.none,
          decidedAt: yesterday,
        ),
        dc(
          'old',
          DisciplineStatus.decided,
          measure: DisciplineMeasure.verbalWarning,
          decidedAt: now.subtract(const Duration(days: 10)),
        ),
      ]);
      final appeal = AppealOwnDecision(repo, clock);
      const note = "Hisobot o'z vaqtida yuborilgan, tizimda xatolik bo'lgan.";

      expect(
        (await appeal('open', note, by: rustam)).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
      expect(
        (await appeal('none', note, by: madina)).failureOrNull,
        const RuleFailure(DisciplineRule.nothingToAppeal),
      );
      expect(
        (await appeal('old', note, by: madina)).failureOrNull,
        const RuleFailure(DisciplineRule.appealWindowClosed),
      );
      expect(
        ((await appeal('open', 'Rozi emasman', by: madina)).failureOrNull!
                as InvalidFormFailure)
            .fields,
        {AppealOwnDecision.field: ValidationReason.tooShort},
      );
      expect(repo.calls, isEmpty);
      expect((await appeal('open', note, by: madina)).isOk, isTrue);
      expect(repo.calls, ['Symbol("appeal")']);
    });
  });

  group('KPI va daraja', () {
    test("KPI farqi — oxirgi ikki yakunlangan oy", () {
      final report = KpiReport(
        months: [
          MonthlyKpi(month: DateTime(2026, 10), score: 82.7),
          MonthlyKpi(month: DateTime(2026, 11), score: 85.9),
        ],
        scores: const {},
      );
      expect(report.delta, 3.2);
      expect(const KpiReport(months: [], scores: {}).delta, isNull);
    });
  });
}
