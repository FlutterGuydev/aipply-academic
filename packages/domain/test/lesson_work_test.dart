import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _teacher = AppUser(
  id: 't1',
  firstName: 'Madina',
  lastName: 'Aliyeva',
  phone: PhoneNumber.parse('901234567').valueOrNull!,
  role: UserRole.teacher,
);
final _other = AppUser(
  id: 't2',
  firstName: 'Rustam',
  lastName: 'Qodirov',
  phone: PhoneNumber.parse('901112233').valueOrNull!,
  role: UserRole.teacher,
);

final _start = DateTime(2026, 12, 23, 14);

Lesson _lesson(LessonStatus status, {String teacher = 't1'}) => Lesson(
  id: 'l1',
  groupCode: 'PE-11',
  lessonNumber: 12,
  topic: 'Kontekst bilan ishlash',
  room: '204-xona',
  startsAt: _start,
  endsAt: _start.add(const Duration(minutes: 90)),
  status: status,
  teacherId: teacher,
  teacherName: 'Ustoz',
);

PreparationChecklist _checklist([Map<String, DateTime> done = const {}]) =>
    PreparationChecklist(
      items: PreparationChecklist.standardItems,
      deadline: _start.subtract(PreparationChecklist.leadTime),
      done: done,
    );

LessonWork _work(LessonStatus status, {String teacher = 't1'}) => LessonWork(
  lesson: _lesson(status, teacher: teacher),
  checklist: _checklist(),
  students: [for (var i = 0; i < 10; i++) 'O\'quvchi $i'],
);

/// Xotiradagi repository: faqat holatni saqlaydi, qoidalar use case'da.
final class _Repo implements LessonWorkRepository {
  _Repo(this.current);

  LessonWork current;
  LessonReportInput? submitted;
  int writes = 0;

  @override
  Future<Result<LessonWork>> work(String lessonId) async => Result.ok(current);

  @override
  Future<Result<LessonWork>> startPreparation(
    String lessonId, {
    required AppUser by,
  }) async {
    writes++;
    current = LessonWork(
      lesson: current.lesson.copyWith(status: LessonStatus.preparing),
      checklist: current.checklist,
      students: current.students,
    );
    return Result.ok(current);
  }

  @override
  Future<Result<LessonWork>> setPreparationItem(
    String lessonId,
    String itemId, {
    required bool done,
    required AppUser by,
  }) async {
    writes++;
    return Result.ok(current);
  }

  @override
  Future<Result<LessonWork>> submitReport(
    String lessonId,
    LessonReportInput input, {
    required AppUser by,
  }) async {
    writes++;
    submitted = input;
    return Result.ok(current);
  }
}

