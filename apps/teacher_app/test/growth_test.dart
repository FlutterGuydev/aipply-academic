import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teacher_app/app/teacher_app.dart';

/// "Rivojlanish" tabi: ustoz amallari admin modullariga yetadi.
void main() {
  // Chorshanba, 23.12.2026.
  final now = DateTime(2026, 12, 23, 11, 50);
  final clock = FixedClock(now);
  final sardor = AppUser(
    id: 'u_sardor',
    firstName: 'Sardor',
    lastName: 'Umarov',
    phone: PhoneNumber.parse('907654321').valueOrNull!,
    role: UserRole.manager,
  );

  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(clock: clock),
      audience: AppAudience.teacherApp,
      clock: clock,
    );
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> login(WidgetTester tester) async {
    // Telefon kengligi (393), balandlik katta — sahifa bir ekranda.
    tester.view.physicalSize = const Size(393 * 3, 2000 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TeacherApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '901234567');
    await tester.tap(find.text('Kod olish'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), DemoStore.loginCode);
    await settle(tester);
  }

  Future<void> reveal(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final f = find.byKey(ValueKey(key));
    await reveal(tester, f);
    await tester.tap(f);
    await settle(tester);
  }

  Future<void> type(WidgetTester tester, String key, String text) async {
    final f = find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(TextField),
    );
    await reveal(tester, f);
    await tester.enterText(f, text);
    await tester.pump();
  }

  Future<void> openNav(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AmsBottomBar),
        matching: find.text(label),
      ),
    );
    await settle(tester);
  }

  Future<void> openSection(WidgetTester tester, String label) async {
    final tab = find.descendant(
      of: find.byKey(const ValueKey('growth-tabs')),
      matching: find.text(label),
    );
    await reveal(tester, tab);
    await tester.tap(tab);
    await settle(tester);
  }

  Finder badge(String key, String label) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.text(label),
    matchRoot: true,
  );

  testWidgets('daraja va KPI: ariza qaror kutmoqda, 6 oylik dinamika', (
    tester,
  ) async {
    await login(tester);
    await openNav(tester, 'Rivojlanish');

    expect(badge('growth-level', "O'qituvchi"), findsOneWidget);
    expect(badge('application-stage', 'Qaror kutmoqda'), findsOneWidget);
    expect(find.text('Tavsiyalar · 2/2'), findsOneWidget);
    expect(find.text('Talablar · 7/7 bajarildi'), findsOneWidget);
    expect(find.text("Daraja yo'li"), findsOneWidget);

    await openSection(tester, 'KPI');
    expect(badge('kpi-score', '85,9'), findsOneWidget);
    expect(find.text("+2,8 o'tgan oyga nisbatan"), findsOneWidget);
    expect(find.byType(AmsColumnChart), findsOneWidget);
    expect(find.text('Hisobot va intizom'), findsOneWidget);
    expect(find.text("KPI o'zi qaror qilmaydi"), findsOneWidget);
    // Intizom ishi bor — bo'lim ko'rinadi.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('growth-tabs')),
        matching: find.text('Intizom'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets("baholash: qisqa e'tiroz rad, to'liq e'tiroz admin'ga", (
    tester,
  ) async {
    await login(tester);
    await openNav(tester, 'Rivojlanish');
    await openSection(tester, 'Baholash');

    expect(badge('evaluation-status-e1', 'Yangi natija'), findsOneWidget);
    await tapKey(tester, 'evaluation-e1');
    expect(find.text('Mezonlar'), findsOneWidget);
    expect(find.text('Baholovchi izohi'), findsOneWidget);
    expect(find.textContaining("E'tiroz muddati:"), findsOneWidget);

    await tapKey(tester, 'evaluation-appeal');
    await type(tester, 'evaluation-appeal-text', 'Rozi emasman');
    await tapKey(tester, 'evaluation-appeal-send');
    expect(find.text('Kamida 20 belgi yozing.'), findsOneWidget);

    await type(
      tester,
      'evaluation-appeal-text',
      "Amaliy qism kuzatilmadi, guruh bilan ishlash bahosini qayta ko'ring.",
    );
    await tapKey(tester, 'evaluation-appeal-send');
    expect(find.text("E'tiroz yuborildi"), findsOneWidget);
    expect(badge('evaluation-status-e1', "E'tiroz"), findsOneWidget);

    // Admin › Sifat nazorati › E'tirozlar.
    final board = await tester.runAsync(() => GetIt.I<GetObservationBoard>()());
    final e1 = board!.valueOrNull!.appeals().firstWhere((o) => o.id == 'e1');
    expect(e1.appeal!.isOpen, isTrue);
    expect(e1.status, ObservationStatus.appealed);
  });

  testWidgets('baholash: qabul qilish → Yakunlangan', (tester) async {
    await login(tester);
    await openNav(tester, 'Rivojlanish');
    await openSection(tester, 'Baholash');

    await tapKey(tester, 'evaluation-e1');
    await tapKey(tester, 'evaluation-accept');
    expect(find.text('Natija qabul qilindi'), findsOneWidget);
    expect(badge('evaluation-status-e1', 'Yakunlangan'), findsOneWidget);
    await tapKey(tester, 'evaluation-e1');
    expect(find.byKey(const ValueKey('evaluation-accept')), findsNothing);
  });

  testWidgets("reja: boshlash va dalil — admin tasdig'ini kutadi", (
    tester,
  ) async {
    await login(tester);
    await openNav(tester, 'Rivojlanish');
    await openSection(tester, 'Reja');

    expect(find.text('4 maqsaddan 2 tasi tasdiqlangan'), findsOneWidget);
    expect(find.text('Mentor izohi'), findsOneWidget);

    await tapKey(tester, 'goal-start-g4');
    expect(find.text('Maqsad bajarilmoqda'), findsOneWidget);
    expect(badge('goal-status-g4', 'Bajarilmoqda'), findsOneWidget);

    await tapKey(tester, 'goal-evidence-g3');
    await type(tester, 'goal-evidence-text', 'Tayyor');
    await tapKey(tester, 'goal-evidence-send');
    expect(find.text('Kamida 10 belgi yozing.'), findsOneWidget);
    await type(tester, 'goal-evidence-text', 'Sertifikat №112, 20.12.2026');
    await tapKey(tester, 'goal-evidence-send');
    expect(find.text('Dalil tekshiruvga yuborildi'), findsOneWidget);
    expect(badge('goal-status-g3', 'Tasdiq kutmoqda'), findsOneWidget);
    expect(find.byKey(const ValueKey('goal-evidence-g3')), findsNothing);

    // Admin "Rivojlanish": tasdiq kutayotgan maqsad.
    final plan = await tester.runAsync(
      () => GetIt.I<GetTeacherPlan>()('u_madina'),
    );
    final g3 = plan!.valueOrNull!.plan.goals.firstWhere((g) => g.id == 'g3');
    expect(g3.evidenceSubmitted, isTrue);
    expect(g3.status, GoalStatus.inProgress);
  });

  testWidgets("intizom: tushuntirish yozish va qarorga e'tiroz", (
    tester,
  ) async {
    await login(tester);
    // Admin: menejer ish ochib, tushuntirish so'raydi.
    await tester.runAsync(() async {
      final opened = await GetIt.I<OpenDisciplineCase>()(
        NewDisciplineCase(
          teacherId: 'u_madina',
          type: DisciplineType.lateForLesson,
          incidentDate: now,
          description: 'PE-11 darsiga 15 daqiqa kechikdi, xabar berilmadi.',
        ),
        by: sardor,
      );
      await GetIt.I<RequestExplanation>()(opened.valueOrNull!.id, by: sardor);
    });

    await openNav(tester, 'Rivojlanish');
    await openSection(tester, 'Intizom');
    expect(badge('case-status-dc_new_0', "Tushuntirish so'ralgan"), findsOne);

    await tapKey(tester, 'case-dc_new_0');
    await type(tester, 'case-explanation-text', 'Uzr, kechikdim');
    await tapKey(tester, 'case-explanation-send');
    expect(find.text('Kamida 20 belgi yozing.'), findsOneWidget);
    await type(
      tester,
      'case-explanation-text',
      'Tirbandlik sabab kechikdim, guruhga darhol uzr aytdim.',
    );
    await tapKey(tester, 'case-explanation-send');
    expect(find.text('Tushuntirish yuborildi'), findsOneWidget);
    expect(badge('case-status-dc_new_0', 'Tushuntirish olindi'), findsOne);

    await tapKey(tester, 'case-dc7');
    await type(
      tester,
      'case-appeal-text',
      "Hisobot vaqtida yuborilgan, platformada uzilish bo'lgan.",
    );
    await tapKey(tester, 'case-appeal-send');
    expect(find.text("E'tiroz yuborildi"), findsOneWidget);
    expect(badge('case-status-dc7', "E'tiroz"), findsOneWidget);

    final c = await tester.runAsync(
      () => GetIt.I<GetDisciplineCase>()('dc_new_0'),
    );
    expect(c!.valueOrNull!.status, DisciplineStatus.explanationReceived);
  });

  testWidgets("profil › Daraja → Rivojlanish; qorong'i mavzu", (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await login(tester);
    await openNav(tester, 'Profil');
    await tester.tap(find.text('Daraja'));
    await settle(tester);
    expect(find.text("Daraja yo'li"), findsOneWidget);

    for (final s in ['KPI', 'Baholash', 'Reja', 'Intizom', 'Daraja']) {
      await openSection(tester, s);
      expect(tester.takeException(), isNull);
    }
    await openSection(tester, 'Intizom');
    await tapKey(tester, 'case-dc7');
    expect(find.text('Tarix'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
