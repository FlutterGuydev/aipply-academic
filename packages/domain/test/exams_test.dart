import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _start = DateTime(2026, 1, 1);

ExamAttempt _a(DateTime at, int score) =>
    ExamAttempt(takenAt: at, score: score, passMark: 70);

ExamEligibility _eval(
  List<ExamAttempt> attempts,
  DateTime now, {
  TeacherLevel level = TeacherLevel.teacher,
}) => ExamPolicy.evaluate(
  level: level,
  stageStart: _start,
  attempts: attempts,
  now: now,
);

AppUser _user(String id, UserRole role) => AppUser(
  id: id,
  firstName: id,
  lastName: 'X',
  phone: PhoneNumber.parse('901112233').valueOrNull!,
  role: role,
);

final _teacher = _user('t1', UserRole.teacher);
final _manager = _user('m1', UserRole.manager);
final _lead = _user('l1', UserRole.academicLead);

final class _ExamRepo implements ExamRepository {
  _ExamRepo(this.level);
  TeacherLevel level;
  final list = <StageExam>[];

  @override
  Future<Result<List<ExamCandidate>>> candidates() async => Result.ok([
    ExamCandidate(
      teacherId: 't1',
      teacherName: 'Ali Valiyev',
      initials: 'AV',
      branchId: 'b1',
      level: level,
      stageStart: _start,
    ),
  ]);

  @override
  Future<Result<List<StageExam>>> exams() async => Result.ok(list);

  @override
  Future<Result<StageExam>> schedule(
    NewStageExam e, {
    required AppUser by,
  }) async {
    final x = StageExam(
      id: 'e${list.length}',
      teacherId: e.teacherId!,
      teacherName: 'Ali Valiyev',
      initials: 'AV',
      branchId: 'b1',
      level: level,
      scheduledAt: e.scheduledAt!,
      examinerName: e.examinerName,
      format: e.format!,
      status: StageExamStatus.scheduled,
    );
    list.add(x);
    return Result.ok(x);
  }

  @override
  Future<Result<StageExam>> recordResult(
    String examId,
    ExamAttempt attempt, {
    required AppUser by,
  }) async {
    final i = list.indexWhere((e) => e.id == examId);
    list[i] = list[i].complete(attempt);
    return Result.ok(list[i]);
  }

  @override
  Future<Result<StageExam>> cancel(String examId, {required AppUser by}) async {
    final i = list.indexWhere((e) => e.id == examId);
    list[i] = list[i].cancel();
    return Result.ok(list[i]);
  }
}

final class _ProjectRepo implements ProjectRepository {
  final list = <StageProject>[];

  @override
  Future<Result<List<StageProject>>> projects() async => Result.ok(list);

  @override
  Future<Result<StageProject>> projectById(String id) async {
    final p = list.where((p) => p.id == id).firstOrNull;
    return p == null ? const Result.err(NotFoundFailure()) : Result.ok(p);
  }

  StageProject _put(StageProject p) {
    list
      ..removeWhere((x) => x.id == p.id)
      ..add(p);
    return p;
  }

  ProjectEvent _e(ProjectEventKind k, AppUser by) =>
      ProjectEvent(kind: k, at: DateTime(2026, 3), byName: by.fullName);

  @override
  Future<Result<StageProject>> create(
    NewStageProject p, {
    required bool proposal,
    required AppUser by,
  }) async => Result.ok(
    _put(
      StageProject(
        id: 'p${list.length}',
        teacherId: p.teacherId!,
        teacherName: 'Ali Valiyev',
        initials: 'AV',
        branchId: 'b1',
        level: TeacherLevel.teacher,
        title: p.title,
        brief: p.brief,
        deadline: p.deadline,
        milestones: [
          for (final m in p.milestones)
            ProjectMilestone(title: m, due: p.deadline ?? DateTime(2026, 4)),
        ],
        status: proposal ? ProjectStatus.proposed : ProjectStatus.inProgress,
        history: [
          _e(
            proposal ? ProjectEventKind.proposed : ProjectEventKind.assigned,
            by,
          ),
        ],
      ),
    ),
  );

