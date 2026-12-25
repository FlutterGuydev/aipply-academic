import 'package:domain/domain.dart';
import 'package:test/test.dart';

AppUser _user(
  String id, {
  UserRole role = UserRole.teacher,
  TeacherLevel? level = TeacherLevel.teacher,
}) => AppUser(
  id: id,
  firstName: id,
  lastName: 'X',
  phone: PhoneNumber.parse('901234567').valueOrNull!,
  role: role,
  level: role.isStaff ? null : level,
);

// Chorshanba, 23.12.2026, 11:50. Hafta boshi — 21.12.2026.
final _now = DateTime(2026, 12, 23, 11, 50);
final _week = DateTime(2026, 12, 21);

final class _Repo
    implements ContentRepository, TrainingRepository, CourseProposalRepository {
  final people = [
    const ContentPerson(id: 'u_a', name: 'A', level: TeacherLevel.teacher),
    const ContentPerson(id: 'u_b', name: 'B', level: TeacherLevel.teacher),
  ];
  final hostList = [
    const ContentPerson(id: 'u_m', name: 'M', level: TeacherLevel.master),
    const ContentPerson(id: 'u_d', name: 'D', level: TeacherLevel.dictator),
  ];
  final list = <ContentItem>[];
  final overrides = <String, List<ContentTopic>>{};
  final trainingList = <Training>[];
  final courses = <CourseProposal>[];
  var saved = 0;

  @override
  Future<Result<List<ContentPerson>>> producers() async => Result.ok(people);
  @override
  Future<Result<Map<String, List<ContentTopic>>>> topicOverrides(
    DateTime weekStart,
  ) async => Result.ok(overrides);
  @override
  Future<Result<List<ContentItem>>> items() async => Result.ok(list);
  @override
  Future<Result<ContentItem>> save(
    ContentDraft d,
    DateTime weekStart, {
    required AppUser by,
  }) async {
    saved++;
    final item = ContentItem(
      id: d.id ?? 'c$saved',
      kind: d.kind,
      authorId: by.id,
      authorName: by.fullName,
      topic: d.topic!,
      title: d.title,
      summary: d.summary,
      link: d.link,
      durationMinutes: d.durationMinutes,
      weekStart: weekStart,
      status: ContentStatus.draft,
      updatedAt: _now,
    );
    list
      ..removeWhere((i) => i.id == item.id)
      ..add(item);
    return Result.ok(item);
  }

  @override
  Future<Result<ContentItem>> submit(String id, {required AppUser by}) async {
    final i = list.indexWhere((x) => x.id == id);
    list[i] = list[i].copyWith(
      status: ContentStatus.submitted,
      submittedAt: _now,
    );
    return Result.ok(list[i]);
  }

  @override
  Future<Result<ContentItem>> review(
    String id,
    ContentReviewInput input, {
    required AppUser by,
  }) async {
    final i = list.indexWhere((x) => x.id == id);
    list[i] = list[i].copyWith(status: ContentStatus.approved);
    return Result.ok(list[i]);
  }

  @override
  Future<Result<void>> setTopics(
    String teacherId,
    DateTime weekStart,
    List<ContentTopic> topics, {
    required AppUser by,
  }) async {
    overrides[teacherId] = topics;
    return const Result.ok(null);
  }

  // Treninglar.
  @override
  Future<Result<List<Training>>> trainings() async => Result.ok(trainingList);
  @override
  Future<Result<List<ContentPerson>>> hosts() async => Result.ok(hostList);
  @override
  Future<Result<Training>> schedule(
    TrainingDraft d, {
    required AppUser by,
  }) async {
    final host = hostList.firstWhere((h) => h.id == d.hostId);
    final t = Training(
      id: 't${trainingList.length}',
      host: host,
      track: d.track!,
      topic: d.topic,
      startsAt: d.startsAt!,
      durationMinutes: d.durationMinutes,
      place: d.place,
      invited: people,
    );
    trainingList.add(t);
    return Result.ok(t);
  }

  @override
  Future<Result<Training>> markAttendance(
    String id,
    Set<String> attended, {
    required AppUser by,
  }) async {
    final i = trainingList.indexWhere((t) => t.id == id);
    trainingList[i] = trainingList[i].copyWith(attended: attended);
    return Result.ok(trainingList[i]);
  }

  @override
  Future<Result<Training>> leaveFeedback(
    String id,
    int rating,
    String? note, {
    required AppUser by,
  }) async {
    final i = trainingList.indexWhere((t) => t.id == id);
    trainingList[i] = trainingList[i].copyWith(
      feedback: [
        ...trainingList[i].feedback,
        TrainingFeedback(
          authorId: by.id,
          authorName: by.fullName,
          rating: rating,
          note: note,
          at: _now,
        ),
      ],
    );
    return Result.ok(trainingList[i]);
  }

  @override
  Future<Result<Training>> cancel(
    String id,
    String reason, {
    required AppUser by,
  }) async {
    final i = trainingList.indexWhere((t) => t.id == id);
    trainingList[i] = trainingList[i].copyWith(cancelReason: reason);
    return Result.ok(trainingList[i]);
  }

  // Kurslar.
  @override
  Future<Result<List<CourseProposal>>> proposals() async => Result.ok(courses);
  @override
  Future<Result<CourseProposal>> propose(
    CourseDraft d, {
    required AppUser by,
  }) async {
    final c = CourseProposal(
      id: 'k${courses.length}',
      authorId: by.id,
      authorName: by.fullName,
      authorLevel: by.level!,
      title: d.title,
      platform: d.platform,
      link: d.link,
      price: d.price,
      topic: d.topic,
      reason: d.reason,
      status: (d.price ?? 0) == 0
          ? CourseStatus.approved
          : CourseStatus.pending,
      createdAt: _now,
    );
    courses.add(c);
    return Result.ok(c);
  }

  @override
  Future<Result<CourseProposal>> decide(
    String id, {
    required bool approve,
    String? note,
    required AppUser by,
  }) async {
    final i = courses.indexWhere((c) => c.id == id);
    courses[i] = courses[i].copyWith(
      status: approve ? CourseStatus.approved : CourseStatus.rejected,
      decisionNote: note,
    );
    return Result.ok(courses[i]);
  }

  @override
  Future<Result<CourseProposal>> updateProgress(
    String id,
    int percent, {
    required AppUser by,
  }) async {
    final i = courses.indexWhere((c) => c.id == id);
    courses[i] = courses[i].copyWith(
      status: CourseStatus.inProgress,
      progress: percent,
    );
    return Result.ok(courses[i]);
  }

  @override
  Future<Result<CourseProposal>> complete(
    String id,
    String takeaway, {
    required AppUser by,
  }) async {
    final i = courses.indexWhere((c) => c.id == id);
    courses[i] = courses[i].copyWith(
      status: CourseStatus.completed,
      progress: 100,
      takeaway: takeaway,
    );
    return Result.ok(courses[i]);
  }
}

