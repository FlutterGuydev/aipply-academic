import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _now = DateTime(2026, 12, 24, 11, 0);
final _today = _now.dateOnly;

AppUser _user(UserRole role) => AppUser(
  id: 'u_${role.name}',
  firstName: 'Nilufar',
  lastName: 'Saidova',
  phone: PhoneNumber.parse('935550011').valueOrNull!,
  role: role,
);

final _candidate = TeacherSummary(
  id: 'u_bekzod',
  firstName: 'Bekzod',
  lastName: 'Aliyev',
  phone: PhoneNumber.parse('901110008').valueOrNull!,
  level: TeacherLevel.candidate,
  status: TeacherStatus.onboarding,
  branchId: 'b1',
  directions: const ['Prompt Engineering'],
);

const _types = [
  StageType.info,
  StageType.info,
  StageType.info,
  StageType.info,
  StageType.videos,
  StageType.test,
  StageType.observation,
  StageType.report,
  StageType.practical,
  StageType.demoLesson,
  StageType.conclusion,
  StageType.decision,
];
const _days = [1, 1, 2, 2, 4, 6, 7, 8, 10, 12, 13, 14];

final _program = OnboardingProgram(
  version: const ProgramVersion(1, 2),
  published: true,
  settings: const ProgramSettings(),
  stages: [
    for (var i = 0; i < 12; i++)
      ProgramStage(
        id: 's${i + 1}',
        title: 'Bosqich ${i + 1}',
        day: _days[i],
        type: _types[i],
        kind: i == 9 || i == 11 ? StageKind.strict : StageKind.mandatory,
      ),
  ],
);

/// [approved] tasi tasdiqlangan, keyingisi [current] holatda.
CandidateOnboarding _onboarding({
  required int approved,
  StageStatus current = StageStatus.open,
  int startOffset = -5,
}) {
  final start = _today.add(Duration(days: startOffset));
  return CandidateOnboarding(
    candidate: _candidate,
    programVersion: _program.version,
    startDate: start,
    durationDays: 14,
    stages: [
      for (var i = 0; i < 12; i++)
        StageProgress(
          stage: _program.stages[i],
          status: i < approved
              ? StageStatus.approved
              : i == approved
              ? current
              : StageStatus.locked,
          dueDate: start.add(Duration(days: _days[i] - 1)),
        ),
    ],
  );
}

const _criteria = [
  Criterion(id: 'structure', name: 'Dars tuzilishi', weight: 40),
  Criterion(id: 'practice', name: 'Amaliy topshiriq', weight: 35),
  Criterion(id: 'rubric', name: 'Baholash mezoni', weight: 25),
];

final class _Repo implements OnboardingRepository, OnboardingReviewRepository {
  _Repo(this.c);
  CandidateOnboarding c;
  PracticalReview? review;
  DemoEvaluation? evaluation;
  OnboardingDecision? decision;
  OnboardingProgram? saved;

  final task = PracticalTask(
    title: '2 soatlik dars rejasi',
    description: '',
    criteria: _criteria,
    versions: [
      TaskVersion(
        number: 1,
        submittedAt: _now,
        plan: const [PlanItem("Amaliy mashg'ulot", 30, practice: true)],
        files: const [],
      ),
    ],
  );

  final demo = DemoLesson(
    groupLabel: 'PE-11',
    heldAt: _now,
    minutes: 40,
    passScore: 70,
    criteria: const [
      Criterion(id: 'a', name: 'Mavzuni tushuntirish', weight: 25),
      Criterion(id: 'b', name: 'Dars tuzilishi', weight: 20),
      Criterion(id: 'c', name: 'Guruh bilan ishlash', weight: 20),
      Criterion(id: 'd', name: "Amaliy mashg'ulot", weight: 20),
      Criterion(id: 'e', name: 'Vaqtni boshqarish', weight: 15),
    ],
  );

  @override
  Future<Result<CandidateOnboarding>> candidate(String id) async =>
      Result.ok(c);

  @override
  Future<Result<PracticalTask>> practical(String id) async => Result.ok(task);

  @override
  Future<Result<DemoLesson>> demoLesson(String id) async => Result.ok(demo);

  @override
  Future<Result<PracticalTask>> reviewPractical(
    String id,
    PracticalReview r, {
    required AppUser by,
  }) async {
    review = r;
    return Result.ok(task);
  }

  @override
  Future<Result<DemoLesson>> submitDemoEvaluation(
    String id,
    DemoEvaluation e, {
    required AppUser by,
  }) async {
    evaluation = e;
    return Result.ok(demo);
  }

