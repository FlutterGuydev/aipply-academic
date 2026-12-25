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

/// Kirish va "Ustozlar → Onbording" sahifasiga o'tish.
Future<void> _signIn(WidgetTester tester, String phone) async {
  await tester.enterText(find.byType(TextField).at(0), phone);
  await tester.tap(find.text('Kod olish'));
  await _settle(tester);
  await tester.enterText(find.byType(TextField), DemoStore.loginCode);
  await _settle(tester);
  await tester.tap(find.text('Ustozlar'));
  await _settle(tester);
  await _tap(tester, find.text('Onbording').first);
}

Future<void> _login(WidgetTester tester, String phone) async {
  tester.view.physicalSize = const Size(1440, 1024);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const AdminApp());
  await tester.pumpAndSettle();
  await _signIn(tester, phone);
}

Future<void> _signOut(WidgetTester tester) async {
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

Future<void> _score(WidgetTester tester, String criterion, int score) => _tap(
  tester,
  find.descendant(
    of: find.byKey(ValueKey('criterion-$criterion')),
    matching: find.byKey(ValueKey('score-$score')),
  ),
);

Future<void> _pick(WidgetTester tester, String option) => _tap(
  tester,
  find.ancestor(
    of: find.text(option).last,
    matching: find.byWidgetPredicate((w) => w is PopupMenuEntry),
  ),
);

Future<void> _type(WidgetTester tester, String key, String text) async {
  final f = find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextField),
  );
  await tester.ensureVisible(f);
  await tester.enterText(f, text);
  await tester.pump();
}

