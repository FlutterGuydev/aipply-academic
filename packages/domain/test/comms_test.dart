import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _now = DateTime(2026, 12, 23, 11, 50);

AppUser _user(String id, UserRole role) => AppUser(
  id: id,
  firstName: id,
  lastName: 'X',
  phone: PhoneNumber.parse('901234567').valueOrNull!,
  role: role,
);

final _manager = _user('u_manager', UserRole.manager);
final _methodist = _user('u_methodist', UserRole.methodist);

Meeting _meeting({
  String id = 'm1',
  DateTime? start,
  int minutes = 60,
  MeetingStatus status = MeetingStatus.scheduled,
  String organizer = 'u_methodist',
  List<String> people = const ['t1', 't2'],
}) => Meeting(
  id: id,
  title: 'Kengash',
  kind: MeetingKind.council,
  startsAt: start ?? _now.add(const Duration(days: 1)),
  durationMinutes: minutes,
  place: '301-xona',
  organizerId: organizer,
  organizerName: 'Org',
  participants: [
    for (final p in people) MeetingParticipant(id: p, name: 'Ism $p'),
  ],
  agenda: const ['Band'],
  status: status,
);

/// Xotiradagi soxta repository: faqat use case qoidalarini tekshirish uchun.
final class _Meetings implements MeetingRepository {
  _Meetings(this.list);
  final List<Meeting> list;
  int writes = 0;

  @override
  Future<Result<List<Meeting>>> meetings() async => Result.ok(list);
  @override
  Future<Result<List<MeetingPerson>>> people() async => const Result.ok([]);
  @override
  Future<Result<Meeting>> create(MeetingDraft d, {required AppUser by}) async {
    writes++;
    return Result.ok(_meeting());
  }

  @override
  Future<Result<Meeting>> reschedule(
    String id, {
    required DateTime startsAt,
    required int durationMinutes,
    required AppUser by,
  }) async {
    writes++;
    return Result.ok(list.first.copyWith(startsAt: startsAt));
  }

  @override
  Future<Result<Meeting>> cancel(
    String id, {
    required String reason,
    required AppUser by,
  }) async {
    writes++;
    return Result.ok(list.first.copyWith(status: MeetingStatus.cancelled));
  }

  @override
  Future<Result<Meeting>> recordOutcome(
    String id,
    OutcomeDraft outcome, {
    required AppUser by,
  }) async {
    writes++;
    return Result.ok(list.first.copyWith(status: MeetingStatus.completed));
  }
}

TeacherSummary _teacher(
  String id, {
  String branch = 'b1',
  TeacherLevel level = TeacherLevel.teacher,
  TeacherStatus status = TeacherStatus.active,
}) => TeacherSummary(
  id: id,
  firstName: id,
  lastName: 'T',
  phone: PhoneNumber.parse('901234567').valueOrNull!,
  level: level,
  status: status,
  branchId: branch,
);