  @override
  Future<Result<CandidateOnboarding>> decide(
    String id,
    OnboardingDecision d, {
    required AppUser by,
  }) async {
    decision = d;
    return Result.ok(c.copyWith(decisions: [d]));
  }

  @override
  Future<Result<ProgramSet>> saveDraft(
    OnboardingProgram draft, {
    required AppUser by,
  }) async {
    saved = draft;
    return Result.ok(ProgramSet(published: _program, draft: draft));
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  group('Baholash formulasi', () {
    test('amaliy topshiriq: 2, 3, 4 → 57 ball (dizayndagi misol)', () {
      expect(
        weightedScore(_criteria, {'structure': 2, 'practice': 3, 'rubric': 4}),
        57,
      );
      expect(
        weightedScore(_criteria, {'structure': 4, 'practice': 4, 'rubric': 5}),
        85,
      );
    });

    test('demo dars: 5, 4, 3, 4, 3 → 78 ball', () {
      final demo = _Repo(_onboarding(approved: 0)).demo;
      expect(
        weightedScore(demo.criteria, {'a': 5, 'b': 4, 'c': 3, 'd': 4, 'e': 3}),
        78,
      );
    });

    test('baholanmagan mezon bo\'lsa — ball yo\'q', () {
      expect(weightedScore(_criteria, {'structure': 2}), isNull);
    });
  });

  group('Nomzod holati', () {
    test('6-kun, 5/12 bosqich, hozirgi — bilim testi, jarayonda', () {
      final c = _onboarding(approved: 5);
      expect(c.dayOf(_now), 6);
      expect(c.approvedCount, 5);
      expect(c.currentOrder, 6);
      expect(c.current!.stage.type, StageType.test);
      expect(c.statusAt(_now), CandidateStatus.inProgress);
      expect(c.deadline, _today.add(const Duration(days: 8)));
    });

    test(
      'bosqich muddati o\'tsa — "Muddati o\'tgan" (saqlanmaydi, hisoblanadi)',
      () {
        final c = _onboarding(approved: 8, startOffset: -10);
        expect(c.delayDays(_now), 1);
        expect(c.statusAt(_now), CandidateStatus.overdue);
      },
    );

    test('topshiriq tekshiruvda bo\'lsa — kechikish nomzodga yozilmaydi', () {
      final c = _onboarding(
        approved: 8,
        startOffset: -10,
        current: StageStatus.inReview,
      );
      expect(c.statusAt(_now), CandidateStatus.inReview);
    });

    test('yakuniy bosqich tekshiruvda — rahbar qarorini kutadi', () {
      final c = _onboarding(approved: 11, current: StageStatus.inReview);
      expect(c.statusAt(_now), CandidateStatus.awaitingDecision);
      expect(c.inFinalStages, isTrue);
    });

    test('bosqich holat mashinasi', () {
      expect(StageStatus.locked.canTransitionTo(StageStatus.open), isTrue);
      expect(StageStatus.locked.canTransitionTo(StageStatus.approved), isFalse);
      expect(StageStatus.inReview.canTransitionTo(StageStatus.rework), isTrue);
      expect(StageStatus.rework.canTransitionTo(StageStatus.approved), isFalse);
    });
  });

  group('Test', () {
    final report = TestReport(
      attempts: [
        TestAttempt(number: 1, at: _now, correct: 14, total: 20, minutes: 25),
      ],
      topics: const [],
      passPercent: 80,
      maxAttempts: 3,
      gapHours: 24,
    );

    test('70% — o\'tmadi, keyingi urinish 24 soatdan keyin', () {
      expect(report.latest!.percent, 70);
      expect(report.passed, isFalse);
      expect(report.attemptsLeft, 2);
      expect(report.nextAttemptAt, _now.add(const Duration(hours: 24)));
    });

    test('3 marta o\'ta olmasa — metodist suhbati kerak', () {
      final failed = TestReport(
        attempts: [
          for (var i = 1; i <= 3; i++)
            TestAttempt(
              number: i,
              at: _now,
              correct: 12,
              total: 20,
              minutes: 20,
            ),
        ],
        topics: const [],
        passPercent: 80,
        maxAttempts: 3,
        gapHours: 24,
      );
      expect(failed.needsInterview, isTrue);
      expect(failed.nextAttemptAt, isNull);
    });
  });

  group('Amaliy topshiriqni tekshirish', () {
    const scores = {'structure': 2, 'practice': 3, 'rubric': 4};

    test('izohsiz qaytarib bo\'lmaydi, izoh kamida 20 belgi', () async {
      final repo = _Repo(
        _onboarding(approved: 8, current: StageStatus.inReview),
      );
      final review = ReviewPracticalTask(repo, repo, FixedClock(_now));
      final r = await review(
        'u_bekzod',
        scores: scores,
        outcome: ReviewOutcome.rework,
        comment: 'Qisqa',
        newDeadline: _now.add(const Duration(days: 1)),
        by: _user(UserRole.methodist),
      );
      expect(
        r.failureOrNull,
        const InvalidFormFailure({
          ReviewPracticalTask.commentField: ValidationReason.tooShort,
        }),
      );
      expect(repo.review, isNull);
    });

    test('qayta ishlashga — izoh, yangi muddat va 57 ball bilan', () async {
      final repo = _Repo(
        _onboarding(approved: 8, current: StageStatus.inReview),
      );
      final review = ReviewPracticalTask(repo, repo, FixedClock(_now));
      final r = await review(
        'u_bekzod',
        scores: scores,
        outcome: ReviewOutcome.rework,
        comment: "Amaliy mashg'ulotga kamida 50 daqiqa ajrating",
        newDeadline: _now.add(const Duration(days: 3)),
        by: _user(UserRole.methodist),
      );
      expect(r.isOk, isTrue);
      expect(repo.review!.score, 57);
      expect(repo.review!.outcome, ReviewOutcome.rework);
    });

    test('muddat o\'tmishda bo\'lsa — xato', () async {
      final repo = _Repo(
        _onboarding(approved: 8, current: StageStatus.inReview),
      );
      final r = await ReviewPracticalTask(repo, repo, FixedClock(_now))(
        'u_bekzod',
        scores: scores,
        outcome: ReviewOutcome.rework,
        comment: "Amaliy mashg'ulotga kamida 50 daqiqa ajrating",
        newDeadline: _now.subtract(const Duration(hours: 1)),
        by: _user(UserRole.methodist),
      );
      expect((r.failureOrNull! as InvalidFormFailure).fields, {
        ReviewPracticalTask.deadlineField: ValidationReason.inPast,
      });
    });

    test('menejer tekshira olmaydi; tekshiruvda bo\'lmasa — rad', () async {
      final repo = _Repo(_onboarding(approved: 8));
      final review = ReviewPracticalTask(repo, repo, FixedClock(_now));
      final asManager = await review(
        'u_bekzod',
        scores: scores,
        outcome: ReviewOutcome.approved,
        by: _user(UserRole.manager),
      );
      expect(asManager.failureOrNull, isA<PermissionDeniedFailure>());
      final notInReview = await review(
        'u_bekzod',
        scores: scores,
        outcome: ReviewOutcome.approved,
        by: _user(UserRole.methodist),
      );
      expect(notInReview.failureOrNull, isA<InvalidTransitionFailure>());
    });
  });

  group('Demo dars', () {
    test('chegaradan past ball bilan tasdiqlash tavsiya qilinmaydi', () async {
      final repo = _Repo(
        _onboarding(approved: 9, current: StageStatus.inReview),
      );
      final r = await SubmitDemoEvaluation(repo, repo)(
        'u_bekzod',
        const DemoEvaluation(
          scores: {'a': 3, 'b': 3, 'c': 3, 'd': 3, 'e': 3},
          conclusion: 'Mavzuni tushuntirishda aniqlik yetishmaydi.',
          recommendation: DemoRecommendation.approve,
        ),
        by: _user(UserRole.methodist),
      );
      expect(
        r.failureOrNull,
        const BusinessRuleFailure(BusinessRule.belowPassScore),
      );
    });

    test('78 ball va xulosa bilan yuboriladi', () async {
      final repo = _Repo(
        _onboarding(approved: 9, current: StageStatus.inReview),
      );
      final r = await SubmitDemoEvaluation(repo, repo)(
        'u_bekzod',
        const DemoEvaluation(
          scores: {'a': 5, 'b': 4, 'c': 3, 'd': 4, 'e': 3},
          conclusion: '  Mavzuni aniq tushuntiradi. Mentor kuzatuvi kerak.  ',
          recommendation: DemoRecommendation.approve,
        ),
        by: _user(UserRole.methodist),
      );
      expect(r.isOk, isTrue);
      expect(
        repo.evaluation!.conclusion,
        'Mavzuni aniq tushuntiradi. Mentor kuzatuvi kerak.',
      );
    });
  });

  group('Yakuniy qaror', () {
    test('faqat akademik rahbar qaror qiladi', () async {
      final repo = _Repo(
        _onboarding(approved: 11, current: StageStatus.inReview),
      );
      final r = await DecideOnboarding(repo, FixedClock(_now))(
        repo.c,
        OnboardingDecisionKind.approve,
        position: FirstPosition.juniorMentorAssistant,
        mentorId: 'u_dilnoza',
        comment: 'Birinchi oy mentor kuzatuvida ishlaydi',
        by: _user(UserRole.manager),
      );
      expect(r.failureOrNull, isA<PermissionDeniedFailure>());
    });

    test('tasdiq: lavozim, mentor va izoh majburiy', () async {
      final repo = _Repo(
        _onboarding(approved: 11, current: StageStatus.inReview),
      );
      final r = await DecideOnboarding(repo, FixedClock(_now))(
        repo.c,
        OnboardingDecisionKind.approve,
        comment: ' ',
        by: _user(UserRole.academicLead),
      );
      expect((r.failureOrNull! as InvalidFormFailure).fields.keys, {
        DecideOnboarding.positionField,
        DecideOnboarding.mentorField,
        DecideOnboarding.commentField,
      });
    });

    test('tasdiq qo\'llanadi', () async {
      final repo = _Repo(
        _onboarding(approved: 11, current: StageStatus.inReview),
      );
      final r = await DecideOnboarding(repo, FixedClock(_now))(
        repo.c,
        OnboardingDecisionKind.approve,
        position: FirstPosition.juniorMentorAssistant,
        mentorId: 'u_dilnoza',
        mentorName: 'Dilnoza Rahimova',
        comment: 'Birinchi oy mentor kuzatuvida ishlaydi',
        by: _user(UserRole.academicLead),
      );
      expect(r.isOk, isTrue);
      expect(repo.decision!.kind, OnboardingDecisionKind.approve);
      expect(repo.decision!.mentorId, 'u_dilnoza');
    });

    test('bosqichlar tugamagan nomzod qaror kutmaydi', () async {
      final repo = _Repo(
        _onboarding(approved: 9, current: StageStatus.inReview),
      );
      final r = await DecideOnboarding(repo, FixedClock(_now))(
        repo.c,
        OnboardingDecisionKind.reject,
        comment: 'Demo darsda chegara ballga yetmadi',
        by: _user(UserRole.academicLead),
      );
      expect(r.failureOrNull, isA<InvalidTransitionFailure>());
    });

    test('rad etish: sabab kamida 20 belgi', () async {
      final repo = _Repo(
        _onboarding(approved: 11, current: StageStatus.inReview),
      );
      final r = await DecideOnboarding(repo, FixedClock(_now))(
        repo.c,
        OnboardingDecisionKind.reject,
        comment: 'Yetmadi',
        by: _user(UserRole.academicLead),
      );
      expect((r.failureOrNull! as InvalidFormFailure).fields, {
        DecideOnboarding.reasonField: ValidationReason.tooShort,
      });
    });
  });

  group('Dastur', () {
    final set = ProgramSet(published: _program);

    test('qoralama keyingi versiya bo\'ladi: 1.2 → 1.3', () async {
      final repo = _Repo(_onboarding(approved: 0));
      final r = await SaveProgramDraft(repo)(
        set,
        set.editable.copyWith(
          settings: const ProgramSettings(testPassPercent: 85),
        ),
        by: _user(UserRole.academicLead),
      );
      expect(r.isOk, isTrue);
      expect(repo.saved!.version.toString(), '1.3');
      expect(repo.saved!.published, isFalse);
      expect(repo.saved!.noteFor(repo.saved!.stages[5]), "o'tish bali 85%");
    });

    test('istisnosiz bosqichni olib tashlab bo\'lmaydi', () async {
      final repo = _Repo(_onboarding(approved: 0));
      final r = await SaveProgramDraft(repo)(
        set,
        set.editable.copyWith(
          stages: [
            for (final s in _program.stages)
              if (s.type != StageType.demoLesson) s,
          ],
        ),
        by: _user(UserRole.academicLead),
      );
      expect(
        r.failureOrNull,
        const BusinessRuleFailure(BusinessRule.strictStage),
      );
    });

    test('kunlar tartibsiz yoki davomiylikdan oshsa — xato', () {
      final bad = _program.copyWith(
        settings: const ProgramSettings(durationDays: 10),
      );
      expect(SaveProgramDraft(_Repo(_onboarding(approved: 0))).validate(bad), {
        SaveProgramDraft.stagesField: ValidationReason.invalidFormat,
      });
    });

    test('metodist dasturni o\'zgartira olmaydi', () async {
      final r = await SaveProgramDraft(_Repo(_onboarding(approved: 0)))(
        set,
        set.editable,
        by: _user(UserRole.methodist),
      );
      expect(r.failureOrNull, isA<PermissionDeniedFailure>());
    });
  });
}
