import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _madina = AppUser(
  id: 'u_madina',
  firstName: 'Madina',
  lastName: 'Karimova',
  phone: PhoneNumber.parse('901234567').valueOrNull!,
  role: UserRole.teacher,
);
final _nilufar = AppUser(
  id: 'u_nilufar',
  firstName: 'Nilufar',
  lastName: 'Saidova',
  phone: PhoneNumber.parse('935550011').valueOrNull!,
  role: UserRole.methodist,
);

/// Vaqt o'tishini taqlid qiladi.
final class _Clock implements Clock {
  _Clock(this.value);
  DateTime value;

  @override
  DateTime now() => value;
}

void main() {
  // Chorshanba 11:50: SIP-24 hisobot kutmoqda, PE-11 tayyorlanmoqda (3/5,
  // muddat 12:00), AIF-07 rejalashtirilgan.
  final now = DateTime(2026, 12, 23, 11, 50);
  late DemoBackend b;
  late LessonWorkRepository repo;

  setUp(() {
    b = DemoBackend(clock: FixedClock(now));
    repo = b.academic.lessonWork;
  });

  /// Admin Dars jadvali (bugungi kun) dagi dars.
  Future<CalendarLesson> adminLesson(String id) async {
    final day = (await GetLessonDay(b.academic.calendar)(now)).valueOrNull!;
    return day.lessons.firstWhere((l) => l.id == id);
  }

  Future<Lesson> teacherLesson(String id) async {
    final day = await b.lessons.lessonsForTeacher('u_madina', now);
    return day.valueOrNull!.firstWhere((l) => l.id == id);
  }

  group('Tayyorgarlik (demo)', () {
    test('PE-11: bandlar belgilanadi, ustoz va admin bir xil holatni ko\'radi, '
        'muddat ro\'yxatdan chiqadi', () async {
      final toggle = TogglePreparationItem(repo);
      final w = (await GetLessonWork(repo)(
        'l_pe11_12',
        by: _madina,
      )).valueOrNull!;
      expect(w.checklist.doneCount, 3);
      expect(w.checklist.deadline, DateTime(2026, 12, 23, 12));
      expect(w.students, hasLength(14));

      final deadlines = await b.performance.upcomingDeadlines('u_madina');
      expect(deadlines.valueOrNull!.map((d) => d.id), contains('d1'));

      for (final id in ['homework', 'tech']) {
        final r = await toggle('l_pe11_12', id, done: true, by: _madina);
        expect(r.isOk, isTrue);
      }
      expect((await teacherLesson('l_pe11_12')).preparation?.done, 5);

      final admin = await adminLesson('l_pe11_12');
      expect(admin.lesson.preparation?.done, 5);

      final after = await b.performance.upcomingDeadlines('u_madina');
      expect(after.valueOrNull!.map((d) => d.id), isNot(contains('d1')));

      final audit = (await b.comms.audit.entries()).valueOrNull!;
      expect(
        audit.where((e) => e.action == 'Darsga tayyorgarlikni yakunladi'),
        hasLength(1),
      );
    });

    test('AIF-07: birinchi band tayyorgarlikni boshlaydi', () async {
      expect((await teacherLesson('l_aif07_3')).status, LessonStatus.planned);
      final r = await TogglePreparationItem(repo)(
        'l_aif07_3',
        'plan',
        done: true,
        by: _madina,
      );
      expect(r.valueOrNull?.status, LessonStatus.preparing);
      final l = await teacherLesson('l_aif07_3');
      expect(l.status, LessonStatus.preparing);
      expect(l.preparation?.done, 1);
    });

    test(
      'muddatdan keyin belgilangan band "kech", lekin qabul qilinadi',
      () async {
        final clock = _Clock(now);
        final lb = DemoBackend(clock: clock);
        final lr = lb.academic.lessonWork;
        final w = (await lr.work('l_pe11_12')).valueOrNull!;
        expect(w.checklist.deadline, DateTime(2026, 12, 23, 12));

        clock.value = DateTime(2026, 12, 23, 12, 30);
        final r = await lr.setPreparationItem(
          'l_pe11_12',
          'tech',
          done: true,
          by: _madina,
        );
        final c = r.valueOrNull!.checklist;
        expect(c.isDone('tech'), isTrue);
        expect(c.isLate('tech'), isTrue);
        expect(c.isLate('plan'), isFalse);
      },
    );

    test('boshqa ustozning darsi — ruxsat yo\'q', () async {
      final r = await repo.setPreparationItem(
        'l_pe08_4',
        'plan',
        done: true,
        by: _madina,
      );
      expect(r.failureOrNull, isA<PermissionDeniedFailure>());
    });
  });

  group('Hisobot (demo)', () {
    test('SIP-24: ustoz yuboradi → admin ko\'radi va qabul qiladi', () async {
      final submit = SubmitLessonReport(repo, FixedClock(now));
      final weekBefore = await b.performance.weeklySummary('u_madina');

      final r = await submit(
        'l_sip24_9',
        const ReportDraft(
          absent: {0, 1},
          homework: '4-bob mashqlari',
          note: '',
        ),
        by: _madina,
      );
      final w = r.valueOrNull!;
      expect(w.status, LessonStatus.finished);
      expect(w.report?.attended, 12);
      expect(w.report?.total, 14);
      expect(w.report?.homework, '4-bob mashqlari');
      expect(w.report?.isLate(w.lesson.reportDeadline), isFalse);

      // Ustoz tomoni: dars "Tugadi", kutilayotgan hisobot yo'q.
      expect((await teacherLesson('l_sip24_9')).status, LessonStatus.finished);
      final deadlines = await b.performance.upcomingDeadlines('u_madina');
      expect(deadlines.valueOrNull!.map((d) => d.id), isNot(contains('d2')));
      final week = (await b.performance.weeklySummary('u_madina')).valueOrNull!;
      expect(week.reportsDone, weekBefore.valueOrNull!.reportsDone + 1);

      // Admin tomoni: Dars jadvalida shu hisobot.
      final cl = await adminLesson('l_sip24_9');
      expect(cl.lesson.status, LessonStatus.finished);
      expect(cl.report?.attended, 12);
      expect(cl.report?.homework, '4-bob mashqlari');

      final accepted = await AcceptLessonReport(b.academic.calendar)(
        cl,
        by: _nilufar,
      );
      expect(accepted.valueOrNull!.report!.accepted, isTrue);
      final again = (await GetLessonWork(repo)(
        'l_sip24_9',
        by: _madina,
      )).valueOrNull!;
      expect(again.report?.accepted, isTrue);

      // Audit va ustoz faoliyati.
      final audit = (await b.comms.audit.entries()).valueOrNull!;
      expect(
        audit.where(
          (e) =>
              e.action == 'Hisobot yubordi' &&
              (e.details ?? '').contains('Davomat 12/14'),
        ),
        hasLength(1),
      );
      final activity = await b.teacherRecords.activity(
        'u_madina',
        since: now.subtract(const Duration(days: 1)),
      );
      expect(
        activity.valueOrNull!.map((a) => a.title),
        contains('Dars hisobotini topshirdi'),
      );
    });

    test('ikkinchi yuborish rad etiladi', () async {
      final submit = SubmitLessonReport(repo, FixedClock(now));
      const draft = ReportDraft();
      expect((await submit('l_sip24_9', draft, by: _madina)).isOk, isTrue);
      final second = await submit('l_sip24_9', draft, by: _madina);
      expect(second.failureOrNull, isA<InvalidTransitionFailure>());
      // Repository ham o'zi tekshiradi.
      final direct = await repo.submitReport(
        'l_sip24_9',
        const LessonReportInput(attended: 1, coveredTopic: 'x'),
        by: _madina,
      );
      expect(direct.failureOrNull, isA<InvalidTransitionFailure>());
    });

    test('23:00 dan keyin — "Kechikkan"', () async {
      final late = DateTime(2026, 12, 23, 23, 30);
      final lb = DemoBackend(clock: FixedClock(late));
      final submit = SubmitLessonReport(
        lb.academic.lessonWork,
        FixedClock(late),
      );
      final w = (await submit(
        'l_sip24_9',
        const ReportDraft(),
        by: _madina,
      )).valueOrNull!;
      expect(w.report?.isLate(w.lesson.reportDeadline), isTrue);
      final audit = (await lb.comms.audit.entries()).valueOrNull!;
      expect(
        audit.where(
          (e) =>
              e.action == 'Hisobot yubordi' &&
              (e.details ?? '').contains('kechikkan'),
        ),
        hasLength(1),
      );
    });

    test('dars tugamagan — hisobot yuborilmaydi', () async {
      final r = await SubmitLessonReport(repo, FixedClock(now))(
        'l_pe11_12',
        const ReportDraft(),
        by: _madina,
      );
      expect(r.failureOrNull, isA<InvalidTransitionFailure>());
    });
  });
}
