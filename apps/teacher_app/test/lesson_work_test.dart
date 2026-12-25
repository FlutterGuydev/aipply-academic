import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teacher_app/app/teacher_app.dart';

/// Internet uzilishini taqlid qiladi: [offline] bo'lsa yozish so'rovlari
/// serverga yetmaydi.
final class _FlakyRepo implements LessonWorkRepository {
  _FlakyRepo(this._inner);

  final LessonWorkRepository _inner;
  bool offline = false;

  /// Dars holatini almashtirib ko'rsatadi (masalan, "Dars ketmoqda").
  LessonStatus? status;

  @override
  Future<Result<LessonWork>> work(String lessonId) async {
    final r = await _inner.work(lessonId);
    final s = status;
    if (s == null) return r;
    return r.map(
      (w) => LessonWork(
        lesson: w.lesson.copyWith(status: s),
        checklist: w.checklist,
        students: w.students,
        report: w.report,
      ),
    );
  }

  @override
  Future<Result<LessonWork>> startPreparation(
    String lessonId, {
    required AppUser by,
  }) async => offline
      ? const Result.err(NetworkFailure())
      : _inner.startPreparation(lessonId, by: by);

  @override
  Future<Result<LessonWork>> setPreparationItem(
    String lessonId,
    String itemId, {
    required bool done,
    required AppUser by,
  }) async => offline
      ? const Result.err(NetworkFailure())
      : _inner.setPreparationItem(lessonId, itemId, done: done, by: by);

  @override
  Future<Result<LessonWork>> submitReport(
    String lessonId,
    LessonReportInput input, {
    required AppUser by,
  }) async => offline
      ? const Result.err(NetworkFailure())
      : _inner.submitReport(lessonId, input, by: by);
}

