import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _phone = PhoneNumber.parse('901234567').valueOrNull!;

AppUser _user(String id, UserRole role, String first, String last) => AppUser(
  id: id,
  firstName: first,
  lastName: last,
  phone: _phone,
  role: role,
  branchIds: const ['b1'],
);

final _madina = _user('u_madina', UserRole.teacher, 'Madina', 'Karimova');
final _shahnoza = _user(
  'u_shahnoza',
  UserRole.academicLead,
  'Shahnoza',
  'Yusupova',
);
final _nilufar = _user('u_nilufar', UserRole.methodist, 'Nilufar', 'Saidova');

void main() {
  // Chorshanba, 24.12.2026, 11:50.
  final now = DateTime(2026, 12, 24, 11, 50);
  final clock = FixedClock(now);
  late DemoBackend b;
  late EngagementRepository repo;

  setUp(() {
    b = DemoBackend(clock: clock);
    repo = b.engagement.engagement;
  });

  GetCoinBoard coins() =>
      GetCoinBoard(repo, b.academic.calendar, b.teachers, clock);

  group('Tangalar (demo)', () {
    test(
      "hisobot, vazifa va tayyorgarlikdan; hamma faol ustoz reytingda",
      () async {
        final board = (await coins()()).valueOrNull!;
        expect(board.standings, hasLength(16));
        expect(board.entries, isNotEmpty);
        expect(
          board.entries.map((e) => e.activity.source).toSet(),
          containsAll([CoinSource.lessonReport, CoinSource.task]),
        );
        final madina = board.standingOf('u_madina')!;
        expect(madina.coins, greaterThan(0));
        expect(
          board.entriesOf('u_madina').fold(0, (s, e) => s + e.coins),
          madina.coins,
        );
        expect(board.canConfirm, isFalse);
      },
    );

    test("ustoz hisobot yuborsa tangasi oshadi (o'z vaqtida +10)", () async {
      final before = (await coins()()).valueOrNull!.standingOf('u_madina')!;
      final sent = await b.academic.lessonWork.submitReport(
        'l_sip24_9',
        const LessonReportInput(
          attended: 12,
          coveredTopic: 'Promptlar tuzilishi',
          note: 'Hamma faol qatnashdi.',
        ),
        by: _madina,
      );
      expect(sent.failureOrNull, isNull);
      final after = (await coins()()).valueOrNull!.standingOf('u_madina')!;
      expect(after.coins, before.coins + const CoinRules().reportOnTime);
    });

    test(
      "Oy ustozi: noyabr yetakchisi tasdiqlanadi, auditga yoziladi",
      () async {
        final nov = (await coins()(month: DateTime(2026, 11))).valueOrNull!;
        expect(nov.canConfirm, isTrue);
        final w = await ConfirmTeacherOfMonth(repo, clock)(nov, by: _shahnoza);
        expect(w.valueOrNull!.teacherId, nov.leader!.teacherId);
        expect(
          (await repo.latestTeacherOfMonth()).valueOrNull?.teacherId,
          nov.leader!.teacherId,
        );
        // Eski taxta bilan qayta urinish — server rad etadi.
        expect(
          (await ConfirmTeacherOfMonth(repo, clock)(
            nov,
            by: _shahnoza,
          )).failureOrNull,
          const RuleFailure(EngagementRule.alreadyConfirmed),
        );
        final audit = (await b.comms.audit.entries()).valueOrNull!;
        expect(audit.first.action, 'Oy ustozini tasdiqladi');
      },
    );

    test('qoidalar saqlanadi va hisob qayta hisoblanadi', () async {
      final r = await SaveCoinRules(repo)({
        ...const CoinRules().asMap,
        CoinRules.reportOnTimeField: 0,
        CoinRules.reportFastField: 0,
      }, by: _shahnoza);
      expect(r.valueOrNull!.reportOnTime, 0);
      final board = (await coins()()).valueOrNull!;
      expect(
        board.entries
            .where((e) => e.activity.source == CoinSource.lessonReport)
            .every((e) => e.coins == 0),
        isTrue,
      );
    });
  });

  group("O'quvchi baholari (demo)", () {
    test("Rustam — past baho ogohlantirishi, Madina — yuqori", () async {
      final board = (await GetRatingBoard(
        repo,
        b.teachers,
        clock,
      )()).valueOrNull!;
      expect(board.rows.first.teacherId, 'u_madina');
      expect(board.alerts.map((r) => r.teacherId), ['u_rustam']);
      final madina = (await GetTeacherRating(repo, clock)('u_madina'))
          .valueOrNull!;
      expect(madina.average, greaterThan(4.5));
      expect(madina.trend, isNotNull);
    });

    test("metodist baho kiritadi — ustoz bahosiga qo'shiladi", () async {
      final get = GetTeacherRating(repo, clock);
      final before = (await get('u_rustam')).valueOrNull!;
      final added = await AddStudentRatings(repo, clock)(
        const NewRatingBatch(
          teacherId: 'u_rustam',
          groupCode: 'PE-12',
          scores: [5, 5, 5, 5],
          comment: 'Yangi mavzu tushunarli bo\'ldi',
        ),
        by: _nilufar,
      );
      expect(added.valueOrNull, hasLength(4));
      final after = (await get('u_rustam')).valueOrNull!;
      expect(after.count, before.count + 4);
      expect(after.average, greaterThan(before.average));
      expect(after.recentComments.first.comment, contains('Yangi mavzu'));
    });
  });

  group('Madaniyat va networking (demo)', () {
    test(
      "Madina odob-axloqni tasdiqlaydi; yangi versiyada qayta so'raladi",
      () async {
        final view = (await GetCulture(repo)('u_madina')).valueOrNull!;
        expect(view.pending, [CultureKind.ethics]);
        final acked = await AcknowledgeCulture(repo)(
          CultureKind.ethics,
          by: _madina,
        );
        expect(acked.valueOrNull!.pending, isEmpty);

        final doc = await PublishCultureDoc(repo)(CultureKind.ethics, [
          ...view.doc(CultureKind.ethics).items,
          const CultureItem(
            title: 'Ochiq dars',
            body: "Ochiq darsda o'qituvchi ekanligimizni aniq aytamiz.",
          ),
        ], by: _shahnoza);
        expect(doc.valueOrNull!.version, 2);
        final report = (await GetCultureAcks(repo, b.teachers)()).valueOrNull!;
        expect(report[CultureKind.ethics]!.acknowledged, isEmpty);
        expect(
          report[CultureKind.ethics]!.pending,
          contains('Madina Karimova'),
        );
        expect(
          report[CultureKind.coreValues]!.pending,
          isNot(contains('Madina Karimova')),
        );
      },
    );

    test("networking: xodimlar va ustozlar, qidiruv, tahrirlash", () async {
      final all = (await GetStaffDirectory(repo)()).valueOrNull!;
      expect(all.where((p) => !p.isTeacher).map((p) => p.name), [
        'Sardor Umarov',
        'Nilufar Saidova',
        'Shahnoza Yusupova',
      ]);
      expect(all.every((p) => p.telegram!.startsWith('@')), isTrue);
      final found = (await GetStaffDirectory(repo)(query: 'menejer'))
          .valueOrNull!;
      expect(found.single.id, 'u_sardor');

      final upd = await UpdateStaffProfile(repo)(
        'u_madina',
        position: "O'qituvchi · Prompt Engineering",
        duties: '6 guruh, haftasiga 3 material va 3 video',
        telegram: '@madina_prompt',
        by: _shahnoza,
      );
      expect(upd.valueOrNull!.telegramUrl, 'https://t.me/madina_prompt');
    });
  });

  group('Xonalar va eslatmalar (demo)', () {
    test("1-filial xonalari va Madinaning ertangi darslari", () async {
      final board = (await GetRoomBoard(b.comms.settings, b.academic.calendar)(
        now,
        branchId: 'b1',
      )).valueOrNull!;
      expect(board.rows.first.name, '201-xona');
      expect(board.lessonCount, greaterThan(0));
      final reminders = (await GetLessonReminders(b.academic.calendar, clock)(
        'u_madina',
      )).valueOrNull!;
      expect(
        reminders.map((r) => r.message),
        contains('Ertaga soat 14:00 da darsingiz bor (PE-11, 204-xona)'),
      );
    });
  });
}
