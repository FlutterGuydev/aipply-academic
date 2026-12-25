import 'package:admin_web/app/admin_app.dart';
import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(),
      audience: AppAudience.adminPanel,
    );
  });

  testWidgets("menejer kiradi, panelni va o'rinbosar oynasini ko'radi", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), '907654321');
    await tester.tap(find.text('Kod olish'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Kodni kiriting'), findsOneWidget);

    // Oxirgi raqam kiritilishi bilan avtomatik tekshiriladi.
    await tester.enterText(find.byType(TextField), DemoStore.loginCode);
    // Jonli panel bir necha ketma-ket demo so'rovdan yig'iladi.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();

    expect(find.text('Boshqaruv paneli'), findsWidgets);
    expect(find.text("SIP-21 guruhiga o'rinbosar topilmagan"), findsOneWidget);
    expect(find.text('Bugungi darslar'), findsWidgets);

    await tester.tap(find.text("O'rinbosar tanlash"));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text("Mos o'rinbosarlar"), findsOneWidget);
    expect(find.text('Chegara'), findsOneWidget);

    // Dashboard 60 soniyalik taymerini yopish uchun chiqamiz.
    await GetIt.I<SessionCubit>().signOut();
    await tester.pumpAndSettle();
  });
}
