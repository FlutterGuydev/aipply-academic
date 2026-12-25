import 'package:data/data.dart';
import 'package:data/src/modules/career_backend.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

/// Etap dasturlari (demo): etaplar bo'yicha sonlar, kandidat rejasi,
/// band belgilash qoidalari va kunlik/haftalik testlar.
void main() {
  // Chorshanba, 23.12.2026, 11:50.
  final now = DateTime(2026, 12, 23, 11, 50);
  late CareerRepository repo;
  late GetTeacherAgenda agenda;
  late DemoCareerBackend demo;

  final bekzod = AppUser(
    id: 'u_bekzod',
    firstName: 'Bekzod',
    lastName: 'Aliyev',
    phone: PhoneNumber.parse('901110008').valueOrNull!,
    role: UserRole.teacher,
    level: TeacherLevel.candidate,
  );
  final madina = AppUser(
    id: 'u_madina',
    firstName: 'Madina',
    lastName: 'Karimova',
    phone: PhoneNumber.parse('901234567').valueOrNull!,
    role: UserRole.teacher,
    level: TeacherLevel.teacher,
  );

  setUp(() {
    final b = DemoBackend(clock: FixedClock(now));
    demo = b.career as DemoCareerBackend;
    repo = demo.career;
    agenda = GetTeacherAgenda(repo, FixedClock(now));
  });

  test('etaplar: 3 kandidat, 3 assistent, 9 o\'qituvchi, 4 master', () async {
    final o = (await GetStageOverview(repo, agenda)()).valueOrNull!;
    expect(o.countOf(TeacherLevel.candidate), 3);
    expect(o.countOf(TeacherLevel.assistant), 3);
    expect(o.countOf(TeacherLevel.teacher), 9);
    expect(o.countOf(TeacherLevel.master), 4);
    expect(o.countOf(TeacherLevel.dictator), 0);
    // Filial bo'yicha.
    final b2 = (await GetStageOverview(repo, agenda)(branchId: 'b2'))
        .valueOrNull!;
    expect(b2.agendas.every((a) => a.enrollment.branchId == 'b2'), isTrue);
  });

  test('kandidat: kunlik 4 band, kechikkan va KS ogohlantirishlari', () async {
    final b = (await agenda('u_bekzod')).valueOrNull!;
    expect(b.dayIndex, 6);
    expect(b.items.map((i) => i.kind), [
      AgendaKind.video,
      AgendaKind.attendLesson,
      AgendaKind.methodology,
      AgendaKind.test,
    ]);
    expect(b.items.first.detail, '6/14-qism: Word: jadval, rasm, hujjat');
    expect(b.attendHint!.groupCode, 'PE-11');
    expect(
      b.items[1].detail,
      "Madina Karimova (O'qituvchi) · PE-11 · 204-xona · 14:00–16:00",
    );
    expect(b.items[3].title, 'D. Kunlik test');
    expect(b.event, isNull);
    // 14 kunlik reja: 5-kun metodikasi qolgan, 13-kun — mini-dars.
    expect(b.plan, hasLength(14));
    expect(b.plan[3].state, PlanDayState.done);
    expect(b.plan[4].state, PlanDayState.past);
    expect(b.plan[5].state, PlanDayState.today);
    expect(b.plan[0].lesson!.teacherName, 'Jasur Toshmatov');
    expect(b.plan[4].lesson!.teacherLevel, TeacherLevel.master);
    expect(b.plan[12].lesson!.miniLesson, isTrue);
    expect(b.plan[12].lesson!.teacherName, 'Nilufar Saidova');
    final c = {for (final x in b.criteria) x.kind: x};
    expect(c[CandidateCriterionKind.lessonHours]!.value, 10);
    expect(c[CandidateCriterionKind.testAverage]!.value, 86);
    expect(c[CandidateCriterionKind.miniLesson]!.value, isNull);
    expect(b.overdue.map((i) => i.id), ['candidate.d5.method']);
    expect(b.ksDone, 5);
    expect(b.testPeriodKey, 'candidate.d6');

    final s = (await agenda('u_sevara')).valueOrNull!;
    expect(
      s.warnings,
      contains(const CareerWarning(CareerWarningKind.ksBehind, 2)),
    );

    // Oxirgi kun: KS videolari 100% emas.
    final z = (await agenda('u_zarina')).valueOrNull!;
    expect(z.dayIndex, 14);
    expect(
      z.warnings,
      contains(const CareerWarning(CareerWarningKind.ksIncomplete, 2)),
    );
    expect(z.event, 'Akademik rahbar qarori: Assistent etapi');
    expect(z.items[3].title, 'D. Yakuniy test');
    final zc = {for (final x in z.criteria) x.kind: x};
    expect(zc[CandidateCriterionKind.lessonHours]!.value, 28);
    expect(zc[CandidateCriterionKind.lessonHours]!.met, isTrue);
    expect(zc[CandidateCriterionKind.ksVideos]!.met, isFalse);
  });

  test('darsga kirish: kuzatish chek-listi bilan yopiladi', () async {
    final observe = SubmitLessonObservation(repo, agenda);
    const item = 'candidate.d6.lesson';
    expect(
      (await CompleteAgendaItem(repo, agenda)(
        bekzod,
        'u_bekzod',
        item,
      )).failureOrNull,
      const RuleFailure(CareerRule.observationRequired),
    );
    expect(
      (await observe(
        bekzod,
        'u_bekzod',
        item,
        const LessonObservation(checkedIn: false),
      )).failureOrNull,
      const ValidationFailure(
        SubmitLessonObservation.checkInField,
        ValidationReason.empty,
      ),
    );
    expect(
      (await observe(
        bekzod,
        'u_bekzod',
        'candidate.d6.video',
        const LessonObservation(checkedIn: true),
      )).failureOrNull,
      const NotFoundFailure(),
    );
    expect(
      (await observe(
        bekzod,
        'u_bekzod',
        'candidate.d7.lesson',
        const LessonObservation(checkedIn: true),
      )).failureOrNull,
      const RuleFailure(CareerRule.futureItem),
    );
    final ok = (await observe(
      bekzod,
      'u_bekzod',
      item,
      const LessonObservation(
        checkedIn: true,
        covered: {0, 2, 4, 9},
        note: '  Savolni ismini aytib berish ',
      ),
    )).valueOrNull!;
    expect(ok.item(item)!.isDone, isTrue);
    final p = (await repo.progress('u_bekzod')).valueOrNull!;
    expect(p.observations[item]!.covered, {0, 2, 4});
    expect(p.observations[item]!.note, 'Savolni ismini aytib berish');
    // Seed: o'tgan kunlar kuzatuvlari ham yozilgan.
    expect(p.observations['candidate.d1.lesson']!.checkedIn, isTrue);
    expect(
      (await observe(
        bekzod,
        'u_bekzod',
        item,
        const LessonObservation(checkedIn: true),
      )).failureOrNull,
      const RuleFailure(CareerRule.alreadyDone),
    );
  });

  test('band belgilash: o\'zi, bugungi yoki kechikkan, testsiz', () async {
    final complete = CompleteAgendaItem(repo, agenda);

    final a = await complete(bekzod, 'u_bekzod', 'candidate.d6.video');
    expect(a.valueOrNull!.ksDone, 6);
    expect(a.valueOrNull!.items.first.isDone, isTrue);

    // Kechikkan band ham yopiladi.
    final late = await complete(bekzod, 'u_bekzod', 'candidate.d5.method');
    expect(late.valueOrNull!.overdue, isEmpty);

    expect(
      (await complete(bekzod, 'u_bekzod', 'candidate.d6.video')).failureOrNull,
      const RuleFailure(CareerRule.alreadyDone),
    );
    expect(
      (await complete(bekzod, 'u_bekzod', 'candidate.d7.video')).failureOrNull,
      const RuleFailure(CareerRule.futureItem),
    );
    expect(
      (await complete(bekzod, 'u_bekzod', 'candidate.d6.test')).failureOrNull,
      const RuleFailure(CareerRule.testOnlyByPassing),
    );
    expect(
      (await complete(madina, 'u_bekzod', 'candidate.d6.lesson')).failureOrNull,
      const PermissionDeniedFailure(),
    );
  });

  test("o'qituvchi: haftalik kvotalar, material o'z bo'limida", () async {
    final m = (await agenda('u_madina')).valueOrNull!;
    expect(m.isDaily, isFalse);
    // AI videolari tugagan — band chiqmaydi.
    expect(m.items.any((i) => i.kind == AgendaKind.aiCourseVideo), isFalse);
    final material = m.items.firstWhere((i) => i.kind == AgendaKind.material);
    expect(material.quota, 3);
    expect(material.link, '/content');
    expect(m.standing.map((d) => d.kind), [AgendaKind.teachGroups]);
    // Ish muddati 6 oydan oshgan.
    expect(
      m.warnings,
      contains(const CareerWarning(CareerWarningKind.stageOver)),
    );

    final r = await CompleteAgendaItem(repo, agenda)(
      madina,
      'u_madina',
      material.id,
    );
    expect(r.failureOrNull, const RuleFailure(CareerRule.completedElsewhere));
  });

  test(
    "kunlik test: javobsiz yo'q, o'tgach yopiladi, urinishlar 3 ta",
    () async {
      final t = (await GetStageTest(repo, agenda)(bekzod)).valueOrNull!;
      expect(t.periodKey, 'candidate.d6');
      expect(t.questions, hasLength(10));
      expect(t.title, '6-kun: Kunlik test');
      final week = (await repo.test('u_bekzod', 'candidate.d7')).valueOrNull!;
      expect(week.questions, hasLength(20));
      expect(week.title, '7-kun: Haftalik test');
      final last = (await repo.test('u_bekzod', 'candidate.d14')).valueOrNull!;
      expect(last.questions.map((q) => q.id).toSet(), hasLength(30));
      expect(t.attemptsLeft, 3);
      final key = demo.answerKey('u_bekzod', t.periodKey);

      final submit = SubmitStageTest(repo, agenda);
      expect(
        (await submit(bekzod, t.periodKey, {'q0': 0})).failureOrNull,
        const ValidationFailure(
          SubmitStageTest.answersField,
          ValidationReason.empty,
        ),
      );
      expect(
        (await submit(bekzod, 'candidate.d7', {})).failureOrNull,
        const RuleFailure(CareerRule.futureItem),
      );

      final wrong = (await submit(bekzod, t.periodKey, {
        for (final q in t.questions) q.id: (key[q.id]! + 1) % 4,
      })).valueOrNull!;
      expect(wrong.correct, 0);
      expect(wrong.passed, isFalse);
      expect(wrong.attempt, 1);

      final ok = (await submit(bekzod, t.periodKey, key)).valueOrNull!;
      expect(ok.score, 100);
      expect(ok.attempt, 2);
      expect(
        (await submit(bekzod, t.periodKey, key)).failureOrNull,
        const RuleFailure(CareerRule.testAlreadyPassed),
      );
      final b = (await agenda('u_bekzod')).valueOrNull!;
      expect(b.items.last.isDone, isTrue);

      // O'tgan kunlar testlari: 3-kun ikkinchi urinishda o'tilgan.
      final d3 = (await repo.test('u_bekzod', 'candidate.d3')).valueOrNull!;
      expect(d3.attemptsUsed, 2);
      expect(d3.passed, isTrue);
    },
  );

  test('urinishlar tugaydi', () async {
    final t = (await GetStageTest(repo, agenda)(bekzod)).valueOrNull!;
    final key = demo.answerKey('u_bekzod', t.periodKey);
    final wrong = {for (final q in t.questions) q.id: (key[q.id]! + 1) % 4};
    final submit = SubmitStageTest(repo, agenda);
    for (var i = 0; i < StageCatalog.testAttempts; i++) {
      expect((await submit(bekzod, t.periodKey, wrong)).valueOrNull, isNotNull);
    }
    expect(
      (await submit(bekzod, t.periodKey, key)).failureOrNull,
      const RuleFailure(CareerRule.noAttemptsLeft),
    );
  });

  test("Sun'iy intellekt: Founder va Creator, 3 840 000 so'm", () async {
    final b = DemoBackend(clock: FixedClock(now));
    final a = b.academic;
    final opts = (await GetGroupFormOptions(a.groups)()).valueOrNull!;
    final ai = opts.courses.where((c) => c.price != null).toList();
    expect(ai.map((c) => c.name), [
      "Sun'iy intellekt: Founder",
      "Sun'iy intellekt: Creator",
    ]);
    expect(ai.every((c) => c.price == 3840000 && c.lessonCount == 12), isTrue);

    final overview = (await GetCourses(a.curricula)()).valueOrNull!;
    final founder = overview.firstWhere((c) => c.course.id == 'ai_founder');
    expect(founder.course.price, 3840000);
    expect(founder.published!.version, '1.0.0');
    expect(founder.groupCount, 0);

    final manager = AppUser(
      id: 'u_sardor',
      firstName: 'Sardor',
      lastName: 'Umarov',
      phone: PhoneNumber.parse('907654321').valueOrNull!,
      role: UserRole.manager,
    );
    final groups = (await GetGroups(a.groups)()).valueOrNull!.groups;
    final r = await CreateGroup(a.groups, FixedClock(now))(
      GroupDraft(
        code: 'SIC-01',
        courseId: 'ai_creator',
        teacherId: 'u_akmal',
        branchId: 'b2',
        room: '304-xona',
        weekdays: const [2, 4],
        startMinute: 16 * 60,
        startDate: DateTime(2026, 12, 29),
        studentCount: 10,
      ),
      by: manager,
      options: opts,
      groups: groups,
    );
    final g = r.valueOrNull!;
    expect(g.versionLabel, '1.0.0');
    expect(g.lessonsTotal, 12);
  });
}
