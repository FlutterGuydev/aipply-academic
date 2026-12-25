import 'package:admin_web/app/admin_app.dart';
import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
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

Future<void> _login(WidgetTester tester, String phone) async {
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
  await tester.tap(find.text('Ustozlar'));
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

Finder _tab(String label) =>
    find.descendant(of: find.byType(AmsTabBar), matching: find.text(label));

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(),
      audience: AppAudience.adminPanel,
    );
  });

  testWidgets("ro'yxat: sonlar, qidiruv, bo'sh natija, sahifalash", (
    tester,
  ) async {
    await _login(tester, '907654321');

    expect(
      find.text('16 faol, 3 moslashuvda, 1 vaqtincha faol emas'),
      findsOneWidget,
    );
    expect(find.text('20 tadan 1–9'), findsOneWidget);
    expect(find.text('Madina Karimova'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), 'Karimov Aziz');
    await _settle(tester);
    expect(find.text('Hech kim topilmadi'), findsOneWidget);

    await _tap(tester, find.text('Filtrlarni tozalash'));
    expect(find.text('Madina Karimova'), findsOneWidget);

    await _tap(tester, find.text('Keyingi'));
    expect(find.text('20 tadan 10–18'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets("nomzod qo'shish: qisqa raqam, takroriy raqam, saqlash", (
    tester,
  ) async {
    await _login(tester, '907654321');

    await _tap(tester, find.text("Nomzod qo'shish"));
    Finder field(String label) => find.descendant(
      of: find.widgetWithText(AmsTextField, label),
      matching: find.byType(TextField),
    );
    await tester.enterText(field('Ism'), 'Sevara');
    await tester.enterText(field('Familiya'), 'Qodirova');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('candidate-phone')),
        matching: find.byType(TextField),
      ),
      '90 123 45',
    );
    await _tap(tester, find.text('Tanlang').first);
    await _tap(
      tester,
      find.ancestor(
        of: find.text('Prompt Engineering').last,
        matching: find.byWidgetPredicate((w) => w is PopupMenuEntry),
      ),
    );
    await _tap(tester, find.byKey(const ValueKey('candidate-save')));

    expect(
      find.text("Raqam to'liq emas. 9 ta raqam kiriting."),
      findsOneWidget,
    );
    expect(find.text("1 ta maydonni to'g'rilang"), findsOneWidget);

    final phone = find.descendant(
      of: find.byKey(const ValueKey('candidate-phone')),
      matching: find.byType(TextField),
    );
    await tester.enterText(phone, '901234567');
    await _tap(tester, find.byKey(const ValueKey('candidate-save')));
    expect(find.text('Bu raqam bilan ustoz allaqachon bor'), findsOneWidget);
    expect(find.text('Profilni ochish'), findsOneWidget);

    await tester.enterText(phone, '909998877');
    await _tap(tester, find.byKey(const ValueKey('candidate-save')));
    // Saqlash → ro'yxat → profil: ketma-ket uchta demo so'rov.
    await _settle(tester);
    await _settle(tester);

    expect(find.text('Sevara Qodirova'), findsWidgets);
    expect(find.text('Moslashuvda'), findsOneWidget);
    expect(find.text("Nomzod qo'shildi. Onbording dasturi ochildi"), findsOne);

    await _finish(tester);
  });

  testWidgets('profil: tablar va tahrirlash (chegara tasdiqqa ketadi)', (
    tester,
  ) async {
    await _login(tester, '907654321');

    await _tap(tester, find.byKey(const ValueKey('teacher-u_madina')));
    expect(find.text('85,9'), findsOneWidget);
    expect(find.text('SIP-24'), findsOneWidget);
    expect(find.text("Master darajasi"), findsOneWidget);

    await _tap(tester, _tab('Yuklama'));
    expect(find.text('Yuklama yuqori'), findsOneWidget);
    expect(find.text('Haftalik darslar'), findsOneWidget);

    await _tap(tester, _tab('KPI'));
    expect(find.text("Ball nimadan yig'ildi"), findsOneWidget);
    expect(find.text('29,4'), findsOneWidget);

    await _tap(tester, _tab('Daraja tarixi'));
    expect(find.text('Hozirgi daraja'), findsOneWidget);
    expect(
      find.text("Ariza ko'rib chiqilmoqda. 7 talabdan 7 tasi bajarilgan"),
      findsOneWidget,
    );

    await _tap(tester, find.byKey(const ValueKey('profile-edit')));
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('profile-limit')),
        matching: find.byType(TextField),
      ),
      '44',
    );
    await _tap(tester, find.byKey(const ValueKey('profile-save')));
    expect(
      find.text('Haftalik chegara 44 soat — tasdiq kutmoqda'),
      findsOneWidget,
    );

    await _tap(tester, _tab('Faoliyat'));
    expect(find.text('Profil tahrirlandi'), findsOneWidget);
    expect(
      find.text('Sardor Umarov: haftalik chegara (tasdiq kutmoqda)'),
      findsOneWidget,
    );

    await _finish(tester);
  });

  testWidgets('profildan vazifa berish: ustoz oldindan tanlangan', (
    tester,
  ) async {
    await _login(tester, '907654321');
    tester.view.physicalSize = const Size(1440, 2000);
    await _tap(tester, find.byKey(const ValueKey('teacher-u_madina')));

    await _tap(tester, find.byKey(const ValueKey('profile-assign-task')));
    expect(find.text('1 ta ustoz tanlandi'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('new-task-title')),
        matching: find.byType(TextField),
      ),
      'Profil orqali berilgan vazifa',
    );
    await _tap(tester, find.byKey(const ValueKey('new-task-save')));
    expect(find.text('Vazifa berildi'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets("metodist faqat ko'radi", (tester) async {
    await _login(tester, '935550011');
    expect(find.text('Madina Karimova'), findsOneWidget);
    expect(find.text("Nomzod qo'shish"), findsNothing);

    await _tap(tester, find.byKey(const ValueKey('teacher-u_madina')));
    expect(find.byKey(const ValueKey('profile-edit')), findsNothing);

    await _finish(tester);
  });
}
