import 'package:admin_web/app/admin_app.dart';
import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

/// Rivojlanish, Daraja oshirish, Intizom: asosiy amallar oxirigacha.

/// Sahifa ochilishi va uning ma'lumoti — ketma-ket ikki demo so'rov.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 2; i++) {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }
}

Future<void> _login(
  WidgetTester tester,
  String phone,
  String module, {
  Size size = const Size(1440, 1024),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const AdminApp());
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), phone);
  await tester.tap(find.text('Kod olish'));
  await _settle(tester);
  await tester.enterText(find.byType(TextField), DemoStore.loginCode);
  await _settle(tester);
  await _nav(tester, module);
}

/// Menyudan bo'lim ochadi; tor ekranda menyu yon panelda (drawer).
Future<void> _nav(WidgetTester tester, String module) async {
  if (find.byType(AmsSidebar).evaluate().isEmpty) {
    await _tap(tester, find.byIcon(LucideIcons.menu));
  }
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

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await _settle(tester);
}

Future<void> _key(WidgetTester tester, String key) =>
    _tap(tester, find.byKey(ValueKey(key)));

Future<void> _type(WidgetTester tester, String key, String text) async {
  final f = find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextField),
  );
  await tester.ensureVisible(f);
  await tester.enterText(f, text);
  await tester.pump();
}

Future<void> _pick(WidgetTester tester, String option) => _tap(
  tester,
  find.ancestor(
    of: find.text(option).last,
    matching: find.byWidgetPredicate((w) => w is PopupMenuEntry),
  ),
);

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(Dialog), matching: find.text(text));