  StageProject _get(String id) => list.firstWhere((p) => p.id == id);

  @override
  Future<Result<StageProject>> approve(
    String id,
    DateTime deadline, {
    required AppUser by,
  }) async => Result.ok(
    _put(
      _get(id).copyWith(
        status: ProjectStatus.inProgress,
        deadline: deadline,
        event: _e(ProjectEventKind.approved, by),
      ),
    ),
  );

  @override
  Future<Result<StageProject>> setMilestone(
    String id,
    int index, {
    required bool done,
    required AppUser by,
  }) async {
    final p = _get(id);
    final ms = [...p.milestones];
    ms[index] = ms[index].toggle(done);
    return Result.ok(_put(p.copyWith(milestones: ms)));
  }

  @override
  Future<Result<StageProject>> submit(
    String id, {
    required String link,
    required String note,
    required AppUser by,
  }) async => Result.ok(
    _put(
      _get(id).copyWith(
        status: ProjectStatus.submitted,
        resultLink: link,
        resultNote: note,
        event: _e(ProjectEventKind.submitted, by),
      ),
    ),
  );

  @override
  Future<Result<StageProject>> review(
    String id, {
    required bool accept,
    required String comment,
    required AppUser by,
  }) async => Result.ok(
    _put(
      _get(id).copyWith(
        status: accept ? ProjectStatus.accepted : ProjectStatus.returned,
        reviewComment: comment,
        event: _e(
          accept ? ProjectEventKind.accepted : ProjectEventKind.returned,
          by,
        ),
      ),
    ),
  );
}

final class _CheckIns implements CheckInRepository {
  final marks = <String, LessonCheckIn>{};

  @override
  Future<Result<Map<String, LessonCheckIn>>> checkIns(
    List<Lesson> lessons,
  ) async => Result.ok({for (final l in lessons) l.id: ?marks[l.id]});

  @override
  Future<Result<LessonCheckIn>> checkIn(
    Lesson lesson,
    DateTime at, {
    required AppUser by,
  }) async {
    final m = LessonCheckIn(lessonId: lesson.id, teacherId: by.id, at: at);
    marks[lesson.id] = m;
    return Result.ok(m);
  }
}

Lesson _lesson({
  String teacherId = 't1',
  LessonStatus status = LessonStatus.planned,
}) => Lesson(
  id: 'l1',
  groupCode: 'PE-11',
  lessonNumber: 3,
  topic: 'Mavzu',
  room: '204',
  startsAt: DateTime(2026, 3, 2, 14),
  endsAt: DateTime(2026, 3, 2, 15, 30),
  status: status,
  teacherId: teacherId,
  teacherName: 'Ali Valiyev',
);