void main() {
  group('Tayyorgarlik ro\'yxati', () {
    test('5 band, muddat darsdan 2 soat oldin', () {
      final c = _checklist();
      expect(c.total, 5);
      expect(c.deadline, DateTime(2026, 12, 23, 12));
      expect(c.summary.done, 0);
      expect(c.isComplete, isFalse);
    });

    test('muddatdan keyin belgilangan band "kech"', () {
      final c = _checklist()
          .withItem('plan', done: true, at: DateTime(2026, 12, 23, 11))
          .withItem('tech', done: true, at: DateTime(2026, 12, 23, 12, 30));
      expect(c.doneCount, 2);
      expect(c.isLate('plan'), isFalse);
      expect(c.isLate('tech'), isTrue);
      expect(c.anyLate, isTrue);
      expect(c.summary.done, 2);
    });

    test(
      'qayta belgilash birinchi vaqtni saqlaydi, olib tashlash o\'chiradi',
      () {
        final first = DateTime(2026, 12, 23, 10);
        final c = _checklist()
            .withItem('plan', done: true, at: first)
            .withItem('plan', done: true, at: DateTime(2026, 12, 23, 13));
        expect(c.done['plan'], first);
        expect(c.withItem('plan', done: false).isDone('plan'), isFalse);
      },
    );
  });

  group('Holat va ruxsat', () {
    test('faqat rejalashtirilgan dars tayyorgarlikka o\'tadi', () async {
      final repo = _Repo(_work(LessonStatus.planned));
      final r = await StartPreparation(repo)('l1', by: _teacher);
      expect(r.valueOrNull?.status, LessonStatus.preparing);

      final again = await StartPreparation(repo)('l1', by: _teacher);
      expect(again.failureOrNull, isA<InvalidTransitionFailure>());
    });

    test('boshqa ustozning darsi — ruxsat yo\'q', () async {
      final repo = _Repo(_work(LessonStatus.planned, teacher: 't1'));
      final r = await StartPreparation(repo)('l1', by: _other);
      expect(r.failureOrNull, isA<PermissionDeniedFailure>());
      final g = await GetLessonWork(repo)('l1', by: _other);
      expect(g.failureOrNull, isA<PermissionDeniedFailure>());
      expect(repo.writes, 0);
    });

    test(
      'dars boshlangach band belgilanmaydi, noma\'lum band — topilmadi',
      () async {
        final started = _Repo(_work(LessonStatus.inProgress));
        final r = await TogglePreparationItem(started)(
          'l1',
          'plan',
          done: true,
          by: _teacher,
        );
        expect(r.failureOrNull, isA<InvalidTransitionFailure>());

        final prep = _Repo(_work(LessonStatus.preparing));
        final unknown = await TogglePreparationItem(prep)(
          'l1',
          'nope',
          done: true,
          by: _teacher,
        );
        expect(unknown.failureOrNull, isA<NotFoundFailure>());
        expect(prep.writes, 0);
      },
    );

    test('LessonWork imkoniyatlari holatga bog\'liq', () {
      expect(_work(LessonStatus.planned).canPrepare, isTrue);
      expect(_work(LessonStatus.inProgress).canMarkAttendance, isTrue);
      expect(_work(LessonStatus.inProgress).canSubmitReport, isFalse);
      expect(_work(LessonStatus.awaitingReport).canSubmitReport, isTrue);
      expect(_work(LessonStatus.finished).canMarkAttendance, isFalse);
    });
  });

  group('Hisobot', () {
    final clock = FixedClock(DateTime(2026, 12, 23, 18));
    final w = _work(LessonStatus.awaitingReport);

    test('mavzu majburiy, davomat 70% dan past bo\'lsa — izoh ham', () {
      final empty = SubmitLessonReport.validate(
        w,
        const ReportDraft(coveredTopic: '  '),
      );
      expect(empty[SubmitLessonReport.topicField], ValidationReason.empty);

      const low = ReportDraft(absent: {0, 1, 2, 3}); // 6/10
      expect(SubmitLessonReport.noteRequired(w, low), isTrue);
      expect(
        SubmitLessonReport.validate(w, low)[SubmitLessonReport.noteField],
        ValidationReason.empty,
      );
      expect(
        SubmitLessonReport.validate(
          w,
          low.copyWith(note: 'kasal'),
        )[SubmitLessonReport.noteField],
        ValidationReason.tooShort,
      );
      expect(
        SubmitLessonReport.validate(w, low.copyWith(note: 'Ikki nafari kasal')),
        isEmpty,
      );

      const ok = ReportDraft(absent: {0, 1, 2}); // 7/10 — chegarada
      expect(SubmitLessonReport.noteRequired(w, ok), isFalse);
      expect(SubmitLessonReport.validate(w, ok), isEmpty);
    });

    test(
      'mavzu o\'zgarsa izoh majburiy (katta-kichik harf hisobga olinmaydi)',
      () {
        expect(
          SubmitLessonReport.topicChanged(
            w,
            const ReportDraft(coveredTopic: ' kontekst BILAN ishlash '),
          ),
          isFalse,
        );
        const changed = ReportDraft(coveredTopic: 'Takrorlash darsi');
        expect(SubmitLessonReport.noteRequired(w, changed), isTrue);
      },
    );

    test('yuborish: qiymatlar tozalanadi, bo\'sh maydon — null', () async {
      final repo = _Repo(w);
      final r = await SubmitLessonReport(repo, clock)(
        'l1',
        const ReportDraft(absent: {9}, homework: '  ', note: ''),
        by: _teacher,
      );
      expect(r.isOk, isTrue);
      expect(repo.submitted?.attended, 9);
      expect(repo.submitted?.coveredTopic, 'Kontekst bilan ishlash');
      expect(repo.submitted?.homework, isNull);
      expect(repo.submitted?.note, isNull);
    });

    test('noto\'g\'ri forma va noto\'g\'ri holat serverga yetmaydi', () async {
      final repo = _Repo(w);
      final bad = await SubmitLessonReport(repo, clock)(
        'l1',
        const ReportDraft(coveredTopic: ''),
        by: _teacher,
      );
      expect(bad.failureOrNull, isA<InvalidFormFailure>());

      final running = _Repo(_work(LessonStatus.inProgress));
      final early = await SubmitLessonReport(running, clock)(
        'l1',
        const ReportDraft(),
        by: _teacher,
      );
      expect(early.failureOrNull, isA<InvalidTransitionFailure>());

      final foreign = await SubmitLessonReport(repo, clock)(
        'l1',
        const ReportDraft(),
        by: _other,
      );
      expect(foreign.failureOrNull, isA<PermissionDeniedFailure>());
      expect(repo.writes + running.writes, 0);
    });

    test('muddat — dars kuni 23:00, keyin "Kechikkan"', () {
      expect(w.lesson.reportDeadline, DateTime(2026, 12, 23, 23));
      expect(SubmitLessonReport(_Repo(w), clock).isLate(w), isFalse);
      final late = FixedClock(DateTime(2026, 12, 23, 23, 5));
      expect(SubmitLessonReport(_Repo(w), late).isLate(w), isTrue);

      final report = LessonReport(
        attended: 9,
        total: 10,
        coveredTopic: 'Mavzu',
        submittedAt: DateTime(2026, 12, 23, 23, 5),
        homework: 'Mashqlar',
      );
      expect(report.isLate(w.lesson.reportDeadline), isTrue);
      expect(report.accept().accepted, isTrue);
      expect(report.accept().homework, 'Mashqlar');
    });

    test('qoralama JSON orqali tiklanadi', () {
      const d = ReportDraft(
        absent: {3, 1},
        coveredTopic: 'Boshqa',
        homework: 'Uy',
        note: 'Izoh',
      );
      expect(ReportDraft.fromJson(d.toJson()), d);
      expect(ReportDraft.fromJson(const {}), const ReportDraft());
      expect(d.attendedOf(10), 8);
    });
  });
}