Finder _status(String key, String label) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(label));

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(),
      audience: AppAudience.adminPanel,
    );
  });

  testWidgets(
    "Daraja oshirish: akademik rahbar Madinani tasdiqlaydi, profil yangilanadi",
    (tester) async {
      await _login(tester, '909990011', 'Daraja oshirish');

      // Qaror kutayotgan ariza bo'lgani uchun shu bo'lim ochiladi.
      expect(find.text('Qaror kutmoqda · 1'), findsOneWidget);
      await _key(tester, 'application-app_madina');
      expect(find.text("7 talabdan 7 tasi"), findsOneWidget);

      await _key(tester, 'promotion-approve');
      expect(
        find.text(
          "Madina Karimovani Master darajasiga tasdiqlaysizmi?",
        ),
        findsOneWidget,
      );
      await _tap(tester, _inDialog('Tasdiqlash'));
      expect(
        find.text("Master darajasi tasdiqlandi"),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('promotion-approve')), findsNothing);

      // Profil: daraja yo'lida yangi daraja hozirgisi.
      await _tap(tester, find.text('Daraja tarixi').first);
      expect(find.text('Hozirgi daraja'), findsOneWidget);
      expect(find.text("Master"), findsWidgets);
      // Keyingi daraja endi Diktator; ochiq ariza yo'q.
      expect(find.text('Keyingi daraja'), findsOneWidget);

      await _finish(tester);
    },
  );

  testWidgets("Daraja oshirish: metodist qaror bermaydi, baholovchi qo'shadi", (
    tester,
  ) async {
    await _login(tester, '935550011', 'Daraja oshirish');
    await _tap(tester, find.text("Ko'rilmoqda · 1"));
    await _key(tester, 'application-app_zilola');

    expect(find.byKey(const ValueKey('promotion-approve')), findsNothing);
    expect(find.text('Qarorni akademik rahbar qabul qiladi'), findsOneWidget);

    await _key(tester, 'evaluator-assign');
    await _tap(tester, find.text('Tanlang'));
    await _pick(tester, "Dilnoza Rahimova — Master");
    await _key(tester, 'evaluator-assign-confirm');
    expect(
      find.text('Dilnoza Rahimova baholovchi etib biriktirildi'),
      findsOneWidget,
    );
    expect(find.text('Dilnoza Rahimova'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets("Rivojlanish: metodist maqsadni tasdiqlaydi va maqsad qo'shadi", (
    tester,
  ) async {
    await _login(tester, '935550011', 'Rivojlanish');
    expect(find.text('Rivojlanish rejalari'), findsOneWidget);
    await _key(tester, 'plan-u_madina');
    expect(find.text('4 maqsaddan 2 tasi'), findsOneWidget);

    // Dalilsiz tasdiqlanmaydi.
    await _key(tester, 'goal-action-g3');
    await _key(tester, 'goal-approve-confirm');
    expect(
      find.text('Dalilni yozing: hujjat, ball yoki havola.'),
      findsOneWidget,
    );
    await _type(tester, 'goal-evidence-note', 'Sertifikat №112, 23.12.2026');
    await _key(tester, 'goal-approve-confirm');
    expect(find.text('4 maqsaddan 3 tasi'), findsOneWidget);
    expect(find.text('Sertifikat №112, 23.12.2026'), findsOneWidget);

    await _key(tester, 'goal-add');
    await _type(tester, 'goal-title', 'Ochiq dars tahlili');
    await _key(tester, 'goal-save');
    expect(
      find.text('Qanday dalil bilan tasdiqlanishini yozing.'),
      findsOneWidget,
    );
    expect(find.text('Muddatni tanlang.'), findsOneWidget);
    await _type(tester, 'goal-evidence', 'Metodist xulosasi');
    await _tap(tester, find.text('DD.MM.YYYY'));
    await _tap(tester, find.text('Tanlash'));
    await _key(tester, 'goal-save');
    expect(find.text('5 maqsaddan 3 tasi'), findsOneWidget);
    expect(find.text('Ochiq dars tahlili'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets(
    "Intizom: menejer ish ochadi, tushuntirish oladi va qaror qiladi",
    (tester) async {
      await _login(tester, '907654321', 'Intizom');
      expect(find.text('Faol · 3'), findsOneWidget);

      await _key(tester, 'discipline-open');
      await _key(tester, 'case-open-save');
      expect(find.text('Ustozni tanlang.'), findsOneWidget);
      await _tap(tester, find.text('Tanlang').first);
      await _pick(tester, 'Rustam Qodirov');
      await _tap(tester, find.text('Tanlang').first);
      await _pick(tester, 'Darsga kechikdi');
      await _type(
        tester,
        'case-description',
        'PE-08 darsiga 15 daqiqa kechikdi, guruhga xabar berilmadi.',
      );
      await _key(tester, 'case-open-save');
      expect(_status('case-status', 'Ochilgan'), findsOneWidget);

      await _key(tester, 'case-request');
      await _tap(tester, _inDialog("So'rash"));
      expect(_status('case-status', "Tushuntirish so'ralgan"), findsOneWidget);
      expect(find.byKey(const ValueKey('case-decide')), findsNothing);

      await _key(tester, 'case-explanation');
      await _type(
        tester,
        'case-explanation-text',
        'Tirbandlik sabab kechikdim, uzr.',
      );
      await _key(tester, 'case-explanation-save');
      expect(_status('case-status', 'Tushuntirish olindi'), findsOneWidget);

      await _key(tester, 'case-decide');
      await _tap(tester, find.text('Tanlang'));
      // Yozma ogohlantirish — faqat akademik rahbar.
      expect(
        find.descendant(
          of: find.byWidgetPredicate((w) => w is PopupMenuEntry),
          matching: find.text('Yozma ogohlantirish'),
        ),
        findsNothing,
      );
      await _pick(tester, "Og'zaki ogohlantirish");
      await _type(
        tester,
        'case-decision-note',
        'Kechikish takrorlanmasligi eslatildi, ogohlantirildi.',
      );
      await _key(tester, 'case-decision-save');
      expect(_status('case-status', 'Qaror qabul qilindi'), findsOneWidget);
      expect(find.byKey(const ValueKey('case-appeal')), findsOneWidget);

      await _key(tester, 'case-close');
      await _tap(tester, _inDialog('Yopish'));
      expect(_status('case-status', 'Yopilgan'), findsOneWidget);

      await _finish(tester);
    },
  );

  testWidgets("Intizom: akademik rahbar e'tirozni qabul qiladi", (
    tester,
  ) async {
    await _login(tester, '909990011', 'Intizom');
    await _tap(tester, find.text("Qaror va e'tiroz · 3"));
    await _key(tester, 'case-dc5');
    expect(_status('case-status', "E'tiroz"), findsOneWidget);

    await _key(tester, 'case-resolve');
    await _tap(tester, find.text('Chora bekor qilinadi'));
    await _type(
      tester,
      'case-resolve-note',
      "Yozishmaning to'liq nusxasi kontekstni tasdiqladi.",
    );
    await _key(tester, 'case-resolve-save');
    expect(_status('case-status', 'Yopilgan'), findsOneWidget);
    expect(
      find.text("Yozma ogohlantirish — e'tiroz bilan bekor qilingan"),
      findsOneWidget,
    );

    await _finish(tester);
  });

  testWidgets("tor ekran (1000px): oltita sahifa sig'adi", (tester) async {
    await _login(
      tester,
      '909990011',
      'Rivojlanish',
      size: const Size(1000, 800),
    );
    await _key(tester, 'plan-u_madina');
    expect(find.text('Mentor izohi'), findsOneWidget);
    await _nav(tester, 'Daraja oshirish');
    await _key(tester, 'application-app_madina');
    expect(find.text('Talablar'), findsOneWidget);
    await _nav(tester, 'Intizom');
    await _key(tester, 'case-dc2');
    expect(find.text("Tushuntirish muddati o'tdi"), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _finish(tester);
  });
}
