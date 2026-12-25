import 'package:admin_web/app/admin_app.dart';
import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Payshanba 11:50 — boshqaruv panelidagi vaqt; demo shu vaqtga quriladi.
final _now = DateTime(2026, 12, 24, 11, 50);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await _settle(tester);
}

Future<void> _login(WidgetTester tester, String phone, String module) async {
  // Baland oyna: ro'yxat va jadval to'liq quriladi.
  tester.view.physicalSize = const Size(1440, 2200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const AdminApp());
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), phone);
  await tester.tap(find.text('Kod olish'));
  await _settle(tester);
  await tester.enterText(find.byType(TextField), DemoStore.loginCode);
  await _settle(tester);
  await _tap(
    tester,
    find.descendant(of: find.byType(AmsSidebar), matching: find.text(module)),
  );
}

Future<void> _finish(WidgetTester tester) async {
  await GetIt.I<SessionCubit>().signOut();
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

Finder _key(String k) => find.byKey(ValueKey(k));

Finder _tab(String label) => find.descendant(
  of: find.byType(AmsTabBar),
  matching: find.textContaining(label),
);

Future<void> _pick(WidgetTester tester, Finder field, String option) async {
  await _tap(tester, field);
  await _tap(tester, find.text(option).last);
}

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(clock: FixedClock(_now)),
      audience: AppAudience.adminPanel,
      clock: FixedClock(_now),
    );
  });

  testWidgets('guruhlar: xavf, ustozni almashtirish, guruh yaratish', (
    tester,
  ) async {
    await _login(tester, '907654321', 'Guruhlar');
    expect(find.text('24 faol guruh, 2 tasida yuqori xavf'), findsOneWidget);
    expect(find.text('Bugun: SIP-21'), findsOneWidget);

    await _tap(tester, _key('group-grp_SIP-25'));
    expect(find.text('SIP-25'), findsWidgets);

    await _tap(tester, _key('group-change-teacher'));
    // Madina: yuklama chegaradan oshadi; Jasur: daraja limiti.
    expect(
      find.descendant(
        of: _key('teacher-option-u_madina'),
        matching: find.text('Chegara'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _key('teacher-option-u_jasur'),
        matching: find.text('Limit'),
      ),
      findsOneWidget,
    );
    await _tap(tester, _key('teacher-option-u_nilufar_t'));
    await _tap(tester, _key('teacher-save'));
    expect(find.text('Ustoz almashtirildi'), findsOneWidget);
    expect(find.text("Nilufar Saidova, Master"), findsOneWidget);

    await _tap(tester, find.text('Guruhlar').first);
    await _tap(tester, _key('group-create'));
    await _tap(tester, _key('group-save'));
    expect(find.text('Guruh saqlanmadi'), findsOneWidget);

    await tester.enterText(
      find.descendant(of: _key('group-code'), matching: find.byType(TextField)),
      'PE-18',
    );
    await _pick(tester, find.text('Tanlang').first, 'Prompt Engineering');
    await _pick(tester, find.text('Tanlang').first, '2-filial');
    await _pick(tester, find.text('Tanlang').first, '304-xona');
    await _tap(tester, find.text('Tanlang').first);
    await _tap(tester, find.textContaining('Akmal Rasulov').last);
    for (final d in ['Du', 'Cho']) {
      await _tap(
        tester,
        find.descendant(of: find.byType(AmsChipSelect), matching: find.text(d)),
      );
    }
    await _pick(tester, find.text('Tanlang').first, '09:00');
    await _tap(tester, _key('group-save'));
    expect(find.text('PE-18 guruhi yaratildi'), findsOneWidget);
    await _settle(tester);
    expect(find.text('Akmal Rasulov, O\'qituvchi'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets('darslar: holat tablari, eslatma, bekor qilish', (tester) async {
    await _login(tester, '907654321', 'Darslar');
    // SIP-24 va ertalab tugagan darslar (hisoboti hali yozilmoqda).
    expect(find.text('Hisobot kutilmoqda · 4'), findsOneWidget);

    await _tap(tester, _tab("O'rinbosar kerak"));
    expect(find.text('SIP-21, 14-dars'), findsOneWidget);
    await _tap(tester, _tab('Hammasi'));

    await _tap(tester, _key('lesson-l_sip24_9'));
    await _tap(tester, _key('lesson-remind'));
    expect(find.text('Madina Karimovaga eslatma yuborildi'), findsOneWidget);

    await _tap(tester, _key('lesson-l_aif07_3'));
    await _tap(tester, _key('lesson-cancel'));
    await _tap(tester, _key('cancel-confirm'));
    expect(find.text('Sababni yozing.'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: _key('cancel-reason'),
        matching: find.byType(TextField),
      ),
      'Onlayn platformada texnik ishlar',
    );
    await _tap(tester, _key('cancel-confirm'));
    expect(find.text('Dars bekor qilindi'), findsOneWidget);
    expect(find.text('Bekor qilingan · 1'), findsOneWidget);

    await _tap(tester, _key('day-next'));
    expect(find.text('Hisobot kutilmoqda · 0'), findsOneWidget);
    await _tap(tester, _key('day-today'));
    expect(find.text('Bekor qilingan · 1'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets("jadval: 204-xona to'qnashuvi va darsni ko'chirish", (
    tester,
  ) async {
    await _login(tester, '907654321', 'Dars jadvali');
    expect(find.text("1 ta to'qnashuv"), findsOneWidget);
    expect(
      find.textContaining('204-xona ikki marta band — 25.12.2026, 14:00'),
      findsOneWidget,
    );

    await _tap(
      tester,
      find.descendant(
        of: _key('schedule-conflicts'),
        matching: find.byType(AmsListRow),
      ),
    );
    await _tap(tester, _key('lesson-move'));
    await _pick(tester, _key('move-room'), '202-xona');
    await _tap(tester, _key('move-save'));
    expect(find.text("Dars ko'chirildi"), findsOneWidget);
    expect(find.text("To'qnashuv yo'q"), findsOneWidget);

    await _tap(tester, _key('week-next'));
    expect(find.text("To'qnashuv yo'q"), findsOneWidget);
    await _tap(tester, _key('week-today'));

    await _finish(tester);
  });

  testWidgets('dasturlar: metodist qoralamani tahrirlaydi va yuboradi', (
    tester,
  ) async {
    await _login(tester, '935550011', "O'quv dasturlari");
    expect(find.text('6 ta kurs, 1 ta versiya tekshiruvda'), findsOneWidget);

    await _tap(tester, _key('course-aif'));
    expect(find.text('1.4.0 · Qoralama'), findsOneWidget);
    await _tap(tester, _key('module-add-aif_1_4_m3'));
    await tester.enterText(
      find.descendant(
        of: _key('lesson-title'),
        matching: find.byType(TextField),
      ),
      'AI bilan loyiha himoyasi',
    );
    await _tap(tester, _key('lesson-save'));
    expect(find.text("Dars qo'shildi"), findsOneWidget);
    expect(find.text('AI bilan loyiha himoyasi'), findsOneWidget);

    await _tap(tester, _key('curriculum-submit'));
    await tester.enterText(
      find.descendant(
        of: _key('curriculum-text'),
        matching: find.byType(TextField),
      ),
      "Amaliyot moduliga himoya darsi qo'shildi",
    );
    await _tap(tester, _key('curriculum-text-confirm'));
    expect(find.text('Versiya tekshiruvga yuborildi'), findsOneWidget);
    expect(find.text('1.4.0 · Tekshiruvda'), findsOneWidget);
    // Metodist chiqara olmaydi.
    expect(_key('curriculum-publish'), findsNothing);

    await _finish(tester);
  });

  testWidgets('dasturlar: akademik rahbar versiyani chiqaradi', (tester) async {
    await _login(tester, '909990011', "O'quv dasturlari");
    await _tap(tester, _key('course-pe'));
    expect(find.text('2.2.0 · Tekshiruvda'), findsOneWidget);
    await _tap(tester, _key('curriculum-publish'));
    await _tap(tester, find.text('Chiqarish').last);
    expect(find.text('Versiya chiqarildi'), findsOneWidget);
    expect(find.text('2.2.0 · Chiqarilgan'), findsOneWidget);
    expect(find.text('2.1.0 · Arxivda'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets("tor ekran (1000px): sahifalar sig'adi", (tester) async {
    await _login(tester, '909990011', 'Guruhlar');
    tester.view.physicalSize = const Size(1000, 1400);
    await _settle(tester);
    await _tap(tester, _key('group-grp_AV-03'));
    expect(find.text('Davomat 64% — 70% dan past'), findsOneWidget);
    // Tor ekranda menyu yig'iladi — manzil orqali o'tamiz.
    for (final path in ['/lessons', '/schedule', '/curricula']) {
      GoRouter.of(tester.element(find.byType(ListView).first)).go(path);
      await _settle(tester);
    }
    await _tap(tester, _key('course-sip'));
    expect(find.text('3.0.0 · Chiqarilgan'), findsOneWidget);

    await _finish(tester);
  });
}