void main() {
  // Chorshanba, 23.12.2026, 11:50. PE-11 tayyorgarlik muddati — 12:00,
  // SIP-24 hisobot kutmoqda (muddat 23:00).
  final now = DateTime(2026, 12, 23, 11, 50);
  late MemoryLessonDraftStore drafts;
  late _FlakyRepo repo;

  setUp(() async {
    await GetIt.I.reset();
    drafts = MemoryLessonDraftStore();
    GetIt.I.registerSingleton<LessonDraftStore>(drafts);
    ServiceLocator.configure(
      backend: DemoBackend(clock: FixedClock(now)),
      audience: AppAudience.teacherApp,
      clock: FixedClock(now),
    );
    repo = _FlakyRepo(GetIt.I<LessonWorkRepository>());
    GetIt.I
      ..allowReassignment = true
      ..registerSingleton<LessonWorkRepository>(repo);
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

  Future<void> tapKey(WidgetTester tester, String key) async {
    final f = find.byKey(ValueKey(key));
    await reveal(tester, f);
    await tester.tap(f);
    await settle(tester);
  }

  Future<void> openSchedule(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AmsBottomBar),
        matching: find.text('Jadval'),
      ),
    );
    await settle(tester);
  }

  /// Jadvaldan dars → oyna → asosiy harakat.
  Future<void> openLesson(WidgetTester tester, String id) async {
    await tapKey(tester, 'lesson-$id');
    await tapKey(tester, 'lesson-action');
  }

  Finder field(String key) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextField),
  );

  String progress(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('prep-progress'))).data!;

  Future<LessonWork> serverWork(WidgetTester tester, String id) async =>
      (await tester.runAsync(() => repo.work(id)))!.valueOrNull!;

  testWidgets(
    'tayyorgarlik: bandlar belgilanadi, jadval va server yangilanadi',
    (tester) async {
      await login(tester);
      await openSchedule(tester);
      await openLesson(tester, 'l_pe11_12');

      expect(find.text('Darsga tayyorgarlik'), findsOneWidget);
      expect(progress(tester), '3/5');
      expect(find.textContaining('Bugun 12:00 gacha'), findsOneWidget);

      await tapKey(tester, 'prep-item-homework');
      expect(progress(tester), '4/5');
      await tapKey(tester, 'prep-item-tech');
      expect(progress(tester), '5/5');
      expect(find.byKey(const ValueKey('prep-complete')), findsOneWidget);
      // Muddatgacha belgilangan — "kech" belgisi yo'q.
      expect(find.byKey(const ValueKey('prep-late-tech')), findsNothing);

      // Ustoz va admin bir xil holatni ko'radi.
      final w = await serverWork(tester, 'l_pe11_12');
      expect(w.checklist.doneCount, 5);
      expect(w.lesson.preparation?.done, 5);

      // Orqaga — jadval yangilangan, oynada 5/5.
      await tester.pageBack();
      await settle(tester);
      await tapKey(tester, 'lesson-l_pe11_12');
      expect(find.text('Tayyorgarlik: 5 banddan 5 tasi'), findsOneWidget);
    },
  );

  testWidgets(
    'tayyorgarlik: internet yo\'q — belgi qoralamada, qayta yuboriladi',
    (tester) async {
      await login(tester);
      await openSchedule(tester);
      await openLesson(tester, 'l_pe11_12');

      repo.offline = true;
      await tapKey(tester, 'prep-item-homework');
      expect(find.byKey(const ValueKey('prep-sync-failed')), findsOneWidget);
      expect(progress(tester), '4/5'); // telefonda belgilangan
      expect(find.text('Yuborilmagan'), findsOneWidget);
      expect(await tester.runAsync(() => drafts.pendingItems('l_pe11_12')), {
        'homework': true,
      });

      // Sahifani yopib qayta ochsak ham belgi yo'qolmaydi.
      await tester.pageBack();
      await settle(tester);
      await openLesson(tester, 'l_pe11_12');
      expect(progress(tester), '4/5');

      repo.offline = false;
      final retry = find.text('Qayta yuborish');
      if (retry.evaluate().isNotEmpty) {
        await tester.tap(retry);
        await settle(tester);
      }
      expect(find.byKey(const ValueKey('prep-sync-failed')), findsNothing);
      expect(find.text('Yuborilmagan'), findsNothing);
      expect(await tester.runAsync(() => drafts.pendingItems('l_pe11_12')), {});
      expect((await serverWork(tester, 'l_pe11_12')).checklist.doneCount, 4);
    },
  );

  testWidgets('hisobot: past davomat izoh talab qiladi → yuboriladi', (
    tester,
  ) async {
    await login(tester);
    await openSchedule(tester);
    await openLesson(tester, 'l_sip24_9');

    expect(find.text('Davomat va hisobot'), findsOneWidget);
    expect(find.text('14/14'), findsOneWidget);
    // Mavzu rejadagi bilan to'ldirilgan.
    expect(
      tester.widget<TextField>(field('report-topic')).controller!.text,
      "Promptni bosqichlarga bo'lish",
    );

    for (final i in [0, 1, 2, 3, 4]) {
      await tapKey(tester, 'student-$i');
    }
    expect(find.text('9/14'), findsOneWidget);
    expect(find.text('Izoh (majburiy)'), findsOneWidget);
    expect(find.byKey(const ValueKey('draft-saved')), findsOneWidget);

    await tapKey(tester, 'report-submit');
    expect(
      find.text("Davomat past yoki mavzu o'zgargan — sababini yozing."),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('report-summary')), findsNothing);

    await tester.enterText(field('report-homework'), '4-bob, 1–5-mashqlar');
    await tester.enterText(field('report-note'), "Besh o'quvchi kasal edi.");
    await settle(tester);

    // Birinchi urinish — internet yo'q: qoralama qoladi.
    repo.offline = true;
    await tapKey(tester, 'report-submit');
    expect(find.byKey(const ValueKey('report-failed')), findsOneWidget);
    final saved = await tester.runAsync(() => drafts.loadReport('l_sip24_9'));
    expect(saved?.absent, {0, 1, 2, 3, 4});
    expect(saved?.homework, '4-bob, 1–5-mashqlar');

    repo.offline = false;
    await tester.tap(find.text('Qayta yuborish'));
    await settle(tester);

    expect(find.byKey(const ValueKey('report-summary')), findsOneWidget);
    expect(find.textContaining('Davomat: 9/14'), findsOneWidget);
    expect(find.text("Ko'rib chiqilmoqda"), findsOneWidget);
    expect(find.text('Kechikkan'), findsNothing);
    expect(await tester.runAsync(() => drafts.loadReport('l_sip24_9')), isNull);

    final w = await serverWork(tester, 'l_sip24_9');
    expect(w.lesson.status, LessonStatus.finished);
    expect(w.report?.attended, 9);
    expect(w.report?.homework, '4-bob, 1–5-mashqlar');
  });

  testWidgets('hisobot qoralamasi sahifa yopilganda saqlanadi', (tester) async {
    await login(tester);
    await openSchedule(tester);
    await openLesson(tester, 'l_sip24_9');

    await tapKey(tester, 'student-5');
    await tester.enterText(field('report-homework'), 'Takrorlash');
    await settle(tester);
    await tester.pageBack();
    await settle(tester);

    await openLesson(tester, 'l_sip24_9');
    expect(find.text('13/14'), findsOneWidget);
    expect(
      tester.widget<TextField>(field('report-homework')).controller!.text,
      'Takrorlash',
    );
    expect(find.byKey(const ValueKey('draft-saved')), findsOneWidget);
  });

  testWidgets('dars ketmoqda: davomat belgilanadi, yuborish dars tugagach', (
    tester,
  ) async {
    await login(tester);
    await openSchedule(tester);
    await openLesson(tester, 'l_pe11_12');

    // Dars boshlandi: tayyorgarlik yopiladi, davomatga o'tiladi.
    repo.status = LessonStatus.inProgress;
    await tester.pageBack();
    await settle(tester);
    await openLesson(tester, 'l_pe11_12');
    expect(find.text('Tayyorgarlik yopilgan'), findsOneWidget);
    await tapKey(tester, 'prep-to-report');

    expect(find.text('Dars davom etmoqda'), findsOneWidget);
    await tapKey(tester, 'student-0');
    expect(find.text('13/14'), findsOneWidget);
    expect(find.text('Hisobot dars tugagach yuboriladi.'), findsOneWidget);
    final submit = tester.widget<AmsButton>(
      find.byKey(const ValueKey('report-submit')),
    );
    expect(submit.onPressed, isNull);
  });

  testWidgets("bosh sahifa: «Yaqin muddatlar» dars sahifalarini ochadi", (
    tester,
  ) async {
    await login(tester);

    await reveal(tester, find.text('PE-11 darsiga tayyorgarlik'));
    await tester.tap(find.text('PE-11 darsiga tayyorgarlik'));
    await settle(tester);
    expect(find.text('Darsga tayyorgarlik'), findsOneWidget);
    expect(progress(tester), '3/5');

    await tester.pageBack();
    await settle(tester);
    await tester.tap(find.text('SIP-24 dars hisoboti'));
    await settle(tester);
    expect(find.text('Davomat va hisobot'), findsOneWidget);
    expect(find.text('14/14'), findsOneWidget);
  });
}