void main() {
  final fixed = FixedClock(_now);

  group('Mavzu taqsimoti', () {
    final ids = [for (var i = 0; i < 9; i++) 'u_$i'];

    test('har bir ustozga 3 ta har xil mavzu, hafta ichida teng', () {
      final a = TopicAllocator.allocate(ids, _week);
      expect(a, hasLength(9));
      for (final topics in a.values) {
        expect(topics, hasLength(3));
        expect(topics.toSet(), hasLength(3));
      }
      // 27 o'rin / 8 mavzu: har bir mavzu 3 yoki 4 marta.
      final counts = TopicAllocator.coverage(a).values;
      expect(
        counts.reduce((x, y) => x > y ? x : y) -
            counts.reduce((x, y) => x < y ? x : y),
        lessThanOrEqualTo(1),
      );
      expect(counts.every((c) => c > 0), isTrue);
    });

    test('8 haftada har bir ustoz barcha mavzularni oladi', () {
      for (final id in ids) {
        final seen = <ContentTopic>{};
        for (var w = 0; w < 8; w++) {
          seen.addAll(
            TopicAllocator.allocate(ids, _week.add(Duration(days: 7 * w)))[id]!,
          );
        }
        expect(seen, ContentTopic.values.toSet(), reason: id);
      }
    });

    test(
      'keyingi hafta mavzular almashadi; hafta ichidagi kun farq qilmaydi',
      () {
        final a = TopicAllocator.allocate(ids, _week);
        final b = TopicAllocator.allocate(
          ids,
          _week.add(const Duration(days: 7)),
        );
        expect(a['u_0'], isNot(b['u_0']));
        expect(TopicAllocator.allocate(ids, _now), a);
      },
    );

    test("qo'lda o'zgartirish: aynan 3 ta takrorsiz", () async {
      final repo = _Repo();
      final set = SetWeekTopics(repo, fixed);
      final methodist = _user('u_n', role: UserRole.methodist);
      expect(
        (await set('u_a', [
          ContentTopic.ai,
          ContentTopic.ai,
          ContentTopic.word,
        ], by: methodist)).failureOrNull,
        const ValidationFailure(
          SetWeekTopics.topicsField,
          ValidationReason.invalidFormat,
        ),
      );
      expect(
        (await set('u_a', const [
          ContentTopic.ai,
          ContentTopic.excel,
          ContentTopic.word,
        ], by: _user('u_a'))).failureOrNull,
        const RuleFailure(ContentRule.notTopicManager),
      );
      expect(
        (await set('u_a', const [
          ContentTopic.ai,
          ContentTopic.excel,
          ContentTopic.word,
        ], by: methodist)).isOk,
        isTrue,
      );
      final week = (await GetContentWeek(repo, fixed)()).valueOrNull!;
      expect(week.topics['u_a'], [
        ContentTopic.ai,
        ContentTopic.excel,
        ContentTopic.word,
      ]);
      expect(week.overridden, {'u_a'});
    });
  });

  group('Material va video', () {
    late _Repo repo;
    late ContentTopic myTopic;
    final a = _user('u_a');

    setUp(() async {
      repo = _Repo();
      myTopic = TopicAllocator.allocate(['u_a', 'u_b'], _week)['u_a']!.first;
    });

    ContentDraft video({
      ContentTopic? topic,
      int? minutes = 7,
      String link = 'https://youtu.be/abc.def',
    }) => ContentDraft(
      kind: ContentKind.video,
      topic: topic ?? myTopic,
      title: 'Excelda formula',
      summary:
          "Hayotiy misol: do'kon hisob-kitobi, keyin o'zini tekshirish savoli.",
      link: link,
      durationMinutes: minutes,
    );

    test('validatsiya: video 5–10 daqiqa, havola, mazmun', () async {
      final save = SaveContentItem(repo, fixed);
      final r = await save(
        const ContentDraft(
          kind: ContentKind.video,
          title: 'abc',
          summary: 'qisqa',
          link: 'youtube',
        ),
        by: a,
      );
      expect((r.failureOrNull! as InvalidFormFailure).fields, {
        SaveContentItem.topicField: ValidationReason.empty,
        SaveContentItem.titleField: ValidationReason.tooShort,
        SaveContentItem.summaryField: ValidationReason.tooShort,
        SaveContentItem.linkField: ValidationReason.invalidFormat,
        SaveContentItem.durationField: ValidationReason.empty,
      });
      expect(
        ((await save(video(minutes: 12), by: a)).failureOrNull!
                as InvalidFormFailure)
            .fields,
        {SaveContentItem.durationField: ValidationReason.invalidFormat},
      );
    });

    test(
      "qoidalar: faqat o'qituvchi, faqat berilgan mavzu, takrorsiz",
      () async {
        final save = SaveContentItem(repo, fixed);
        expect(
          (await save(
            video(),
            by: _user('u_m', level: TeacherLevel.master),
          )).failureOrNull,
          const RuleFailure(ContentRule.notProducer),
        );
        final other = ContentTopic.values.firstWhere(
          (t) => !TopicAllocator.allocate([
            'u_a',
            'u_b',
          ], _week)['u_a']!.contains(t),
        );
        expect(
          (await save(video(topic: other), by: a)).failureOrNull,
          const RuleFailure(ContentRule.topicNotAssigned),
        );
        expect((await save(video(), by: a)).isOk, isTrue);
        expect(
          (await save(video(), by: a)).failureOrNull,
          const RuleFailure(ContentRule.duplicateTopic),
        );
        // Material shu mavzuda — mumkin (boshqa tur).
        expect(
          (await save(
            ContentDraft(
              kind: ContentKind.material,
              topic: myTopic,
              title: 'Excel amaliyoti',
              summary: "Andragogika: tinglovchi tajribasidan boshlanadi, keyin amaliyot.",
              link: 'https://docs.google.com/x',
            ),
            by: a,
          )).isOk,
          isTrue,
        );
      },
    );

    test('yuborish, norma va tekshiruv qoidalari', () async {
      final item = (await SaveContentItem(repo, fixed)(
        video(),
        by: a,
      )).valueOrNull!;
      expect(
        (await SubmitContentItem(repo)(
          item.id,
          by: _user('u_b'),
        )).failureOrNull,
        const RuleFailure(ContentRule.notOwner),
      );
      expect((await SubmitContentItem(repo)(item.id, by: a)).isOk, isTrue);
      expect(
        (await SaveContentItem(repo, fixed)(
          ContentDraft(
            id: item.id,
            kind: ContentKind.video,
            topic: myTopic,
            title: 'Yangi nom bilan',
            summary: item.summary,
            link: item.link,
            durationMinutes: 6,
          ),
          by: a,
        )).failureOrNull,
        const RuleFailure(ContentRule.notEditable),
      );

      final week = (await GetContentWeek(repo, fixed)()).valueOrNull!;
      expect(week.quota('u_a', ContentKind.video).done, 1);
      expect(week.quota('u_a', ContentKind.material).done, 0);
      expect(week.behind, 2);

      final review = ReviewContentItem(repo);
      final master = _user('u_m', level: TeacherLevel.master);
      expect(
        (await review(
          item.id,
          const ContentReviewInput(outcome: ContentReviewOutcome.approve),
          by: _user('u_b'),
        )).failureOrNull,
        const RuleFailure(ContentRule.notReviewer),
      );
      expect(
        (await review(
          item.id,
          const ContentReviewInput(outcome: ContentReviewOutcome.approve),
          by: master,
        )).failureOrNull,
        const RuleFailure(ContentRule.criteriaIncomplete),
      );
      expect(
        ((await review(
                  item.id,
                  const ContentReviewInput(
                    outcome: ContentReviewOutcome.rewrite,
                    comment: 'qisqa',
                  ),
                  by: master,
                )).failureOrNull!
                as InvalidFormFailure)
            .fields
            .keys,
        containsAll([
          ReviewContentItem.commentField,
          ReviewContentItem.summaryField,
          ReviewContentItem.linkField,
        ]),
      );
      expect(
        (await review(
          item.id,
          ContentReviewInput(
            outcome: ContentReviewOutcome.approve,
            met: AndragogyCriterion.values.toSet(),
          ),
          by: master,
        )).isOk,
        isTrue,
      );
      expect(
        (await GetVideoLibrary(repo)(topic: myTopic)).valueOrNull,
        hasLength(1),
      );
      expect(
        (await review(
          item.id,
          const ContentReviewInput(outcome: ContentReviewOutcome.approve),
          by: master,
        )).failureOrNull,
        const RuleFailure(ContentRule.notSubmitted),
      );
    });

    test("o'z ishini tekshirmaydi; navbat eskisidan", () async {
      repo.list.addAll([
        ContentItem(
          id: 'x1',
          kind: ContentKind.material,
          authorId: 'u_m',
          authorName: 'M',
          topic: ContentTopic.ai,
          title: 'AI asoslari',
          summary: 's' * 40,
          link: 'https://a.uz',
          weekStart: _week,
          status: ContentStatus.submitted,
          updatedAt: _now,
          submittedAt: _now,
        ),
        ContentItem(
          id: 'x2',
          kind: ContentKind.video,
          authorId: 'u_a',
          authorName: 'A',
          topic: ContentTopic.ai,
          title: 'AI video',
          summary: 's' * 40,
          link: 'https://a.uz',
          durationMinutes: 6,
          weekStart: _week,
          status: ContentStatus.submitted,
          updatedAt: _now,
          submittedAt: _now.subtract(const Duration(hours: 1)),
        ),
      ]);
      final master = _user('u_m', level: TeacherLevel.master);
      expect(
        (await ReviewContentItem(repo)(
          'x1',
          const ContentReviewInput(outcome: ContentReviewOutcome.approve),
          by: master,
        )).failureOrNull,
        const RuleFailure(ContentRule.ownItem),
      );
      final queue = (await GetContentReviewQueue(repo)(master)).valueOrNull!;
      expect(queue.map((i) => i.id), ['x2']);
      final methodist = _user('u_n', role: UserRole.methodist);
      expect(
        (await GetContentReviewQueue(repo)(methodist)).valueOrNull!
            .map((i) => i.id),
        ['x2', 'x1'],
      );
    });

    test('muddat — shanba 18:00, kech yuborilgani belgilanadi', () {
      expect(contentWeekDeadline(_week), DateTime(2026, 12, 26, 18));
      final late = ContentItem(
        id: 'l',
        kind: ContentKind.material,
        authorId: 'u_a',
        authorName: 'A',
        topic: ContentTopic.word,
        title: 'Word',
        summary: 's' * 40,
        link: 'https://a.uz',
        weekStart: _week,
        status: ContentStatus.submitted,
        updatedAt: _now,
        submittedAt: DateTime(2026, 12, 27, 9),
      );
      expect(late.late, isTrue);
    });
  });

  group('Treninglar', () {
    test('trener, diktator faqat AI, vaqt va maydonlar', () async {
      final repo = _Repo();
      final schedule = ScheduleTraining(repo, fixed);
      expect(
        (await schedule(const TrainingDraft(), by: _user('u_a'))).failureOrNull,
        const RuleFailure(TrainingRule.notHost),
      );
      final master = _user('u_m', level: TeacherLevel.master);
      expect(
        ((await schedule(
                  TrainingDraft(
                    startsAt: _now.subtract(const Duration(hours: 1)),
                  ),
                  by: master,
                )).failureOrNull!
                as InvalidFormFailure)
            .fields,
        {
          ScheduleTraining.trackField: ValidationReason.empty,
          ScheduleTraining.topicField: ValidationReason.empty,
          ScheduleTraining.startsAtField: ValidationReason.inPast,
          ScheduleTraining.placeField: ValidationReason.empty,
        },
      );
      final dictator = _user('u_d', level: TeacherLevel.dictator);
      final tomorrow = _now.add(const Duration(days: 1));
      expect(
        (await schedule(
          TrainingDraft(
            track: TrainingTrack.ks,
            topic: 'Excel jadvallari',
            startsAt: tomorrow,
            place: '204-xona',
          ),
          by: dictator,
        )).failureOrNull,
        const RuleFailure(TrainingRule.dictatorAiOnly),
      );
      final t = (await schedule(
        TrainingDraft(
          track: TrainingTrack.ai,
          topic: 'Agentlar bilan ishlash',
          startsAt: tomorrow,
          place: 'Onlayn',
        ),
        by: dictator,
      )).valueOrNull!;
      expect(t.host.id, 'u_d');
      expect(t.audience, TrainingAudience.allTeachers);

      // Xodim boshqa trener nomidan belgilaydi.
      final manager = _user('u_s', role: UserRole.manager);
      final byStaff = await schedule(
        TrainingDraft(
          hostId: 'u_m',
          track: TrainingTrack.ks,
          topic: 'Canva shablonlari',
          startsAt: tomorrow,
          place: '101-xona',
        ),
        by: manager,
      );
      expect(byStaff.valueOrNull?.host.id, 'u_m');
      expect(
        byStaff.valueOrNull?.audience,
        TrainingAudience.teachersAndAssistants,
      );
    });

    test("davomat, fikr, bekor qilish va haftalik majburiyat", () async {
      final repo = _Repo();
      final start = _now.subtract(const Duration(hours: 2));
      repo.trainingList.addAll([
        Training(
          id: 'past',
          host: repo.hostList.first,
          track: TrainingTrack.ks,
          topic: 'Google Sheets',
          startsAt: start,
          durationMinutes: 90,
          place: '204-xona',
          invited: repo.people,
        ),
        Training(
          id: 'future',
          host: repo.hostList.first,
          track: TrainingTrack.ai,
          topic: 'Prompt asoslari',
          startsAt: _now.add(const Duration(days: 1)),
          durationMinutes: 60,
          place: 'Onlayn',
          invited: repo.people,
        ),
      ]);
      final master = _user('u_m', level: TeacherLevel.master);
      final mark = MarkTrainingAttendance(repo, fixed);
      expect(
        (await mark('future', {'u_a'}, by: master)).failureOrNull,
        const RuleFailure(TrainingRule.notStartedYet),
      );
      expect(
        (await mark('past', {'u_a'}, by: _user('u_b'))).failureOrNull,
        const RuleFailure(TrainingRule.notManager),
      );
      final board0 = (await GetTrainingBoard(repo, fixed)()).valueOrNull!;
      expect(board0.awaitingAttendance, 1);
      expect(board0.obligations.first.state, ObligationState.scheduled);
      expect(board0.obligations.last.state, ObligationState.missing);

      final marked = (await mark('past', {
        'u_a',
        'stranger',
      }, by: master)).valueOrNull!;
      expect(marked.attended, {'u_a'});

      final fb = LeaveTrainingFeedback(repo);
      expect(
        (await fb('past', 6, null, by: _user('u_a'))).failureOrNull,
        const ValidationFailure(
          LeaveTrainingFeedback.ratingField,
          ValidationReason.invalidFormat,
        ),
      );
      expect(
        (await fb('past', 5, null, by: _user('u_b'))).failureOrNull,
        const RuleFailure(TrainingRule.notAttended),
      );
      expect((await fb('past', 5, 'Foydali', by: _user('u_a'))).isOk, isTrue);
      expect(
        (await fb('past', 4, null, by: _user('u_a'))).failureOrNull,
        const RuleFailure(TrainingRule.feedbackTwice),
      );

      final cancel = CancelTraining(repo, fixed);
      expect(
        (await cancel('past', 'Kasallik sababli', by: master)).failureOrNull,
        const RuleFailure(TrainingRule.alreadyStarted),
      );
      expect(
        ((await cancel('future', 'qisqa', by: master)).failureOrNull!
                as InvalidFormFailure)
            .fields,
        {CancelTraining.reasonField: ValidationReason.tooShort},
      );
      expect(
        (await cancel('future', 'Xona band bo\'lib qoldi', by: master)).isOk,
        isTrue,
      );

      final board = (await GetTrainingBoard(repo, fixed)()).valueOrNull!;
      expect(board.obligations.first.state, ObligationState.held);
      expect(board.cancelled, hasLength(1));

      final my = (await GetMyTrainings(repo, fixed)(_user('u_a'))).valueOrNull!;
      expect(my.past.single.id, 'past');
      expect(my.isHost, isFalse);
      final mine = (await GetMyTrainings(repo, fixed)(master)).valueOrNull!;
      expect(mine.obligation?.held, 1);
    });
  });

  group('Kurs takliflari', () {
    test('taklif, qaror, progress va yakun', () async {
      final repo = _Repo();
      final propose = ProposeCourse(repo);
      expect(
        (await propose(
          const CourseDraft(),
          by: _user('u_c', level: TeacherLevel.candidate),
        )).failureOrNull,
        const RuleFailure(CourseRule.notLearner),
      );
      expect(
        ((await propose(
                  const CourseDraft(title: 'AI', link: 'udemy', price: -1),
                  by: _user('u_a'),
                )).failureOrNull!
                as InvalidFormFailure)
            .fields,
        {
          ProposeCourse.titleField: ValidationReason.tooShort,
          ProposeCourse.platformField: ValidationReason.empty,
          ProposeCourse.linkField: ValidationReason.invalidFormat,
          ProposeCourse.priceField: ValidationReason.invalidFormat,
          ProposeCourse.topicField: ValidationReason.empty,
          ProposeCourse.reasonField: ValidationReason.empty,
        },
      );
      const reason =
          "Kursdagi agent orkestratsiyasi AI kursimizga yangi modul bo'ladi.";
      final paid = (await propose(
        const CourseDraft(
          title: 'AI agentlar orkestratsiyasi',
          platform: 'Udemy',
          link: 'https://udemy.com/agents',
          price: 250000,
          topic: 'AI',
          reason: reason,
        ),
        by: _user('u_a'),
      )).valueOrNull!;
      expect(paid.status, CourseStatus.pending);

      final decide = DecideCourseProposal(repo);
      expect(
        (await decide(
          paid.id,
          approve: true,
          by: _user('u_n', role: UserRole.methodist),
        )).failureOrNull,
        const RuleFailure(CourseRule.notDecider),
      );
      final lead = _user('u_l', role: UserRole.academicLead);
      expect(
        ((await decide(
                  paid.id,
                  approve: false,
                  note: 'qimmat',
                  by: lead,
                )).failureOrNull!
                as InvalidFormFailure)
            .fields,
        {DecideCourseProposal.noteField: ValidationReason.tooShort},
      );
      expect(
        (await UpdateCourseProgress(repo)(
          paid.id,
          20,
          by: _user('u_a'),
        )).failureOrNull,
        const RuleFailure(CourseRule.notLearnable),
      );
      expect((await decide(paid.id, approve: true, by: lead)).isOk, isTrue);
      expect(
        (await decide(paid.id, approve: true, by: lead)).failureOrNull,
        const RuleFailure(CourseRule.notPending),
      );
      expect(
        (await UpdateCourseProgress(repo)(
          paid.id,
          40,
          by: _user('u_b'),
        )).failureOrNull,
        const RuleFailure(CourseRule.notOwner),
      );
      expect(
        (await UpdateCourseProgress(repo)(
          paid.id,
          140,
          by: _user('u_a'),
        )).failureOrNull,
        const ValidationFailure(
          UpdateCourseProgress.progressField,
          ValidationReason.invalidFormat,
        ),
      );
      expect(
        (await UpdateCourseProgress(repo)(
          paid.id,
          40,
          by: _user('u_a'),
        )).valueOrNull?.progress,
        40,
      );
      expect(
        ((await CompleteCourse(repo)(
                  paid.id,
                  'Tugadi',
                  by: _user('u_a'),
                )).failureOrNull!
                as InvalidFormFailure)
            .fields,
        {CompleteCourse.takeawayField: ValidationReason.tooShort},
      );
      final done = await CompleteCourse(repo)(
        paid.id,
        "Agentlar o'rtasida vazifa taqsimlashni o'rgandim, 2 darsga mashq qo'shaman.",
        by: _user('u_a'),
      );
      expect(done.valueOrNull?.status, CourseStatus.completed);

      // Tekin kurs darhol tasdiqlanadi.
      final free = (await propose(
        const CourseDraft(
          title: 'Canva bepul darslari',
          platform: 'YouTube',
          link: 'https://youtube.com/canva',
          topic: 'KS',
          reason: reason,
        ),
        by: _user('u_a', level: TeacherLevel.assistant),
      )).valueOrNull!;
      expect(free.isFree, isTrue);
      expect(free.status, CourseStatus.approved);
      expect(
        (await GetMyCourses(repo)(_user('u_a'))).valueOrNull,
        hasLength(2),
      );
    });
  });
}
