import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _manager = AppUser(
  id: 'm',
  firstName: 'Sardor',
  lastName: 'Umarov',
  phone: PhoneNumber.parse('907654321').valueOrNull!,
  role: UserRole.manager,
);
final _methodist = AppUser(
  id: 'n',
  firstName: 'Nilufar',
  lastName: 'Saidova',
  phone: PhoneNumber.parse('935550011').valueOrNull!,
  role: UserRole.methodist,
);
final _lead = AppUser(
  id: 's',
  firstName: 'Shahnoza',
  lastName: 'Yusupova',
  phone: PhoneNumber.parse('909990011').valueOrNull!,
  role: UserRole.academicLead,
);

AcademicGroup _group(
  String code, {
  String teacher = 't1',
  List<int> days = const [1, 3, 5],
  int start = 9 * 60,
  String room = '201-xona',
  int done = 5,
  double attendance = .9,
  DateTime? startDate,
}) => AcademicGroup(
  id: 'grp_$code',
  code: code,
  courseId: 'pe',
  courseName: 'Prompt Engineering',
  teacherId: teacher,
  teacherName: 'Ustoz $teacher',
  branchId: 'b1',
  room: room,
  slot: WeeklySlot(weekdays: days, startMinute: start),
  startDate: startDate ?? DateTime(2026, 12, 1),
  lessonsDone: done,
  lessonsTotal: 24,
  studentCount: 14,
  attendance: attendance,
  versionId: 'pe_2_1',
  versionLabel: '2.1.0',
);

GroupTeacherOption _teacher({
  String id = 't2',
  TeacherLevel level = TeacherLevel.teacher,
  bool active = true,
  double booked = 20,
}) => GroupTeacherOption(
  id: id,
  name: 'Ustoz $id',
  level: level,
  isActive: active,
  branchId: 'b1',
  groupCount: 0,
  workload: Workload(bookedHours: booked, limitHours: 40),
);

CalendarLesson _lesson(
  String id, {
  required DateTime start,
  String room = '204-xona',
  String teacher = 't1',
  LessonStatus status = LessonStatus.planned,
  LessonReport? report,
}) => CalendarLesson(
  lesson: Lesson(
    id: id,
    groupCode: id.toUpperCase(),
    lessonNumber: 3,
    topic: 'Mavzu',
    room: room,
    startsAt: start,
    endsAt: start.add(const Duration(minutes: 90)),
    status: status,
    teacherId: teacher,
    teacherName: 'Ustoz $teacher',
  ),
  groupId: 'grp_$id',
  branchId: 'b1',
  report: report,
);

final class _FakeCalendar implements LessonCalendarRepository {
  _FakeCalendar(this.lessons);
  final List<CalendarLesson> lessons;
  String? cancelled;
  LessonMove? moved;

  @override
  Future<Result<List<CalendarLesson>>> between(
    DateTime from,
    DateTime to, {
    String? branchId,
  }) async => Result.ok([
    for (final l in lessons)
      if (!l.lesson.startsAt.isBefore(from) && l.lesson.startsAt.isBefore(to))
        l,
  ]);

  @override
  Future<Result<Workload?>> teacherWorkload(String teacherId) async =>
      const Result.ok(Workload(bookedHours: 44.8, limitHours: 40));

  @override
  Future<Result<CalendarLesson>> cancel(
    String lessonId, {
    required String reason,
    required AppUser by,
  }) async {
    cancelled = lessonId;
    return Result.ok(lessons.firstWhere((l) => l.id == lessonId));
  }

  @override
  Future<Result<CalendarLesson>> move(
    String lessonId,
    LessonMove to, {
    required AppUser by,
  }) async {
    moved = to;
    return Result.ok(lessons.firstWhere((l) => l.id == lessonId));
  }

  @override
  Future<Result<CalendarLesson>> remindReport(
    String lessonId, {
    required AppUser by,
  }) async => Result.ok(lessons.firstWhere((l) => l.id == lessonId));

  @override
  Future<Result<CalendarLesson>> acceptReport(
    String lessonId, {
    required AppUser by,
  }) async => Result.ok(lessons.firstWhere((l) => l.id == lessonId));
}

final class _FakeCurricula implements CurriculumRepository {
  CurriculumVersion? saved;
  String? action;

  @override
  Future<Result<List<CourseOverview>>> courses() async => const Result.ok([]);

  @override
  Future<Result<CourseDetail>> course(String courseId) async =>
      const Result.err(NotFoundFailure());

  @override
  Future<Result<CurriculumVersion>> createDraft(
    String courseId, {
    required AppUser by,
  }) async => const Result.err(NotFoundFailure());

