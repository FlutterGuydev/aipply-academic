import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

AppUser _u(
  String id,
  String first,
  UserRole role, {
  TeacherLevel? level,
  String phone = '901234567',
}) => AppUser(
  id: id,
  firstName: first,
  lastName: 'Demo',
  phone: PhoneNumber.parse(phone).valueOrNull!,
  role: role,
  level: level,
);

final _madina = _u(
  'u_madina',
  'Madina',
  UserRole.teacher,
  level: TeacherLevel.teacher,
);
final _nilufar = _u('u_nilufar', 'Nilufar', UserRole.methodist);
final _sardor = _u('u_sardor', 'Sardor', UserRole.manager);
final _dilnoza = _u(
  'u_dilnoza',
  'Dilnoza',
  UserRole.teacher,
  level: TeacherLevel.master,
);

void main() {
  // Chorshanba, 23.12.2026, 11:50. Hafta — 21–27 dekabr.
  final now = DateTime(2026, 12, 23, 11, 50);
  final clock = FixedClock(now);
  late DemoBackend b;
  late ContentBackend c;

  setUp(() {
    b = DemoBackend(clock: clock);
    c = b.content;
  });

  test('Madina: 3 mavzu, material 2/3, video qaytarilgan', () async {
    final my = (await GetMyContent(c.content, clock)(_madina)).valueOrNull!;
    expect(my.producer, isTrue);
    expect(my.topics, hasLength(3));
    expect(my.materials.done, 2);
    expect(my.videos.done, 0);
    expect(my.returned, 1);
    expect(my.reviewQueue, isNull);
    expect(my.week.deadline, DateTime(2026, 12, 26, 18));
    expect(my.history.length, greaterThan(my.mine.length));
  });

  test(
    "haftalik taqsimot: 9 o'qituvchi, mavzular teng, qo'lda o'zgartirish",
    () async {
      final week = (await GetContentWeek(c.content, clock)()).valueOrNull!;
      expect(week.producers, hasLength(9));
      final counts = week.coverage.values.toList()..sort();
      expect(counts.last - counts.first, lessThanOrEqualTo(1));
      expect(week.behind, 9);

      final r = await SetWeekTopics(c.content, clock)('u_madina', const [
        ContentTopic.ai,
        ContentTopic.canva,
        ContentTopic.word,
      ], by: _sardor);
      expect(r.isOk, isTrue);
      final after = (await GetContentWeek(c.content, clock)()).valueOrNull!;
      expect(after.topics['u_madina'], [
        ContentTopic.ai,
        ContentTopic.canva,
        ContentTopic.word,
      ]);
      expect(after.overridden, {'u_madina'});
    },
  );

  test(
    'qaytarilgan videoni tuzatadi → metodist qabul qiladi → kutubxona',
    () async {
      final library0 = (await GetVideoLibrary(c.content)()).valueOrNull!;
      final my = (await GetMyContent(c.content, clock)(_madina)).valueOrNull!;
      final video = my.mine.firstWhere(
        (i) => i.status == ContentStatus.returned,
      );

      final saved = await SaveContentItem(c.content, clock)(
        ContentDraft(
          id: video.id,
          kind: ContentKind.video,
          topic: video.topic,
          title: video.title,
          summary:
              "Boshida do'kon hisobidagi hayotiy misol, oxirida o'zini "
              'tekshirish savoli qo\'shildi.',
          link: video.link,
          durationMinutes: 8,
        ),
        by: _madina,
      );
      expect(saved.isOk, isTrue);
      expect(
        (await SubmitContentItem(c.content)(video.id, by: _madina)).isOk,
        isTrue,
      );

      final queue = (await GetContentReviewQueue(c.content)(_nilufar))
          .valueOrNull!;
      expect(queue.map((i) => i.id), contains(video.id));
      // Master o'zining emas, boshqalarning ishini ko'radi.
      expect(
        (await GetContentReviewQueue(c.content)(_dilnoza)).valueOrNull,
        hasLength(queue.length),
      );

      final reviewed = await ReviewContentItem(c.content)(
        video.id,
        ContentReviewInput(
          outcome: ContentReviewOutcome.approve,
          met: AndragogyCriterion.values.toSet(),
        ),
        by: _nilufar,
      );
      expect(reviewed.valueOrNull?.status, ContentStatus.approved);
      expect(reviewed.valueOrNull?.reviews, hasLength(2));

      final library = (await GetVideoLibrary(c.content)()).valueOrNull!;
      expect(library, hasLength(library0.length + 1));
      final after = (await GetMyContent(c.content, clock)(_madina))
          .valueOrNull!;
      expect(after.videos.done, 1);

      final audit = (await b.comms.audit.entries()).valueOrNull!;
      expect(audit.map((e) => e.action), contains('Materialni qabul qildi'));
    },
  );

  test('kutubxona: mavzu va ustoz bo\'yicha filtr', () async {
    final all = (await GetVideoLibrary(c.content)()).valueOrNull!;
    expect(all.length, greaterThanOrEqualTo(5));
    final excel = (await GetVideoLibrary(c.content)(topic: ContentTopic.excel))
        .valueOrNull!;
    expect(excel.every((i) => i.topic == ContentTopic.excel), isTrue);
    final mine = (await GetVideoLibrary(c.content)(authorId: 'u_madina'))
        .valueOrNull!;
    expect(mine.every((i) => i.authorId == 'u_madina'), isTrue);
    expect(mine, isNotEmpty);
  });

  test('treninglar: Qudrat AI treningi, majburiyatlar, davomat', () async {
    final board = (await GetTrainingBoard(c.trainings, clock)()).valueOrNull!;
    expect(
      board.hosts.where((h) => h.level == TeacherLevel.dictator),
      isNotEmpty,
    );
    expect(board.upcoming.first.track, TrainingTrack.ai);
    expect(board.awaitingAttendance, 1);
    final byHost = {for (final o in board.obligations) o.host.id: o.state};
    expect(byHost['u_dilnoza'], ObligationState.missing);
    expect(byHost['u_feruza'], ObligationState.scheduled);

    final my = (await GetMyTrainings(c.trainings, clock)(_madina)).valueOrNull!;
    expect(my.next?.topic, 'AI agentlar: darsga qanday olib kirish');
    expect(my.past.map((t) => t.id), contains('tr1'));
    expect(my.isHost, isFalse);

    final tr3 = board.past.firstWhere((t) => t.id == 'tr3');
    final marked = await MarkTrainingAttendance(c.trainings, clock)(tr3.id, {
      'u_madina',
      'u_rustam',
    }, by: _sardor);
    expect(marked.valueOrNull?.attended, {'u_madina', 'u_rustam'});
    final fb = await LeaveTrainingFeedback(c.trainings)(
      tr3.id,
      5,
      'Shablonlar tayyor',
      by: _madina,
    );
    expect(fb.valueOrNull?.averageRating, 5);
    final after = (await GetTrainingBoard(c.trainings, clock)()).valueOrNull!;
    expect(
      after.obligations.firstWhere((o) => o.host.id == 'u_feruza').state,
      ObligationState.held,
    );

    // Master Dilnoza o'zi shu hafta uchun trening belgilaydi.
    final scheduled = await ScheduleTraining(c.trainings, clock)(
      TrainingDraft(
        track: TrainingTrack.ks,
        topic: 'Word: rasmiy hujjatlar',
        startsAt: now.add(const Duration(days: 2)),
        place: '204-xona',
      ),
      by: _dilnoza,
    );
    expect(scheduled.valueOrNull?.host.id, 'u_dilnoza');
    expect(
      scheduled.valueOrNull?.invited.map((p) => p.id),
      containsAll(['u_madina', 'u_jasur']),
    );
  });

  test('kurslar: Madina taklifi → menejer tasdiqlaydi → progress', () async {
    final mine = (await GetMyCourses(c.courses)(_madina)).valueOrNull!;
    expect(mine.first.status, CourseStatus.pending);
    expect(mine.first.price, 320000);

    final all = (await GetCourseProposals(c.courses)()).valueOrNull!;
    expect(all.first.status, CourseStatus.pending);

    final ok = await DecideCourseProposal(c.courses)(
      mine.first.id,
      approve: true,
      by: _sardor,
    );
    expect(ok.valueOrNull?.status, CourseStatus.approved);
    expect(ok.valueOrNull?.decidedByName, 'Sardor Demo');

    final p = await UpdateCourseProgress(c.courses)(
      mine.first.id,
      35,
      by: _madina,
    );
    expect(p.valueOrNull?.status, CourseStatus.inProgress);

    final free = await ProposeCourse(c.courses)(
      const CourseDraft(
        title: 'Canva bepul kursi',
        platform: 'YouTube',
        link: 'https://youtube.com/canva',
        topic: 'KS',
        reason: "Canva darslarimizga yangi shablonlar va mashqlar qo'shaman.",
      ),
      by: _madina,
    );
    expect(free.valueOrNull?.status, CourseStatus.approved);
  });
}
