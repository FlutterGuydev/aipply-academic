import 'package:admin_web/app/admin_app.dart';
import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

/// Etap dasturlari: etaplar bo'yicha sonlar, ustoz rejasi, dastur jadvallari
/// va ustoz profilidagi panel.

// Chorshanba, 23.12.2026, 11:50.
final _now = DateTime(2026, 12, 23, 11, 50);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 2; i++) {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }
}

Future<void> _login(WidgetTester tester, String module) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const AdminApp());
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), '907654321');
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
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await _settle(tester);
}

Future<void> _key(WidgetTester tester, String key) =>
    _tap(tester, find.byKey(ValueKey(key)));

String _kpiValue(WidgetTester tester, String key) {
  final texts = tester.widgetList<Text>(
    find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(Text)),
  );
  return texts.map((t) => t.data).join('|');
}

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(clock: FixedClock(_now)),
      audience: AppAudience.adminPanel,
      clock: FixedClock(_now),
    );
  });

  testWidgets('etaplar: sonlar, diqqat filtri, ustoz rejasi', (tester) async {
    await _login(tester, 'Etap dasturlari');

    expect(_kpiValue(tester, 'stage-card-candidate'), contains('|3|'));
    expect(
      _kpiValue(tester, 'stage-card-assistant'),
      contains("4 000 000 so'm"),
    );
    expect(_kpiValue(tester, 'stage-card-dictatorPro'), contains(r'1000 $'));
    expect(find.byKey(const ValueKey('stage-u_bekzod')), findsOneWidget);
    expect(find.text('KS videolarida rejadan 2 qism orqada'), findsOneWidget);

    // Diqqat talab: rejada bo'lganlar yashiriladi.
    await _key(tester, 'stages-attention');
    expect(find.byKey(const ValueKey('stage-u_gulnora')), findsNothing);
    expect(find.byKey(const ValueKey('stage-u_zarina')), findsOneWidget);

    // Kandidat rejasi: bugungi 4 band va kechikkan metodika.
    await _key(tester, 'stage-u_bekzod');
    expect(find.text('Bekzod Aliyev'), findsWidgets);
    expect(find.textContaining('6-kun, jami 14'), findsWidgets);
    expect(find.text('Kechikkan bandlar'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('stage-item-candidate.d5.method')),
      findsOneWidget,
    );
    expect(find.text('3-kun: Kunlik test'), findsNWidgets(2)); // 2 urinish
    // 14 kunlik reja: kim darsiga kirdi, kuzatuv; o'tish mezonlari.
    expect(find.byKey(const ValueKey('candidate-plan-table')), findsOneWidget);
    expect(
      find.text(
        "Madina Karimova (O'qituvchi) · PE-11 · 204-xona · 14:00–16:00",
      ),
      findsWidgets,
    );
    expect(find.textContaining('baholaydi: Nilufar Saidova'), findsOneWidget);
    expect(find.text("O'tish mezonlari · 1/5"), findsOneWidget);
    expect(find.text('10 soat / 28 soat'), findsOneWidget);

    await _tap(tester, find.text('Etap dasturlari').last);
    expect(find.byKey(const ValueKey('stage-u_bekzod')), findsOneWidget);

    await _finish(tester);
  });

  testWidgets('dastur: kandidat 14 kun, assistent haftalari', (tester) async {
    await _login(tester, 'Etap dasturlari');

    await _tap(
      tester,
      find.descendant(
        of: find.byKey(const ValueKey('stage-card-candidate')),
        matching: find.text('Dastur'),
      ),
    );
    expect(find.byKey(const ValueKey('candidate-days')), findsOneWidget);
    expect(find.text('Word: jadval, rasm, hujjat · 43%'), findsOneWidget);
    expect(find.text('Yakuniy test, 30 savol'), findsOneWidget);
    expect(find.text('Mini-dars, 15 daq'), findsOneWidget);
    expect(
      find.text('Akademik rahbar qarori: Assistent etapi'),
      findsOneWidget,
    );
    expect(find.text('Har kuni'), findsWidgets);

    await _key(tester, 'program-assistant');
    expect(find.byKey(const ValueKey('assistant-weeks')), findsOneWidget);
    expect(find.text('Kelishilmoqda'), findsOneWidget); // guruh berish

    await _key(tester, 'program-dictator');
    expect(find.text("AI bo'yicha yangilik kiritish"), findsOneWidget);

    await _finish(tester);
  });

  testWidgets('ustoz profili: etap paneli → batafsil', (tester) async {
    await _login(tester, 'Ustozlar');
    await _key(tester, 'teacher-u_madina');

    expect(find.byKey(const ValueKey('profile-stage')), findsOneWidget);
    expect(find.text("3-etap: O'qituvchi"), findsOneWidget);
    await _tap(
      tester,
      find.descendant(
        of: find.byKey(const ValueKey('profile-stage')),
        matching: find.text('Batafsil'),
      ),
    );
    expect(find.text('Madina Karimova'), findsWidgets);
    expect(find.text('Bu haftalik reja'), findsWidgets);

    await _finish(tester);
  });
}
