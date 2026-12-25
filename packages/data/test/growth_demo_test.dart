import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

AppUser _staff(String id, String first, String last, UserRole role) => AppUser(
  id: id,
  firstName: first,
  lastName: last,
  phone: PhoneNumber.parse('900000000').valueOrNull!,
  role: role,
);

void main() {
  // Chorshanba.
  final now = DateTime(2026, 12, 23, 11, 50);
  final clock = FixedClock(now);
  late DemoBackend backend;

  final sardor = _staff('u_sardor', 'Sardor', 'Umarov', UserRole.manager);
  final nilufar = _staff('u_nilufar', 'Nilufar', 'Saidova', UserRole.methodist);
  final shahnoza = _staff(
    'u_shahnoza',
    'Shahnoza',
    'Yusupova',
    UserRole.academicLead,
  );

  setUp(() => backend = DemoBackend(clock: FixedClock(now)));

  Future<List<String>> activityTitles(String id) async =>
      (await backend.teacherRecords.activity(
        id,
        since: now.subtract(const Duration(days: 1)),
      )).valueOrNull!.map((a) => a.title).toList();

  group('Daraja oshirish (demo)', () {
    test("bo'limlar: Madina qaror kutmoqda, Zilola ko'rilmoqda", () async {
      final board = (await GetPromotionBoard(
        backend.growth.promotion,
      )()).valueOrNull!;
      expect(
        board.of(PromotionStage.awaitingDecision).map((a) => a.teacherName),
        ['Madina Karimova'],
      );
      expect(board.of(PromotionStage.review).map((a) => a.teacherName), [
        'Zilola Ergasheva',
      ]);
      expect(board.finished.map((a) => a.id), ['app_rustam', 'app_kamola']);
      final rustam = board.all.firstWhere((a) => a.id == 'app_rustam');
      expect(rustam.reapplyFrom, isNotNull);
    });

    test('Zilola: ochiq ariza profilga uzatiladi', () async {
      backend.growth; // modul holati quriladi
      final profile = (await backend.teachers.profile('u_zilola')).valueOrNull!;
      expect(profile.application?.target, TeacherLevel.teacher);
      expect(profile.application?.recommendations, 1);
    });

    test(
      'Shahnoza Madinani tasdiqlaydi: daraja, daraja yo\'li, faoliyat',
      () async {
        final r = await DecidePromotion(backend.growth.promotion)(
          'app_madina',
          approve: true,
          by: shahnoza,
        );
        expect(r.valueOrNull?.stage, PromotionStage.approved);

        final profile = (await backend.teachers.profile('u_madina'))
            .valueOrNull!;
        expect(profile.summary.level, TeacherLevel.master);
        expect(profile.application, isNull);
        expect(profile.levelSince, now);

        final history = (await backend.teacherRecords.levelHistory('u_madina'))
            .valueOrNull!;
        expect(history.last.level, TeacherLevel.master);
        expect(history.last.note, contains('Shahnoza Yusupova'));
        expect(history[history.length - 2].to, now);

        expect(
          await activityTitles('u_madina'),
          contains("Master darajasi tasdiqlandi"),
        );

        // Ikkinchi marta qaror berilmaydi.
        final again = await DecidePromotion(backend.growth.promotion)(
          'app_madina',
          approve: false,
          note: 'Qayta ko\'rib chiqish kerak, dalillar yetarli emas.',
          by: shahnoza,
        );
        expect(again.failureOrNull, isA<InvalidTransitionFailure>());
      },
    );

    test("Zilola: Shahnoza tavsiya beradi, lekin talab bajarilmagan", () async {
      final rec = await RecordRecommendation(backend.growth.promotion)(
        'app_zilola',
        RecommendationVerdict.recommend,
        "Darslari tartibli, ochiq darsdan so'ng tasdiqlash mumkin.",
        by: shahnoza,
      );
      expect(rec.valueOrNull?.stage, PromotionStage.awaitingDecision);
      final decide = await DecidePromotion(backend.growth.promotion)(
        'app_zilola',
        approve: true,
        by: shahnoza,
      );
      expect(
        decide.failureOrNull,
        const RuleFailure(PromotionRule.requirementsNotMet),
      );
      final profile = (await backend.teachers.profile('u_zilola')).valueOrNull!;
      expect(profile.application?.recommendations, 2);
    });

    test('baholovchi biriktirish: variantlar va takror', () async {
      final repo = backend.growth.promotion;
      final app = (await repo.application('app_zilola')).valueOrNull!;
      final options = (await GetEvaluatorOptions(repo)(app)).valueOrNull!;
      expect(options.map((o) => o.name), isNot(contains('Nilufar Saidova')));
      expect(options.map((o) => o.name), contains('Dilnoza Rahimova'));
      final r = await AssignPromotionEvaluator(repo)(
        'app_zilola',
        options.firstWhere((o) => o.name == 'Dilnoza Rahimova'),
        by: nilufar,
      );
      expect(r.valueOrNull?.evaluators, hasLength(3));
      final byManager = await AssignPromotionEvaluator(repo)(
        'app_zilola',
        options.first,
        by: sardor,
      );
      expect(byManager.failureOrNull, const PermissionDeniedFailure());
    });
  });

  group('Rivojlanish (demo)', () {
    test("ko'rsatkichlar va tartib", () async {
      final o = (await GetGrowthOverview(
        backend.growth.development,
        clock,
      )()).valueOrNull!;
      expect(o.plans, isNotEmpty);
      expect(o.withPlan, o.plans.length - 1); // Shahzodada reja yo'q
      expect(o.overdueGoals, 2);
      expect(o.plans.first.health(now), PlanHealth.behind);
      final madina = o.plans.firstWhere((p) => p.teacherId == 'u_madina');
      expect('${madina.done}/${madina.total}', '2/4');
    });

    test("maqsad qo'shish va tasdiqlash profilda ko'rinadi", () async {
      final repo = backend.growth.development;
      final added = await AddDevelopmentGoal(repo, clock)(
        'u_madina',
        NewGoal(
          title: 'Ochiq dars tahlili',
          evidence: 'Metodist xulosasi',
          dueDate: now.add(const Duration(days: 10)),
        ),
        by: sardor,
      );
      expect(added.valueOrNull?.total, 5);
      final g3 = await ChangeGoalStatus(repo)(
        'u_madina',
        'g3',
        GoalStatus.approved,
        evidenceNote: 'Sertifikat №112, 23.12.2026',
        by: nilufar,
      );
      expect(g3.valueOrNull?.done, 3);

      final plan = (await backend.teacherRecords.developmentPlan('u_madina'))
          .valueOrNull!;
      expect(plan.goals, hasLength(5));
      expect(
        plan.goals.firstWhere((g) => g.id == 'g3').evidenceNote,
        'Sertifikat №112, 23.12.2026',
      );
      expect(
        await activityTitles('u_madina'),
        containsAll([
          "Rivojlanish rejasiga maqsad qo'shildi",
          'Rivojlanish maqsadi tasdiqlandi',
        ]),
      );
    });

    test('mentor izohi va suhbat sanasi', () async {
      final r = await UpdateMentorNote(backend.growth.development, clock)(
        'u_madina',
        note: "Amaliy qismga ko'proq vaqt ajrating.",
        nextMeeting: now.add(const Duration(days: 2)),
        by: shahnoza,
      );
      expect(
        r.valueOrNull?.plan.mentorNote,
        "Amaliy qismga ko'proq vaqt ajrating.",
      );
      expect(r.valueOrNull?.plan.nextMeeting, now.add(const Duration(days: 2)));
    });
  });

  group('Intizom (demo)', () {
    test('7 ta ish turli holatda', () async {
      final b = (await GetDisciplineBoard(
        backend.growth.discipline,
        clock,
      )()).valueOrNull!;
      expect(b.cases, hasLength(7));
      expect(b.of(DisciplineTab.active), hasLength(3));
      // dc4 (Otabek), dc7 (Madina — ustoz ilovasi) va dc5 e'tirozda.
      expect(b.of(DisciplineTab.decided), hasLength(3));
      expect(b.of(DisciplineTab.closed), hasLength(1));
      expect(b.overdueExplanations, 1);
      expect(b.appeals, 1);
    });

    test("to'liq oqim: ochish → tushuntirish → qaror → yopish", () async {
      final repo = backend.growth.discipline;
      final opened = await OpenDisciplineCase(repo, clock)(
        NewDisciplineCase(
          teacherId: 'u_rustam',
          type: DisciplineType.lateForLesson,
          incidentDate: now,
          description: 'PE-08 darsiga 15 daqiqa kechikdi, xabar berilmadi.',
        ),
        by: sardor,
      );
      final id = opened.valueOrNull!.id;
      final requested = await RequestExplanation(repo, clock)(id, by: sardor);
      // Chorshanba + 2 ish kuni → juma, kun oxiri.
      expect(
        requested.valueOrNull?.explanationDue,
        DateTime(2026, 12, 25, 23, 59),
      );
      final early = await DecideDisciplineCase(repo, clock)(
        id,
        DisciplineMeasure.verbalWarning,
        'Kechikish takrorlanmasligi eslatildi, ogohlantirildi.',
        by: sardor,
      );
      expect(
        early.failureOrNull,
        const RuleFailure(DisciplineRule.explanationPending),
      );
      await RecordExplanation(repo)(
        id,
        'Tirbandlik sabab kechikdim, uzr.',
        by: sardor,
      );
      final decided = await DecideDisciplineCase(repo, clock)(
        id,
        DisciplineMeasure.verbalWarning,
        'Kechikish takrorlanmasligi eslatildi, ogohlantirildi.',
        by: sardor,
      );
      expect(decided.valueOrNull?.status, DisciplineStatus.decided);
      final closed = await CloseDisciplineCase(repo)(id, by: sardor);
      expect(closed.valueOrNull?.status, DisciplineStatus.closed);
      expect(closed.valueOrNull?.history, hasLength(5));
      expect(
        await activityTitles('u_rustam'),
        containsAll([
          'Intizom ishi ochildi',
          "Intizom ishi bo'yicha qaror: Og'zaki ogohlantirish",
        ]),
      );
    });

    test("e'tiroz: chora bekor qilinadi", () async {
      final r = await ResolveDisciplineAppeal(backend.growth.discipline)(
        'dc5',
        keep: false,
        note: 'Yozishma to\'liq nusxasi kontekstni tasdiqladi.',
        by: shahnoza,
      );
      expect(r.valueOrNull?.status, DisciplineStatus.closed);
      expect(r.valueOrNull?.effectiveMeasure, DisciplineMeasure.none);
    });
  });
}
