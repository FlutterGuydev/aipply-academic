import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

AppUser _user(String id, String first, String last, UserRole role) => AppUser(
  id: id,
  firstName: first,
  lastName: last,
  phone: PhoneNumber.parse('900000000').valueOrNull!,
  role: role,
);

/// Ustoz ilovasidagi "Rivojlanish" amallari admin modullariga yetadi va
/// admin qarori ustozga qaytadi (bitta demo ombor).
void main() {
  // Chorshanba.
  final now = DateTime(2026, 12, 23, 11, 50);
  final clock = FixedClock(now);
  late DemoBackend backend;

  final madina = _user('u_madina', 'Madina', 'Karimova', UserRole.teacher);
  final sardor = _user('u_sardor', 'Sardor', 'Umarov', UserRole.manager);
  final nilufar = _user('u_nilufar', 'Nilufar', 'Saidova', UserRole.methodist);
  final shahnoza = _user(
    'u_shahnoza',
    'Shahnoza',
    'Yusupova',
    UserRole.academicLead,
  );

  setUp(() => backend = DemoBackend(clock: clock));

  Future<List<String>> staffTitles() async =>
      (await backend.notifications.notificationsFor(sardor.id)).valueOrNull!
          .map((n) => n.title)
          .toList();

  Future<List<String>> madinaTitles() async =>
      (await backend.notifications.notificationsFor(madina.id)).valueOrNull!
          .map((n) => n.title)
          .toList();

  Future<Observation> myE1() async =>
      (await GetMyEvaluations(backend.quality.myEvaluations)(madina))
          .valueOrNull!
          .firstWhere((o) => o.id == 'e1');

  group('Daraja', () {
    test("Madina: O'qituvchi, ariza qaror kutmoqda (2/2 tavsiya)", () async {
      final level = (await GetMyLevel(
        backend.teachers,
        backend.teacherRecords,
        backend.growth.promotion,
      )(madina)).valueOrNull!;
      expect(level.current, TeacherLevel.teacher);
      expect(level.application?.id, 'app_madina');
      expect(level.application?.stage, PromotionStage.awaitingDecision);
      expect(level.application?.positive, 2);
      expect(level.next?.level, TeacherLevel.master);
      expect(level.next?.application?.recommendations, 2);
    });

    test("admin tasdiqlasa — yangi daraja ustoz ilovasida", () async {
      final decided = await DecidePromotion(backend.growth.promotion)(
        'app_madina',
        approve: true,
        by: shahnoza,
      );
      expect(decided.isOk, isTrue);
      final level = (await GetMyLevel(
        backend.teachers,
        backend.teacherRecords,
        backend.growth.promotion,
      )(madina)).valueOrNull!;
      expect(level.current, TeacherLevel.master);
      expect(level.application?.stage, PromotionStage.approved);
      expect(
        level.steps.firstWhere((s) => s.state == LevelStepState.current).level,
        TeacherLevel.master,
      );
    });
  });

  group('Baholashlar', () {
    test("Madinada PE-11 yangi natija, e'tiroz muddati ochiq", () async {
      final list = (await GetMyEvaluations(backend.quality.myEvaluations)(
        madina,
      )).valueOrNull!;
      expect(list.first.id, 'e1');
      expect(list.first.status, ObservationStatus.newResult);
      expect(list.first.appealOpen(now), isTrue);
      expect(list.every((o) => o.teacherId == madina.id), isTrue);
    });

    test("e'tiroz → admin E'tirozlar → yechim ustozga qaytadi", () async {
      final r = await AppealEvaluation(backend.quality.myEvaluations, clock)(
        await myE1(),
        "Amaliy qism kuzatilmadi, guruh bilan ishlash bahosini qayta ko'ring.",
        by: madina,
      );
      expect(r.valueOrNull?.status, ObservationStatus.appealed);

      final board = (await GetObservationBoard(
        backend.quality.observations,
        clock,
      )()).valueOrNull!;
      final appeal = board.appeals().firstWhere((o) => o.id == 'e1');
      expect(appeal.appeal!.isOpen, isTrue);
      expect(board.openAppeals(), 2);
      expect(await staffTitles(), contains("Baholashga e'tiroz"));
      final profile = (await backend.teacherRecords.evaluations(madina.id))
          .valueOrNull!
          .firstWhere((e) => e.id == 'e1');
      expect(profile.status, EvaluationStatus.appealed);

      final resolved =
          await ResolveEvaluationAppeal(backend.quality.observations)(
            appeal,
            decision: AppealDecision.upheld,
            comment: "Kuzatuv to'liq dars davomida bo'lgan, ball o'zgarmaydi.",
            by: shahnoza,
          );
      expect(resolved.isOk, isTrue);
      final back = await myE1();
      expect(back.status, ObservationStatus.finalized);
      expect(back.appeal?.decision, AppealDecision.upheld);
    });

    test('qabul qilish → Yakunlangan (admin natijalarida ham)', () async {
      final r = await AcceptEvaluation(backend.quality.myEvaluations)(
        await myE1(),
        by: madina,
      );
      expect(r.valueOrNull?.status, ObservationStatus.finalized);
      final board = (await GetObservationBoard(
        backend.quality.observations,
        clock,
      )()).valueOrNull!;
      expect(
        board.results().firstWhere((o) => o.id == 'e1').status,
        ObservationStatus.finalized,
      );
      // Ikkinchi marta qabul qilinmaydi.
      expect(
        (await AcceptEvaluation(backend.quality.myEvaluations)(
          await myE1(),
          by: madina,
        )).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );
    });
  });

  group('Reja', () {
    test("boshlash va dalil → admin tasdig'i kutiladi → tasdiq", () async {
      final dev = backend.growth.development;
      expect(
        (await StartOwnGoal(dev)(
          'g4',
          by: madina,
        )).valueOrNull?.plan.goals.firstWhere((g) => g.id == 'g4').status,
        GoalStatus.inProgress,
      );

      final sent = await SubmitGoalEvidence(dev, backend.growth.goalEvidence)(
        'g3',
        'Sertifikat №112, 20.12.2026',
        by: madina,
      );
      expect(sent.isOk, isTrue);

      // Admin "Rivojlanish": maqsad tasdiq kutmoqda, dalil ko'rinadi.
      final plan = (await GetTeacherPlan(dev)(madina.id)).valueOrNull!;
      final g3 = plan.plan.goals.firstWhere((g) => g.id == 'g3');
      expect(g3.evidenceSubmitted, isTrue);
      expect(g3.evidenceNote, 'Sertifikat №112, 20.12.2026');
      expect(await staffTitles(), contains('Maqsad dalili yuborildi'));

      // Ustoz o'zi tasdiqlay olmaydi.
      expect(
        (await ChangeGoalStatus(dev)(
          madina.id,
          'g3',
          GoalStatus.approved,
          evidenceNote: 'Sertifikat №112',
          by: madina,
        )).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
      final approved = await ChangeGoalStatus(dev)(
        madina.id,
        'g3',
        GoalStatus.approved,
        evidenceNote: g3.evidenceNote,
        by: nilufar,
      );
      expect(approved.isOk, isTrue);
      final mine = (await GetMyPlan(dev)(madina)).valueOrNull!;
      expect(
        mine.goals.firstWhere((g) => g.id == 'g3').status,
        GoalStatus.approved,
      );
      expect(mine.approvedCount, 3);
    });
  });

  group('Intizom', () {
    test("Madinada bitta ish: og'zaki ogohlantirish, e'tiroz ochiq", () async {
      final list = (await GetMyDisciplineCases(backend.growth.discipline)(
        madina,
      )).valueOrNull!;
      expect(list.map((c) => c.id), ['dc7']);
      expect(list.single.measure, DisciplineMeasure.verbalWarning);
      expect(list.single.appealOpen(now), isTrue);
    });

    test("qarorga e'tiroz → admin ko'radi", () async {
      final r = await AppealOwnDecision(backend.growth.discipline, clock)(
        'dc7',
        "Hisobot vaqtida yuborilgan, platformada uzilish bo'lgan.",
        by: madina,
      );
      expect(r.valueOrNull?.status, DisciplineStatus.appealed);
      final board = (await GetDisciplineBoard(
        backend.growth.discipline,
        clock,
      )()).valueOrNull!;
      expect(board.appeals, 2);
      expect(await staffTitles(), contains("Intizom qaroriga e'tiroz"));
    });

    test("admin tushuntirish so'raydi → ustoz yozadi → olindi", () async {
      final repo = backend.growth.discipline;
      final opened = await OpenDisciplineCase(repo, clock)(
        NewDisciplineCase(
          teacherId: madina.id,
          type: DisciplineType.lateForLesson,
          incidentDate: now,
          description: 'PE-11 darsiga 15 daqiqa kechikdi, xabar berilmadi.',
        ),
        by: sardor,
      );
      final id = opened.valueOrNull!.id;
      await RequestExplanation(repo, clock)(id, by: sardor);
      expect(await madinaTitles(), contains("Tushuntirish so'raldi"));

      final r = await SubmitOwnExplanation(repo, clock)(
        id,
        'Tirbandlik sabab kechikdim, guruhga darhol uzr aytdim.',
        by: madina,
      );
      expect(r.valueOrNull?.status, DisciplineStatus.explanationReceived);
      expect(r.valueOrNull?.history.last.byName, 'Madina Karimova');
      expect(await staffTitles(), contains('Tushuntirish olindi'));

      // Boshqa ustozning ishiga yozib bo'lmaydi.
      expect(
        (await SubmitOwnExplanation(repo, clock)(
          'dc2',
          'Tirbandlik sabab kechikdim, guruhga darhol uzr aytdim.',
          by: madina,
        )).failureOrNull,
        isA<PermissionDeniedFailure>(),
      );
    });
  });
}