void main() {
  group('ExamPolicy', () {
    test("imtihonsiz etaplar: kandidat, assistent, oxirgi etap", () {
      for (final l in [
        TeacherLevel.candidate,
        TeacherLevel.assistant,
        TeacherLevel.dictatorPro,
      ]) {
        expect(
          _eval(const [], DateTime(2026, 6), level: l).state,
          ExamState.notApplicable,
        );
      }
    });

    test('birinchi imtihon etap boshidan 60 kun keyin', () {
      final e = _eval(const [], DateTime(2026, 2, 1));
      expect(e.state, ExamState.waiting);
      expect(e.reason, ExamReason.firstExam);
      expect(e.nextAllowedAt, DateTime(2026, 3, 2));
      expect(e.attemptsLeft, 3);
      expect(_eval(const [], DateTime(2026, 3, 2)).state, ExamState.allowed);
    });

    test("1-urinishdan yiqilsa — 2-urinish ertasi kuni", () {
      final a = [_a(DateTime(2026, 3, 2, 10), 55)];
      final e = _eval(a, DateTime(2026, 3, 2, 18));
      expect(e.state, ExamState.waiting);
      expect(e.reason, ExamReason.retryNextDay);
      expect(e.nextAllowedAt, DateTime(2026, 3, 3));
      expect(e.attemptsLeft, 2);
      expect(_eval(a, DateTime(2026, 3, 3, 9)).canTakeNow, isTrue);
    });

    test("2-urinishdan ham yiqilsa — 3-urinish 2 oydan keyin", () {
      final a = [_a(DateTime(2026, 3, 2), 55), _a(DateTime(2026, 3, 3), 64)];
      final e = _eval(a, DateTime(2026, 3, 10));
      expect(e.reason, ExamReason.thirdAfterTwoMonths);
      expect(e.nextAllowedAt, DateTime(2026, 5, 2));
      expect(e.attemptsLeft, 1);
      expect(_eval(a, DateTime(2026, 5, 2)).canTakeNow, isTrue);
    });

    test('3 urinish ishlatilsa — oyna (6 oy) tugaguncha qulf', () {
      final a = [
        _a(DateTime(2026, 3, 2), 55),
        _a(DateTime(2026, 3, 3), 64),
        _a(DateTime(2026, 5, 2), 60),
      ];
      final e = _eval(a, DateTime(2026, 5, 3));
      expect(e.state, ExamState.locked);
      expect(e.reason, ExamReason.lockedUntilWindowEnd);
      expect(e.nextAllowedAt, DateTime(2026, 6, 30));
      expect(e.attemptsLeft, 0);
      // Yangi oyna — 3 urinish qaytadi, darhol topshirish mumkin.
      final next = _eval(a, DateTime(2026, 7, 1));
      expect(next.state, ExamState.allowed);
      expect(next.reason, ExamReason.newWindow);
      expect(next.attemptsLeft, 3);
    });

    test("3-urinish oynadan chiqib ketsa — yangi oynada", () {
      final a = [_a(DateTime(2026, 6, 1), 50), _a(DateTime(2026, 6, 2), 50)];
      final e = _eval(a, DateTime(2026, 6, 10));
      expect(e.state, ExamState.waiting);
      expect(e.reason, ExamReason.newWindow);
      expect(e.nextAllowedAt, DateTime(2026, 6, 30));
    });

    test("o'tgan bo'lsa — passed", () {
      final a = [_a(DateTime(2026, 3, 2), 50), _a(DateTime(2026, 3, 3), 82)];
      expect(_eval(a, DateTime(2026, 4)).state, ExamState.passed);
    });
  });

  group('Imtihon use case', () {
    late _ExamRepo exams;
    late _ProjectRepo projects;
    var now = DateTime(2026, 3, 2, 9);
    Clock clock() => FixedClock(now);

    setUp(() {
      exams = _ExamRepo(TeacherLevel.teacher);
      projects = _ProjectRepo();
      now = DateTime(2026, 3, 2, 9);
    });

    NewStageExam draft(DateTime at) => NewStageExam(
      teacherId: 't1',
      scheduledAt: at,
      examinerName: 'Nilufar Saidova',
      format: ExamFormat.mixed,
    );

    test("belgilash: forma, ruxsat, erta sana, takror", () async {
      final schedule = ScheduleStageExam(exams, projects, clock());
      expect(
        (await schedule(
          draft(DateTime(2026, 3, 3)),
          by: _teacher,
        )).failureOrNull,
        const PermissionDeniedFailure(),
      );
      final bad = await schedule(
        const NewStageExam(
          teacherId: null,
          scheduledAt: null,
          examinerName: 'N',
          format: null,
        ),
        by: _manager,
      );
      expect((bad.failureOrNull! as InvalidFormFailure).fields.keys, {
        ScheduleStageExam.teacherField,
        ScheduleStageExam.dateField,
        ScheduleStageExam.examinerField,
        ScheduleStageExam.formatField,
      });
      now = DateTime(2026, 2, 1);
      expect(
        (await ScheduleStageExam(exams, projects, clock())(
          draft(DateTime(2026, 2, 20)),
          by: _manager,
        )).failureOrNull,
        const RuleFailure(ExamRule.tooEarly),
      );
      final ok = await ScheduleStageExam(exams, projects, clock())(
        draft(DateTime(2026, 3, 2, 10)),
        by: _manager,
      );
      expect(ok.isOk, isTrue);
      expect(
        (await ScheduleStageExam(exams, projects, clock())(
          draft(DateTime(2026, 3, 5)),
          by: _manager,
        )).failureOrNull,
        const RuleFailure(ExamRule.alreadyScheduled),
      );
    });

    test("natija: sana kelmagan, izoh majburiy, o'tish", () async {
      now = DateTime(2026, 3, 1);
      final exam = (await ScheduleStageExam(exams, projects, clock())(
        draft(DateTime(2026, 3, 2, 10)),
        by: _manager,
      )).valueOrNull!;
      expect(
        (await RecordExamResult(exams, projects, clock())(
          exam,
          score: 80,
          comment: '',
          by: _manager,
        )).failureOrNull,
        const RuleFailure(ExamRule.examNotDue),
      );
      now = DateTime(2026, 3, 2, 12);
      final record = RecordExamResult(exams, projects, clock());
      final noComment = await record(
        exam,
        score: 50,
        comment: '',
        by: _manager,
      );
      expect((noComment.failureOrNull! as InvalidFormFailure).fields, {
        RecordExamResult.commentField: ValidationReason.empty,
      });
      expect(
        (await record(
          exam,
          score: 120,
          comment: '',
          by: _manager,
        )).failureOrNull,
        isA<InvalidFormFailure>(),
      );
      final failed = await record(
        exam,
        score: 50,
        comment: "Excel formulalarini takrorlang",
        by: _manager,
      );
      expect(failed.valueOrNull!.attempt!.passed, isFalse);

      // Ertasi kuni 2-urinish.
      final status = await GetTeacherExamStatus(exams, projects, clock())('t1');
      expect(status.valueOrNull!.eligibility.reason, ExamReason.retryNextDay);
      now = DateTime(2026, 3, 3, 9);
      final second = (await ScheduleStageExam(exams, projects, clock())(
        draft(DateTime(2026, 3, 3, 11)),
        by: _manager,
      )).valueOrNull!;
      now = DateTime(2026, 3, 3, 12);
      await RecordExamResult(exams, projects, clock())(
        second,
        score: 84,
        comment: '',
        by: _manager,
      );
      final s = (await GetTeacherExamStatus(exams, projects, clock())('t1'))
          .valueOrNull!;
      expect(s.examPassed, isTrue);
      // O'qituvchi → Master: loyiha ham kerak.
      expect(s.readyForNext, isFalse);
      expect(
        (await ScheduleStageExam(exams, projects, clock())(
          draft(DateTime(2026, 3, 10)),
          by: _manager,
        )).failureOrNull,
        const RuleFailure(ExamRule.alreadyPassed),
      );
    });

    test('diktatorga loyiha kerak emas: imtihon yetarli', () async {
      exams.level = TeacherLevel.dictator;
      exams.list.add(
        StageExam(
          id: 'x',
          teacherId: 't1',
          teacherName: 'Ali Valiyev',
          initials: 'AV',
          branchId: 'b1',
          level: TeacherLevel.dictator,
          scheduledAt: DateTime(2026, 3, 2),
          examinerName: 'N',
          format: ExamFormat.oral,
          status: StageExamStatus.completed,
          attempt: _a(DateTime(2026, 3, 2), 90),
        ),
      );
      final s = (await GetTeacherExamStatus(exams, projects, clock())('t1'))
          .valueOrNull!;
      expect(s.readyForNext, isTrue);
      expect(
        (await CreateStageProject(exams, projects, clock())(
          const NewStageProject(
            teacherId: 't1',
            title: 'Katta loyiha mavzusi',
            brief: 'Loyiha tavsifi kamida o\'ttiz belgidan iborat bo\'lsin',
          ),
          proposal: true,
          by: _teacher,
        )).failureOrNull,
        const RuleFailure(ExamRule.projectNotRequired),
      );
    });
  });

  group('Loyiha', () {
    late _ExamRepo exams;
    late _ProjectRepo projects;
    final clock = FixedClock(DateTime(2026, 3, 2, 9));

    setUp(() {
      exams = _ExamRepo(TeacherLevel.teacher);
      projects = _ProjectRepo();
    });

    test("holat o'tishlari", () {
      expect(
        ProjectStatus.proposed.canTransitionTo(ProjectStatus.inProgress),
        isTrue,
      );
      expect(
        ProjectStatus.inProgress.canTransitionTo(ProjectStatus.accepted),
        isFalse,
      );
      expect(
        ProjectStatus.returned.canTransitionTo(ProjectStatus.submitted),
        isTrue,
      );
      expect(
        ProjectStatus.accepted.canTransitionTo(ProjectStatus.returned),
        isFalse,
      );
    });

    test(
      "taklif → tasdiq → bosqich → topshirish → qaytarish → qabul",
      () async {
        final create = CreateStageProject(exams, projects, clock);
        const p = NewStageProject(
          teacherId: 't1',
          title: "Excel bo'yicha amaliy keyslar to'plami",
          brief:
              "Buxgalteriya va sklad uchun 10 ta amaliy keys, yechimlari bilan",
          milestones: ['Keyslar ro\'yxati', 'Yechimlar'],
        );
        // Ustoz faqat o'zi uchun taklif qiladi; admin muddatsiz bera olmaydi.
        expect(
          (await create(
            p,
            proposal: true,
            by: _user('t2', UserRole.teacher),
          )).failureOrNull,
          const PermissionDeniedFailure(),
        );
        expect(
          ((await create(p, proposal: false, by: _manager)).failureOrNull!
                  as InvalidFormFailure)
              .fields,
          {CreateStageProject.deadlineField: ValidationReason.empty},
        );
        final proposed = (await create(
          p,
          proposal: true,
          by: _teacher,
        )).valueOrNull!;
        expect(proposed.status, ProjectStatus.proposed);
        expect(proposed.proposedByTeacher, isTrue);
        expect(
          (await create(p, proposal: true, by: _teacher)).failureOrNull,
          const RuleFailure(ExamRule.projectAlreadyOpen),
        );

        final approve = ApproveStageProject(projects, clock);
        expect(
          (await approve(
            proposed.id,
            DateTime(2026, 3, 4),
            by: _manager,
          )).failureOrNull,
          isA<InvalidFormFailure>(),
        );
        final started = (await approve(
          proposed.id,
          DateTime(2026, 4, 1),
          by: _manager,
        )).valueOrNull!;
        expect(started.status, ProjectStatus.inProgress);

        final toggled = (await ToggleProjectMilestone(projects)(
          started.id,
          0,
          done: true,
          by: _teacher,
        )).valueOrNull!;
        expect(toggled.milestonesDone, 1);

        final submit = SubmitStageProject(projects);
        expect(
          ((await submit(
                    started.id,
                    link: 'drive',
                    note: 'qisqa',
                    by: _teacher,
                  )).failureOrNull!
                  as InvalidFormFailure)
              .fields,
          {
            SubmitStageProject.linkField: ValidationReason.invalidFormat,
            SubmitStageProject.noteField: ValidationReason.tooShort,
          },
        );
        await submit(
          started.id,
          link: 'https://drive.google.com/x',
          note: "10 ta keys va yechimlar papkada joylangan",
          by: _teacher,
        );

        final review = ReviewStageProject(projects);
        expect(
          (await review(
            started.id,
            accept: false,
            comment: '',
            by: _teacher,
          )).failureOrNull,
          const PermissionDeniedFailure(),
        );
        expect(
          (await review(
            started.id,
            accept: false,
            comment: 'Kam',
            by: _lead,
          )).failureOrNull,
          isA<InvalidFormFailure>(),
        );
        final returned = (await review(
          started.id,
          accept: false,
          comment: "Andragogika qoidasi bo'yicha 3-keysni qayta yozing",
          by: _lead,
        )).valueOrNull!;
        expect(returned.status, ProjectStatus.returned);
        await submit(
          started.id,
          link: 'https://drive.google.com/y',
          note: "3-keys andragogika qoidasi bo'yicha qayta yozildi",
          by: _teacher,
        );
        final accepted = (await review(
          started.id,
          accept: true,
          comment: '',
          by: _lead,
        )).valueOrNull!;
        expect(accepted.status, ProjectStatus.accepted);
      },
    );
  });

  group('Kirish-chiqish', () {
    test('holatlar: kutilmoqda, o\'z vaqtida, kech, kelmagan, hisobsiz', () {
      final l = _lesson();
      expect(
        CheckInPolicy.state(l, null, DateTime(2026, 3, 2, 13)),
        CheckInState.pending,
      );
      expect(
        CheckInPolicy.state(
          l,
          DateTime(2026, 3, 2, 14, 5),
          DateTime(2026, 3, 2, 15),
        ),
        CheckInState.onTime,
      );
      expect(
        CheckInPolicy.state(
          l,
          DateTime(2026, 3, 2, 14, 12),
          DateTime(2026, 3, 2, 15),
        ),
        CheckInState.late,
      );
      expect(CheckInPolicy.lateMinutes(l, DateTime(2026, 3, 2, 14, 12)), 12);
      expect(
        CheckInPolicy.state(l, null, DateTime(2026, 3, 2, 14, 6)),
        CheckInState.missing,
      );
      expect(
        CheckInPolicy.state(
          _lesson(status: LessonStatus.cancelled),
          null,
          DateTime(2026, 3, 2, 15),
        ),
        CheckInState.excluded,
      );
    });

    test("belgi: o'z darsi, oyna ichida, bir marta", () async {
      final repo = _CheckIns();
      Future<Result<LessonCheckIn>> at(DateTime now, Lesson l, AppUser by) =>
          CheckInToLesson(repo, FixedClock(now))(l, by: by);
      expect(
        (await at(
          DateTime(2026, 3, 2, 13, 50),
          _lesson(teacherId: 'x'),
          _teacher,
        )).failureOrNull,
        const PermissionDeniedFailure(),
      );
      expect(
        (await at(
          DateTime(2026, 3, 2, 13, 20),
          _lesson(),
          _teacher,
        )).failureOrNull,
        const RuleFailure(ExamRule.checkInWindowClosed),
      );
      expect(
        (await at(DateTime(2026, 3, 2, 13, 45), _lesson(), _teacher)).isOk,
        isTrue,
      );
      expect(
        (await at(
          DateTime(2026, 3, 2, 13, 46),
          _lesson(),
          _teacher,
        )).failureOrNull,
        const RuleFailure(ExamRule.alreadyCheckedIn),
      );
    });

    test('oylik xulosa: muammolilar tepada', () {
      CheckInRow row(String t, CheckInState s, [int late = 0]) => CheckInRow(
        lesson: Lesson(
          id: '$t$s$late',
          groupCode: 'G',
          lessonNumber: 1,
          topic: 'T',
          room: 'R',
          startsAt: DateTime(2026, 3, 2),
          endsAt: DateTime(2026, 3, 2, 1),
          status: LessonStatus.finished,
          teacherId: t,
          teacherName: t,
        ),
        branchId: 'b1',
        state: s,
        lateMinutes: late,
      );
      final list = punctualityOf([
        row('A', CheckInState.onTime),
        row('A', CheckInState.onTime),
        row('B', CheckInState.late, 12),
        row('B', CheckInState.missing),
        row('B', CheckInState.pending),
        row('C', CheckInState.excluded),
      ]);
      expect(list.map((p) => p.teacherId), ['B', 'A']);
      expect(list.first.lessons, 2);
      expect(list.first.lateMinutes, 12);
      expect(list.last.onTimeRate, 1);
    });
  });
}
