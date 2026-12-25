import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teacher_app/app/teacher_app.dart';

/// Reyting va tangalar, jamoa va qadriyatlar, xonalar grafigi va eslatmalar.
void main() {
  // Payshanba, 24.12.2026, 11:50.
  final now = DateTime(2026, 12, 24, 11, 50);
  final clock = FixedClock(now);

  setUp(() async {
    await GetIt.I.reset();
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
    tester.view.physicalSize = const Size(393 * 3, 2600 * 3);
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

  testWidgets(
    "bosh sahifa: tanga, ertangi dars eslatmasi va odob-axloqni tasdiqlash",
    (tester) async {
      await login(tester);

      await reveal(tester, find.byKey(const ValueKey('home-coins')));
      expect(find.textContaining('tanga ·'), findsOneWidget);
      expect(
        find.text('Ertaga soat 09:00 da darsingiz bor (SIP-24, 201-xona)'),
        findsOneWidget,
      );
      expect(find.text('Ertaga yana 2 ta dars'), findsOneWidget);

      // Yangi odob-axloq versiyasi → tasdiqlash → bosh sahifadan yo'qoladi.
      await tapKey(tester, 'home-culture-ethics');
      expect(find.text('Vaqtga rioya'), findsOneWidget);
      await tapKey(tester, 'culture-ack-ethics');
      expect(find.text('Odob-axloq qoidalari tasdiqlandi'), findsOneWidget);
      expect(find.byKey(const ValueKey('culture-done-ethics')), findsOneWidget);

      await tester.tap(find.byTooltip('Orqaga'));
      await settle(tester);
      expect(find.byKey(const ValueKey('home-culture-ethics')), findsNothing);
      expect(find.byKey(const ValueKey('home-coins')), findsOneWidget);
    },
  );

  testWidgets("profil → reyting: tangalar, o'quvchi bahosi, daftar", (
    tester,
  ) async {
    await login(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AmsBottomBar),
        matching: find.text('Profil'),
      ),
    );
    await settle(tester);

    await tapKey(tester, 'profile-rating');
    expect(find.text('Reyting va tangalar'), findsOneWidget);
    final coins = tester.widget<Text>(find.byKey(const ValueKey('my-coins')));
    expect(int.parse(coins.data!), greaterThan(0));
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('my-rating'))).data,
      '4,8',
    );
    expect(find.byKey(const ValueKey('leader-u_madina')), findsOneWidget);
    await reveal(tester, find.text('Mening daftarim'));
    expect(find.textContaining('hisoboti'), findsWidgets);
  });

  testWidgets("xonalar grafigi va networking (Telegram, chat yo'q)", (
    tester,
  ) async {
    await login(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AmsBottomBar),
        matching: find.text('Profil'),
      ),
    );
    await settle(tester);

    await tapKey(tester, 'profile-rooms');
    expect(find.text('Xonalar grafigi'), findsOneWidget);
    expect(find.text('204-xona'), findsOneWidget);
    expect(find.byKey(const ValueKey('room-lesson-l_pe11_12')), findsOneWidget);
    await tester.tap(find.text('Ertaga'));
    await settle(tester);
    expect(find.text('201-xona'), findsOneWidget);

    await tester.tap(find.byTooltip('Orqaga'));
    await settle(tester);
    await tapKey(tester, 'profile-culture');
    final teamTab = find.descendant(
      of: find.byType(AmsTabBar),
      matching: find.text('Jamoa'),
    );
    await tester.ensureVisible(teamTab);
    await settle(tester);
    await tester.tap(teamTab);
    await settle(tester);
    expect(find.byKey(const ValueKey('staff-u_sardor')), findsOneWidget);
    expect(find.text('@sardor_u'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('staff-search')),
        matching: find.byType(TextField),
      ),
      'metodist',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.byKey(const ValueKey('staff-u_nilufar')), findsOneWidget);
    expect(find.byKey(const ValueKey('staff-u_sardor')), findsNothing);
  });
}
