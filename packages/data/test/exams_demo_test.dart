import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

AppUser _user(String id, String first, String last, UserRole role) => AppUser(
  id: id,
  firstName: first,
  lastName: last,
  phone: PhoneNumber.parse('900000000').valueOrNull!,
  role: role,
);

/// Vaqtni test ichida surish uchun.
final class _Clock implements Clock {
  _Clock(this.t);
  DateTime t;
  @override
  DateTime now() => t;
}

void main() {
  final now = DateTime(2026, 12, 23, 11, 50);
  late _Clock clock;
  late DemoBackend backend;

  final sardor = _user('u_sardor', 'Sardor', 'Umarov', UserRole.manager);
  final shahnoza = _user(
    'u_shahnoza',
    'Shahnoza',
    'Yusupova',
    UserRole.academicLead,
  );
  final madina = _user('u_madina', 'Madina', 'Karimova', UserRole.teacher);

  setUp(() {
    clock = _Clock(now);
    backend = DemoBackend(clock: clock);
  });

  GetExamBoard board() =>
      GetExamBoard(backend.exams.exams, backend.exams.projects, clock);

  test("imtihon taxtasi: o'tgan, qulf, bugun 2-urinish, kelgusi", () async {
    final b = (await board()()).valueOrNull!;
    TeacherExamStatus of(String id) =>
        b.statuses.firstWhere((s) => s.teacherId == id);

    final m = of('u_madina');
    expect(m.examPassed, isTrue);
    expect(m.completed.map((e) => e.attempt!.passed), [false, true]);
    expect(m.project!.status, ProjectStatus.submitted);
    expect(m.readyForNext, isFalse);

    final r = of('u_rustam');
    expect(r.eligibility.state, ExamState.locked);
    expect(r.eligibility.attemptsLeft, 0);
    expect(r.eligibility.nextAllowedAt, DateTime(2026, 12, 23 + 30));

    final z = of('u_zilola');
    expect(z.eligibility.reason, ExamReason.retryNextDay);
    expect(z.eligibility.canTakeNow, isTrue);
    expect(z.upcoming!.id, 'ex_z2');

    final k = of('u_kamron');
    expect(k.eligibility.state, ExamState.waiting);
    expect(k.upcoming!.scheduledAt, DateTime(2026, 12, 28, 10));

    final d = of('u_dilnoza');
    expect(d.level, TeacherLevel.master);
    expect(d.examPassed, isTrue);
    expect(d.project!.status, ProjectStatus.inProgress);

    // Assistent va kandidatlar imtihon ro'yxatida yo'q.
    expect(b.statuses.any((s) => s.teacherId == 'u_jasur'), isFalse);
    expect(b.scheduled.map((e) => e.id), ['ex_z2', 'ex_k1']);
    expect(b.projectsInReview, 1);
  });

  test('natija kiritiladi, audit va ustoz faoliyatida ko\'rinadi', () async {
    final b = (await board()()).valueOrNull!;
    final exam = b.scheduled.first;
    final r = await RecordExamResult(
      backend.exams.exams,
      backend.exams.projects,
      clock,
    )(exam, score: 77, comment: '', by: sardor);
    expect(r.valueOrNull!.attempt!.passed, isTrue);

    final again = (await board()()).valueOrNull!;
    expect(
      again.statuses.firstWhere((s) => s.teacherId == 'u_zilola').examPassed,
      isTrue,
    );
    final audit = (await backend.comms.audit.entries()).valueOrNull!;
    expect(audit.first.action, 'Imtihon natijasini kiritdi');
  });

  test('loyiha qabul qilinsa — Madina keyingi etapga tayyor', () async {
    final ok = await ReviewStageProject(backend.exams.projects)(
      'pr_madina',
      accept: true,
      comment: '',
      by: shahnoza,
    );
    expect(ok.valueOrNull!.status, ProjectStatus.accepted);
    final s = (await GetTeacherExamStatus(
      backend.exams.exams,
      backend.exams.projects,
      clock,
    )('u_madina')).valueOrNull!;
    expect(s.readyForNext, isTrue);
    final notes = (await backend.notifications.notificationsFor('u_madina'))
        .valueOrNull!;
    expect(notes.first.title, 'Loyiha qabul qilindi');
  });

  test('Feruza taklifi tasdiqlanadi, muddat bilan', () async {
    final r = await ApproveStageProject(backend.exams.projects, clock)(
      'pr_feruza',
      DateTime(2027, 1, 25),
      by: sardor,
    );
    expect(r.valueOrNull!.status, ProjectStatus.inProgress);
    expect(r.valueOrNull!.deadline, DateTime(2027, 1, 25));
  });

  test("kirish-chiqish: bugungi kun va oylik xulosa", () async {
    final day = (await GetCheckInDay(
      backend.academic.calendar,
      backend.exams.checkIns,
      clock,
    )(now)).valueOrNull!;
    CheckInRow row(String id) => day.rows.firstWhere((r) => r.lesson.id == id);
    expect(row('l_sip24_9').state, CheckInState.onTime);
    expect(row('l_pe08_4').state, CheckInState.late);
    expect(row('l_pe08_4').lateMinutes, 14);
    expect(row('l_sip21_14').state, CheckInState.excluded);
    expect(row('l_pe11_12').state, CheckInState.pending);

    final month = (await GetMonthlyPunctuality(
      backend.academic.calendar,
      backend.exams.checkIns,
      clock,
    )(now)).valueOrNull!;
    expect(month, isNotEmpty);
    expect(month.fold(0, (s, p) => s + p.late + p.missing), greaterThan(0));
    expect(month.fold(0, (s, p) => s + p.onTime), greaterThan(0));
  });

  test("Madina belgi qo'yadi: oyna ochilgach, bir marta", () async {
    final lesson = (await backend.lessons.lessonsForTeacher(
      'u_madina',
      now,
    )).valueOrNull!.firstWhere((l) => l.id == 'l_pe11_12');
    final checkIn = CheckInToLesson(backend.exams.checkIns, clock);
    expect(
      (await checkIn(lesson, by: madina)).failureOrNull,
      const RuleFailure(ExamRule.checkInWindowClosed),
    );
    clock.t = lesson.startsAt.subtract(const Duration(minutes: 10));
    expect((await checkIn(lesson, by: madina)).isOk, isTrue);
    expect(
      (await checkIn(lesson, by: madina)).failureOrNull,
      const RuleFailure(ExamRule.alreadyCheckedIn),
    );
    final mark = (await GetLessonCheckIn(backend.exams.checkIns)(lesson))
        .valueOrNull!;
    expect(CheckInPolicy.state(lesson, mark.at, clock.t), CheckInState.onTime);
  });
}
