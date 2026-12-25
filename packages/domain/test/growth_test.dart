import 'package:domain/domain.dart';
import 'package:test/test.dart';

AppUser _user(UserRole role, [String id = 'u_x']) => AppUser(
  id: id,
  firstName: 'A',
  lastName: 'B',
  phone: PhoneNumber.parse('901234567').valueOrNull!,
  role: role,
);

/// Bitta ishni saqlaydi; o'zgartiruvchi chaqiruvlarni sanaydi.
final class _CaseRepo implements DisciplineRepository {
  _CaseRepo(this.c);
  DisciplineCase c;
  final calls = <String>[];

  @override
  Future<Result<DisciplineCase>> caseById(String id) async => Result.ok(c);

  @override
  dynamic noSuchMethod(Invocation i) {
    calls.add(i.memberName.toString());
    return Future.value(Result.ok(c));
  }
}

final class _AppRepo implements PromotionRepository {
  _AppRepo(this.a);
  PromotionApplication a;
  final calls = <String>[];

  @override
  Future<Result<PromotionApplication>> application(String id) async =>
      Result.ok(a);

  @override
  dynamic noSuchMethod(Invocation i) {
    calls.add(i.memberName.toString());
    return Future.value(Result.ok(a));
  }
}

final class _PlanRepo implements DevelopmentRepository {
  _PlanRepo(this.p);
  PlanOverview p;
  final calls = <String>[];

  @override
  Future<Result<PlanOverview>> plan(String teacherId) async => Result.ok(p);

  @override
  dynamic noSuchMethod(Invocation i) {
    calls.add(i.memberName.toString());
    return Future.value(Result.ok(p));
  }
}

