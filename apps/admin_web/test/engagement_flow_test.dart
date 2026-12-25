import 'package:admin_web/app/admin_app.dart';
import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

final _now = DateTime(2026, 12, 24, 11, 50);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester, String phone, String module) async {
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

Future<void> _tap(WidgetTester tester, Finder f) async {
  // Fokusdagi maydon o'zini ko'rinadigan qilib, aylantirishni qaytarmasin.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await _settle(tester);
}

Future<void> _tapKey(WidgetTester tester, String key) =>
    _tap(tester, find.byKey(ValueKey(key)));

Finder _tab(String label) =>
    find.descendant(of: find.byType(AmsTabBar), matching: find.text(label));

Finder _input(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(TextField),
);

String _badgeText(WidgetTester tester, String key) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(Text),
      ),
    )
    .data!;

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(clock: FixedClock(_now)),
      audience: AppAudience.adminPanel,
      clock: FixedClock(_now),
    );
  });

  testWidgets('tangalar: reyting, oy ustozini tasdiqlash, qoidalar', (
    tester,
  ) async {
    await _login(tester, '909990011', 'Reyting va tangalar');

    expect(find.byKey(const ValueKey('coin-row-u_dilnoza')), findsOneWidget);
    expect(find.byKey(const ValueKey('tom-confirm')), findsNothing);

    await _tapKey(tester, 'month-prev');
    expect(find.byKey(const ValueKey('tom-confirm')), findsOneWidget);
    await _tapKey(tester, 'tom-confirm');
    await _tap(tester, find.text('Tasdiqlash').last);
    expect(find.textContaining('— Oy ustozi'), findsOneWidget);
    expect(find.byKey(const ValueKey('tom-confirmed')), findsOneWidget);
    expect(find.byKey(const ValueKey('tom-confirm')), findsNothing);

    // Ledger drawer.
    await _tapKey(tester, 'coin-row-u_rustam');
    expect(find.textContaining('tanga,'), findsWidgets);
    await _tap(tester, find.byTooltip('Yopish').last);

    await _tap(tester, _tab('Tanga qoidalari'));
    await tester.enterText(_input('coin-taskEarly'), '150');
    await _tapKey(tester, 'coins-save');
    expect(find.text('Tanga qoidalari saqlandi'), findsNothing);
    await tester.enterText(_input('coin-taskEarly'), '20');
    await _tapKey(tester, 'coins-save');
    expect(find.text('Tanga qoidalari saqlandi'), findsOneWidget);
    final rules = await tester.runAsync(
      () => GetIt.I<EngagementRepository>().coinRules(),
    );
    expect(rules!.valueOrNull!.taskEarly, 20);

    await _finish(tester);
  });

  testWidgets("o'quvchi bahosi: past baho ogohlantirishi va kiritish", (
    tester,
  ) async {
    await _login(tester, '935550011', 'Reyting va tangalar');
    await _tap(tester, _tab("O'quvchi bahosi"));
    expect(find.byKey(const ValueKey('rating-alert-u_rustam')), findsOneWidget);

    await _tapKey(tester, 'rating-add');
    await _tapKey(tester, 'rating-save');
    expect(find.byKey(const ValueKey('rating-save')), findsOneWidget);

    await _tapKey(tester, 'rating-teacher');
    await _tap(tester, find.text('Madina Karimova').last);
    await tester.enterText(_input('rating-group'), 'PE-11');
    await tester.enterText(_input('rating-scores'), '5, 4, 5');
    await tester.enterText(_input('rating-comment'), 'Juda tushunarli');
    await _tapKey(tester, 'rating-save');
    expect(find.text("3 ta baho qo'shildi"), findsOneWidget);
    expect(find.byKey(const ValueKey('rating-save')), findsNothing);

    // Metodist oy ustozini tasdiqlay olmaydi.
    await _tap(tester, _tab('Tangalar'));
    await _tapKey(tester, 'month-prev');
    expect(find.byKey(const ValueKey('tom-confirm')), findsNothing);

    await _finish(tester);
  });

  testWidgets('madaniyat: versiya, tasdiqlaganlar, networking', (tester) async {
    await _login(tester, '909990011', 'Jamoa va qadriyatlar');
    expect(find.byKey(const ValueKey('culture-acks')), findsOneWidget);

    await _tap(tester, _tab('Odob-axloq qoidalari'));
    expect(_badgeText(tester, 'culture-acks'), '9/19 tasdiqladi');
    expect(find.textContaining('Madina Karimova'), findsWidgets);

    await _tapKey(tester, 'culture-edit');
    await tester.enterText(_input('culture-title-0'), 'Vaqtga qat\'iy rioya');
    await _tapKey(tester, 'culture-publish');
    expect(find.text('2-versiya chiqarildi'), findsOneWidget);
    expect(find.text('2-versiya'), findsOneWidget);
    expect(_badgeText(tester, 'culture-acks'), startsWith('0/'));

    await _tap(tester, _tab('Networking'));
    expect(find.byKey(const ValueKey('staff-u_sardor')), findsOneWidget);
    await tester.enterText(_input('staff-search'), 'metodist');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await _settle(tester);
    expect(find.byKey(const ValueKey('staff-u_nilufar')), findsOneWidget);
    expect(find.byKey(const ValueKey('staff-u_sardor')), findsNothing);

    await _tap(
      tester,
      find.descendant(
        of: find.byKey(const ValueKey('staff-u_nilufar')),
        matching: find.byTooltip('Tahrirlash'),
      ),
    );
    await tester.enterText(_input('staff-telegram'), 'ab');
    await _tapKey(tester, 'staff-save');
    expect(find.text('Karta saqlandi'), findsNothing);
    await tester.enterText(_input('staff-telegram'), 'nilufar_metod');
    await _tapKey(tester, 'staff-save');
    expect(find.text('Karta saqlandi'), findsOneWidget);
    expect(find.text('@nilufar_metod'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets(
    'metodist madaniyatni tahrirlay olmaydi; profil reyting nishoni',
    (tester) async {
      await _login(tester, '935550011', 'Jamoa va qadriyatlar');
      expect(find.byKey(const ValueKey('culture-acks')), findsOneWidget);
      expect(find.byKey(const ValueKey('culture-edit')), findsNothing);
      await _tap(tester, _tab('Networking'));
      expect(find.byTooltip('Tahrirlash'), findsNothing);

      await _tap(
        tester,
        find.descendant(
          of: find.byType(AmsSidebar),
          matching: find.text('Ustozlar'),
        ),
      );
      await _tap(tester, find.byKey(const ValueKey('teacher-u_madina')));
      // Profil, so'ng nishonlar: ketma-ket ikkita demo so'rov.
      await _settle(tester);
      expect(_badgeText(tester, 'profile-rating'), contains('baho'));
      expect(_badgeText(tester, 'profile-coins'), contains('tanga'));

      await _finish(tester);
    },
  );
}
