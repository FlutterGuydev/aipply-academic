import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teacher_app/app/teacher_app.dart';

/// Qurilma fayl oynasi o'rniga: navbatdagi tanlovni qaytaradi.
final class _FakePicker implements AttachmentPicker {
  final next = <List<TaskFile>>[];

  @override
  Future<List<TaskFile>> pick() async => next.isEmpty ? [] : next.removeAt(0);
}

void main() {
  // Chorshanba, 23.12.2026 — hafta 21–27 dekabr.
  final now = DateTime(2026, 12, 23, 11, 50);
  late _FakePicker picker;

  setUp(() async {
    await GetIt.I.reset();
    picker = _FakePicker();
    ServiceLocator.configure(
      backend: DemoBackend(clock: FixedClock(now)),
      audience: AppAudience.teacherApp,
      clock: FixedClock(now),
      attachmentPicker: picker,
    );
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> login(WidgetTester tester) async {
    // Kenglik — telefon (393). Balandlik katta: butun sahifa bir ekranda,
    // holat nishoni va forma bir vaqtda ko'rinadi.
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

  /// Ro'yxat ekrandan tashqaridagi elementni qurmaydi — avval aylantiramiz.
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
    await tester.pumpAndSettle();
    await tester.tap(f);
    await settle(tester);
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AmsBottomBar),
        matching: find.text(label),
      ),
    );
    await settle(tester);
  }

  Finder status(String label) => find.descendant(
    of: find.byKey(const ValueKey('task-status')),
    matching: find.text(label),
  );

  testWidgets('vazifa: boshlash → faylsiz rad → fayl bilan topshirish', (
    tester,
  ) async {
    await login(tester);
    await openTab(tester, 'Vazifalar');

    expect(find.text('Faol · 4'), findsOneWidget);
    expect(find.text('Tekshiruvda · 1'), findsOneWidget);
    expect(find.text('Yakunlangan · 2'), findsOneWidget);
    expect(find.text("1 ta vazifa muddati o'tgan"), findsOneWidget);

    await tapKey(tester, 'task-t_test');
    expect(find.text('Haftalik bilim testi'), findsOneWidget);
    expect(status('Yangi'), findsOneWidget);

    await tapKey(tester, 'task-start');
    expect(status('Bajarilmoqda'), findsOneWidget);
    await reveal(tester, find.text('Bajarish boshlandi'));
    expect(find.text('Bajarish boshlandi'), findsOneWidget);

    await tapKey(tester, 'task-submit');
    expect(find.text('Kamida bitta fayl biriktiring.'), findsOneWidget);

    picker.next.add(const [TaskFile('test_natija.pdf', 120)]);
    await tapKey(tester, 'task-attach');
    expect(find.text('test_natija.pdf'), findsOneWidget);
    expect(find.text('Kamida bitta fayl biriktiring.'), findsNothing);

    await tapKey(tester, 'task-submit');
    expect(status('Tekshiruvda'), findsOneWidget);
    await reveal(tester, find.text('Tekshiruvga yuborildi'));
    expect(find.text('Tekshiruvga yuborildi'), findsOneWidget);
    expect(find.byKey(const ValueKey('task-submit')), findsNothing);

    // Ro'yxat ham yangilangan.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('Faol · 3'), findsOneWidget);
    expect(find.text('Tekshiruvda · 2'), findsOneWidget);
  });

  testWidgets('qaytarilgan vazifa: izohsiz qayta yuborilmaydi', (tester) async {
    await login(tester);
    await openTab(tester, 'Vazifalar');

    await tapKey(tester, 'task-t_rework');
    expect(find.text('Qayta ishlash kerak'), findsOneWidget);
    expect(find.textContaining('3- va 5-topshiriqlarda'), findsWidgets);
    await reveal(tester, find.text('Tuzatilgan natija, 2-urinish'));
    expect(find.text('Tuzatilgan natija, 2-urinish'), findsOneWidget);

    picker.next.add(const [TaskFile('PE-11_uy_vazifa_v2.docx', 70)]);
    await tapKey(tester, 'task-attach');
    await tapKey(tester, 'task-submit');
    expect(find.text('Nimani tuzatganingizni yozing.'), findsOneWidget);
    expect(status('Qayta ishlash'), findsOneWidget);

    final comment = find.descendant(
      of: find.byKey(const ValueKey('task-comment')),
      matching: find.byType(TextField),
    );
    await tester.enterText(
      comment,
      "3- va 5-topshiriqlarga namunalar qo'shildi.",
    );
    await tapKey(tester, 'task-submit');
    expect(status('Tekshiruvda'), findsOneWidget);
  });

  testWidgets('Bosh sahifadagi vazifa kartasi vazifa sahifasini ochadi', (
    tester,
  ) async {
    await login(tester);
    await tapKey(tester, 'task-t_overdue');
    expect(find.text('SIP-24 oraliq hisoboti'), findsOneWidget);
    expect(find.text("Muddat o'tdi"), findsOneWidget);
    expect(find.byKey(const ValueKey('task-submit')), findsOneWidget);
  });

  testWidgets('jadval: hafta, kunlar va dars tafsiloti', (tester) async {
    await login(tester);
    await openTab(tester, 'Jadval');

    expect(find.text('21–27 dekabr'), findsOneWidget);
    expect(
      find.text('8 ta dars · 12 soat · 1 ta hisobot kutilmoqda'),
      findsOneWidget,
    );
    // Bugun tanlangan.
    expect(find.text('Chorshanba, 23.12.2026'), findsOneWidget);
    expect(find.text('Kontekst bilan ishlash'), findsOneWidget);

    await tapKey(tester, 'day-0');
    expect(find.text('Dushanba, 21.12.2026'), findsOneWidget);
    expect(find.text('Oraliq nazorat'), findsOneWidget);
    expect(find.text('PE-11, 11-dars, 204-xona'), findsOneWidget);

    await tapKey(tester, 'day-6');
    expect(find.text("Bu kuni dars yo'q"), findsOneWidget);

    await tapKey(tester, 'week-next');
    expect(find.text('28 dekabr – 3 yanvar'), findsOneWidget);
    await tapKey(tester, 'week-today');
    expect(find.text('21–27 dekabr'), findsOneWidget);

    await tapKey(tester, 'lesson-l_pe11_12');
    expect(find.text('Tayyorgarlik: 5 banddan 3 tasi'), findsOneWidget);
    expect(find.text('Tayyorgarlikni davom ettirish'), findsOneWidget);
  });

  testWidgets("e'lon: matn ochiladi, «O'qidim» tasdiqlaydi", (tester) async {
    await login(tester);
    final row = find.text('Yangi yil dam olish kunlari');
    await reveal(tester, row);
    await tester.tap(row);
    await settle(tester);

    await tester.tap(find.byKey(const Key('announcement-ack')));
    await settle(tester);
    expect(find.text("E'lon tasdiqlandi"), findsOneWidget);

    // Demo kechikishi haqiqiy taymer — soxta vaqt zonasidan tashqarida.
    final list = (await tester.runAsync(
      () => GetIt.I<AnnouncementRepository>().announcementsFor('u_madina'),
    ))!;
    expect(
      list.valueOrNull!
          .firstWhere((a) => a.title == 'Yangi yil dam olish kunlari')
          .isAcknowledged,
      isTrue,
    );

    // Qayta ochilganda tugma o'rnida "Yopish".
    await reveal(tester, row);
    await tester.tap(row);
    await settle(tester);
    expect(find.text('Siz tasdiqlagansiz'), findsOneWidget);
    await tester.tap(find.byKey(const Key('announcement-close')));
    await settle(tester);

    await GetIt.I<SessionCubit>().signOut();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
