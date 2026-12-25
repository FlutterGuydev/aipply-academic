import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _now = DateTime(2026, 12, 23, 11, 50);

TeacherSummary _t(
  String id,
  String first,
  String last, {
  String phone = '901234567',
  TeacherLevel level = TeacherLevel.teacher,
  TeacherStatus status = TeacherStatus.active,
  String branch = 'b1',
  List<String> directions = const ['Prompt Engineering'],
  double? booked,
  String? mentorId,
}) => TeacherSummary(
  id: id,
  firstName: first,
  lastName: last,
  phone: PhoneNumber.parse(phone).valueOrNull!,
  level: level,
  status: status,
  branchId: branch,
  directions: directions,
  bookedHours: booked,
  mentorId: mentorId,
);

AppUser _user(UserRole role) => AppUser(
  id: 'u_${role.name}',
  firstName: 'Sardor',
  lastName: 'Umarov',
  phone: PhoneNumber.parse('907654321').valueOrNull!,
  role: role,
);

final class _Repo implements TeacherRepository {
  _Repo(this.list);
  final List<TeacherSummary> list;
  NewCandidate? added;
  ({ProfileChanges changes, double? limit})? updated;

  @override
  Future<Result<List<TeacherSummary>>> teachers() async => Result.ok(list);

  @override
  Future<Result<TeacherProfile>> profile(String id) async =>
      const Result.err(NotFoundFailure());

  @override
  Future<Result<List<String>>> directions() async =>
      const Result.ok(['Prompt Engineering', 'AI asoslari']);

  @override
  Future<Result<TeacherSummary>> addCandidate(
    NewCandidate c, {
    required AppUser by,
  }) async {
    added = c;
    final dup = list.where((t) => t.phone == c.phone).firstOrNull;
    if (dup != null) {
      return Result.err(AlreadyExistsFailure('phone', dup.id));
    }
    return Result.ok(
      _t('new', c.firstName, c.lastName, status: TeacherStatus.onboarding),
    );
  }

  @override
  Future<Result<TeacherSummary>> updateProfile(
    String id,
    ProfileChanges changes, {
    double? requestedLimitHours,
    required AppUser by,
  }) async {
    updated = (changes: changes, limit: requestedLimitHours);
    final t = list.firstWhere((t) => t.id == id);
    return Result.ok(
      t.copyWith(
        firstName: changes.firstName,
        weeklyLimitHours: changes.weeklyLimitHours,
      ),
    );
  }
}

