import 'package:domain/domain.dart';
import 'package:test/test.dart';

/// Etap dasturlari: katalog (TZ 1–2-bo'lim) va reja dvigateli.
void main() {
  final now = DateTime(2026, 12, 23, 11, 50);

  CareerEnrollment enrol(
    TeacherLevel level, {
    required int daysAgo,
    int groups = 0,
  }) => CareerEnrollment(
    teacherId: 't1',
    fullName: 'Test Ustoz',
    level: level,
    status: TeacherStatus.active,
    branchId: 'b1',
    stageStart: now.dateOnly.subtract(Duration(days: daysAgo)),
    groupCount: groups,
  );

  StageAgenda build(
    CareerEnrollment e, [
    CareerProgress p = const CareerProgress(teacherId: 't1'),
  ]) => ProgramEngine.build(enrollment: e, progress: p, now: now);

  group('Katalog', () {
    test('etaplar: muddat, oylik, guruh, test', () {
      expect(TeacherLevel.candidate.durationDays, 14);
      expect(TeacherLevel.assistant.salary, 4000000);
      expect(TeacherLevel.teacher.salary, 7000000);
      expect(TeacherLevel.master.salary, 8500000);
      expect(TeacherLevel.dictator.salary, 11000000);
      expect(TeacherLevel.dictatorPro.salaryUsd, 1000);
      expect(TeacherLevel.candidate.testCadence, TestCadence.daily);
      expect(TeacherLevel.assistant.testCadence, TestCadence.weekly);
      expect(TeacherLevel.values.every((l) => l.maxGroups <= 6), isTrue);
      expect(TeacherLevel.teacher.requiresProject, isTrue);
      expect(TeacherLevel.master.requiresProject, isTrue);
    });

    test('kandidat: 14 kun, har kuni A/B/C/D', () {
      expect(StageCatalog.candidateDays, hasLength(14));
      expect(
        StageCatalog.of(TeacherLevel.candidate).duties.map((d) => d.kind),
        [
          AgendaKind.video,
          AgendaKind.attendLesson,
          AgendaKind.methodology,
          AgendaKind.test,
        ],
      );
    });

    test("assistent va o'qituvchi kvotalari, ochiq savollar", () {
      final a = StageCatalog.of(TeacherLevel.assistant);
      expect(a.totalWeeks, 9);
      expect(
        a.duties.firstWhere((d) => d.kind == AgendaKind.teachGroups).agreed,
        isFalse,
      );
      final t = StageCatalog.of(TeacherLevel.teacher);
      expect(
        t.duties.firstWhere((d) => d.kind == AgendaKind.material).perWeek,
        3,
      );
      expect(
        t.duties.firstWhere((d) => d.kind == AgendaKind.videoLesson).perWeek,
        3,
      );
      final m = StageCatalog.of(TeacherLevel.master);
      expect(m.duties.map((d) => d.kind), contains(AgendaKind.review));
      final d = StageCatalog.of(TeacherLevel.dictator);
      expect(
        d.duties.firstWhere((x) => x.kind == AgendaKind.aiInnovation).agreed,
        isFalse,
      );
    });
  });

  group('Reja dvigateli', () {
    test('kandidat 6-kun: bugungi 4 band, o\'tgan kunlar kechikkan', () {
      final a = build(enrol(TeacherLevel.candidate, daysAgo: 5));
      expect(a.dayIndex, 6);
      expect(a.daysLeft, 9);
      expect(a.items.map((i) => i.id), [
        'candidate.d6.video',
        'candidate.d6.lesson',
        'candidate.d6.method',
        'candidate.d6.test',
      ]);
      // 5 kun × 4 band.
      expect(a.overdue, hasLength(20));
      expect(
        a.warnings,
        containsAll([
          const CareerWarning(CareerWarningKind.ksBehind, 5),
          const CareerWarning(CareerWarningKind.overdue, 20),
        ]),
      );
      expect(a.testPeriodKey, 'candidate.d6');
    });

    test('kandidat: test bandi faqat o\'tilgan test bilan yopiladi', () {
      final p = CareerProgress(
        teacherId: 't1',
        completions: const {'candidate.d1.video': 1, 'candidate.d1.lesson': 1},
        tests: [
          StageTestResult(
            periodKey: 'candidate.d1',
            correct: 3,
            total: 5,
            takenAt: now,
            attempt: 1,
          ),
        ],
      );
      final a = build(enrol(TeacherLevel.candidate, daysAgo: 0), p);
      expect(a.items[0].isDone, isTrue);
      expect(a.items[3].isDone, isFalse); // 60% < 70%
      expect(a.progress, 0.5);
      expect(a.items[3].markable, isFalse);
    });

    test('kandidat rejasi: 14 kun, mini-dars, test hajmi, tadbir', () {
      final days = StageCatalog.candidateDays;
      expect(days.map((d) => d.questionCount).toSet(), {10, 20, 30});
      expect(days[6].questionCount, 20);
      expect(days[13].testTitle, 'Yakuniy test');
      expect(days[13].ksPercent, 100);
      expect(days.where((d) => d.miniLesson).single.day, 13);
      expect(StageCatalog.observationChecklist, hasLength(5));

      final at = now.dateOnly.subtract(const Duration(days: 12));
      final hint = LessonHint(
        teacherName: 'Nilufar Saidova',
        teacherLevel: TeacherLevel.master,
        groupCode: 'PE-16',
        room: '205-xona',
        startsAt: now.dateOnly.add(const Duration(hours: 14)),
        miniLesson: true,
      );
      final a = build(
        enrol(TeacherLevel.candidate, daysAgo: 12),
        CareerProgress(teacherId: 't1', lessonPlan: {13: hint}),
      );
      expect(a.dayIndex, 13);
      expect(a.items[1].title, 'B. Mini-dars (15 daqiqa)');
      expect(
        a.items[1].detail,
        'PE-16, 205-xona, soat 14:00 · baholaydi: Nilufar Saidova (Master)',
      );
      expect(a.items[3].title, 'D. Kunlik test');
      expect(a.event, 'Mini-dars bahosi');
      expect(a.plan, hasLength(14));
      expect(a.plan.first.date, at);
      expect(a.plan[11].state, PlanDayState.past);
      expect(a.plan[12].state, PlanDayState.today);
      expect(a.plan[13].state, PlanDayState.upcoming);
      expect(a.plan[12].lesson, hint);
    });

    test("kandidat o'tish mezonlari: KS, test o'rtachasi, soat, mini-dars", () {
      StageTestResult t(int d, int correct, int total) => StageTestResult(
        periodKey: 'candidate.d$d',
        correct: correct,
        total: total,
        takenAt: now,
        attempt: 1,
      );
      final a = build(
        enrol(TeacherLevel.candidate, daysAgo: 2),
        CareerProgress(
          teacherId: 't1',
          completions: const {
            'candidate.d1.video': 1,
            'candidate.d1.lesson': 1,
            'candidate.d2.lesson': 1,
          },
          // 1-kun: eng yaxshisi 90%, 2-kun: 60% → o'rtacha 75%.
          tests: [t(1, 5, 10), t(1, 9, 10), t(2, 6, 10)],
          miniLessonScore: 82,
        ),
      );
      final c = {for (final x in a.criteria) x.kind: x};
      expect(c[CandidateCriterionKind.ksVideos]!.value, 7);
      expect(c[CandidateCriterionKind.testAverage]!.value, 75);
      expect(c[CandidateCriterionKind.testAverage]!.met, isTrue);
      expect(c[CandidateCriterionKind.lessonHours]!.value, 4);
      expect(c[CandidateCriterionKind.lessonHours]!.target, 28);
      expect(c[CandidateCriterionKind.miniLesson]!.met, isTrue);
      expect(c[CandidateCriterionKind.leadDecision]!.value, isNull);
      expect(a.plan.first.state, PlanDayState.past);
    });

    test('kandidat oxirgi kuni: KS 100% bo\'lmasa — ogohlantirish', () {
      final a = build(
        enrol(TeacherLevel.candidate, daysAgo: 13),
        CareerProgress(
          teacherId: 't1',
          completions: {for (var d = 1; d <= 12; d++) 'candidate.d$d.video': 1},
        ),
      );
      expect(a.ksDone, 12);
      expect(
        a.warnings,
        contains(const CareerWarning(CareerWarningKind.ksIncomplete, 2)),
      );
    });

    test('assistent: haftalik kvota, qo\'shimcha dars turi almashadi', () {
      final a = build(enrol(TeacherLevel.assistant, daysAgo: 7));
      expect(a.weekIndex, 2);
      final extra = a.items.firstWhere((i) => i.kind == AgendaKind.extraLesson);
      expect(extra.quota, 2);
      expect(extra.extraType, StageCatalog.extraRotation[1]);
      expect(extra.id, 'assistant.w2.extra');
      // O'tgan hafta bajarilmagan, belgilanadigan bandlar + test.
      expect(a.overdue.map((i) => i.id), contains('assistant.w1.test'));
      expect(a.standing.single.kind, AgendaKind.teachGroups);
      // Assistentda KS videolari tugagan bo'lishi kerak.
      expect(
        a.warnings.map((w) => w.kind),
        contains(CareerWarningKind.ksIncomplete),
      );
    });

    test("o'qituvchi: AI videolari tugasa band chiqmaydi; guruh chegarasi", () {
      final done = build(
        enrol(TeacherLevel.teacher, daysAgo: 10, groups: 7),
        const CareerProgress(teacherId: 't1', ksBase: 14, aiBase: 16),
      );
      expect(
        done.items.any((i) => i.kind == AgendaKind.aiCourseVideo),
        isFalse,
      );
      expect(
        done.warnings,
        contains(const CareerWarning(CareerWarningKind.groupsOverLimit, 1)),
      );
      final material = done.items.firstWhere(
        (i) => i.kind == AgendaKind.material,
      );
      expect(material.completedElsewhere, isTrue);
      expect(material.markable, isFalse);

      final behind = build(
        enrol(TeacherLevel.teacher, daysAgo: 10),
        const CareerProgress(teacherId: 't1', ksBase: 14, aiBase: 10),
      );
      expect(
        behind.items.any((i) => i.kind == AgendaKind.aiCourseVideo),
        isTrue,
      );
    });

    test("o'qituvchi 6 oydan oshsa — etap muddati tugagan", () {
      final a = build(
        enrol(TeacherLevel.teacher, daysAgo: 200),
        const CareerProgress(teacherId: 't1', ksBase: 14, aiBase: 16),
      );
      expect(a.daysLeft, 0);
      expect(
        a.warnings,
        contains(const CareerWarning(CareerWarningKind.stageOver)),
      );
      // Hafta raqami dastur haftalari bilan cheklanadi.
      expect(a.testPeriodKey, 'teacher.w26');
    });

    test('Diktator Level 2: muddat yo\'q', () {
      final a = build(enrol(TeacherLevel.dictatorPro, daysAgo: 400));
      expect(a.daysLeft, isNull);
      expect(a.weekIndex, 58);
      // Faqat o'tgan hafta testi kechikkan; muddat ogohlantirishi yo'q.
      expect(a.warnings, [const CareerWarning(CareerWarningKind.overdue, 1)]);
    });
  });
}
