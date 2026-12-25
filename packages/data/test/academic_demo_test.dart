import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

AppUser _user(String first, String last, String phone, UserRole role) =>
    AppUser(
      id: 'u_${first.toLowerCase()}',
      firstName: first,
      lastName: last,
      phone: PhoneNumber.parse(phone).valueOrNull!,
      role: role,
    );

final _sardor = _user('Sardor', 'Umarov', '907654321', UserRole.manager);
final _nilufar = _user('Nilufar', 'Saidova', '935550011', UserRole.methodist);
final _shahnoza = _user(
  'Shahnoza',
  'Yusupova',
  '909990011',
  UserRole.academicLead,
);

void main() {
  // Payshanba, boshqaruv panelidagi vaqt.
  final now = DateTime(2026, 12, 24, 11, 50);
  late DemoBackend b;
  late AcademicBackend a;

  setUp(() {
    b = DemoBackend(clock: FixedClock(now));
    a = b.academic;
  });

  group('Guruhlar (demo)', () {
    test(
      '24 faol guruh, 2 tasida yuqori xavf, jadvalda to\'qnashuv yo\'q',
      () async {
        final o = (await GetGroups(a.groups)()).valueOrNull!;
        expect(o.groups, hasLength(24));
        expect(
          o.groups
              .where((g) => g.assess(now).risk == GroupRisk.high)
              .map((g) => g.code),
          unorderedEquals(['AV-03', 'SIP-19']),
        );
        expect(o.awaitingSubstitute, {'grp_SIP-21'});
        for (final g in o.groups) {
          expect(
            GroupRules.roomClash(
              room: g.room,
              branchId: g.branchId,
              slot: g.slot,
              groups: o.groups,
              excludeGroupId: g.id,
            ),
            isNull,
            reason: '${g.code} xonasi',
          );
          expect(
            o.groups.where(
              (x) =>
                  x.id != g.id &&
                  x.teacherId == g.teacherId &&
                  x.slot.overlaps(g.slot),
            ),
            isEmpty,
            reason: '${g.code} ustozi',
          );
        }
      },
    );

    test('ustoz almashtirish: yuklama, daraja limiti, muvaffaqiyat', () async {
      final o = (await GetGroups(a.groups)()).valueOrNull!;
      final opts = (await GetGroupFormOptions(a.groups)()).valueOrNull!;
      final sip25 = o.groups.firstWhere((g) => g.code == 'SIP-25');
      final change = ChangeGroupTeacher(a.groups);
      Future<Failure?> to(String id) async => (await change(
        sip25,
        opts.teacher(id)!,
        by: _sardor,
        groups: o.groups,
      )).failureOrNull;

      // Madina 38/40 soat: yana 4,5 soat — chegaradan oshadi.
      expect(
        await to('u_madina'),
        const RuleFailure(AcademicRule.teacherOverloaded),
      );
      // Jasur — assistent, 3 guruh: limit to'lgan.
      expect(
        await to('u_jasur'),
        const RuleFailure(AcademicRule.teacherAtGroupLimit),
      );
      expect(await to('u_nilufar_t'), isNull);

      final detail = (await GetGroupDetail(a.groups)(sip25.id)).valueOrNull!;
      expect(detail.group.teacherName, 'Nilufar Saidova');
      expect(detail.teacher!.workload!.bookedHours, 34.5);
      expect(detail.upcoming, isNotEmpty);
      expect(
        detail.upcoming.every((l) => l.teacherName == 'Nilufar Saidova'),
        isTrue,
      );
      // Ustoz faoliyat tarixiga ham yoziladi.
      final log = await b.teacherRecords.activity(
        'u_nilufar_t',
        since: now.subtract(const Duration(days: 1)),
      );
      expect(
        log.valueOrNull!.map((r) => r.title),
        contains('SIP-25 guruhiga biriktirildi'),
      );
    });

    test('guruh yaratish va takroriy kod', () async {
      final create = CreateGroup(a.groups, FixedClock(now));
      final opts = (await GetGroupFormOptions(a.groups)()).valueOrNull!;
      final groups = (await GetGroups(a.groups)()).valueOrNull!.groups;
      final draft = GroupDraft(
        code: 'PE-18',
        courseId: 'pe',
        teacherId: 'u_akmal',
        branchId: 'b2',
        room: '304-xona',
        weekdays: const [1, 3],
        startMinute: 16 * 60,
        startDate: DateTime(2026, 12, 28),
        studentCount: 12,
      );
      final r = await create(draft, by: _sardor, options: opts, groups: groups);
      final g = r.valueOrNull!;
      expect(g.versionLabel, '2.1.0');
      expect(g.lessonsTotal, 24);
      expect(
        (await create(
          draft,
          by: _sardor,
          options: opts,
          groups: [...groups, g],
        )).failureOrNull,
        const RuleFailure(AcademicRule.groupCodeTaken),
      );
      final week = (await GetScheduleWeek(a.calendar)(DateTime(2026, 12, 28)))
          .valueOrNull!;
      final first = week.all.where((l) => l.lesson.groupCode == 'PE-18');
      expect(first.map((l) => l.lesson.lessonNumber), [1, 2]);
      expect(first.first.lesson.topic, 'Prompt nima va u qanday ishlaydi');
    });
  });

  group('Darslar va jadval (demo)', () {
    test('bugun: tayanch darslar, holatlar, raqamlar takrorlanmaydi', () async {
      final day = (await GetLessonDay(a.calendar)(now)).valueOrNull!;
      expect(day.lessons.length, inInclusiveRange(12, 16));
      String statusOf(String code) =>
          day.lessons.firstWhere((l) => l.lesson.groupCode == code).status.name;
      expect(statusOf('SIP-24'), 'awaitingReport');
      expect(statusOf('SIP-21'), 'substituteNeeded');
      expect(statusOf('PE-08'), 'inProgress');
      expect(
        day.lessons
            .where((l) => l.status == LessonStatus.finished)
            .every((l) => l.report != null),
        isTrue,
      );

      final span = await a.calendar.between(
        DateTime(2026, 12, 14),
        DateTime(2027, 1, 4),
      );
      final numbers = <String, List<int>>{};
      for (final l in span.valueOrNull!) {
        if (l.id.startsWith('X_')) continue;
        (numbers[l.lesson.groupCode] ??= []).add(l.lesson.lessonNumber);
      }
      for (final e in numbers.entries) {
        expect(e.value.toSet().length, e.value.length, reason: e.key);
      }
    });

    test("ertaga 204-xona to'qnashuvi; ko'chirilgach yo'qoladi", () async {
      final week = (await GetScheduleWeek(a.calendar)(now)).valueOrNull!;
      final c = week.conflicts.single;
      expect(c.kind, ConflictKind.room);
      expect(c.first.lesson.room, '204-xona');
      expect(c.first.lesson.startsAt, DateTime(2026, 12, 25, 14));
      expect(
        {c.first.lesson.groupCode, c.second.lesson.groupCode},
        {'PE-11', 'SIP-21'},
      );

      final sip = c.first.lesson.groupCode == 'SIP-21' ? c.first : c.second;
      final move = MoveLesson(a.calendar, FixedClock(now));
      // 205-xona shu vaqtda bo'sh emas (SIP-20 juma kuni yo'q, lekin PE-16 bor).
      expect(
        (await move(
          sip,
          LessonMove(
            date: DateTime(2026, 12, 25),
            startMinute: 14 * 60,
            room: '205-xona',
          ),
          by: _sardor,
        )).failureOrNull,
        const RuleFailure(AcademicRule.roomBusy),
      );
      final moved = await move(
        sip,
        LessonMove(
          date: DateTime(2026, 12, 25),
          startMinute: 14 * 60,
          room: '303-xona',
        ),
        by: _sardor,
      );
      expect(moved.isOk, isTrue);
      final after = (await GetScheduleWeek(a.calendar)(now)).valueOrNull!;
      expect(after.conflicts, isEmpty);
      final l = after.all.firstWhere((x) => x.id == sip.id);
      expect(l.lesson.room, '303-xona');
      expect(l.movedFrom, isNotNull);
    });

    test('bekor qilish, eslatma va hisobotni qabul qilish', () async {
      final day = (await GetLessonDay(a.calendar)(now)).valueOrNull!;
      final aif = day.lessons.firstWhere((l) => l.lesson.groupCode == 'AIF-07');
      final r = await CancelLesson(a.calendar)(
        aif,
        "Onlayn platformada texnik ishlar",
        by: _sardor,
      );
      expect(r.valueOrNull!.status, LessonStatus.cancelled);

      final sip24 = day.lessons.firstWhere(
        (l) => l.lesson.groupCode == 'SIP-24',
      );
      final remind = RemindLessonReport(a.calendar, FixedClock(now));
      final reminded = await remind(sip24, by: _nilufar);
      expect(reminded.valueOrNull!.reminderAt, now);
      expect(
        (await remind(reminded.valueOrNull!, by: _nilufar)).failureOrNull,
        const RuleFailure(AcademicRule.reminderTooSoon),
      );

      // Kechagi darslar hisobotlari hali qabul qilinmagan.
      final yesterday = (await GetLessonDay(
        a.calendar,
      )(now.subtract(const Duration(days: 1)))).valueOrNull!;
      final finished = yesterday.lessons.firstWhere(
        (l) => l.report != null && !l.report!.accepted,
      );
      final accepted = await AcceptLessonReport(a.calendar)(
        finished,
        by: _nilufar,
      );
      expect(accepted.valueOrNull!.report!.accepted, isTrue);

      final again = (await GetLessonDay(a.calendar)(now)).valueOrNull!;
      expect(
        again.lessons.firstWhere((l) => l.id == aif.id).cancelReason,
        'Onlayn platformada texnik ishlar',
      );
    });
  });

  group("O'quv dasturlari (demo)", () {
    test(
      'PE 2.2.0 tekshiruvda; chiqarilgach guruhlar 2.1.0 da qoladi',
      () async {
        final courses = (await GetCourses(a.curricula)()).valueOrNull!;
        final pe = courses.firstWhere((c) => c.course.id == 'pe');
        expect(pe.published!.version, '2.1.0');
        expect(pe.working!.version, '2.2.0');
        expect(pe.working!.status, VersionStatus.inReview);

        var detail = (await GetCourseDetail(a.curricula)('pe')).valueOrNull!;
        expect(
          (await CreateCurriculumDraft(a.curricula)(
            detail,
            by: _nilufar,
          )).failureOrNull,
          const RuleFailure(AcademicRule.draftExists),
        );
        final running = detail.groupsByVersion['pe_2_1']!;
        expect(running, contains('PE-11'));

        final published = await ReviewCurriculumVersion(
          a.curricula,
          FixedClock(now),
        ).publish(detail.working!, by: _shahnoza);
        expect(published.valueOrNull!.status, VersionStatus.published);

        detail = (await GetCourseDetail(a.curricula)('pe')).valueOrNull!;
        expect(detail.published!.version, '2.2.0');
        expect(detail.byId('pe_2_1')!.status, VersionStatus.archived);
        expect(detail.groupsByVersion['pe_2_1'], running);

        final draft = await CreateCurriculumDraft(a.curricula)(
          detail,
          by: _nilufar,
        );
        expect(draft.valueOrNull!.version, '2.3.0');
        expect(draft.valueOrNull!.lessonCount, detail.published!.lessonCount);
      },
    );

    test("qoralama: tahrirlash, yuborish, qaytarish (izoh bilan)", () async {
      var detail = (await GetCourseDetail(a.curricula)('aif')).valueOrNull!;
      final draft = detail.working!;
      expect(draft.status, VersionStatus.draft);
      final edited = await EditCurriculumDraft(a.curricula)(
        draft,
        AddLessonEdit(
          moduleId: draft.modules.last.id,
          title: 'AI bilan loyiha himoyasi',
          minutes: 90,
        ),
        by: _nilufar,
      );
      expect(edited.valueOrNull!.lessonCount, draft.lessonCount + 1);

      final sent =
          await SubmitCurriculumForReview(a.curricula, FixedClock(now))(
            edited.valueOrNull!,
            "Amaliyot moduliga himoya darsi qo'shildi",
            by: _nilufar,
          );
      expect(sent.valueOrNull!.status, VersionStatus.inReview);

      final back = await ReviewCurriculumVersion(a.curricula, FixedClock(now))
          .sendBack(
            sent.valueOrNull!,
            "Himoya darsiga baholash mezonlarini qo'shing",
            by: _shahnoza,
          );
      expect(back.valueOrNull!.status, VersionStatus.draft);
      expect(back.valueOrNull!.reviewNote, contains('baholash mezonlari'));
      detail = (await GetCourseDetail(a.curricula)('aif')).valueOrNull!;
      expect(detail.working!.id, draft.id);
    });
  });
}
