import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teacher_app/app/teacher_app.dart';

/// Vaqtni test ichida surish uchun (belgi oynasi).
final class _Clock implements Clock {
  _Clock(this.t);
  DateTime t;
  @override
  DateTime now() => t;
}

/// "Imtihon va loyiha" sahifasi va darsga kirish belgisi.
void main() {
  // Chorshanba, 23.12.2026.
  final now = DateTime(2026, 12, 23, 11, 50);
  late _Clock clock;
  final shahnoza = AppUser(
    id: 'u_shahnoza',
    firstName: 'Shahnoza',
    lastName: 'Yusupova',
    phone: PhoneNumber.parse('935550011').valueOrNull!,
    role: UserRole.academicLead,
  );

  setUp(() async {
    await GetIt.I.reset();
    clock = _Clock(now);
    GetIt.I.registerSingleton<LessonDraftStore>(MemoryLessonDraftStore());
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
    tester.view.physicalSize = const Size(393 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TeacherApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '901234567');
    await tester.tap(find.text('Kod olish'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), DemoStore.loginCode);
    await settle(tester);
    // Bosh sahifa bo'limlari o'z ma'lumotini keyin yuklaydi.
    await settle(tester);
  }

  Future<void> reveal(WidgetTester tester, Finder f) async {
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        f,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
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

  testWidgets("bosh sahifadan: urinishlar tarixi va loyiha holati", (
    tester,
  ) async {
    await login(tester);

    expect(find.text('Loyiha tekshiruvda'), findsOneWidget);
    await tapKey(tester, 'home-exams');

    expect(find.text('Imtihon va loyiha'), findsOneWidget);
    expect(find.text("O'qituvchi → Master"), findsOneWidget);
    expect(find.text("Imtihondan o'tilgan"), findsOneWidget);
    expect(find.text('Yiqildi'), findsOneWidget);
    expect(find.text("O'tdi"), findsOneWidget);
    expect(find.text('Tekshiruvda'), findsOneWidget);
    expect(find.text('Natija tekshiruvda'), findsOneWidget);
    expect(find.textContaining('6 oylik davrda 3 ta urinish'), findsOneWidget);

    await tester.tap(find.byTooltip('Orqaga'));
    await settle(tester);
    await openNav(tester, 'Profil');
    await tapKey(tester, 'profile-exams');
    expect(find.text("O'qituvchi → Master"), findsOneWidget);
  });

  testWidgets("qaytarilgan loyiha: xato havola, so'ng qayta yuborish", (
    tester,
  ) async {
    await tester.runAsync(
      () => GetIt.I<ReviewStageProject>()(
        'pr_madina',
        accept: false,
        comment: "Pilot dars fikrlarini jadval ko'rinishida qo'shing",
        by: shahnoza,
      ),
    );
    await login(tester);

    expect(find.text('Loyiha qaytarildi'), findsOneWidget);
    await tapKey(tester, 'home-exams');
    expect(find.text('Qayta ishlashga qaytarildi'), findsOneWidget);

    await type(tester, 'project-link', 'drive');
    await type(tester, 'project-note', 'Qisqa');
    await tapKey(tester, 'project-submit');
    expect(find.text("To'liq havola kiriting: https://…"), findsOneWidget);
    expect(find.text('Kamida 20 belgi yozing.'), findsOneWidget);

    await type(tester, 'project-link', 'https://drive.google.com/fikrlar');
    await type(
      tester,
      'project-note',
      "Pilot dars fikrlari jadvalga o'tkazildi va papkaga qo'shildi",
    );
    await tapKey(tester, 'project-submit');
    expect(find.text('Loyiha tekshiruvga yuborildi'), findsOneWidget);
    expect(find.text('Tekshiruvda'), findsOneWidget);
  });

  testWidgets("darsga keldim: oyna ochilgach belgi qo'yiladi", (tester) async {
    await login(tester);
    await openNav(tester, 'Jadval');

    // Hali erta — tugma yo'q, izoh bor.
    await tapKey(tester, 'lesson-l_pe11_12');
    expect(find.byKey(const ValueKey('lesson-checkin')), findsNothing);
    expect(
      find.text('Kelganingizni darsdan 30 daqiqa oldin belgilaysiz.'),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(20, 20));
    await settle(tester);

    // Darsdan 10 daqiqa oldin.
    final lesson = (await tester.runAsync(
      () => GetIt.I<LessonRepository>().lessonsForTeacher('u_madina', now),
    ))!.valueOrNull!.firstWhere((l) => l.id == 'l_pe11_12');
    clock.t = lesson.startsAt.subtract(const Duration(minutes: 10));
    await tapKey(tester, 'lesson-l_pe11_12');
    await tapKey(tester, 'lesson-checkin');
    expect(find.text("Belgi qo'yildi"), findsOneWidget);
    expect(find.byKey(const ValueKey('lesson-checkin-done')), findsOneWidget);
    expect(find.text("O'z vaqtida"), findsOneWidget);
  });
}
