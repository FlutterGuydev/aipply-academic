import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teacher_app/app/teacher_app.dart';

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(),
      audience: AppAudience.teacherApp,
    );
  });

  testWidgets('ustoz kiradi va Bosh sahifani ko\'radi', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TeacherApp());
    await tester.pumpAndSettle();
    expect(find.text('Tizimga kirish'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), '901234567');
    await tester.tap(find.text('Kod olish'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Kodni kiriting'), findsOneWidget);

    // Oxirgi raqam kiritilishi bilan avtomatik tekshiriladi.
    await tester.enterText(find.byType(TextField), DemoStore.loginCode);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.textContaining('Madina'), findsWidgets);
    expect(find.text('Kontekst bilan ishlash'), findsWidgets);
    expect(find.text('SIP-24 hisobotini yuboring'), findsOneWidget);
    expect(find.text('Bosh sahifa'), findsOneWidget);
  });
}
