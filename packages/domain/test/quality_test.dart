import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _now = DateTime(2026, 12, 23, 11, 50);
const _clock = _Clock();

final class _Clock implements Clock {
  const _Clock();
  @override
  DateTime now() => _now;
}

AppUser _user(UserRole role, [String id = 'u_x']) => AppUser(
  id: id,
  firstName: 'Test',
  lastName: role.name,
  phone: PhoneNumber.parse('901112233').valueOrNull!,
  role: role,
);

final _manager = _user(UserRole.manager, 'u_sardor');
final _methodist = _user(UserRole.methodist, 'u_nilufar');
final _lead = _user(UserRole.academicLead, 'u_shahnoza');

AcademicTask _task(TaskStatus s, {Duration due = const Duration(days: 1)}) =>
    AcademicTask(
      id: 't1',
      title: 'Test',
      deadline: _now.add(due),
      status: s,
      priority: TaskPriority.medium,
      assigneeId: 'u_madina',
    );

/// Repository chaqirilsa — xato qaytadi: use case undan oldin to'xtashi kerak.
mixin _Stub {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future.value(const Result<Object>.err(ServerFailure('stub')));
}

final class _NoTasks with _Stub implements TaskAdminRepository {}

final class _NoObs with _Stub implements ObservationRepository {}

final class _NoKpi with _Stub implements KpiRepository {
  _NoKpi({this.settingsValue});
  final KpiSettings? settingsValue;

  @override
  Future<Result<KpiSettings>> settings() async => Result.ok(
    settingsValue ??
        KpiSettings(current: KpiWeights.standard, nextMonth: DateTime(2027)),
  );
}