void main() {
  group('Uchrashuvlar', () {
    test(
      'forma: majburiy maydonlar, o\'tgan vaqt, 1:1 da bitta ishtirokchi',
      () {
        final empty = CreateMeeting.validate(const MeetingDraft(), _now);
        expect(empty.keys, {
          CreateMeeting.titleField,
          CreateMeeting.kindField,
          CreateMeeting.startField,
          CreateMeeting.placeField,
          CreateMeeting.participantsField,
          CreateMeeting.agendaField,
        });

        final draft = MeetingDraft(
          title: 'Suhbat',
          kind: MeetingKind.oneOnOne,
          startsAt: _now.subtract(const Duration(minutes: 1)),
          durationMinutes: 10,
          place: '301-xona',
          participantIds: const {'t1', 't2'},
          agenda: const ['  ', 'Reja'],
        );
        final e = CreateMeeting.validate(draft, _now);
        expect(e[CreateMeeting.startField], ValidationReason.inPast);
        expect(e[CreateMeeting.durationField], ValidationReason.invalidFormat);
        expect(
          e[CreateMeeting.participantsField],
          ValidationReason.invalidFormat,
        );
        expect(e.containsKey(CreateMeeting.agendaField), isFalse);
        expect(draft.cleanAgenda, ['Reja']);
      },
    );

    test("to'qnashuv: faqat rejalashtirilgan va kesishgan vaqtlar", () {
      final start = DateTime(2026, 12, 25, 10);
      final all = [
        _meeting(id: 'a', start: start, minutes: 120),
        _meeting(id: 'b', start: start.add(const Duration(hours: 2))),
        _meeting(id: 'c', start: start, status: MeetingStatus.cancelled),
      ];
      final c = meetingConflicts(
        all,
        participantIds: {'t1'},
        start: start.add(const Duration(hours: 1)),
        minutes: 60,
      );
      expect(c.map((x) => x.meeting.id), ['a']);
      expect(c.single.personName, 'Ism t1');
      // O'zi bilan to'qnashmaydi (ko'chirishda).
      expect(
        meetingConflicts(
          all,
          participantIds: {'t1'},
          start: start,
          minutes: 60,
          excludeId: 'a',
        ),
        isEmpty,
      );
    });

    test('tablar va natija kutayotganlar', () {
      final started = _meeting(
        id: 'x',
        start: _now.subtract(const Duration(hours: 3)),
      );
      expect(started.tabAt(_now), MeetingTab.past);
      expect(started.awaitsOutcome(_now), isTrue);
      final live = _meeting(
        id: 'y',
        start: _now.subtract(const Duration(minutes: 10)),
      );
      expect(live.tabAt(_now), MeetingTab.upcoming);
      expect(
        _meeting(status: MeetingStatus.cancelled).tabAt(_now),
        MeetingTab.cancelled,
      );
    });

    test(
      'natija: boshlanmagan uchrashuvga yozilmaydi, qaror kamida 20 belgi',
      () async {
        final repo = _Meetings([_meeting()]);
        final record = RecordMeetingOutcome(repo, FixedClock(_now));
        final early = await record(
          'm1',
          const OutcomeDraft(decisions: 'Yetarlicha uzun qaror matni yozildi'),
          by: _methodist,
        );
        expect(
          early.failureOrNull,
          const RuleFailure(MeetingRule.notStartedYet),
        );

        final past = _Meetings([
          _meeting(start: _now.subtract(const Duration(hours: 2))),
        ]);
        final record2 = RecordMeetingOutcome(past, FixedClock(_now));
        final short = await record2(
          'm1',
          const OutcomeDraft(decisions: 'Qisqa'),
          by: _methodist,
        );
        expect(
          short.failureOrNull,
          const InvalidFormFailure({
            RecordMeetingOutcome.decisionsField: ValidationReason.tooShort,
          }),
        );
        final lateItem = await record2(
          'm1',
          OutcomeDraft(
            decisions: 'Yetarlicha uzun qaror matni yozildi',
            actionItems: [
              ActionItem(
                title: 'Reja',
                ownerId: 't1',
                ownerName: 'Ism t1',
                dueDate: _now.subtract(const Duration(days: 1)),
              ),
            ],
          ),
          by: _methodist,
        );
        expect(
          (lateItem.failureOrNull! as InvalidFormFailure)
              .fields[RecordMeetingOutcome.actionItemsField],
          ValidationReason.inPast,
        );
        expect(past.writes, 0);
        final ok = await record2(
          'm1',
          const OutcomeDraft(decisions: 'Yetarlicha uzun qaror matni yozildi'),
          by: _methodist,
        );
        expect(ok.isOk, isTrue);
        expect(past.writes, 1);
      },
    );

    test('boshqarish: tashkilotchi yoki rahbar; bekor qilingan qayta bekor qilinmaydi', () async {
      final repo = _Meetings([_meeting(organizer: 'someone')]);
      final cancel = CancelMeeting(repo);
      expect(
        (await cancel(
          'm1',
          reason: 'Sabab yetarlicha uzun',
          by: _methodist,
        )).failureOrNull,
        const PermissionDeniedFailure(),
      );
      expect(
        (await cancel('m1', reason: 'qisqa', by: _manager)).failureOrNull,
        const ValidationFailure(
          CancelMeeting.reasonField,
          ValidationReason.tooShort,
        ),
      );
      expect(
        (await cancel(
          'm1',
          reason: 'Sabab yetarlicha uzun',
          by: _manager,
        )).isOk,
        isTrue,
      );

      final done = _Meetings([_meeting(status: MeetingStatus.cancelled)]);
      expect(
        (await CancelMeeting(done)(
          'm1',
          reason: 'Sabab yetarlicha uzun',
          by: _manager,
        )).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );
      expect(
        (await RescheduleMeeting(done, FixedClock(_now))(
          'm1',
          startsAt: _now.add(const Duration(days: 2)),
          durationMinutes: 60,
          by: _manager,
        )).failureOrNull,
        isA<InvalidTransitionFailure>(),
      );
    });
  });

  group("E'lonlar", () {
    final teachers = [
      _teacher('a'),
      _teacher('b', branch: 'b2'),
      _teacher('c', level: TeacherLevel.assistant),
      _teacher('d', status: TeacherStatus.onboarding),
      _teacher('e', status: TeacherStatus.inactive),
      _teacher('f', status: TeacherStatus.archived),
    ];

    test('auditoriya: faol va moslashuvdagilar, filial va daraja', () {
      expect(
        announcementRecipients(
          const AnnouncementAudience.all(),
          teachers,
        ).map((t) => t.id),
        ['a', 'b', 'c', 'd'],
      );
      expect(
        announcementRecipients(
          const AnnouncementAudience.branch('b2'),
          teachers,
        ).map((t) => t.id),
        ['b'],
      );
      expect(
        announcementRecipients(
          const AnnouncementAudience.level(TeacherLevel.assistant),
          teachers,
        ).map((t) => t.id),
        ['c'],
      );
    });

    test('tasdiq hisobi va holat', () {
      final p = AnnouncementPost(
        id: 'p',
        title: 'T',
        body: 'B',
        audience: const AnnouncementAudience.all(),
        createdAt: _now,
        authorName: 'A',
        confirmBy: DateTime(2026, 12, 25),
        recipients: [
          AnnouncementRecipient(id: 'a', name: 'A', acknowledgedAt: _now),
          const AnnouncementRecipient(id: 'b', name: 'B'),
          const AnnouncementRecipient(id: 'c', name: 'C'),
        ],
      );
      expect(p.acknowledgedCount, 1);
      expect(p.pending.map((r) => r.id), ['b', 'c']);
      expect(p.ratio, closeTo(1 / 3, 1e-9));
      expect(p.stateAt(_now), AnnouncementState.active);
      // Muddat kuni oxirigacha faol.
      expect(
        p.stateAt(DateTime(2026, 12, 25, 23, 59)),
        AnnouncementState.active,
      );
      expect(
        p.stateAt(DateTime(2026, 12, 26, 0, 1)),
        AnnouncementState.expired,
      );
      expect(
        p.copyWith(archived: true).stateAt(_now),
        AnnouncementState.archived,
      );
    });

    test('forma: matn kamida 20 belgi, filial tanlanadi, muddat o\'tmagan', () {
      final e = CreateAnnouncement.validate(
        AnnouncementDraft(
          title: 'Ok',
          body: 'Qisqa',
          audienceKind: AudienceKind.branch,
          confirmBy: _now.subtract(const Duration(days: 1)),
        ),
        _now,
      );
      expect(e, {
        CreateAnnouncement.titleField: ValidationReason.tooShort,
        CreateAnnouncement.bodyField: ValidationReason.tooShort,
        CreateAnnouncement.audienceField: ValidationReason.empty,
        CreateAnnouncement.confirmByField: ValidationReason.inPast,
      });
      final ok = CreateAnnouncement.validate(
        const AnnouncementDraft(
          title: 'Yangi yil',
          body: 'Dam olish kunlari haqida batafsil matn',
          requiresConfirmation: false,
        ),
        _now,
      );
      expect(ok, isEmpty);
    });
  });

  group('Audit', () {
    AuditEntry e(String id, DateTime at, AuditArea area, String actor) =>
        AuditEntry(
          id: id,
          at: at,
          actorName: actor,
          area: area,
          action: 'Vazifa berdi',
          target: "Haftalik bilim testi",
        );
    final all = [
      e('1', _now, AuditArea.tasks, 'Sardor Umarov'),
      e(
        '2',
        _now.subtract(const Duration(days: 3)),
        AuditArea.quality,
        'Nilufar Saidova',
      ),
      e(
        '3',
        _now.subtract(const Duration(days: 40)),
        AuditArea.tasks,
        'Sardor Umarov',
      ),
    ];

    test('davr, bo\'lim, muallif va qidiruv', () {
      expect(const AuditFilter().apply(all, _now).map((x) => x.id), ['1', '2']);
      expect(
        const AuditFilter(period: AuditPeriod.today)
            .apply(all, _now)
            .map((x) => x.id),
        ['1'],
      );
      expect(
        const AuditFilter(
          period: AuditPeriod.all,
          area: AuditArea.tasks,
        ).apply(all, _now).map((x) => x.id),
        ['1', '3'],
      );
      expect(
        const AuditFilter(actor: 'Nilufar Saidova').apply(all, _now).single.id,
        '2',
      );
      expect(
        const AuditFilter(query: 'bilim sardor').apply(all, _now).single.id,
        '1',
      );
      expect(const AuditFilter(query: 'yo\'q').apply(all, _now), isEmpty);
    });
  });

  group('Sozlamalar', () {
    const branch = BranchSetup(
      id: 'b1',
      name: '1-filial',
      rooms: [Room(id: 'r1', name: '201-xona', capacity: 16)],
    );
    final settings = AcademySettings(
      branches: const [branch],
      rules: const LessonRules(),
      notifications: const {},
      staff: const [],
    );

    test('filial va xona nomi takrorlanmaydi', () {
      expect(AddBranch.validate('  ', settings), ValidationReason.empty);
      expect(
        AddBranch.validate(' 1-FILIAL ', settings),
        ValidationReason.invalidFormat,
      );
      expect(AddBranch.validate('4-filial', settings), isNull);
      expect(SaveRoom.validate(branch, name: '201-xona', capacity: 0), {
        SaveRoom.nameField: ValidationReason.invalidFormat,
        SaveRoom.capacityField: ValidationReason.invalidFormat,
      });
      // O'zini tahrirlash — takror emas.
      expect(
        SaveRoom.validate(branch, roomId: 'r1', name: '201-xona', capacity: 18),
        isEmpty,
      );
    });

    test('dars qoidalari: oraliqlar va xabarlar tartibi', () async {
      expect(
        SaveLessonRules.validate(const LessonRules(reportDeadlineHour: 12)),
        {SaveLessonRules.reportHourField: ValidationReason.invalidFormat},
      );
      expect(SaveLessonRules.validate(const LessonRules()), isEmpty);
      final r = await SaveLessonRules(_NoSettings())(
        const LessonRules(firstAlertHours: 2, secondAlertHours: 3),
        by: _manager,
      );
      expect(r.failureOrNull, const RuleFailure(SettingsRule.alertOrder));
      final denied = await SaveLessonRules(_NoSettings())(
        const LessonRules(),
        by: _methodist,
      );
      expect(denied.failureOrNull, const PermissionDeniedFailure());
      final muted = await SaveNotificationPrefs(_NoSettings())(const {
        NotifyEvent.substituteMissing: ChannelPrefs(
          telegram: false,
          app: false,
        ),
      }, by: _manager);
      expect(
        muted.failureOrNull,
        const RuleFailure(SettingsRule.criticalEventMuted),
      );
    });
  });

  group('CSV', () {
    test('vergul, qo\'shtirnoq va yangi qator qochiriladi', () {
      expect(
        Csv.encode([
          ['Ustoz', 'KPI'],
          ['Karimova, Madina', '85,9'],
          ['Uning "nomi"', 'a\nb'],
        ]),
        'Ustoz,KPI\r\n"Karimova, Madina","85,9"\r\n"Uning ""nomi""","a\nb"',
      );
    });
  });
}

final class _NoSettings implements SettingsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Repository chaqirilmasligi kerak edi');
}
