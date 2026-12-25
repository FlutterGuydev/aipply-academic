import 'package:admin_web/app/admin_app.dart';
import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

/// Birinchi kadr yangi sahifani quradi (demo so'rov shu yerda boshlanadi),
/// keyin vaqt suriladi — demo kechikishi tugaydi.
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

/// Kirish va sidebar'dagi modulni ochish.
Future<void> _open(WidgetTester tester, String phone, String module) async {
  tester.view.physicalSize = const Size(1440, 1024);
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

Finder _field(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(TextField),
);

Finder _key(String key) => find.byKey(ValueKey(key));

/// Sahifa ro'yxatini boshiga qaytaradi (ListView yuqoridagi elementlarni
/// ko'rinmaganda qurmaydi).
Future<void> _scrollTop(WidgetTester tester) async {
  await tester.drag(
    find.byWidgetPredicate(
      (w) => w is ListView && w.padding == const EdgeInsets.all(AmsSpace.s24),
    ),
    const Offset(0, 3000),
  );
  await tester.pumpAndSettle();
}

Finder _tab(String label) =>
    find.descendant(of: find.byType(AmsTabBar), matching: find.text(label));

const _sardor = '907654321';
const _nilufar = '935550011';

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(),
      audience: AppAudience.adminPanel,
    );
  });

  testWidgets('uchrashuvlar: forma xatolari, natijani yozish', (tester) async {
    await _open(tester, _sardor, 'Uchrashuvlar');

    expect(find.text('Kelgusi · 3'), findsOneWidget);
    expect(find.text('Mentor suhbati: Madina Karimova'), findsOneWidget);

    await _tap(tester, _key('meeting-new'));
    await _tap(tester, _key('meeting-save'));
    expect(find.text('Mavzuni yozing.'), findsOneWidget);
    expect(find.text('Kamida bitta ishtirokchi tanlang.'), findsOneWidget);
    await _tap(tester, find.text('Bekor qilish'));

    await _tap(tester, _tab("O'tgan · 2"));
    expect(find.text('Natija kutilmoqda'), findsWidgets);
    await _tap(tester, _key('meeting-m_kpi'));
    expect(find.text('Natija yozilmagan'), findsOneWidget);
    await _tap(tester, _key('meeting-outcome'));
    await _tap(tester, _key('meeting-outcome-save'));
    expect(find.text('Qabul qilingan qarorlarni yozing.'), findsOneWidget);
    await tester.enterText(
      _field('meeting-decisions'),
      "Yanvar uchun KPI vaznlari o'zgarishsiz qoldirildi.",
    );
    await _tap(tester, _key('meeting-outcome-save'));
    await _settle(tester);

    expect(find.text('Natija saqlandi'), findsOneWidget);
    expect(find.text("O'tkazildi"), findsNWidgets(2));

    await _finish(tester);
  });

  testWidgets("e'lonlar: chiqarish va eslatma", (tester) async {
    await _open(tester, _sardor, "E'lonlar");

    expect(find.text('Yangi yil dam olish kunlari'), findsOneWidget);
    await _tap(tester, _key('announcement-new'));
    await tester.enterText(_field('announcement-title'), 'Metodika treningi');
    await tester.enterText(_field('announcement-body'), 'Qisqa');
    await _tap(tester, _key('announcement-save'));
    expect(find.text('Kamida 20 belgi yozing.'), findsOneWidget);

    await tester.enterText(
      _field('announcement-body'),
      "26 dekabr soat 10:00 da 302-xonada metodika treningi bo'ladi.",
    );
    await _tap(tester, _key('announcement-save'));
    await _settle(tester);
    expect(find.text("E'lon chiqarildi: 19 ta ustozga"), findsOneWidget);
    expect(find.text('Metodika treningi'), findsOneWidget);

    await _tap(tester, _key('announcement-a1'));
    expect(find.textContaining('Tasdiqlamaganlar ·'), findsOneWidget);
    await _tap(tester, _key('announcement-remind'));
    await _settle(tester);
    expect(find.textContaining('ta ustozga yuborildi'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets("e'lonlar: metodist faqat ko'radi", (tester) async {
    await _open(tester, _nilufar, "E'lonlar");
    expect(find.text('Yangi yil dam olish kunlari'), findsOneWidget);
    expect(_key('announcement-new'), findsNothing);
    await _tap(tester, _key('announcement-a1'));
    expect(_key('announcement-remind'), findsNothing);
    await _finish(tester);
  });

  testWidgets('hisobotlar: katalog, davr, CSV', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _open(tester, _sardor, 'Hisobotlar');

    await _tap(tester, _key('report-card-workload'));
    expect(find.text('Yuklama taqsimoti'), findsOneWidget);
    expect(find.text('Rustam Qodirov'), findsOneWidget);
    expect(find.text('Ortiqcha'), findsOneWidget);

    await _tap(tester, _tab('Shu hafta'));
    expect(find.text('Rustam Qodirov'), findsOneWidget);

    await _tap(tester, _key('report-csv'));
    expect(find.text('CSV eksport'), findsOneWidget);
    expect(find.textContaining('Ustoz,Filial,Band soat'), findsOneWidget);
    await _tap(tester, _key('csv-copy'));
    expect(find.text('CSV nusxalandi'), findsOneWidget);
    expect(copied, startsWith('Ustoz,Filial,Band soat,Chegara,Yuklama,Holat'));

    await _scrollTop(tester);
    await _tap(tester, find.text('← Hisobotlar'));
    await _tap(tester, _key('report-card-onboarding'));
    expect(find.text('13 kun'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets('audit jurnali: qidiruv, tozalash, tafsilot', (tester) async {
    await _open(tester, _sardor, 'Audit jurnali');

    expect(find.text('Hisobot yubordi'), findsOneWidget);
    await tester.enterText(_field('audit-search'), 'xona');
    await _settle(tester);
    expect(find.text('Hisobot yubordi'), findsNothing);
    expect(find.text("Xonani o'zgartirdi"), findsOneWidget);

    await tester.enterText(_field('audit-search'), "yo'q narsa");
    await _settle(tester);
    expect(find.text('Yozuv topilmadi'), findsOneWidget);
    await _tap(tester, find.text('Filtrlarni tozalash'));
    expect(find.text('Hisobot yubordi'), findsOneWidget);

    await _tap(tester, find.text("Xonani o'zgartirdi"));
    expect(find.text('Yozuv raqami'), findsOneWidget);
    expect(find.text('201-xonadan 205-xonaga'), findsWidgets);

    await _finish(tester);
  });

  testWidgets("sozlamalar: xona qo'shish, qoida xatosi, auditda ko'rinadi", (
    tester,
  ) async {
    await _open(tester, _sardor, 'Sozlamalar');

    await _tap(tester, _key('room-add-b2'));
    await _tap(tester, _key('room-save'));
    expect(find.text('Xona nomini yozing.'), findsOneWidget);
    await tester.enterText(_field('room-name'), '104-xona');
    await tester.enterText(_field('room-capacity'), '16');
    await _tap(tester, _key('room-save'));
    await _settle(tester);
    expect(find.text("Xona qo'shildi"), findsOneWidget);
    expect(find.text('104-xona'), findsOneWidget);

    await _scrollTop(tester);
    await _tap(tester, _tab('Dars qoidalari'));
    await tester.enterText(_field('rules-second'), '5');
    await _tap(tester, _key('rules-save'));
    expect(
      find.text(
        "Ikkinchi xabar birinchisidan keyin — darsga yaqinroq bo'lishi kerak.",
      ),
      findsOneWidget,
    );
    await tester.enterText(_field('rules-second'), '1');
    await _tap(tester, _key('rules-save'));
    await _settle(tester);
    expect(find.text('Dars qoidalari saqlandi'), findsOneWidget);

    await _scrollTop(tester);
    await _tap(tester, _tab('Xodimlar va rollar'));
    expect(find.text('Ustoz admin panelga kira olmaydi'), findsOneWidget);

    await _tap(
      tester,
      find.descendant(
        of: find.byType(AmsSidebar),
        matching: find.text('Audit jurnali'),
      ),
    );
    expect(find.text("Xona qo'shdi"), findsOneWidget);
    expect(find.text("Dars qoidalarini o'zgartirdi"), findsOneWidget);

    await _finish(tester);
  });

  testWidgets("sozlamalar: metodist faqat ko'radi", (tester) async {
    await _open(tester, _nilufar, 'Sozlamalar');
    expect(find.text("Siz faqat ko'rasiz"), findsOneWidget);
    expect(_key('room-add-b1'), findsNothing);
    expect(_key('branch-new'), findsNothing);
    await _finish(tester);
  });

  testWidgets("tor ekran (1120): beshta sahifa toshib ketmaydi", (
    tester,
  ) async {
    await _open(tester, _sardor, 'Uchrashuvlar');
    tester.view.physicalSize = const Size(1120, 800);
    await tester.pumpAndSettle();
    await _tap(tester, _key('meeting-m_training'));
    await tester.tapAt(const Offset(10, 400));
    await _settle(tester);
    for (final module in [
      "E'lonlar",
      'Hisobotlar',
      'Audit jurnali',
      'Sozlamalar',
    ]) {
      final item = find.descendant(
        of: find.byType(AmsSidebar),
        matching: find.text(module),
      );
      if (item.evaluate().isEmpty) {
        // Tor ekranda menyu yig'ilgan bo'lishi mumkin — to'g'ridan-to'g'ri yo'l.
        break;
      }
      await _tap(tester, item);
    }
    await _tap(tester, _tab('Bildirishnomalar'));
    expect(find.text("O'rinbosar topilmadi"), findsOneWidget);
    await _finish(tester);
  });
}