void main() {
  setUp(() async {
    await GetIt.I.reset();
    ServiceLocator.configure(
      backend: DemoBackend(),
      audience: AppAudience.adminPanel,
    );
  });

  testWidgets("ro'yxat, nomzod bosqichlari, test va dastur versiyasi", (
    tester,
  ) async {
    await _login(tester, '907654321');

    expect(find.text('14 kunlik dastur, versiya 1.2'), findsOneWidget);
    expect(find.text('Bekzod Aliyev'), findsOneWidget);
    expect(find.text('Sevara Rustamova'), findsOneWidget);
    expect(find.text('6. Bilim testi'), findsOneWidget);
    expect(find.text('Tekshiruvda'), findsNWidgets(2));

    await _tap(tester, find.byKey(const ValueKey('candidate-u_bekzod')));
    expect(find.text('12 bosqichdan 5 tasi tasdiqlangan'), findsOneWidget);
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('Oldingi bosqichdan keyin ochiladi'), findsNWidgets(6));

    await _tap(tester, _tab('Test natijasi'));
    expect(find.text('Bilim testi, 1-urinish'), findsOneWidget);
    expect(find.text('70%'), findsNWidgets(2));
    expect(find.text('Yana 2 ta urinish bor'), findsOneWidget);

    await _tap(tester, _tab('Videolar'));
    expect(find.text('2-urinishda'), findsOneWidget);

    // Menejer metodistning ishini qila olmaydi.
    await _tap(tester, _tab('Amaliy topshiriq'));
    expect(find.text('Topshiriq hali yuborilmagan'), findsOneWidget);

    // Dastur: 1.3 qoralamasi → chiqariladi.
    await _tap(tester, find.text('Onbording').first);
    await _tap(tester, find.byKey(const ValueKey('onboarding-program')));
    expect(find.text('Versiya 1.3, qoralama'), findsOneWidget);
    expect(find.text("6-kun, o'tish bali 80%"), findsOneWidget);
    await _type(tester, 'setting-${SaveProgramDraft.passField}', '120');
    await _tap(tester, find.byKey(const ValueKey('program-save')));
    expect(find.text('50 dan 100% gacha kiriting.'), findsOneWidget);
    await _type(tester, 'setting-${SaveProgramDraft.passField}', '85');
    await _tap(tester, find.byKey(const ValueKey('program-publish')));
    await _tap(tester, find.text('Chiqarish'));
    expect(find.text('1.3 versiyasi chiqarildi'), findsOneWidget);
    expect(find.text("6-kun, o'tish bali 85%"), findsOneWidget);

    await _signOut(tester);
  });

  testWidgets('metodist: amaliy topshiriqni qayta ishlashga yuboradi', (
    tester,
  ) async {
    await _login(tester, '935550011');
    await _tap(tester, find.byKey(const ValueKey('candidate-u_sevara')));
    await _tap(tester, _tab('Amaliy topshiriq'));

    expect(find.text('Amaliy qism qisqa'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('practical-rework')));
    expect(find.text('Barcha mezonlarni baholang.'), findsOneWidget);

    await _score(tester, 'structure', 2);
    await _score(tester, 'practice', 3);
    await _score(tester, 'rubric', 4);
    expect(find.text('57 / 100'), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('practical-rework')));
    expect(find.text('Sevara Rustamova, 9. Amaliy topshiriq'), findsOneWidget);
    await _type(tester, 'review-comment', 'Qisqa');
    await _tap(tester, find.byKey(const ValueKey('review-send')));
    expect(find.text('Kamida 20 belgi yozing.'), findsOneWidget);

    await _type(
      tester,
      'review-comment',
      "Amaliy mashg'ulotga kamida 50 daqiqa ajrating",
    );
    await _tap(tester, find.byKey(const ValueKey('review-send')));
    expect(find.text('Topshiriq qayta ishlashga yuborildi'), findsOneWidget);
    expect(find.text('Qayta ishlashga yuborilgan'), findsOneWidget);

    await _tap(tester, _tab('Bosqichlar'));
    expect(find.text('Qayta ishlash'), findsOneWidget);

    await _signOut(tester);
  });

  testWidgets('demo dars → rahbar tasdiqlaydi → Faol, Assistent', (
    tester,
  ) async {
    await _login(tester, '935550011');
    await _tap(tester, find.byKey(const ValueKey('candidate-u_zarina')));

    // 8-ekran: 2-versiya tasdiqlangan, izoh bajarilgan.
    await _tap(tester, _tab('Amaliy topshiriq'));
    expect(find.text('Izoh bajarilgan'), findsOneWidget);
    expect(find.text('85 / 100'), findsOneWidget);

    await _tap(tester, _tab('Demo dars'));
    for (final (id, s) in [
      ('explain', 5),
      ('structure', 4),
      ('group', 3),
      ('practice', 4),
      ('time', 3),
    ]) {
      await _score(tester, id, s);
    }
    expect(find.text('78'), findsOneWidget);
    await _type(
      tester,
      'demo-conclusion',
      'Mavzuni aniq tushuntiradi. Guruh bilan ishlashda mentor kuzatuvi '
          'kerak.',
    );
    await _tap(tester, find.text('Tanlang').last);
    await _pick(tester, 'Tasdiqlash');
    await _tap(tester, find.byKey(const ValueKey('demo-submit')));
    expect(find.text('Xulosa rahbarga yuborildi'), findsOneWidget);

    await _tap(tester, _tab('Yakuniy qaror'));
    expect(find.text('Qarorni akademik rahbar qabul qiladi'), findsOneWidget);

    await _signOut(tester);
    await _signIn(tester, '909990011');
    await _tap(tester, find.byKey(const ValueKey('candidate-u_zarina')));
    await _tap(tester, _tab('Yakuniy qaror'));
    expect(find.text('78 ball, chegara 70'), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('decision-approve')));
    expect(find.text('Izoh yozing.'), findsOneWidget);
    await _type(
      tester,
      'decision-comment',
      'Birinchi oy mentor kuzatuvida ishlaydi',
    );
    await _tap(tester, find.byKey(const ValueKey('decision-approve')));
    expect(find.text('Zarina Holmatovani tasdiqlaysizmi?'), findsOneWidget);
    await _tap(tester, find.text('Tasdiqlash').last);

    expect(find.text('Qaror saqlandi'), findsOneWidget);
    expect(find.text('Onbording yakunlandi'), findsOneWidget);
    expect(find.text('Mentorga biriktirildi'), findsOneWidget);
    final status = tester.widget<AmsBadge>(
      find.byKey(const ValueKey('candidate-status')),
    );
    expect(status.label, 'Faol');
    expect(find.text('Assistent'), findsWidgets);

    await _signOut(tester);
  });

  testWidgets('rahbar nomzodni rad etadi: sabab majburiy', (tester) async {
    await _login(tester, '935550011');
    await _tap(tester, find.byKey(const ValueKey('candidate-u_sevara')));
    await _tap(tester, _tab('Amaliy topshiriq'));
    await _score(tester, 'structure', 1);
    await _score(tester, 'practice', 1);
    await _score(tester, 'rubric', 2);
    await _tap(tester, find.byKey(const ValueKey('practical-reject')));
    await _type(
      tester,
      'review-comment',
      'Dars rejasi mavzuga umuman mos kelmaydi',
    );
    await _tap(tester, find.byKey(const ValueKey('review-send')));
    expect(
      find.text('Topshiriq rad etildi. Yakuniy qarorni rahbar qabul qiladi'),
      findsOneWidget,
    );

    await _signOut(tester);
    await _signIn(tester, '909990011');
    expect(find.text('Qaror kutilmoqda'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('candidate-u_sevara')));
    await _tap(tester, _tab('Yakuniy qaror'));
    await _tap(tester, find.byKey(const ValueKey('decision-reject')));
    await _type(tester, 'reject-reason', 'Qisqa');
    await _tap(tester, find.byKey(const ValueKey('reject-confirm')));
    expect(find.text('Kamida 20 belgi yozing.'), findsOneWidget);
    await _type(
      tester,
      'reject-reason',
      'Amaliy topshiriq talabga javob bermadi',
    );
    await _tap(tester, find.byKey(const ValueKey('reject-confirm')));

    expect(find.text('Nomzod rad etildi'), findsOneWidget);
    final status = tester.widget<AmsBadge>(
      find.byKey(const ValueKey('candidate-status')),
    );
    expect(status.label, 'Arxivda');

    await _signOut(tester);
  });
}