void main() {
  // Chorshanba.
  final now = DateTime(2026, 12, 23, 11, 50);
  final clock = FixedClock(now);
  final lead = _user(UserRole.academicLead, 'u_shahnoza');
  final manager = _user(UserRole.manager, 'u_sardor');
  final methodist = _user(UserRole.methodist, 'u_nilufar');

  group('WorkDays', () {
    test('juma + 2 ish kuni → seshanba', () {
      final friday = DateTime(2026, 12, 25, 10);
      expect(WorkDays.add(friday, 2), DateTime(2026, 12, 29, 10));
      expect(WorkDays.deadline(friday, 2), DateTime(2026, 12, 29, 23, 59));
    });

    test('shanbadan boshlansa ham dushanbadan sanaladi', () {
      expect(
        WorkDays.add(DateTime(2026, 12, 26, 9), 1),
        DateTime(2026, 12, 28, 9),
      );
    });

    test('chorshanba + 5 ish kuni → keyingi chorshanba', () {
      expect(WorkDays.add(now, 5), DateTime(2026, 12, 30, 11, 50));
    });
  });

  group('Intizom', () {
    DisciplineCase make(
      DisciplineStatus s, {
      DateTime? due,
      DisciplineMeasure? measure,
      DateTime? decidedAt,
    }) => DisciplineCase(
      id: 'c',
      teacherId: 't',
      teacherName: 'T',
      initials: 'T',
      branchId: 'b1',
      type: DisciplineType.lateReport,
      incidentDate: DateTime(2026, 12, 20),
      description: 'x' * 30,
      status: s,
      history: [
        DisciplineEvent(
          kind: DisciplineEventKind.opened,
          at: DateTime(2026, 12, 20),
          byName: 'M',
        ),
      ],
      explanationDue: due,
      measure: measure,
      decidedAt: decidedAt,
    );

    test("holatlar oqimi: tushuntirishsiz qaror yo'q", () {
      expect(
        DisciplineStatus.opened.canTransitionTo(DisciplineStatus.decided),
        isFalse,
      );
      expect(
        DisciplineStatus.decided.canTransitionTo(DisciplineStatus.appealed),
        isTrue,
      );
      expect(
        DisciplineStatus.closed.canTransitionTo(DisciplineStatus.opened),
        isFalse,
      );
    });

    test("muddat o'tmagan va tushuntirish yo'q — qaror rad etiladi", () async {
      final repo = _CaseRepo(
        make(
          DisciplineStatus.explanationRequested,
          due: now.add(const Duration(days: 1)),
        ),
      );
      final r = await DecideDisciplineCase(repo, clock)(
        'c',
        DisciplineMeasure.verbalWarning,
        'Asos: hisobot ikki marta kechikkan.',
        by: manager,
      );
      expect(
        r.failureOrNull,
        const RuleFailure(DisciplineRule.explanationPending),
      );
      expect(repo.calls, isEmpty);
    });

    test("muddat o'tgan bo'lsa qaror qilish mumkin", () async {
      final repo = _CaseRepo(
        make(
          DisciplineStatus.explanationRequested,
          due: now.subtract(const Duration(hours: 1)),
        ),
      );
      final r = await DecideDisciplineCase(repo, clock)(
        'c',
        DisciplineMeasure.verbalWarning,
        'Asos: tushuntirish muddatida berilmadi.',
        by: manager,
      );
      expect(r.failureOrNull, isNull);
      expect(repo.calls, ['Symbol("decide")']);
    });

    test('yozma ogohlantirish — faqat akademik rahbar', () async {
      final repo = _CaseRepo(make(DisciplineStatus.explanationReceived));
      final byManager = await DecideDisciplineCase(repo, clock)(
        'c',
        DisciplineMeasure.writtenWarning,
        'Asos: takroriy holat, ogohlantirish berilgan.',
        by: manager,
      );
      expect(
        byManager.failureOrNull,
        const RuleFailure(DisciplineRule.writtenWarningLeadOnly),
      );
      final byLead = await DecideDisciplineCase(repo, clock)(
        'c',
        DisciplineMeasure.writtenWarning,
        'Asos: takroriy holat, ogohlantirish berilgan.',
        by: lead,
      );
      expect(byLead.failureOrNull, isNull);
    });

    test("qisqa izoh va chora tanlanmagani — forma xatosi", () async {
      final repo = _CaseRepo(make(DisciplineStatus.explanationReceived));
      final r = await DecideDisciplineCase(repo, clock)(
        'c',
        null,
        'qisqa',
        by: manager,
      );
      expect(
        r.failureOrNull,
        const InvalidFormFailure({
          DecideDisciplineCase.measureField: ValidationReason.empty,
          DecideDisciplineCase.noteField: ValidationReason.tooShort,
        }),
      );
    });

    test("e'tiroz 5 ish kuni ichida, keyin yopiladi", () async {
      final decidedAt = DateTime(2026, 12, 15, 10); // seshanba
      final c = make(
        DisciplineStatus.decided,
        measure: DisciplineMeasure.verbalWarning,
        decidedAt: decidedAt,
      );
      expect(c.appealDue, DateTime(2026, 12, 22, 23, 59));
      final r = await RegisterDisciplineAppeal(_CaseRepo(c), clock)(
        'c',
        "Ustoz hujjat bilan e'tiroz bildirdi, sababi bor.",
        by: manager,
      );
      expect(
        r.failureOrNull,
        const RuleFailure(DisciplineRule.appealWindowClosed),
      );
    });

    test("\"Chora yo'q\" ga e'tiroz yo'q", () async {
      final c = make(
        DisciplineStatus.decided,
        measure: DisciplineMeasure.none,
        decidedAt: now,
      );
      final r = await RegisterDisciplineAppeal(_CaseRepo(c), clock)(
        'c',
        "Ustoz hujjat bilan e'tiroz bildirdi, sababi bor.",
        by: manager,
      );
      expect(
        r.failureOrNull,
        const RuleFailure(DisciplineRule.nothingToAppeal),
      );
    });

    test(
      "e'tirozni faqat akademik rahbar ko'radi; metodist ish ochmaydi",
      () async {
        final c = _CaseRepo(make(DisciplineStatus.appealed));
        final r = await ResolveDisciplineAppeal(c)(
          'c',
          keep: true,
          note: 'Asos: yozishma nusxasi tekshirildi.',
          by: manager,
        );
        expect(r.failureOrNull, const PermissionDeniedFailure());
        final open = await OpenDisciplineCase(c, clock)(
          const NewDisciplineCase(
            teacherId: 't',
            type: DisciplineType.ethics,
            incidentDate: null,
            description: '',
          ),
          by: methodist,
        );
        expect(open.failureOrNull, const PermissionDeniedFailure());
      },
    );

    test('kelajakdagi sana bilan ish ochilmaydi', () {
      final errors =
          OpenDisciplineCase(
            _CaseRepo(make(DisciplineStatus.opened)),
            clock,
          ).validate(
            NewDisciplineCase(
              teacherId: 't',
              type: DisciplineType.lateReport,
              incidentDate: now.add(const Duration(days: 1)),
              description: 'Hisobot ertasi kuni yuborilgan, sababsiz.',
            ),
          );
      expect(errors, {
        OpenDisciplineCase.dateField: ValidationReason.invalidFormat,
      });
    });
  });

  group('Daraja oshirish', () {
    PromotionApplication app({
      int positive = 2,
      bool allMet = true,
      LevelApplicationStatus status = LevelApplicationStatus.underReview,
      List<PromotionEvaluator>? evaluators,
    }) => PromotionApplication(
      id: 'a',
      teacherId: 'u_madina',
      teacherName: 'Madina Karimova',
      initials: 'MK',
      branchId: 'b1',
      from: TeacherLevel.teacher,
      target: TeacherLevel.master,
      submittedAt: DateTime(2026, 12, 21),
      requirements: [
        for (var i = 0; i < 7; i++)
          PromotionRequirement(
            id: 'r$i',
            title: 'T$i',
            evidence: 'E$i',
            met: allMet || i != 3,
          ),
      ],
      evaluators:
          evaluators ??
          [
            for (var i = 0; i < 2; i++)
              PromotionEvaluator(
                userId: 'e$i',
                name: 'E$i',
                position: 'Metodist',
                verdict: i < positive
                    ? RecommendationVerdict.recommend
                    : RecommendationVerdict.pending,
              ),
          ],
      status: status,
    );

    test('bosqich: 2 ta tavsiya — qaror kutmoqda', () {
      expect(app().stage, PromotionStage.awaitingDecision);
      expect(app(positive: 1).stage, PromotionStage.review);
      expect(
        app(status: LevelApplicationStatus.rejected).stage,
        PromotionStage.rejected,
      );
    });

    test(
      'tasdiqlash: tavsiya yetmasa yoki talab bajarilmasa — qoida',
      () async {
        final d1 = await DecidePromotion(_AppRepo(app(positive: 1)))(
          'a',
          approve: true,
          by: lead,
        );
        expect(
          d1.failureOrNull,
          const RuleFailure(PromotionRule.notEnoughRecommendations),
        );
        final d2 = await DecidePromotion(_AppRepo(app(allMet: false)))(
          'a',
          approve: true,
          by: lead,
        );
        expect(
          d2.failureOrNull,
          const RuleFailure(PromotionRule.requirementsNotMet),
        );
        final repo = _AppRepo(app());
        final ok = await DecidePromotion(repo)('a', approve: true, by: lead);
        expect(ok.failureOrNull, isNull);
        expect(repo.calls, ['Symbol("decide")']);
      },
    );

    test('qarorni faqat akademik rahbar; rad etishga 20 belgi', () async {
      final byMethodist = await DecidePromotion(_AppRepo(app()))(
        'a',
        approve: true,
        by: methodist,
      );
      expect(byMethodist.failureOrNull, const PermissionDeniedFailure());
      final short = await DecidePromotion(_AppRepo(app()))(
        'a',
        approve: false,
        note: 'qisqa',
        by: lead,
      );
      expect(
        short.failureOrNull,
        const InvalidFormFailure({
          DecidePromotion.noteField: ValidationReason.tooShort,
        }),
      );
    });

    test('yakunlangan arizaga qayta qaror berilmaydi', () async {
      final r = await DecidePromotion(
        _AppRepo(app(status: LevelApplicationStatus.approved)),
      )('a', approve: false, note: 'x' * 25, by: lead);
      expect(r.failureOrNull, isA<InvalidTransitionFailure>());
    });

    test(
      "tavsiyani faqat biriktirilgan baholovchi, bir marta yozadi",
      () async {
        final a = app(
          evaluators: const [
            PromotionEvaluator(userId: 'u_nilufar', name: 'N', position: 'M'),
          ],
        );
        final stranger = await RecordRecommendation(_AppRepo(a))(
          'a',
          RecommendationVerdict.recommend,
          'Darslari kuchli, tavsiya qilaman albatta.',
          by: lead,
        );
        expect(
          stranger.failureOrNull,
          const RuleFailure(PromotionRule.notAnEvaluator),
        );
        final repo = _AppRepo(a);
        final ok = await RecordRecommendation(repo)(
          'a',
          RecommendationVerdict.recommend,
          'Darslari kuchli, tavsiya qilaman albatta.',
          by: methodist,
        );
        expect(ok.failureOrNull, isNull);
        expect(repo.calls, ['Symbol("recommend")']);
      },
    );

    test('rad etilgandan keyin 90 kun', () {
      final a = app(status: LevelApplicationStatus.rejected)
          .copyWith(decidedAt: DateTime(2026, 12, 1));
      expect(a.reapplyFrom, DateTime(2027, 3, 1));
    });
  });

  group('Rivojlanish', () {
    PlanOverview plan(int goals, {GoalStatus status = GoalStatus.inProgress}) =>
        PlanOverview(
          teacherId: 't',
          teacherName: 'T',
          initials: 'T',
          branchId: 'b1',
          plan: DevelopmentPlan(
            year: 2026,
            quarter: 4,
            goals: [
              for (var i = 0; i < goals; i++)
                DevelopmentGoal(
                  id: 'g$i',
                  title: 'G$i',
                  evidence: 'E',
                  dueDate: DateTime(2026, 12, 20 + i),
                  status: status,
                ),
            ],
          ),
        );

    test('holat: muddati o\'tgan maqsad — orqada', () {
      expect(plan(2).health(now), PlanHealth.behind);
      expect(plan(0).health(now), PlanHealth.noGoals);
      expect(
        plan(2, status: GoalStatus.approved).health(now),
        PlanHealth.completed,
      );
    });

    test('6 tadan ortiq maqsad qo\'yilmaydi; o\'tgan sana — xato', () async {
      final add = AddDevelopmentGoal(_PlanRepo(plan(6)), clock);
      final r = await add(
        't',
        NewGoal(title: 'Trening', evidence: 'Sertifikat', dueDate: now),
        by: manager,
      );
      expect(r.failureOrNull, const RuleFailure(GrowthRule.goalLimit));
      expect(
        add.validate(
          NewGoal(
            title: 'Trening',
            evidence: '',
            dueDate: now.subtract(const Duration(days: 1)),
          ),
        ),
        {
          AddDevelopmentGoal.evidenceField: ValidationReason.empty,
          AddDevelopmentGoal.dueField: ValidationReason.inPast,
        },
      );
    });

    test('tasdiqlash: dalil izohi kerak, menejer tasdiqlay olmaydi', () async {
      final repo = _PlanRepo(plan(1));
      final noNote = await ChangeGoalStatus(repo)(
        't',
        'g0',
        GoalStatus.approved,
        by: methodist,
      );
      expect(
        noNote.failureOrNull,
        const InvalidFormFailure({
          ChangeGoalStatus.noteField: ValidationReason.empty,
        }),
      );
      final byManager = await ChangeGoalStatus(repo)(
        't',
        'g0',
        GoalStatus.approved,
        evidenceNote: 'Sertifikat №112',
        by: manager,
      );
      expect(byManager.failureOrNull, const PermissionDeniedFailure());
      final skip =
          await ChangeGoalStatus(
            _PlanRepo(plan(1, status: GoalStatus.notStarted)),
          )(
            't',
            'g0',
            GoalStatus.approved,
            evidenceNote: 'Sertifikat №112',
            by: lead,
          );
      expect(skip.failureOrNull, isA<InvalidTransitionFailure>());
      expect(repo.calls, isEmpty);
    });
  });
}