void main() {
  group('Vazifalar (admin)', () {
    test('yaratish: nom, ustoz, kelajakdagi muddat majburiy', () async {
      final r = await CreateTasks(_NoTasks(), _clock)(
        NewTask(
          title: ' A',
          assigneeIds: const [],
          deadline: _now.subtract(const Duration(hours: 1)),
        ),
        by: _manager,
      );
      final f = r.failureOrNull! as InvalidFormFailure;
      expect(f.fields, {
        CreateTasks.titleField: ValidationReason.tooShort,
        CreateTasks.assigneesField: ValidationReason.empty,
        CreateTasks.deadlineField: ValidationReason.inPast,
      });
    });

    test('yaratish: akademik rahbar va ustoz vazifa bera olmaydi', () async {
      for (final u in [_lead, _user(UserRole.teacher)]) {
        final r = await CreateTasks(_NoTasks(), _clock)(
          NewTask(
            title: 'Vazifa',
            assigneeIds: const ['u_madina'],
            deadline: _now.add(const Duration(days: 1)),
          ),
          by: u,
        );
        expect(r.failureOrNull, isA<PermissionDeniedFailure>());
      }
    });

    test(
      'tekshirish: faqat "Tekshiruvda" holatida; izoh kamida 20 belgi',
      () async {
        final review = ReviewTask(_NoTasks(), _clock);
        expect(
          (await review.approve(
            _task(TaskStatus.inProgress),
            by: _methodist,
          )).failureOrNull,
          isA<InvalidTransitionFailure>(),
        );
        expect(
          (await review.returnForRework(
            _task(TaskStatus.inReview),
            by: _methodist,
            comment: 'Qisqa izoh',
          )).failureOrNull,
          const ValidationFailure(
            ReviewTask.commentField,
            ValidationReason.tooShort,
          ),
        );
        expect(
          (await review.approve(
            _task(TaskStatus.inReview),
            by: _user(UserRole.teacher),
          )).failureOrNull,
          isA<PermissionDeniedFailure>(),
        );
      },
    );

    test(
      'muddatni uzaytirish: yangi muddat avvalgisidan keyin, sabab bilan',
      () async {
        final extend = ExtendTaskDeadline(_NoTasks(), _clock);
        final t = _task(TaskStatus.inProgress, due: const Duration(days: 2));
        final r = await extend(
          t,
          by: _manager,
          deadline: _now.add(const Duration(days: 1)),
          reason: 'Kasal',
        );
        expect((r.failureOrNull! as InvalidFormFailure).fields, {
          ExtendTaskDeadline.deadlineField: ValidationReason.invalidFormat,
          ExtendTaskDeadline.reasonField: ValidationReason.tooShort,
        });
        expect(
          (await extend(
            _task(TaskStatus.approved),
            by: _manager,
            deadline: _now.add(const Duration(days: 5)),
            reason: 'Uzoq sabab yozildi',
          )).failureOrNull,
          isA<InvalidTransitionFailure>(),
        );
      },
    );

    test("ko'rsatkichlar: muddati o'tgan, 24 soatdan oshgan, bugun", () {
      AcademicTask t(String id, Duration due, TaskStatus s) => AcademicTask(
        id: id,
        title: id,
        deadline: _now.add(due),
        status: s,
        priority: TaskPriority.medium,
        assigneeId: 'a',
      );
      TaskRow row(AcademicTask t) => TaskRow(
        task: t,
        assigneeName: 'A',
        branchId: 'b1',
        assignedByName: 'S',
        assignedAt: _now,
      );
      final o = TaskOverview(
        now: _now,
        rows: [
          row(t('late2d', const Duration(days: -2), TaskStatus.inProgress)),
          row(t('late3h', const Duration(hours: -3), TaskStatus.newTask)),
          row(t('today', const Duration(hours: 5), TaskStatus.inReview)),
          row(t('later', const Duration(days: 3), TaskStatus.newTask)),
          row(t('done', const Duration(days: -5), TaskStatus.approved)),
        ],
      );
      expect(o.count(AdminTaskTab.overdue), 2);
      expect(o.overdueOverDay(), 1);
      expect(o.pending(), 2);
      expect(o.dueToday(), 1);
      expect(o.of(AdminTaskTab.all).map((r) => r.task.id), [
        'late2d',
        'late3h',
        'today',
        'later',
        'done',
      ]);
    });
  });

  group('Sifat nazorati', () {
    test('ball: Σ baho/5 × vazn', () {
      expect(
        observationScore({
          ObservationCriterion.explanation: 5,
          ObservationCriterion.structure: 4,
          ObservationCriterion.groupWork: 3,
          ObservationCriterion.practice: 4,
          ObservationCriterion.timeManagement: 3,
        }),
        78,
      );
      expect(observationScore({ObservationCriterion.explanation: 5}), isNull);
    });

    Observation obs(
      ObservationStatus s, {
      Duration at = const Duration(hours: -2),
    }) => Observation(
      id: 'o1',
      teacherId: 'u_rustam',
      teacherName: 'Rustam Qodirov',
      branchId: 'b1',
      groupCode: 'PE-08',
      lessonNumber: 4,
      scheduledAt: _now.add(at),
      evaluatorId: 'u_nilufar',
      evaluatorName: 'Nilufar Saidova',
      status: s,
      score: s == ObservationStatus.scheduled ? null : 80,
    );

    test("baholash: dars o'tmagan, boshqa baholovchi, izohsiz — rad", () async {
      final evaluate = EvaluateLesson(_NoObs(), _clock);
      final marks = {for (final c in ObservationCriterion.values) c: 4};
      expect(
        (await evaluate(
          obs(ObservationStatus.scheduled, at: const Duration(hours: 3)),
          marks: marks,
          comment: 'Yaxshi dars, tavsiyalar berildi.',
          by: _methodist,
        )).failureOrNull,
        const RuleFailure(QualityRule.lessonNotHeld),
      );
      expect(
        (await evaluate(
          obs(ObservationStatus.scheduled),
          marks: marks,
          comment: 'Yaxshi dars, tavsiyalar berildi.',
          by: _user(UserRole.methodist, 'u_other'),
        )).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
      final r = await evaluate(
        obs(ObservationStatus.scheduled),
        marks: const {},
        comment: '',
        by: _lead,
      );
      expect((r.failureOrNull! as InvalidFormFailure).fields.keys, {
        EvaluateLesson.marksField,
        EvaluateLesson.commentField,
      });
    });

    test(
      "e'tiroz: baholagan odam ko'rib chiqmaydi; ball o'zgarishi kerak",
      () async {
        final resolve = ResolveEvaluationAppeal(_NoObs());
        const comment = "Kuzatuv yozuvi qayta ko'rib chiqildi, baho to'g'ri.";
        expect(
          (await resolve(
            obs(ObservationStatus.appealed),
            decision: AppealDecision.upheld,
            comment: comment,
            by: _methodist,
          )).failureOrNull,
          const RuleFailure(QualityRule.ownEvaluation),
        );
        expect(
          (await resolve(
            obs(ObservationStatus.appealed),
            decision: AppealDecision.revised,
            newScore: 80,
            comment: comment,
            by: _lead,
          )).failureOrNull,
          const RuleFailure(QualityRule.scoreUnchanged),
        );
        expect(
          (await resolve(
            obs(ObservationStatus.finalized),
            decision: AppealDecision.upheld,
            comment: comment,
            by: _lead,
          )).failureOrNull,
          isA<InvalidTransitionFailure>(),
        );
      },
    );

    test("kuzatuv: ustoz o'zini baholay olmaydi", () async {
      const teacher = ObservableTeacher(
        id: 'u_dilnoza',
        name: 'Dilnoza Rahimova',
        branchId: 'b1',
        groups: {'SIP-20': 5},
      );
      final r = await ScheduleObservation(_NoObs(), _clock)(
        NewObservation(
          teacher: teacher,
          groupCode: 'SIP-20',
          evaluator: const Evaluator(
            id: 'u_dilnoza',
            name: 'Dilnoza Rahimova',
            role: UserRole.methodist,
          ),
          scheduledAt: _now.add(const Duration(days: 1)),
        ),
        by: _manager,
      );
      expect(r.failureOrNull, const RuleFailure(QualityRule.selfEvaluation));
    });
  });

  group('KPI', () {
    test('vaznlar: yig\'indi 100, har biri 5–50', () {
      expect(KpiWeights.standard.validate(), isEmpty);
      final bad = KpiWeights(const {
        KpiComponent.lessonQuality: 60,
        KpiComponent.studentResults: 25,
        KpiComponent.reportsAndDiscipline: 10,
        KpiComponent.tasks: 3,
        KpiComponent.development: 10,
      });
      expect(bad.validate(), {
        KpiWeights.field(KpiComponent.lessonQuality):
            ValidationReason.invalidFormat,
        KpiWeights.field(KpiComponent.tasks): ValidationReason.invalidFormat,
        KpiWeights.sumField: ValidationReason.invalidFormat,
      });
    });

    test('KPI = Σ ball × vazn; yetishmasa — Kam ma\'lumot', () {
      expect(
        KpiWeights.standard.total(const {
          KpiComponent.lessonQuality: 84,
          KpiComponent.studentResults: 86,
          KpiComponent.reportsAndDiscipline: 96,
          KpiComponent.tasks: 88,
          KpiComponent.development: 70,
        }),
        85.9,
      );
      expect(
        KpiWeights.standard.total(const {KpiComponent.lessonQuality: 84}),
        isNull,
      );
      expect(KpiBand.of(85), KpiBand.excellent);
      expect(KpiBand.of(74.9), KpiBand.risk);
      expect(KpiBand.of(null), KpiBand.insufficient);
    });

    test('taklif: bir vaqtda bitta; faqat menejer va metodist', () async {
      final pending = KpiWeightsProposal(
        id: 'p',
        weights: KpiWeights.standard,
        effectiveFrom: DateTime(2027),
        proposedByName: 'N',
        proposedAt: _now,
        status: KpiProposalStatus.pending,
      );
      final w = KpiWeights(const {
        KpiComponent.lessonQuality: 30,
        KpiComponent.studentResults: 30,
        KpiComponent.reportsAndDiscipline: 20,
        KpiComponent.tasks: 10,
        KpiComponent.development: 10,
      });
      final repo = _NoKpi(
        settingsValue: KpiSettings(
          current: KpiWeights.standard,
          nextMonth: DateTime(2027),
          pending: pending,
        ),
      );
      expect(
        (await ProposeKpiWeights(repo)(w, by: _manager)).failureOrNull,
        const RuleFailure(QualityRule.proposalPending),
      );
      expect(
        (await ProposeKpiWeights(repo)(w, by: _lead)).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
      final unchanged = _NoKpi(
        settingsValue: KpiSettings(
          current: KpiWeights.standard,
          nextMonth: DateTime(2027),
        ),
      );
      expect(
        (await ProposeKpiWeights(unchanged)(
          KpiWeights.standard,
          by: _manager,
        )).failureOrNull,
        const RuleFailure(QualityRule.weightsUnchanged),
      );
      expect(
        (await DecideKpiWeights(repo)(
          pending,
          approve: false,
          by: _lead,
        )).failureOrNull,
        const ValidationFailure(
          DecideKpiWeights.commentField,
          ValidationReason.empty,
        ),
      );
      expect(
        (await DecideKpiWeights(repo)(
          pending,
          approve: true,
          by: _manager,
        )).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
    });

    test("KPI e'tirozi: qabul qilinsa yangi ball majburiy", () async {
      final a = KpiAppeal(
        id: 'a',
        teacherId: 't',
        teacherName: 'T',
        month: DateTime(2026, 11),
        component: KpiComponent.tasks,
        currentScore: 70,
        reason: 'r',
        filedAt: _now,
      );
      final r = await ResolveKpiAppeal(_NoKpi())(
        a,
        accept: true,
        comment: 'qisqa',
        by: _lead,
      );
      expect((r.failureOrNull! as InvalidFormFailure).fields, {
        ResolveKpiAppeal.scoreField: ValidationReason.empty,
        ResolveKpiAppeal.commentField: ValidationReason.tooShort,
      });
      expect(
        (await ResolveKpiAppeal(_NoKpi())(
          a,
          accept: false,
          comment: "Kechikish rasman qayd etilgan, ball o'zgarmaydi.",
          by: _methodist,
        )).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
    });
  });
}