void main() {
  final madina = _t('u_madina', 'Madina', 'Karimova', booked: 38);
  final rustam = _t(
    'u_rustam',
    'Rustam',
    'Qodirov',
    phone: '901112233',
    booked: 44.8,
  );
  final dilnoza = _t(
    'u_dilnoza',
    'Dilnoza',
    'Rahimova',
    phone: '901112244',
    level: TeacherLevel.master,
    booked: 34,
    directions: const ['AI asoslari'],
  );
  final bekzod = _t(
    'u_bekzod',
    'Bekzod',
    'Aliyev',
    phone: '901112255',
    level: TeacherLevel.candidate,
    status: TeacherStatus.onboarding,
    branch: 'b2',
    mentorId: 'u_dilnoza',
  );
  final laylo = _t(
    'u_laylo',
    'Laylo',
    "Normatova",
    phone: '901112266',
    status: TeacherStatus.inactive,
  );
  final all = [laylo, bekzod, madina, rustam, dilnoza];

  group('TeacherFilter', () {
    test("ism bo'yicha qidiruv: har bir so'z ismda bo'lishi kerak", () {
      expect(const TeacherFilter(query: 'karim').apply(all), [madina]);
      expect(const TeacherFilter(query: 'Karimov Aziz').apply(all), isEmpty);
      expect(const TeacherFilter(query: 'normatova').apply(all), [laylo]);
    });

    test("telefon bo'yicha qidiruv", () {
      expect(const TeacherFilter(query: '11 22 33').apply(all), [rustam]);
    });

    test('holat, daraja, yuklama va filial birgalikda', () {
      final f = TeacherFilter(
        statuses: {TeacherStatus.active},
        levels: {TeacherLevel.teacher},
      );
      expect(f.apply(all), [madina, rustam]);
      expect(f.activeCount, 2);
      expect(f.copyWith(workload: WorkloadFilter.above90).apply(all), [
        madina,
        rustam,
      ]);
      expect(
        const TeacherFilter(workload: WorkloadFilter.above90).apply([dilnoza]),
        isEmpty,
      );
      expect(const TeacherFilter(branchId: 'b2').apply(all), [bekzod]);
    });

    test("tozalash filialni saqlaydi va bo'sh deb hisoblanadi", () {
      final f = TeacherFilter(
        query: 'x',
        statuses: {TeacherStatus.active},
        branchId: 'b1',
      ).cleared();
      expect(f.isEmpty, isTrue);
      expect(f.branchId, 'b1');
    });
  });

  test('holatlar soni', () {
    expect(countByStatus(all), {
      TeacherStatus.inactive: 1,
      TeacherStatus.onboarding: 1,
      TeacherStatus.active: 3,
    });
  });

  test("ro'yxat manba tartibida, arxivdagilar oxirida", () async {
    final archived = laylo.copyWith(status: TeacherStatus.archived);
    final r = await GetTeachers(_Repo([archived, bekzod, madina]))();
    expect(r.valueOrNull!.map((t) => t.id), [
      'u_bekzod',
      'u_madina',
      'u_laylo',
    ]);
  });

  test("mentor — faol master, nomzodlari soni bilan", () {
    expect(GetTeacherFormOptions.mentorsFrom(all), [
      const MentorOption(
        id: 'u_dilnoza',
        name: 'Dilnoza Rahimova',
        candidateCount: 1,
      ),
    ]);
  });

  group('AddCandidate', () {
    final clock = FixedClock(_now);
    CandidateDraft draft({
      String phone = '+998 90 999 88 77',
      DateTime? start,
    }) => CandidateDraft(
      firstName: ' Bekzod ',
      lastName: 'Aliyev',
      phone: phone,
      branchId: 'b1',
      direction: 'Prompt Engineering',
      mentorId: 'u_dilnoza',
      startDate: start ?? DateTime(2026, 12, 23),
    );

    test("to'liq bo'lmagan raqam — saqlanmaydi, bitta maydon xato", () async {
      final repo = _Repo(all);
      final r = await AddCandidate(repo, clock)(
        draft(phone: '+998 90 123 45'),
        by: _user(UserRole.manager),
      );
      expect(
        r.failureOrNull,
        const InvalidFormFailure({'phone': ValidationReason.tooShort}),
      );
      expect(repo.added, isNull);
    });

    test("bo'sh forma: barcha majburiy maydonlar ko'rsatiladi", () {
      final errors = AddCandidate(
        _Repo(all),
        clock,
      ).validate(const CandidateDraft());
      expect(errors.keys, {
        'firstName',
        'lastName',
        'phone',
        'branch',
        'direction',
        'startDate',
      });
    });

    test("o'tgan sana bilan onbording boshlanmaydi", () {
      final errors = AddCandidate(
        _Repo(all),
        clock,
      ).validate(draft(start: DateTime(2026, 12, 22)));
      expect(errors, {'startDate': ValidationReason.inPast});
    });

    test('takroriy raqam — mavjud profil qaytadi', () async {
      final r = await AddCandidate(_Repo(all), clock)(
        draft(phone: '90 111 22 33'),
        by: _user(UserRole.manager),
      );
      expect(r.failureOrNull, const AlreadyExistsFailure('phone', 'u_rustam'));
    });

    test("metodist nomzod qo'sha olmaydi", () async {
      final repo = _Repo(all);
      final r = await AddCandidate(repo, clock)(
        draft(),
        by: _user(UserRole.methodist),
      );
      expect(r.failureOrNull, const PermissionDeniedFailure());
      expect(repo.added, isNull);
    });

    test("to'g'ri forma: ism tozalanadi, raqam normallashadi", () async {
      final repo = _Repo(all);
      final r = await AddCandidate(repo, clock)(
        draft(),
        by: _user(UserRole.manager),
      );
      expect(r.isOk, isTrue);
      expect(repo.added!.firstName, 'Bekzod');
      expect(repo.added!.phone.digits, '998909998877');
    });
  });

  group('UpdateTeacherProfile', () {
    test('haftalik chegara darhol emas, tasdiqqa yuboriladi', () async {
      final repo = _Repo(all);
      final r = await UpdateTeacherProfile(repo)(
        madina,
        ProfileChanges.of(madina).copyWith(weeklyLimitHours: 44),
        by: _user(UserRole.manager),
      );
      expect(r.valueOrNull!.limitPendingApproval, isTrue);
      expect(repo.updated!.changes.weeklyLimitHours, 40);
      expect(repo.updated!.limit, 44);
    });

    test("chegara o'zgarmasa — so'rov yo'q", () async {
      final repo = _Repo(all);
      final r = await UpdateTeacherProfile(repo)(
        madina,
        ProfileChanges.of(madina).copyWith(firstName: 'Madina '),
        by: _user(UserRole.manager),
      );
      expect(r.valueOrNull!.limitPendingApproval, isFalse);
      expect(repo.updated!.limit, isNull);
      expect(repo.updated!.changes.firstName, 'Madina');
    });

    test("'Moslashuvda' holatini qo'lda o'zgartirib bo'lmaydi", () async {
      final repo = _Repo(all);
      final r = await UpdateTeacherProfile(repo)(
        bekzod,
        ProfileChanges.of(bekzod).copyWith(status: TeacherStatus.active),
        by: _user(UserRole.manager),
      );
      expect(r.failureOrNull, isA<InvalidTransitionFailure>());
      expect(repo.updated, isNull);
    });

    test("yo'nalishsiz saqlanmaydi; metodistga ruxsat yo'q", () async {
      final repo = _Repo(all);
      final noDirection = ProfileChanges.of(madina)
          .copyWith(directions: const []);
      expect(
        (await UpdateTeacherProfile(repo)(
          madina,
          noDirection,
          by: _user(UserRole.manager),
        )).failureOrNull,
        const InvalidFormFailure({'directions': ValidationReason.empty}),
      );
      expect(
        (await UpdateTeacherProfile(repo)(
          madina,
          ProfileChanges.of(madina),
          by: _user(UserRole.methodist),
        )).failureOrNull,
        const PermissionDeniedFailure(),
      );
    });
  });

  test('KPI = Σ ball × vazn (dizayndagi 85,9)', () {
    final report = KpiReport(
      months: [MonthlyKpi(month: DateTime(2026, 11), score: 85.9)],
      scores: const {
        KpiComponent.lessonQuality: 84,
        KpiComponent.studentResults: 86,
        KpiComponent.reportsAndDiscipline: 96,
        KpiComponent.tasks: 88,
        KpiComponent.development: 70,
      },
    );
    expect(report.total, 85.9);
    expect(
      const KpiReport(
        months: [],
        scores: {KpiComponent.lessonQuality: 84},
      ).total,
      isNull,
    );
  });

  test(
    "daraja yo'li: o'tilgan, hozirgi, keyingi (ariza bilan), qulflangan",
    () {
      final app = LevelApplication(
        id: 'a1',
        target: TeacherLevel.master,
        status: LevelApplicationStatus.underReview,
        submittedAt: _now,
        recommendations: 2,
        requirementsMet: 7,
        requirementsTotal: 7,
      );
      final steps = LevelPath.build(
        current: TeacherLevel.teacher,
        milestones: [
          LevelMilestone(
            level: TeacherLevel.teacher,
            from: DateTime(2026, 5, 14),
          ),
        ],
        application: app,
      );
      expect(steps.map((s) => s.state), [
        LevelStepState.completed,
        LevelStepState.completed,
        LevelStepState.current,
        LevelStepState.next,
        LevelStepState.locked,
        LevelStepState.locked,
      ]);
      expect(steps[2].milestone?.from, DateTime(2026, 5, 14));
      expect(steps[3].application, app);
      expect(app.awaitsDecision, isTrue);
    },
  );
}
