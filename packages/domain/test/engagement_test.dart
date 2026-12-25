import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _now = DateTime(2026, 12, 24, 11, 50);
final _phone = PhoneNumber.parse('901234567').valueOrNull!;

AppUser _user(UserRole role, {String id = 'u'}) =>
    AppUser(id: id, firstName: 'A', lastName: 'B', phone: _phone, role: role);

TeacherSummary _teacher(String id, String first) => TeacherSummary(
  id: id,
  firstName: first,
  lastName: 'X',
  phone: _phone,
  level: TeacherLevel.teacher,
  status: TeacherStatus.active,
  branchId: 'b1',
);

CalendarLesson _lesson(
  String id, {
  String teacher = 't1',
  String room = '204-xona',
  int hour = 9,
  int day = 24,
  int month = 12,
  LessonReport? report,
  LessonStatus status = LessonStatus.finished,
}) {
  final start = DateTime(2026, month, day, hour);
  return CalendarLesson(
    lesson: Lesson(
      id: id,
      groupCode: 'PE-$id',
      lessonNumber: 3,
      topic: 'Mavzu',
      room: room,
      startsAt: start,
      endsAt: start.add(const Duration(minutes: 90)),
      status: status,
      teacherId: teacher,
      teacherName: 'T',
    ),
    groupId: 'g$id',
    branchId: 'b1',
    report: report,
  );
}

LessonReport _report(DateTime at) => LessonReport(
  attended: 10,
  total: 12,
  coveredTopic: 'Mavzu',
  submittedAt: at,
);

final class _Repo implements EngagementRepository {
  CoinRules rules = const CoinRules();
  final tom = <DateTime, TeacherOfMonth>{};
  final list = <StudentRating>[];
  final docs = <CultureKind, CultureDoc>{
    for (final k in CultureKind.values)
      k: CultureDoc(
        kind: k,
        version: 1,
        items: const [
          CultureItem(title: 'Hurmat', body: 'Hamkasbni hurmat qil'),
        ],
        publishedAt: DateTime(2026, 12),
        publishedBy: 'Rahbar',
      ),
  };
  final acks = <CultureKind, Map<String, int>>{};
  List<TaskSubmissionRecord> tasks = const [];

  @override
  Future<Result<CoinRules>> coinRules() async => Result.ok(rules);
  @override
  Future<Result<CoinRules>> saveCoinRules(
    CoinRules r, {
    required AppUser by,
  }) async => Result.ok(rules = r);
  @override
  Future<Result<List<TaskSubmissionRecord>>> taskSubmissions(
    DateTime from,
    DateTime to,
  ) async => Result.ok(tasks);
  @override
  Future<Result<TeacherOfMonth?>> teacherOfMonth(DateTime month) async =>
      Result.ok(tom[month]);
  @override
  Future<Result<TeacherOfMonth?>> latestTeacherOfMonth() async =>
      Result.ok(tom.values.lastOrNull);
  @override
  Future<Result<TeacherOfMonth>> confirmTeacherOfMonth(
    TeacherOfMonth w, {
    required AppUser by,
  }) async => Result.ok(tom[w.month] = w);
  @override
  Future<Result<List<StudentRating>>> ratings() async => Result.ok(list);
  @override
  Future<Result<List<StudentRating>>> addRatings(
    List<StudentRating> r, {
    required AppUser by,
  }) async {
    list.addAll(r);
    return Result.ok(r);
  }

  @override
  Future<Result<Map<CultureKind, CultureDoc>>> cultureDocs() async =>
      Result.ok(docs);
  @override
  Future<Result<Map<CultureKind, Map<String, int>>>> cultureAcks() async =>
      Result.ok(acks);
  @override
  Future<Result<CultureDoc>> publishCulture(
    CultureKind kind,
    List<CultureItem> items, {
    required AppUser by,
  }) async {
    final d = CultureDoc(
      kind: kind,
      version: docs[kind]!.version + 1,
      items: items,
      publishedAt: _now,
      publishedBy: by.fullName,
    );
    return Result.ok(docs[kind] = d);
  }

  @override
  Future<Result<void>> acknowledgeCulture(
    CultureKind kind,
    int version, {
    required AppUser by,
  }) async {
    (acks[kind] ??= {})[by.id] = version;
    return const Result.ok(null);
  }

  @override
  Future<Result<List<StaffProfile>>> staffDirectory() async =>
      const Result.ok([]);
  @override
  Future<Result<StaffProfile>> updateStaff(
    String id, {
    required String position,
    required String duties,
    required String? telegram,
    required AppUser by,
  }) async => Result.ok(
    StaffProfile(
      id: id,
      name: 'N',
      initials: 'N',
      position: position,
      duties: duties,
      branchNames: const [],
      isTeacher: false,
      telegram: telegram,
    ),
  );
}