  @override
  Future<Result<CurriculumVersion>> save(
    CurriculumVersion version, {
    required AppUser by,
    required String action,
  }) async {
    saved = version;
    this.action = action;
    return Result.ok(version);
  }
}

CurriculumVersion _version(VersionStatus status) => CurriculumVersion(
  id: 'v',
  courseId: 'pe',
  version: '2.2.0',
  status: status,
  authorName: 'Nilufar Saidova',
  updatedAt: DateTime(2026, 12, 20),
  modules: const [
    CurriculumModule(
      id: 'm1',
      title: 'Asoslar',
      lessons: [
        CurriculumLesson(id: 'l1', title: 'Prompt tuzilmasi'),
        CurriculumLesson(id: 'l2', title: 'Rol va vazifa berish'),
      ],
    ),
  ],
);

void main() {
  final now = DateTime(2026, 12, 24, 11, 50); // payshanba

  group('Guruh jadvali va xavf', () {
    test('slotlar faqat bir kunda va kesishgan vaqtda to\'qnashadi', () {
      const a = WeeklySlot(weekdays: [1, 3, 5], startMinute: 14 * 60);
      expect(
        a.overlaps(const WeeklySlot(weekdays: [5], startMinute: 15 * 60)),
        isTrue,
      );
      expect(
        a.overlaps(const WeeklySlot(weekdays: [5], startMinute: 15 * 60 + 30)),
        isFalse,
      );
      expect(
        a.overlaps(const WeeklySlot(weekdays: [2, 4], startMinute: 14 * 60)),
        isFalse,
      );
      expect(a.weeklyHours, 4.5);
      // 1–24 dekabr: Du, Cho, Ju — 10 ta dars (24-dekabr payshanba).
      expect(a.sessionsBetween(DateTime(2026, 12, 1), now), 10);
    });

    test('davomat 70% dan past — yuqori, dasturdan orqada — o\'rta', () {
      final low = _group('AV-03', attendance: .64, done: 10).assess(now);
      expect(low.risk, GroupRisk.high);
      expect(low.reasons.single.kind, RiskReasonKind.lowAttendance);

      // 1-dekabrdan beri 10 dars bo'lishi kerak edi, 8 tasi o'tilgan.
      final behind = _group('PE-14', done: 8).assess(now);
      expect(behind.expectedDone, 10);
      expect(behind.risk, GroupRisk.medium);
      expect(behind.reasons.single.lag, 2);

      expect(_group('PE-11', done: 10).assess(now).risk, GroupRisk.low);
    });

    test('ustoz qoidalari: faol emas, limit, yuklama, bandlik', () {
      const slot = WeeklySlot(weekdays: [2, 4], startMinute: 10 * 60);
      final groups = [
        _group('A', teacher: 't2', days: const [2], start: 11 * 60),
        _group('B', teacher: 't2', days: const [1]),
        _group('C', teacher: 't2', days: const [3]),
      ];
      expect(
        GroupRules.teacher(
          teacher: _teacher(active: false),
          slot: slot,
          groups: const [],
        ),
        AcademicRule.teacherInactive,
      );
      expect(
        GroupRules.teacher(
          teacher: _teacher(level: TeacherLevel.assistant),
          slot: slot,
          groups: groups,
        ),
        AcademicRule.teacherAtGroupLimit,
      );
      expect(
        GroupRules.teacher(
          teacher: _teacher(booked: 38),
          slot: slot,
          groups: const [],
        ),
        AcademicRule.teacherOverloaded,
      );
      expect(
        GroupRules.teacher(teacher: _teacher(), slot: slot, groups: groups),
        AcademicRule.teacherBusy,
      );
      // O'z guruhi o'zgartirilayotganda band hisoblanmaydi.
      expect(
        GroupRules.teacher(
          teacher: _teacher(),
          slot: slot,
          groups: groups,
          excludeGroupId: 'grp_A',
        ),
        isNull,
      );
    });

    test('xona: onlayn band qilmaydi, oflayn xona to\'qnashadi', () {
      final groups = [_group('PE-11', room: '204-xona', start: 14 * 60)];
      const slot = WeeklySlot(weekdays: [3], startMinute: 14 * 60 + 30);
      expect(
        GroupRules.roomClash(
          room: '204-xona',
          branchId: 'b1',
          slot: slot,
          groups: groups,
        )?.code,
        'PE-11',
      );
      expect(
        GroupRules.roomClash(
          room: 'Onlayn',
          branchId: 'b1',
          slot: slot,
          groups: groups,
        ),
        isNull,
      );
    });

    test('guruh yaratish: kod formati, takroriy kod, faqat menejer', () async {
      final create = CreateGroup(_NoGroups(), FixedClock(now));
      final options = GroupFormOptions(
        courses: const [],
        teachers: [_teacher()],
        branches: const [],
        rooms: const {},
      );
      final draft = GroupDraft(
        code: 'pe-11',
        courseId: 'pe',
        teacherId: 't2',
        branchId: 'b1',
        room: '205-xona',
        weekdays: const [2, 4],
        startMinute: 16 * 60,
        startDate: now,
        studentCount: 14,
      );
      expect(
        (await create(
          draft,
          by: _methodist,
          options: options,
          groups: const [],
        )).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
      expect(
        (await create(
          draft.copyWith(code: 'PE11'),
          by: _manager,
          options: options,
          groups: const [],
        )).failureOrNull,
        InvalidFormFailure(const {
          CreateGroup.codeField: ValidationReason.invalidFormat,
        }),
      );
      expect(
        (await create(
          draft,
          by: _manager,
          options: options,
          groups: [_group('PE-11')],
        )).failureOrNull,
        const RuleFailure(AcademicRule.groupCodeTaken),
      );
    });
  });

  group('Dastur versiyalari', () {
    test('holatlar oqimi va keyingi versiya raqami', () {
      expect(
        VersionStatus.draft.canTransitionTo(VersionStatus.inReview),
        isTrue,
      );
      expect(
        VersionStatus.draft.canTransitionTo(VersionStatus.published),
        isFalse,
      );
      expect(
        VersionStatus.inReview.canTransitionTo(VersionStatus.draft),
        isTrue,
      );
      expect(
        VersionStatus.archived.canTransitionTo(VersionStatus.published),
        isFalse,
      );
      expect(CurriculumVersion.nextMinor('2.2.0'), '2.3.0');
    });

    test(
      'qoralamani faqat metodist/rahbar tahrirlaydi, faqat qoralamani',
      () async {
        final repo = _FakeCurricula();
        final edit = EditCurriculumDraft(repo);
        const add = AddLessonEdit(
          moduleId: 'm1',
          title: 'Uzun kontekst',
          minutes: 90,
        );
        expect(
          (await edit(
            _version(VersionStatus.draft),
            add,
            by: _manager,
          )).failureOrNull,
          isA<PermissionDeniedFailure>(),
        );
        expect(
          (await edit(
            _version(VersionStatus.inReview),
            add,
            by: _methodist,
          )).failureOrNull,
          const RuleFailure(AcademicRule.versionNotEditable),
        );
        expect(
          (await edit(
            _version(VersionStatus.draft),
            const AddLessonEdit(moduleId: 'm1', title: 'Ab', minutes: 10),
            by: _methodist,
          )).failureOrNull,
          InvalidFormFailure(const {
            EditCurriculumDraft.titleField: ValidationReason.tooShort,
            EditCurriculumDraft.minutesField: ValidationReason.invalidFormat,
          }),
        );
        final r = await edit(
          _version(VersionStatus.draft),
          add,
          by: _methodist,
        );
        expect(r.valueOrNull!.lessonCount, 3);
        expect(r.valueOrNull!.topicOf(3), 'Uzun kontekst');
        expect(repo.action, "Dars qo'shdi");
      },
    );

    test(
      'chiqarish faqat tekshiruvdan keyin, qaytarish izohi 20+ belgi',
      () async {
        final review = ReviewCurriculumVersion(
          _FakeCurricula(),
          FixedClock(now),
        );
        expect(
          (await review.publish(
            _version(VersionStatus.draft),
            by: _lead,
          )).failureOrNull,
          const RuleFailure(AcademicRule.reviewRequired),
        );
        expect(
          (await review.publish(
            _version(VersionStatus.inReview),
            by: _methodist,
          )).failureOrNull,
          isA<PermissionDeniedFailure>(),
        );
        expect(
          (await review.sendBack(
            _version(VersionStatus.inReview),
            'Qisqa izoh',
            by: _lead,
          )).failureOrNull,
          InvalidFormFailure(const {
            ReviewCurriculumVersion.commentField: ValidationReason.tooShort,
          }),
        );
        final ok = await review.publish(
          _version(VersionStatus.inReview),
          by: _lead,
        );
        expect(ok.valueOrNull!.status, VersionStatus.published);
        expect(ok.valueOrNull!.publishedAt, now);
      },
    );
  });

  group("Darslar va to'qnashuvlar", () {
    final at14 = DateTime(2026, 12, 25, 14);

    test(
      "xona va ustoz to'qnashuvi; onlayn va bekor qilingan hisobga olinmaydi",
      () {
        final c = ConflictDetector.detect([
          _lesson('pe11', start: at14),
          _lesson(
            'sip21',
            start: at14.add(const Duration(minutes: 30)),
            teacher: 't2',
          ),
          _lesson('aif', start: at14, room: 'Onlayn', teacher: 't3'),
          _lesson('aif2', start: at14, room: 'Onlayn', teacher: 't4'),
          _lesson(
            'x',
            start: at14,
            teacher: 't1',
            room: '205-xona',
            status: LessonStatus.cancelled,
          ),
          _lesson(
            'y',
            start: at14.add(const Duration(hours: 1)),
            room: '201-xona',
          ),
        ]);
        expect(c.map((k) => (k.kind, k.first.id, k.second.id)), [
          (ConflictKind.room, 'pe11', 'sip21'),
          (ConflictKind.teacher, 'pe11', 'y'),
        ]);
      },
    );

    test(
      'bekor qilish: sabab majburiy, tugagan dars bekor qilinmaydi',
      () async {
        final planned = _lesson('pe11', start: at14);
        final repo = _FakeCalendar([planned]);
        final cancel = CancelLesson(repo);
        expect(
          (await cancel(
            _lesson('old', start: at14, status: LessonStatus.finished),
            'Ustoz kasal bo\'lib qoldi',
            by: _manager,
          )).failureOrNull,
          isA<InvalidTransitionFailure>(),
        );
        expect(
          (await cancel(planned, 'Kasal', by: _manager)).failureOrNull,
          InvalidFormFailure(const {
            CancelLesson.reasonField: ValidationReason.tooShort,
          }),
        );
        expect(
          (await cancel(planned, 'Ustoz kasal', by: _methodist)).failureOrNull,
          isA<PermissionDeniedFailure>(),
        );
        expect(
          (await cancel(
            planned,
            "Ustoz kasal bo'lib qoldi",
            by: _manager,
          )).isOk,
          isTrue,
        );
        expect(repo.cancelled, 'pe11');
      },
    );

    test("ko'chirish: o'tgan vaqt, band xona, band ustoz, yuklama", () async {
      final mine = _lesson('pe11', start: at14);
      final other = _lesson(
        'sip21',
        start: DateTime(2026, 12, 26, 10),
        teacher: 't2',
        room: '201-xona',
      );
      final repo = _FakeCalendar([mine, other]);
      final move = MoveLesson(repo, FixedClock(now));
      Future<Failure?> to(DateTime d, int minute, String room) async =>
          (await move(
            mine,
            LessonMove(date: d, startMinute: minute, room: room),
            by: _manager,
          )).failureOrNull;

      expect(
        await to(DateTime(2026, 12, 23), 14 * 60, '204-xona'),
        InvalidFormFailure(const {
          MoveLesson.dateField: ValidationReason.inPast,
        }),
      );
      expect(
        await to(DateTime(2026, 12, 26), 10 * 60 + 30, '201-xona'),
        const RuleFailure(AcademicRule.roomBusy),
      );
      expect(await to(DateTime(2026, 12, 26), 9 * 60 + 30, '203-xona'), isNull);
      expect(repo.moved?.room, '203-xona');
      // Boshqa haftaga: ustoz yuklamasi 112% — ko'chirilmaydi.
      expect(
        await to(DateTime(2026, 12, 29), 14 * 60, '204-xona'),
        const RuleFailure(AcademicRule.teacherOverloaded),
      );
      expect(
        (await move(
          _lesson('done', start: at14, status: LessonStatus.finished),
          LessonMove(date: DateTime(2026, 12, 26), startMinute: 600, room: 'a'),
          by: _manager,
        )).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );
    });

    test(
      'hisobot: eslatma soatiga bir marta, qabul faqat topshirilganini',
      () async {
        final repo = _FakeCalendar([]);
        final remind = RemindLessonReport(repo, FixedClock(now));
        final waiting = _lesson(
          'sip24',
          start: now.subtract(const Duration(hours: 5)),
          status: LessonStatus.awaitingReport,
        );
        expect(
          (await remind(
            waiting.copyWith(
              reminderAt: now.subtract(const Duration(minutes: 20)),
            ),
            by: _methodist,
          )).failureOrNull,
          const RuleFailure(AcademicRule.reminderTooSoon),
        );
        expect(
          (await remind(
            _lesson('p', start: at14),
            by: _methodist,
          )).failureOrNull,
          const RuleFailure(AcademicRule.reportNotAwaited),
        );
        expect(
          (await AcceptLessonReport(repo)(
            _lesson('f', start: at14, status: LessonStatus.finished),
            by: _methodist,
          )).failureOrNull,
          const RuleFailure(AcademicRule.reportNotPending),
        );
      },
    );
  });
}

final class _NoGroups implements GroupRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
