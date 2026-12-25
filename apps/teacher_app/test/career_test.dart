import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
// Demo javob kaliti faqat testlar uchun.
// ignore: implementation_imports
import 'package:data/src/modules/career_backend.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teacher_app/app/teacher_app.dart';

/// Etap dasturi: bosh sahifadagi reja, band belgilash, haftalik test.
void main() {
  // Chorshanba, 23.12.2026, 11:50.
  final now = DateTime(2026, 12, 23, 11, 50);
  final clock = FixedClock(now);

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

  Future<void> login(WidgetTester tester, [String phone = '901234567']) async {
    tester.view.physicalSize = const Size(393 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TeacherApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), phone);
    await tester.tap(find.text('Kod olish'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), DemoStore.loginCode);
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

  Future<void> tapFinder(WidgetTester tester, Finder f) async {
    await reveal(tester, f);
    await tester.tap(f);
    await settle(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) =>
      tapFinder(tester, find.byKey(ValueKey(key)));

  testWidgets('bosh sahifa: haftalik reja → etap dasturi, band belgilash', (
    tester,
  ) async {
    await login(tester);

    // Bosh sahifa: o'qituvchi, shu haftalik reja.
    expect(find.text('Bu haftalik reja'), findsOneWidget);
    expect(find.textContaining("O'qituvchi ·"), findsOneWidget);
    expect(find.text('0/4'), findsOneWidget);

    await tapFinder(tester, find.text('Etap dasturi').first);
    expect(find.text("3-etap: O'qituvchi"), findsOneWidget);
    expect(find.text("7 000 000 so'm"), findsOneWidget);
    expect(find.text('26-hafta, jami 26'), findsOneWidget);
    expect(
      find.text('Etap muddati tugadi: imtihon yoki keyingi etap'),
      findsOneWidget,
    );
    expect(find.text('2/3'), findsOneWidget); // material

    // Material o'z bo'limida topshiriladi.
    await tapKey(tester, 'agenda-teacher.w26.material');
    expect(find.text("Bo'limni ochish"), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await settle(tester);

    // Kurs topish bandi shu yerda belgilanadi.
    await tapKey(tester, 'agenda-teacher.w26.self');
    await tapKey(tester, 'agenda-mark-done');
    expect(find.text('Bajarildi'), findsWidgets);

    final agenda = await tester.runAsync(
      () => GetIt.I<GetTeacherAgenda>()('u_madina'),
    );
    expect(agenda!.valueOrNull!.item('teacher.w26.self')!.isDone, isTrue);
  });

  testWidgets("haftalik test: javobsiz yuborilmaydi, to'g'ri javob — o'tdi", (
    tester,
  ) async {
    await login(tester);
    await tapFinder(tester, find.text('Etap dasturi').first);
    await tapKey(tester, 'career-open-test');

    expect(find.text('26-hafta testi'), findsOneWidget);
    await tapKey(tester, 'test-submit');
    expect(find.text('Barcha savollarga javob bering.'), findsOneWidget);

    final backend = GetIt.I<Backend>().career as DemoCareerBackend;
    final key = backend.answerKey('u_madina', 'teacher.w26');
    final test = (await tester.runAsync(
      () => GetIt.I<CareerRepository>().test('u_madina', 'teacher.w26'),
    ))!.valueOrNull!;
    for (final q in test.questions) {
      await tapKey(tester, 'test-${q.id}-${key[q.id]}');
    }
    await tapKey(tester, 'test-submit');
    expect(find.text("Testdan o'tdingiz"), findsOneWidget);
    expect(find.text("5/5 to'g'ri — 100%"), findsOneWidget);

    await tester.tap(find.text('Rejaga qaytish'));
    await settle(tester);
    expect(find.text('Test natijasi'), findsOneWidget);
  });

  testWidgets('kandidat: 14 kunlik reja, mezonlar, darsni kuzatish', (
    tester,
  ) async {
    await login(tester, '901110008'); // Bekzod, 6-kun.

    await tapFinder(tester, find.text('Etap dasturi').first);
    expect(find.text('1-etap: Kandidat'), findsOneWidget);
    expect(find.text('6-kun, jami 14'), findsOneWidget);

    // O'tish mezonlari: 5 kun darsda — 10 soat.
    await reveal(tester, find.byKey(const ValueKey('career-criteria')));
    expect(find.text('10 soat / 28 soat'), findsOneWidget);
    expect(find.text('Baholanmagan / ≥70 ball'), findsOneWidget);

    // 14 kunlik reja: 13-kun mini-dars, 4-kun tadbir.
    await tapKey(tester, 'plan-day-13');
    expect(find.byKey(const ValueKey('plan-detail-13')), findsOneWidget);
    expect(find.text('B. Mini-dars (15 daqiqa)'), findsOneWidget);
    await tapKey(tester, 'plan-day-4');
    expect(find.text('Master treningi (KS), 17:00'), findsOneWidget);
    expect(find.text('Bajarildi'), findsWidgets);

    // B bandi: chek-listsiz yopilmaydi.
    await tapKey(tester, 'plan-day-6');
    await tapKey(tester, 'plan-item-candidate.d6.lesson');
    expect(find.text('Darsga keldim'), findsOneWidget);
    expect(find.text('Xulosa va uy vazifasi'), findsOneWidget);
    await tapKey(tester, 'observe-submit');
    expect(find.text('"Darsga keldim" belgisini qo\'ying.'), findsOneWidget);
    await tapKey(tester, 'observe-checkin');
    await tapKey(tester, 'observe-item-0');
    await tapKey(tester, 'observe-item-2');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('observe-note')),
        matching: find.byType(TextField),
      ),
      'Savolni ismini aytib berish',
    );
    await tapKey(tester, 'observe-submit');
    expect(find.text('Darsga kirish saqlandi'), findsOneWidget);
    await reveal(tester, find.byKey(const ValueKey('career-criteria')));
    expect(find.text('12 soat / 28 soat'), findsOneWidget);
  });
}
