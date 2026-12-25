import 'package:admin_web/app/admin_app.dart';
import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

// Chorshanba, 23.12.2026, 11:50.
final _now = DateTime(2026, 12, 23, 11, 50);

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

Finder _key(String key) => find.byKey(ValueKey(key));

Finder _field(String key) =>
    find.descendant(of: _key(key), matching: find.byType(TextField));

Finder _tab(String label) => find.descendant(
  of: find.byType(AmsTabBar),
  matching: find.textContaining(label),
);

Future<void> _open(WidgetTester tester, String phone, String module) async {
  tester.view.physicalSize = const Size(1440, 2000);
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

const _sardor = '907654321';
const _nilufar = '935550011';

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(clock: FixedClock(_now)),
      audience: AppAudience.adminPanel,
      clock: FixedClock(_now),
    );
  });

  testWidgets('materiallar: metodist tekshiradi — mezonlarsiz qabul yo\'q', (
    tester,
  ) async {
    await _open(tester, _nilufar, 'Material va videolar');
    expect(find.text('Mavzular qamrovi'), findsOneWidget);
    expect(_key('alloc-u_madina'), findsOneWidget);
    expect(find.text('Tekshiruv · 3'), findsOneWidget);

    await _tap(tester, _tab('Tekshiruv'));
    await _tap(tester, _key('content-cm2'));
    // Mezonlar belgilanmagan — qabul qilinmaydi.
    await _tap(tester, _key('review-save'));
    expect(find.textContaining('barcha andragogika mezonlari'), findsOneWidget);
    for (final c in AndragogyCriterion.values) {
      await _tap(tester, _key('review-criterion-${c.name}'));
    }
    await _tap(tester, _key('review-save'));
    expect(find.text('Qabul qilindi'), findsOneWidget);
    expect(find.text('Tekshiruv · 2'), findsOneWidget);

    // Qaytarish izohsiz bo'lmaydi.
    await _tap(tester, _key('content-cm3'));
    await _tap(tester, find.text('Qayta ishlashga qaytarish'));
    await _tap(tester, _key('review-save'));
    expect(find.textContaining('Izoh yozing'), findsOneWidget);
    await tester.enterText(
      _field('review-comment'),
      "Hayotiy misol kerak: buxgalter kunlik hisobotidan boshlang.",
    );
    await _tap(tester, _key('review-save'));
    expect(find.text('Qayta ishlashga qaytarildi'), findsOneWidget);
    expect(find.text('Tekshiruv · 1'), findsOneWidget);

    await _tap(tester, _tab('Video darsliklar'));
    expect(find.text("ChatGPT'da birinchi so'rov"), findsOneWidget);
    await _tap(tester, _key('library-topic-excel'));
    expect(find.text("ChatGPT'da birinchi so'rov"), findsNothing);
    expect(find.text('Excelda VLOOKUP hayotiy misolda'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets("menejer: mavzuni qo'lda almashtiradi", (tester) async {
    await _open(tester, _sardor, 'Material va videolar');
    await _tap(tester, _key('alloc-u_madina'));
    expect(find.text('Haftalik mavzular'), findsOneWidget);
    // Bitta mavzuni olib tashlasak — 2 ta qoladi, saqlanmaydi.
    final chosen = tester
        .widget<AmsChipSelect>(find.byType(AmsChipSelect))
        .selected
        .toList();
    await _tap(
      tester,
      find.descendant(
        of: find.byType(AmsChipSelect),
        matching: find.text(chosen.first),
      ),
    );
    await _tap(tester, _key('topics-save'));
    expect(find.textContaining('Aynan 3 ta'), findsOneWidget);
    final free = ContentTopic.values
        .map((t) => t.label)
        .firstWhere((l) => !chosen.contains(l));
    await _tap(
      tester,
      find.descendant(
        of: find.byType(AmsChipSelect),
        matching: find.text(free),
      ),
    );
    await _tap(tester, _key('topics-save'));
    expect(find.text('Madina Karimova: mavzular yangilandi'), findsOneWidget);
    expect(find.text("Qo'lda"), findsOneWidget);

    await _finish(tester);
  });

  testWidgets('treninglar: davomat, majburiyat, kurs xaridi', (tester) async {
    await _open(tester, _sardor, 'Trening va kurslar');
    expect(find.text('AI agentlar: darsga qanday olib kirish'), findsOneWidget);

    await _tap(tester, _tab("O'tgan"));
    await _tap(tester, _key('training-tr3'));
    await _tap(tester, _key('attended-u_madina'));
    await _tap(tester, _key('attended-u_rustam'));
    await _tap(tester, _key('attendance-save'));
    expect(find.textContaining('Davomat saqlandi: 2/'), findsOneWidget);

    await _tap(tester, _tab('Majburiyat'));
    expect(
      find.descendant(
        of: _key('obligation-u_feruza'),
        matching: find.text("O'tkazildi"),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _key('obligation-u_dilnoza'),
        matching: find.text('Belgilanmagan'),
      ),
      findsOneWidget,
    );

    await _tap(tester, _tab('Kurs takliflari'));
    await _tap(tester, _key('course-k1'));
    expect(find.text("320 000 so'm"), findsWidgets);
    await _tap(tester, _key('course-approve'));
    expect(find.text('Kurs xaridi tasdiqlandi'), findsOneWidget);
    expect(find.text('Kurs takliflari · 0'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets('trening belgilash: forma xatolari va diktator — faqat AI', (
    tester,
  ) async {
    await _open(tester, _sardor, 'Trening va kurslar');
    await _tap(tester, _key('training-new'));
    await _tap(tester, _key('training-save'));
    expect(find.text('Trenerni tanlang.'), findsOneWidget);
    expect(find.text('Trening mavzusini yozing.'), findsOneWidget);

    await _tap(tester, _key('training-host'));
    await _tap(tester, find.textContaining('Diktator').last);
    await _tap(tester, _key('training-track'));
    // Diktator uchun faqat AI varianti.
    expect(find.text('KS (kompyuter savodxonligi)'), findsNothing);
    await _tap(tester, find.text("AI (sun'iy intellekt)").last);

    await _finish(tester);
  });
}
