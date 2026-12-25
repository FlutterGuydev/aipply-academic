import 'package:admin_web/app/admin_app.dart';
import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

/// Birinchi kadr sahifani quradi, keyin demo kechikishi tugaydi.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  String phone,
  String module, {
  Size size = const Size(1440, 2000),
}) async {
  // Baland ekran: ListView yuqoridagi tablarni ham qurib turadi.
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
  await tester.tap(
    find.descendant(of: find.byType(AmsSidebar), matching: find.text(module)),
  );
  await _settle(tester);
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

Future<void> _type(WidgetTester tester, String key, String text) async {
  final f = find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextField),
  );
  await tester.ensureVisible(f);
  await tester.enterText(f, text);
  await tester.pump();
}

Finder _tab(String prefix) => find.descendant(
  of: find.byType(AmsTabBar),
  matching: find.textContaining(prefix),
);

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(Dialog), matching: find.text(text));

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(),
      audience: AppAudience.adminPanel,
    );
  });

  testWidgets('Vazifalar: yaratish va tekshiruvdan qaytarish (menejer)', (
    tester,
  ) async {
    await _open(tester, '907654321', 'Vazifalar');
    expect(find.textContaining('Tekshiruvda · 4'), findsOneWidget);

    // Nomsiz va ustozsiz saqlab bo'lmaydi.
    await _tap(tester, find.byKey(const ValueKey('task-create')));
    await _tap(tester, find.byKey(const ValueKey('new-task-save')));
    expect(find.text('Vazifa nomini yozing.'), findsOneWidget);
    expect(find.text('Kamida bitta ustozni tanlang.'), findsOneWidget);

    await _type(tester, 'new-task-title', 'Yanvar uchun dars rejasi');
    await _tap(tester, find.widgetWithText(FilterChip, 'Madina Karimova'));
    await _tap(tester, find.byKey(const ValueKey('new-task-save')));
    expect(find.text('Vazifa berildi'), findsOneWidget);
    expect(find.text('Yanvar uchun dars rejasi'), findsOneWidget);

    // Tekshiruvdagi vazifani izoh bilan qaytarish.
    await _tap(tester, _tab('Tekshiruvda'));
    await _tap(tester, find.byKey(const ValueKey('admin-task-t_x10')));
    expect(find.text('Topshirilgan natija'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('task-return')));
    await _type(tester, 'task-return-comment', 'Qisqa');
    await _tap(tester, find.byKey(const ValueKey('task-return-send')));
    expect(find.text('Kamida 20 belgi yozing.'), findsOneWidget);
    await _type(
      tester,
      'task-return-comment',
      "Har bir topshiriqqa javob namunasini qo'shing.",
    );
    await _tap(tester, find.byKey(const ValueKey('task-return-send')));
    expect(find.text('Vazifa qayta ishlashga qaytarildi'), findsOneWidget);
    expect(find.textContaining('Tekshiruvda · 3'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets(
    "Sifat nazorati: baholash va o'z baholashiga e'tiroz (metodist)",
    (tester) async {
      await _open(tester, '935550011', 'Sifat nazorati');
      expect(find.text('Baholash navbati'), findsOneWidget);

      await _tap(tester, find.byKey(const ValueKey('obs-o_q1')));
      await _tap(tester, find.byKey(const ValueKey('obs-publish')));
      expect(find.text('Barcha mezonlarni baholang.'), findsOneWidget);
      for (final c in ObservationCriterion.values) {
        await _tap(
          tester,
          find.descendant(
            of: find.byKey(ValueKey('criterion-${c.name}')),
            matching: find.byKey(const ValueKey('score-4')),
          ),
        );
      }
      expect(find.text('80 / 100'), findsOneWidget);
      await _type(
        tester,
        'obs-comment',
        "Dars tuzilishi aniq, guruh bilan ishlashni kuchaytiring.",
      );
      await _tap(tester, find.byKey(const ValueKey('obs-publish')));
      expect(find.textContaining("Natija e'lon qilindi"), findsOneWidget);

      // Rustam e'tirozi: Nilufar baholagan — o'zi ko'rib chiqmaydi.
      await _tap(tester, _tab("E'tirozlar"));
      await _tap(tester, find.byKey(const ValueKey('appeal-e_u_rustam_0')));
      expect(find.textContaining('Siz baholagansiz'), findsOneWidget);
      expect(find.byKey(const ValueKey('appeal-save')), findsNothing);

      await _finish(tester);
    },
  );

  testWidgets("KPI: vaznlarni tasdiqlash va e'tirozni hal qilish (rahbar)", (
    tester,
  ) async {
    await _open(tester, '909990011', 'KPI');
    expect(find.text('KPI o\'zi qaror qilmaydi'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('kpi-u_madina')));
    expect(find.text('85,9'), findsWidgets);
    expect(find.text("Ball nimadan yig'ildi"), findsOneWidget);
    await tester.tap(find.byTooltip('Yopish').last);
    await tester.pumpAndSettle();

    await _tap(tester, _tab('Vaznlar'));
    expect(find.byKey(const ValueKey('kpi-pending')), findsOneWidget);
    expect(find.byKey(const ValueKey('kpi-propose')), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('kpi-approve')));
    await _tap(tester, _inDialog('Tasdiqlash'));
    expect(find.textContaining('dan yangi vaznlar amal qiladi'), findsWidgets);
    expect(find.byKey(const ValueKey('kpi-pending')), findsNothing);

    await _tap(tester, _tab("E'tirozlar"));
    await _tap(tester, find.byKey(const ValueKey('kpi-appeal-ka_1')));
    await _type(tester, 'kpi-appeal-score', '93,1');
    await _type(
      tester,
      'kpi-appeal-comment',
      "Texnik bo'lim tasdig'i bor, kechikish hisoblanmaydi.",
    );
    await _tap(tester, find.byKey(const ValueKey('kpi-appeal-save')));
    expect(find.text("E'tiroz ko'rib chiqildi"), findsOneWidget);
    expect(find.textContaining("E'tirozlar · 0"), findsOneWidget);

    await _finish(tester);
  });

  testWidgets("tor ekran (1100 px): barcha tab va drawer'lar sig'adi", (
    tester,
  ) async {
    await _open(tester, '909990011', 'Vazifalar', size: const Size(1100, 1800));
    for (final t in ["Muddati o'tgan", 'Tekshiruvda', 'Faol', 'Tasdiqlangan']) {
      await _tap(tester, _tab(t));
    }
    await _tap(tester, _tab('Hammasi'));
    await _tap(tester, find.byKey(const ValueKey('admin-task-t_x1')));
    expect(find.byKey(const ValueKey('task-extend')), findsNothing);
    await tester.tap(find.byTooltip('Yopish').last);
    await tester.pumpAndSettle();

    await _tap(
      tester,
      find.descendant(
        of: find.byType(AmsSidebar),
        matching: find.text('Sifat nazorati'),
      ),
    );
    for (final t in ['Natijalar', "E'tirozlar", 'Navbat']) {
      await _tap(tester, _tab(t));
    }
    await _tap(tester, find.byKey(const ValueKey('obs-o_q4')));
    expect(find.text("Dars hali o'tmagan"), findsOneWidget);
    await tester.tap(find.byTooltip('Yopish').last);
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('obs-schedule')));
    expect(find.text('Kuzatuv belgilash'), findsWidgets);
    await _tap(tester, find.text('Bekor qilish'));

    await _tap(
      tester,
      find.descendant(of: find.byType(AmsSidebar), matching: find.text('KPI')),
    );
    await _tap(tester, find.byKey(const ValueKey('kpi-prev')));
    await _tap(tester, _tab('Vaznlar'));
    await _tap(tester, _tab("E'tirozlar"));
    await _tap(tester, find.byKey(const ValueKey('kpi-appeal-ka_0')));
    expect(find.textContaining('Qabul qilindi'), findsOneWidget);
    await tester.tap(find.byTooltip('Yopish').last);
    await tester.pumpAndSettle();

    await _finish(tester);
  });

  testWidgets('metodist KPI vaznlarini taklif qiladi', (tester) async {
    await _open(tester, '935550011', 'KPI');
    await _tap(tester, _tab('Vaznlar'));
    // Ko'rib chiqilayotgan taklif bor — yangi taklif tugmasi o'chiq.
    final propose = tester.widget<AmsButton>(
      find.byKey(const ValueKey('kpi-propose')),
    );
    expect(propose.onPressed, isNull);
    expect(find.byKey(const ValueKey('kpi-approve')), findsNothing);
    await _finish(tester);
  });
}