void main() {
  group('Tanga qoidalari', () {
    const rules = CoinRules();
    final deadline = DateTime(2026, 12, 20, 23);

    test('hisobot: tezkor 15, muddatida 10, kech 0', () {
      final end = DateTime(2026, 12, 20, 10, 30);
      CoinEntry report(DateTime at) => rules.score(
        CoinActivity(
          teacherId: 't',
          source: CoinSource.lessonReport,
          title: 'h',
          doneAt: at,
          deadline: deadline,
          startedFrom: end,
        ),
      );
      expect(report(end.add(const Duration(minutes: 40))).coins, 15);
      expect(report(end.add(const Duration(hours: 5))).coins, 10);
      final late = report(DateTime(2026, 12, 21, 9));
      expect((late.coins, late.outcome), (0, CoinOutcome.late));
    });

    test('vazifa: 24 soat oldin 15, muddatida 10', () {
      CoinEntry task(DateTime at) => rules.score(
        CoinActivity(
          teacherId: 't',
          source: CoinSource.task,
          title: 'v',
          doneAt: at,
          deadline: deadline,
        ),
      );
      expect(task(DateTime(2026, 12, 19, 22)).outcome, CoinOutcome.early);
      expect(task(DateTime(2026, 12, 19, 22)).coins, 15);
      expect(task(DateTime(2026, 12, 20, 12)).coins, 10);
      expect(task(DateTime(2026, 12, 20, 23, 1)).coins, 0);
    });

    test('qoidalarni saqlash: rol va 0..100', () async {
      final repo = _Repo();
      final save = SaveCoinRules(repo);
      expect(
        (await save({}, by: _user(UserRole.methodist))).failureOrNull,
        const PermissionDeniedFailure(),
      );
      final bad = await save({
        ...const CoinRules().asMap,
        CoinRules.taskEarlyField: 150,
        CoinRules.reportFastField: null,
      }, by: _user(UserRole.manager));
      expect(
        (bad.failureOrNull! as InvalidFormFailure).fields.keys,
        unorderedEquals([CoinRules.taskEarlyField, CoinRules.reportFastField]),
      );
      final ok = await save({
        ...const CoinRules().asMap,
        CoinRules.taskEarlyField: 20,
      }, by: _user(UserRole.academicLead));
      expect(ok.valueOrNull!.taskEarly, 20);
    });
  });

  group('Tanga reytingi', () {
    test("hisobot va vazifalardan yig'iladi, ko'p tanga birinchi", () async {
      final repo = _Repo()
        ..tasks = [
          TaskSubmissionRecord(
            taskId: 'x',
            teacherId: 't2',
            title: 'Test',
            submittedAt: DateTime(2026, 12, 10),
            deadline: DateTime(2026, 12, 15),
          ),
        ];
      final lessons = [
        _lesson('1', day: 22, report: _report(DateTime(2026, 12, 22, 11))),
        _lesson('2', day: 23, report: _report(DateTime(2026, 12, 24, 9))),
        _lesson(
          '3',
          day: 23,
          teacher: 't2',
          status: LessonStatus.cancelled,
          report: _report(DateTime(2026, 12, 23, 11)),
        ),
      ];
      final board = await GetCoinBoard(
        repo,
        _Calendar(lessons),
        _Teachers([_teacher('t1', 'Ali'), _teacher('t2', 'Bek')]),
        FixedClock(_now),
      )();
      final b = board.valueOrNull!;
      expect(b.standings.map((s) => (s.teacherId, s.coins)), [
        ('t2', 15),
        ('t1', 15),
      ]);
      // Teng tangada kam kechikkan yuqorida: t1 da bitta kechikish bor.
      expect(b.standingOf('t1')!.late, 1);
      expect(b.entries, hasLength(3));
      expect(b.monthFinished, isFalse);
      expect(b.canConfirm, isFalse);
    });

    test("teng tanga: kam kechikkan yuqorida", () {
      CoinEntry e(String t, CoinOutcome o, int c) => CoinEntry(
        activity: CoinActivity(
          teacherId: t,
          source: CoinSource.task,
          title: 'v',
          doneAt: _now,
          deadline: _now,
        ),
        outcome: o,
        coins: c,
      );
      final s = GetCoinBoard.rank(
        [_teacher('a', 'Ali'), _teacher('b', 'Bek'), _teacher('c', 'Can')],
        [
          e('a', CoinOutcome.onTime, 10),
          e('a', CoinOutcome.late, 0),
          e('b', CoinOutcome.onTime, 10),
        ],
      );
      expect(s.map((x) => x.teacherId), ['b', 'a', 'c']);
      expect(s.map((x) => x.rank), [1, 2, 3]);
    });

    test("oy ustozi: faqat yakunlangan oy, bir marta, rahbar", () async {
      final repo = _Repo();
      final calendar = _Calendar([
        _lesson(
          '1',
          day: 10,
          month: 11,
          report: _report(DateTime(2026, 11, 10, 11)),
        ),
      ]);
      Future<CoinBoard> board(DateTime month) async => (await GetCoinBoard(
        repo,
        calendar,
        _Teachers([_teacher('t1', 'Ali')]),
        FixedClock(_now),
      )(month: month)).valueOrNull!;
      final confirm = ConfirmTeacherOfMonth(repo, FixedClock(_now));
      final lead = _user(UserRole.academicLead);

      expect(
        (await confirm(
          await board(DateTime(2026, 12)),
          by: lead,
        )).failureOrNull,
        const RuleFailure(EngagementRule.monthNotFinished),
      );
      final nov = await board(DateTime(2026, 11));
      expect(nov.canConfirm, isTrue);
      expect(
        (await confirm(nov, by: _user(UserRole.methodist))).failureOrNull,
        const PermissionDeniedFailure(),
      );
      final ok = await confirm(nov, by: lead);
      expect(ok.valueOrNull!.teacherId, 't1');
      expect(ok.valueOrNull!.reward, contains('kelishilmoqda'));
      expect(
        (await confirm(
          await board(DateTime(2026, 11)),
          by: lead,
        )).failureOrNull,
        const RuleFailure(EngagementRule.alreadyConfirmed),
      );
    });
  });

  group("O'quvchi baholari", () {
    StudentRating r(int score, DateTime month, {String? comment}) =>
        StudentRating(
          id: 'r',
          teacherId: 't',
          groupCode: 'PE-1',
          month: month,
          score: score,
          comment: comment,
          createdAt: month,
        );

    test("o'rtacha, taqsimot, trend va past baho", () {
      final s = RatingSummary.of([
        r(5, DateTime(2026, 11)),
        r(5, DateTime(2026, 11)),
        r(3, DateTime(2026, 12), comment: 'Tez gapiradi'),
        r(3, DateTime(2026, 12)),
        r(4, DateTime(2026, 12)),
      ], _now);
      expect(s.average, 4.0);
      expect(s.distribution, [0, 0, 2, 1, 2]);
      expect(s.trend, closeTo(10 / 3 - 5, 1e-9));
      expect(s.recentComments.single.comment, 'Tez gapiradi');
      expect(s.isLow, isFalse);
      expect(
        RatingSummary.of([
          for (var i = 0; i < 5; i++) r(3, DateTime(2026, 12)),
        ], _now).isLow,
        isTrue,
      );
    });

    test('kiritish: rol, maydonlar, 1..5', () async {
      final repo = _Repo();
      final add = AddStudentRatings(repo, FixedClock(_now));
      expect(
        (await add(
          const NewRatingBatch(),
          by: _user(UserRole.teacher),
        )).failureOrNull,
        const PermissionDeniedFailure(),
      );
      final bad = await add(
        const NewRatingBatch(teacherId: 't', scores: [5, 7]),
        by: _user(UserRole.methodist),
      );
      expect((bad.failureOrNull! as InvalidFormFailure).fields, {
        AddStudentRatings.groupField: ValidationReason.empty,
        AddStudentRatings.scoresField: ValidationReason.invalidFormat,
      });
      final ok = await add(
        const NewRatingBatch(
          teacherId: 't',
          groupCode: 'PE-11',
          scores: [5, 4, 5],
          comment: 'Tushunarli',
        ),
        by: _user(UserRole.methodist),
      );
      expect(ok.valueOrNull, hasLength(3));
      expect(repo.list.first.month, DateTime(2026, 12));
      expect(repo.list.where((x) => x.comment != null), hasLength(1));
    });
  });

  group('Madaniyat va networking', () {
    test('yangi versiya: ustozlar qayta tasdiqlaydi', () async {
      final repo = _Repo();
      final teacher = _user(UserRole.teacher, id: 't1');
      final ack = AcknowledgeCulture(repo);
      expect(
        (await ack(
          CultureKind.ethics,
          by: _user(UserRole.manager),
        )).failureOrNull,
        const RuleFailure(EngagementRule.teachersOnly),
      );
      final view = (await ack(CultureKind.ethics, by: teacher)).valueOrNull!;
      expect(view.isAcknowledged(CultureKind.ethics), isTrue);
      expect(view.pending, [CultureKind.coreValues]);
      expect(
        (await ack(CultureKind.ethics, by: teacher)).failureOrNull,
        const RuleFailure(EngagementRule.alreadyAcknowledged),
      );

      final publish = PublishCultureDoc(repo);
      expect(
        (await publish(CultureKind.ethics, const [
          CultureItem(title: 'Ok', body: 'qisqa'),
        ], by: _user(UserRole.manager))).failureOrNull,
        const ValidationFailure(
          PublishCultureDoc.itemsField,
          ValidationReason.tooShort,
        ),
      );
      final doc = await publish(CultureKind.ethics, const [
        CultureItem(
          title: 'Punktuallik',
          body: 'Darsga 10 daqiqa oldin keling',
        ),
        CultureItem(title: '', body: ''),
      ], by: _user(UserRole.manager));
      expect(doc.valueOrNull!.version, 2);
      expect(doc.valueOrNull!.items, hasLength(1));
      final after = (await GetCulture(repo)('t1')).valueOrNull!;
      expect(after.isAcknowledged(CultureKind.ethics), isFalse);
    });

    test('networking: Telegram formati, vazifa majburiy', () async {
      final update = UpdateStaffProfile(_Repo());
      final bad = await update(
        's',
        position: 'Menejer',
        duties: 'qisqa',
        telegram: '@ab',
        by: _user(UserRole.manager),
      );
      expect((bad.failureOrNull! as InvalidFormFailure).fields, {
        UpdateStaffProfile.dutiesField: ValidationReason.tooShort,
        UpdateStaffProfile.telegramField: ValidationReason.invalidFormat,
      });
      final ok = await update(
        's',
        position: 'Menejer',
        duties: "Jadval va o'rinbosarlar",
        telegram: 'sardor_u',
        by: _user(UserRole.manager),
      );
      expect(ok.valueOrNull!.telegram, '@sardor_u');
      expect(ok.valueOrNull!.telegramUrl, 'https://t.me/sardor_u');
    });
  });

  group('Xonalar va eslatmalar', () {
    test("xonalar grafigi: sozlamadagi xonalar + noma'lum xona", () async {
      final board = (await GetRoomBoard(
        _Settings(),
        _Calendar([
          _lesson('1', room: '204-xona', hour: 9),
          _lesson('2', room: 'Onlayn', hour: 14),
          _lesson(
            '3',
            room: '204-xona',
            hour: 14,
            status: LessonStatus.cancelled,
          ),
        ]),
      )(_now, branchId: 'b1')).valueOrNull!;
      expect(board.rows.map((r) => (r.name, r.lessons.length)), [
        ('204-xona', 1),
        ('205-xona', 0),
        ('Onlayn', 1),
      ]);
      expect(board.freeAt(DateTime(2026, 12, 24, 9, 30)).map((r) => r.name), [
        '205-xona',
      ]);
    });

    test('ertangi darslar eslatmasi', () async {
      final list = (await GetLessonReminders(
        _Calendar([
          _lesson('1', day: 25, hour: 14),
          _lesson('2', day: 25, hour: 9, teacher: 't2'),
          _lesson('3', day: 25, hour: 18, status: LessonStatus.cancelled),
        ]),
        FixedClock(_now),
      )('t1')).valueOrNull!;
      expect(
        list.single.message,
        'Ertaga soat 14:00 da darsingiz bor (PE-1, 204-xona)',
      );
    });
  });
}

final class _Calendar implements LessonCalendarRepository {
  _Calendar(this._lessons);
  final List<CalendarLesson> _lessons;

  @override
  Future<Result<List<CalendarLesson>>> between(
    DateTime from,
    DateTime to, {
    String? branchId,
  }) async => Result.ok([
    for (final l in _lessons)
      if (!l.lesson.startsAt.isBefore(from) && l.lesson.startsAt.isBefore(to))
        l,
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Teachers implements TeacherRepository {
  _Teachers(this._list);
  final List<TeacherSummary> _list;

  @override
  Future<Result<List<TeacherSummary>>> teachers() async => Result.ok(_list);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Settings implements SettingsRepository {
  @override
  Future<Result<AcademySettings>> settings() async => const Result.ok(
    AcademySettings(
      branches: [
        BranchSetup(
          id: 'b1',
          name: '1-filial',
          rooms: [
            Room(id: 'r1', name: '204-xona', capacity: 18),
            Room(id: 'r2', name: '205-xona', capacity: 20),
            Room(id: 'r3', name: '301-xona', capacity: 30, active: false),
          ],
        ),
      ],
      rules: LessonRules(),
      notifications: {},
      staff: [],
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
