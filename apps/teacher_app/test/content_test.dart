import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teacher_app/app/teacher_app.dart';

/// Material va videolar, treninglar, kurs takliflari (Madina, o'qituvchi).
void main() {
  // Chorshanba, 23.12.2026, 11:50.
  final now = DateTime(2026, 12, 23, 11, 50);
  final clock = FixedClock(now);

  setUp(() async {
    await GetIt.I.reset();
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
    tester.view.physicalSize = const Size(393 * 3, 2400 * 3);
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

  Future<void> tapFinder(WidgetTester tester, Finder f) async {
    await reveal(tester, f);
    await tester.tap(f);
    await settle(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) =>
      tapFinder(tester, find.byKey(ValueKey(key)));

  Future<void> enter(WidgetTester tester, String key, String text) async {
    final field = find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(TextField),
    );
    await reveal(tester, field);
    await tester.enterText(field, text);
    await tester.pump();
  }

  String keyText(String key) =>
      (find.byKey(ValueKey(key)).evaluate().single.widget as Text).data!;

  final madina = AppUser(
    id: 'u_madina',
    firstName: 'Madina',
    lastName: 'Karimova',
    phone: PhoneNumber.parse('901234567').valueOrNull!,
    role: UserRole.teacher,
    level: TeacherLevel.teacher,
  );

  testWidgets('bosh sahifa: norma → material yuborish (xato, keyin muvaffaq)', (
    tester,
  ) async {
    await login(tester);

    await reveal(tester, find.byKey(const ValueKey('home-content')));
    expect(keyText('home-quota-material'), '2/3');
    expect(keyText('home-quota-video'), '0/3');
    expect(find.text('AI agentlar: darsga qanday olib kirish'), findsOneWidget);

    await tapKey(tester, 'home-content-quota');
    expect(find.text('Material va videolar'), findsOneWidget);
    expect(keyText('quota-material'), '2/3');
    expect(
      find.text('1 ta ish qaytarilgan — tuzatib qayta yuboring'),
      findsOneWidget,
    );

    // Shu hafta material topshirilmagan mavzu.
    final mine = (await tester.runAsync(() => GetIt.I<GetMyContent>()(madina)))!
        .valueOrNull!;
    expect(mine.topics, hasLength(3));
    final used = {
      for (final i in mine.mine)
        if (i.kind == ContentKind.material) i.topic,
    };
    final free = mine.topics.firstWhere((t) => !used.contains(t));

    await tapKey(tester, 'content-add-material');
    await tapKey(tester, 'content-submit');
    expect(
      find.text(
        fieldErrorText(SaveContentItem.topicField, ValidationReason.empty),
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        fieldErrorText(SaveContentItem.titleField, ValidationReason.empty),
      ),
      findsOneWidget,
    );

    await tapKey(tester, 'content-topic');
    await tester.tap(find.text(free.label).last, warnIfMissed: false);
    await settle(tester);
    await enter(tester, 'content-title', 'Hayotiy misolda jadval tuzish');
    await enter(
      tester,
      'content-summary',
      "Kattalar o'z ishidagi hisobotdan boshlaydi, keyin o'zi tekshiradi.",
    );
    await enter(tester, 'content-link', 'ftp://bad');
    await tapKey(tester, 'content-submit');
    expect(
      find.text(
        fieldErrorText(
          SaveContentItem.linkField,
          ValidationReason.invalidFormat,
        ),
      ),
      findsOneWidget,
    );

    await enter(tester, 'content-link', 'https://docs.google.com/d/abc');
    await tapKey(tester, 'content-submit');
    expect(find.text('Tekshiruvga yuborildi'), findsOneWidget);
    await settle(tester);
    expect(keyText('quota-material'), '3/3');

    final after = (await tester.runAsync(
      () => GetIt.I<GetMyContent>()(madina),
    ))!.valueOrNull!;
    expect(after.materials.done, 3);
    expect(
      after.mine.where(
        (i) => i.topic == free && i.status == ContentStatus.submitted,
      ),
      isNotEmpty,
    );
  });

  testWidgets('qaytarilgan videoni tuzatib yuborish va kutubxona filtri', (
    tester,
  ) async {
    await login(tester);
    await tapKey(tester, 'home-content-quota');

    await tapKey(tester, 'my-item-cv1');
    expect(find.textContaining("Boshida hayotiy misol yo'q"), findsWidgets);
    await tapKey(tester, 'content-edit');
    await enter(
      tester,
      'content-summary',
      "Boshida do'kondagi hisob misoli, oxirida o'zini tekshirish savoli bor.",
    );
    await tapKey(tester, 'content-submit');
    expect(find.text('Tekshiruvga yuborildi'), findsOneWidget);
    await settle(tester);
    expect(
      find.text('1 ta ish qaytarilgan — tuzatib qayta yuboring'),
      findsNothing,
    );

    final mine = (await tester.runAsync(() => GetIt.I<GetMyContent>()(madina)))!
        .valueOrNull!;
    expect(
      mine.history.firstWhere((i) => i.id == 'cv1').status,
      ContentStatus.submitted,
    );

    // Kutubxona: mavzu bo'yicha filtr.
    await tapFinder(tester, find.text('Kutubxona'));
    expect(find.byKey(const ValueKey('library-cl1')), findsOneWidget);
    expect(find.byKey(const ValueKey('library-cl0')), findsOneWidget);
    await tapKey(tester, 'lib-topic-excel');
    expect(find.byKey(const ValueKey('library-cl1')), findsOneWidget);
    expect(find.byKey(const ValueKey('library-cl0')), findsNothing);
  });

  testWidgets('treninglar: kelgusi, qatnashilgan, fikr qoldirish', (
    tester,
  ) async {
    await login(tester);

    // Feruzaning bugungi treningi: davomatni trener belgilaydi.
    final feruza = AppUser(
      id: 'u_feruza',
      firstName: 'Feruza',
      lastName: 'Master',
      phone: PhoneNumber.parse('901112233').valueOrNull!,
      role: UserRole.teacher,
      level: TeacherLevel.master,
    );
    final marked = await tester.runAsync(
      () => GetIt.I<MarkTrainingAttendance>()('tr3', {'u_madina'}, by: feruza),
    );
    expect(marked!.valueOrNull, isNotNull);

    await tapKey(tester, 'home-next-training');
    expect(find.text('Treninglar'), findsOneWidget);
    expect(find.byKey(const ValueKey('training-tr2')), findsOneWidget);
    expect(find.byKey(const ValueKey('training-tr1')), findsOneWidget);
    expect(find.text('Qatnashdingiz'), findsNWidgets(2));
    // tr1 ga fikr allaqachon qoldirilgan.
    expect(find.byKey(const ValueKey('feedback-tr1')), findsNothing);
    // O'qituvchi trener emas — majburiyat kartasi yo'q.
    expect(find.byKey(const ValueKey('training-new')), findsNothing);

    await tapKey(tester, 'feedback-tr3');
    await tapKey(tester, 'feedback-save');
    expect(
      find.text(
        fieldErrorText(
          LeaveTrainingFeedback.ratingField,
          ValidationReason.invalidFormat,
        ),
      ),
      findsOneWidget,
    );
    await tapKey(tester, 'rating-4');
    await tapKey(tester, 'feedback-save');
    expect(find.text('Fikringiz uchun rahmat'), findsOneWidget);
    await settle(tester);
    expect(find.byKey(const ValueKey('feedback-tr3')), findsNothing);
  });

  testWidgets('kurslar: pullik kurs taklifi va tasdiqlangan kurs yakuni', (
    tester,
  ) async {
    await login(tester);
    await tapFinder(tester, find.text('Profil'));
    await tapKey(tester, 'profile-courses');
    expect(find.text('Kurslarim'), findsWidgets);
    expect(find.byKey(const ValueKey('my-course-k1')), findsOneWidget);
    expect(find.text('Qaror kutilmoqda'), findsWidgets);

    await tapKey(tester, 'course-propose');
    await tapKey(tester, 'course-submit');
    expect(
      find.text(
        fieldErrorText(ProposeCourse.reasonField, ValidationReason.empty),
      ),
      findsOneWidget,
    );
    await enter(tester, 'course-title', 'Prompt muhandisligi asoslari');
    await enter(tester, 'course-platform', 'Coursera');
    await enter(tester, 'course-link', 'https://coursera.org/prompt');
    await enter(tester, 'course-price', '250000');
    await enter(tester, 'course-topic', 'AI');
    await enter(
      tester,
      'course-reason',
      "AI darslarida o'quvchilarga aniq so'rov yozishni o'rgatish uchun.",
    );
    await tapKey(tester, 'course-submit');
    expect(find.text('Taklif yuborildi'), findsOneWidget);
    await settle(tester);
    expect(find.text('Prompt muhandisligi asoslari'), findsOneWidget);

    final mine = (await tester.runAsync(() => GetIt.I<GetMyCourses>()(madina)))!
        .valueOrNull!;
    final added = mine.firstWhere(
      (c) => c.title == 'Prompt muhandisligi asoslari',
    );
    expect(added.status, CourseStatus.pending);
    expect(added.price, 250000);
  });
}
