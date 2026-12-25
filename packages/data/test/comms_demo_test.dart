import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

AppUser _staff(String id, String first, String last, UserRole role) => AppUser(
  id: id,
  firstName: first,
  lastName: last,
  phone: PhoneNumber.parse('907654321').valueOrNull!,
  role: role,
  branchIds: const ['b1', 'b2'],
);

final _sardor = _staff('u_sardor', 'Sardor', 'Umarov', UserRole.manager);
final _nilufar = _staff('u_nilufar', 'Nilufar', 'Saidova', UserRole.methodist);

void main() {
  final now = DateTime(2026, 12, 23, 11, 50);
  final clock = FixedClock(now);
  late DemoBackend backend;

  setUp(() => backend = DemoBackend(clock: clock));

  Future<List<AuditEntry>> audit() async =>
      (await GetAuditLog(backend.comms.audit)()).valueOrNull!;

  group('Uchrashuvlar (demo)', () {
    test(
      'tablar: kelgusi, natija kutayotgan birinchi, bekor qilingan',
      () async {
        final board = (await GetMeetingBoard(
          backend.comms.meetings,
          clock,
        )()).valueOrNull!;
        expect(board.upcoming.map((m) => m.id), [
          'm_branch',
          'm_training',
          'm_mentor',
        ]);
        expect(board.past.map((m) => m.id), ['m_kpi', 'm_council']);
        expect(board.cancelled.single.id, 'm_rustam');
        expect(board.awaitingOutcome, 1);
        final mentor = board.upcoming.last;
        expect(mentor.kind, MeetingKind.oneOnOne);
        expect(mentor.participants.single.name, 'Madina Karimova');
        expect(mentor.startsAt, DateTime(2026, 12, 29, 17));
      },
    );

    test(
      "yangi uchrashuv: to'qnashuv ko'rinadi, saqlanadi, auditga yoziladi",
      () async {
        final repo = backend.comms.meetings;
        final board = (await GetMeetingBoard(repo, clock)()).valueOrNull!;
        final start = DateTime(2026, 12, 25, 11);
        final draft = MeetingDraft(
          title: "Ochiq dars rejasini ko'rib chiqish",
          kind: MeetingKind.council,
          startsAt: start,
          durationMinutes: 60,
          place: '301-xona',
          participantIds: const {'u_madina', 'u_kamron'},
          agenda: const ['PE-11 ochiq darsi'],
        );
        final conflicts = meetingConflicts(
          board.all,
          participantIds: draft.participantIds,
          start: start,
          minutes: 60,
        );
        // Madina treningda (10:00–12:00); Kamron qatnashmaydi, lekin taklif qilingan.
        expect(conflicts.map((c) => c.personName).toSet(), {
          'Madina Karimova',
          "Kamron Yo'ldoshev",
        });

        final r = await CreateMeeting(repo, clock)(draft, by: _nilufar);
        expect(r.valueOrNull?.organizerName, 'Nilufar Saidova');
        expect(r.valueOrNull?.participants.map((p) => p.rsvp).toSet(), {
          Rsvp.pending,
        });
        final first = (await audit()).first;
        expect(first.action, 'Uchrashuv belgiladi');
        expect(first.area, AuditArea.meetings);
        expect(first.actorName, 'Nilufar Saidova');
      },
    );

    test('natija: yoziladi, ikkinchi marta rad etiladi; metodist boshqasinikini o\'zgartira olmaydi', () async {
      final repo = backend.comms.meetings;
      final record = RecordMeetingOutcome(repo, clock);
      const outcome = OutcomeDraft(
        decisions: 'Yanvar uchun KPI vaznlari o\'zgarishsiz qoldirildi.',
      );
      expect(
        (await record('m_kpi', outcome, by: _nilufar)).failureOrNull,
        const PermissionDeniedFailure(),
      );
      final ok = await record('m_kpi', outcome, by: _sardor);
      expect(ok.valueOrNull?.status, MeetingStatus.completed);
      expect(ok.valueOrNull?.outcome?.recordedBy, 'Sardor Umarov');
      expect(
        (await record('m_kpi', outcome, by: _sardor)).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );
      final board = (await GetMeetingBoard(repo, clock)()).valueOrNull!;
      expect(board.awaitingOutcome, 0);
    });
  });

  group("E'lonlar (demo)", () {
    test(
      "Madina: faol e'lonlar, admin chiqargani ilovaga keladi va tasdiqlanadi",
      () async {
        final teacherRepo = backend.announcements;
        final before = (await teacherRepo.announcementsFor('u_madina'))
            .valueOrNull!;
        expect(before.map((a) => (a.id, a.isAcknowledged)), [
          ('a2', true),
          ('a1', false),
        ]);

        final board = backend.comms.announcementBoard;
        final created = await CreateAnnouncement(board, clock)(
          AnnouncementDraft(
            title: "O'qituvchilar uchun trening",
            body:
                "26 dekabr soat 10:00 da 302-xonada metodika treningi bo'ladi.",
            audienceKind: AudienceKind.level,
            level: TeacherLevel.teacher,
            confirmBy: DateTime(2026, 12, 25),
          ),
          by: _sardor,
        );
        final post = created.valueOrNull!;
        expect(post.recipients.map((r) => r.id), contains('u_madina'));
        expect(post.acknowledgedCount, 0);

        final after = (await teacherRepo.announcementsFor('u_madina'))
            .valueOrNull!;
        expect(after.first.id, post.id);
        expect(after.first.isAcknowledged, isFalse);
        final notes = (await backend.notifications.notificationsFor('u_madina'))
            .valueOrNull!;
        expect(notes.first.body, "O'qituvchilar uchun trening");

        await teacherRepo.acknowledge('u_madina', post.id);
        final posts = (await GetAnnouncementBoard(board)()).valueOrNull!;
        expect(posts.first.id, post.id);
        expect(posts.first.acknowledgedBy('u_madina'), isTrue);
        expect(posts.first.acknowledgedCount, 1);
        expect((await audit()).first.action, "E'lon chiqardi");
      },
    );

    test("eslatma, arxiv va qoidalar", () async {
      final board = backend.comms.announcementBoard;
      final a1 = (await board.posts()).valueOrNull!.firstWhere(
        (p) => p.id == 'a1',
      );
      expect(a1.total, 19);
      expect(a1.pending, isNotEmpty);
      expect(a1.stateAt(now), AnnouncementState.active);

      final reminded = await SendAnnouncementReminder(board, clock)(
        'a1',
        by: _sardor,
      );
      expect(reminded.valueOrNull?.lastReminderAt, now);
      expect((await audit()).first.details, '${a1.pending.length} ta ustozga');

      // Muddati o'tgan e'longa eslatma yuborilmaydi.
      expect(
        (await SendAnnouncementReminder(board, clock)(
          'a3',
          by: _sardor,
        )).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );
      expect(
        (await CreateAnnouncement(board, clock)(
          const AnnouncementDraft(
            title: 'Master',
            body: 'Master o\'qituvchilar uchun alohida yig\'ilish bo\'ladi.',
            audienceKind: AudienceKind.level,
            level: TeacherLevel.dictator,
            requiresConfirmation: false,
          ),
          by: _sardor,
        )).failureOrNull,
        const RuleFailure(AnnouncementRule.noRecipients),
      );
      expect(
        (await ArchiveAnnouncement(board)('a1', by: _nilufar)).failureOrNull,
        const PermissionDeniedFailure(),
      );
      await ArchiveAnnouncement(board)('a1', by: _sardor);
      final madina = (await backend.announcements.announcementsFor('u_madina'))
          .valueOrNull!;
      expect(madina.map((a) => a.id), ['a2']);
    });
  });

  group('Hisobotlar (demo)', () {
    test('dars hisobotlari, yuklama, KPI, vazifalar, onbording', () async {
      final get = GetReport(backend.comms.reports);
      final lessons = (await get(
        ReportKind.lessonReports,
        ReportPeriod.thisMonth,
      )).valueOrNull!;
      expect(lessons.columns.first, 'Ustoz');
      expect(lessons.rows, isNotEmpty);
      expect(lessons.periodLabel, 'Dekabr 2026');
      expect(lessons.metrics.first.value, endsWith('%'));

      final workload = (await get(
        ReportKind.workload,
        ReportPeriod.thisWeek,
      )).valueOrNull!;
      // Eng ko'p yuklangan birinchi va belgilangan.
      expect(workload.rows.first.first, 'Rustam Qodirov');
      expect(workload.rows.first.last, 'Ortiqcha');
      expect(workload.flaggedRows, contains(0));
      expect(workload.periodLabel, '21–27 dekabr');

      final kpi = (await get(
        ReportKind.kpi,
        ReportPeriod.lastMonth,
      )).valueOrNull!;
      expect(kpi.rows.first.first, 'Dilnoza Rahimova');
      expect(kpi.metrics[1].value, '90,2');

      final onboarding = (await get(
        ReportKind.onboarding,
        ReportPeriod.thisMonth,
      )).valueOrNull!;
      expect(onboarding.metrics[1].value, '13 kun');

      final csv = workload.toCsv().split('\r\n');
      expect(csv.first, 'Ustoz,Filial,Band soat,Chegara,Yuklama,Holat');
      expect(csv[1], startsWith('Rustam Qodirov,1-filial,"44,8",'));

      final empty = (await get(
        ReportKind.tasks,
        ReportPeriod.thisMonth,
        branchId: 'b3',
      )).valueOrNull!;
      expect(empty.isEmpty, isTrue);
    });
  });

  group('Sozlamalar (demo)', () {
    test("filial, xona, qoidalar — saqlanadi va auditga yoziladi", () async {
      final repo = backend.comms.settings;
      final s = (await GetSettings(repo)()).valueOrNull!;
      expect(s.branches.map((b) => b.name), contains('1-filial'));
      expect(s.branch('b1')!.rooms, hasLength(7));
      expect(s.staff.map((m) => m.role).toSet(), {
        UserRole.manager,
        UserRole.methodist,
        UserRole.academicLead,
      });

      expect(
        (await AddBranch(repo)('1-filial', by: _sardor)).failureOrNull,
        const ValidationFailure(
          AddBranch.nameField,
          ValidationReason.invalidFormat,
        ),
      );
      final added = await AddBranch(repo)('4-filial', by: _sardor);
      expect(added.valueOrNull!.branches.last.name, '4-filial');

      final room = await SaveRoom(repo)(
        'b2',
        name: '104-xona',
        capacity: 16,
        by: _sardor,
      );
      expect(room.valueOrNull!.branch('b2')!.rooms.last.name, '104-xona');
      expect(
        (await SaveRoom(repo)(
          'online',
          name: 'X',
          capacity: 5,
          by: _sardor,
        )).failureOrNull,
        const RuleFailure(SettingsRule.onlineBranchRooms),
      );
      final off = await SetRoomActive(repo)(
        'b1',
        'b1_r0',
        active: false,
        by: _sardor,
      );
      expect(off.valueOrNull!.branch('b1')!.activeRooms, 6);

      final rules = await SaveLessonRules(repo)(
        const LessonRules(reportDeadlineHour: 22),
        by: _sardor,
      );
      expect(rules.valueOrNull!.rules.reportDeadlineHour, 22);
      expect(
        (await SaveLessonRules(repo)(
          const LessonRules(),
          by: _nilufar,
        )).failureOrNull,
        const PermissionDeniedFailure(),
      );
      expect((await audit()).first.action, "Dars qoidalarini o'zgartirdi");
    });
  });
}
