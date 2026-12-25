import 'package:admin_web/app/admin_app.dart';
import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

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

Finder _key(String key) => find.byKey(ValueKey(key));

Finder _field(String key) =>
    find.descendant(of: _key(key), matching: find.byType(TextField));

Finder _tab(String prefix) => find.descendant(
  of: find.byType(AmsTabBar),
  matching: find.textContaining(prefix),
);

/// Akademik rahbar: imtihon boshqaradi, loyihani tekshiradi, intizom ochadi.
const _shahnoza = '909990011';

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(),
      audience: AppAudience.adminPanel,
    );
  });

  testWidgets('imtihon natijasi va loyihani qabul qilish', (tester) async {
    await _open(tester, _shahnoza, 'Imtihon va loyiha');

    expect(find.text('Belgilangan imtihonlar'), findsOneWidget);
    expect(_key('exam-ex_z2'), findsOneWidget);

    // Natija: forma xatosi, keyin o'tish bali.
    await _tap(tester, _key('exam-record-ex_z2'));
    await _tap(tester, _key('exam-result-save'));
    expect(find.textContaining('Ball'), findsWidgets);
    await tester.enterText(_field('exam-score'), '77');
    await _tap(tester, _key('exam-result-save'));
    expect(find.textContaining("77/100, o'tdi"), findsOneWidget);
    expect(_key('exam-ex_z2'), findsNothing);

    // Urinishlar: Rustam qulflangan.
    await _tap(tester, _tab('Urinishlar'));
    expect(_key('exam-status-u_rustam'), findsOneWidget);
    expect(find.text('Qulflangan'), findsWidgets);

    // Loyiha: Madinaning loyihasi tekshiruvda — qabul qilinadi.
    await _tap(tester, _tab('Loyihalar'));
    await _tap(tester, _key('project-pr_madina'));
    await _tap(tester, _key('project-accept'));
    expect(find.text('Loyiha qabul qilindi'), findsOneWidget);
    expect(find.text('Qabul qilingan'), findsWidgets);

    await _finish(tester);
  });

  testWidgets('kirish-chiqish: kechikkan darsdan intizom ishi', (tester) async {
    await _open(tester, _shahnoza, 'Kirish-chiqish');

    expect(find.textContaining('Kamera'), findsWidgets);
    expect(_key('checkin-l_pe08_4'), findsOneWidget);
    expect(_key('checkin-kpi-late'), findsOneWidget);

    await _tap(tester, _key('checkin-case-l_pe08_4'));
    await _tap(tester, _key('checkin-case-open'));
    expect(find.text('Intizom ishi ochildi'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets('daraja arizasida imtihon va loyiha tayyorligi', (tester) async {
    await _open(tester, _shahnoza, 'Daraja oshirish');
    await _tap(tester, _key('application-app_madina'));

    expect(_key('exam-readiness'), findsOneWidget);
    // Karta arizadan keyin yuklanadi.
    await _settle(tester);
    expect(find.text('Keyingi etapga hali tayyor emas'), findsOneWidget);
    expect(find.text('loyiha qabul qilinmagan'), findsOneWidget);

    await _finish(tester);
  });
}
