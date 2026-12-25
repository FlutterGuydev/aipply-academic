import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Material va video darsliklar, master tekshiruvi, treninglar va kurs
/// takliflari (TZ 2.2–2.5). Vaqtlar joriy haftaga nisbatan.
///
/// Holat shu sinfda: [DemoContentBackend] uni bitta nusxada ushlab turadi,
/// ustoz ilovasi va admin panel bir xil ma'lumotni ko'radi.
final class DemoContent {
  DemoContent(this._store);

  final DemoStore _store;

  DateTime get _now => _store.now;
  late final DateTime _week = contentWeekOf(_now);

  /// Hafta boshidan [h] soat keyin, lekin hozirdan kech emas.
  DateTime _thisWeek(int h, [int minutesBeforeNow = 30]) {
    final t = _week.add(Duration(hours: h));
    return t.isAfter(_now)
        ? _now.subtract(Duration(minutes: minutesBeforeNow))
        : t;
  }

  /// O'tgan hafta: [day] (1 — dushanba) kuni soat [h] da.
  DateTime _lastWeek(int day, int h) =>
      _week.subtract(Duration(days: 8 - day)).add(Duration(hours: h));

  // ------------------------------------------------------------- odamlar

  ContentPerson _person(TeacherSummary t) => ContentPerson(
    id: t.id,
    name: t.fullName,
    level: t.level,
    branchId: t.branchId,
  );

  List<TeacherSummary> get _active => [
    for (final t in _store.teachers.teachers)
      if (t.status == TeacherStatus.active) t,
  ];

  /// "O'qituvchi" etapidagi faol ustozlar.
  List<ContentPerson> get producers => [
    for (final t in _active)
      if (t.level == TeacherLevel.teacher) _person(t),
  ];

  /// Ustozlar ro'yxatida diktator bo'lmasa — demo uchun Qudrat (TZ:
  /// "hozir diktatordan bitta bor — Qudrat").
  static const qudrat = ContentPerson(
    id: 'u_qudrat',
    name: 'Qudrat Nazarov',
    level: TeacherLevel.dictator,
    branchId: 'b1',
  );

  List<ContentPerson> get hosts {
    final list = [
      for (final t in _active)
        if (ContentAccess.hostsTrainings(t.level)) _person(t),
    ];
    if (!list.any((h) => h.level.rank >= TeacherLevel.dictator.rank)) {
      list.add(qudrat);
    }
    return list;
  }

  List<ContentPerson> _invitees(ContentPerson host) {
    final audience = TrainingAudience.forHost(host.level);
    return [
      for (final t in _active)
        if (t.id != host.id && audience.includes(t.level)) _person(t),
    ];
  }

  String _name(String id) =>
      _store.teachers.byId(id)?.fullName ??
      (id == qudrat.id ? qudrat.name : id);

  // ------------------------------------------------------ material/video

  final Map<DateTime, Map<String, List<ContentTopic>>> _overrides = {};

  Map<String, List<ContentTopic>> overridesOf(DateTime weekStart) =>
      Map.unmodifiable(_overrides[contentWeekOf(weekStart)] ?? const {});

  List<ContentTopic> _topicsOf(String id, [int i = 0]) {
    final a = TopicAllocator.allocate(
      producers.map((p) => p.id),
      _week,
      overrides: overridesOf(_week),
    );
    return a[id] ?? [ContentTopic.values[i % ContentTopic.values.length]];
  }

  static const _summaries = [
    "Hayotiy vazifa bilan boshlanadi: tinglovchi o'z ishidagi misolni oladi, "
        "keyin 3 qadamli amaliyot va o'zini tekshirish savoli.",
    "Tinglovchi tajribasiga tayanadi: avval savol-javob, keyin 10 daqiqalik "
        'amaliy blok, oxirida qisqa xulosa.',
    "Qisqa bloklar (5–7 daqiqa), har biridan keyin mashq. Nazariya amaliyotdan "
        "kam — andragogika qoidasi bo'yicha.",
  ];

  ContentReview _review(
    String reviewerId,
    ContentReviewOutcome outcome,
    DateTime at, {
    String comment = '',
    Set<AndragogyCriterion>? met,
  }) => ContentReview(
    reviewerId: reviewerId,
    reviewerName: _name(reviewerId),
    at: at,
    outcome: outcome,
    met: met ?? AndragogyCriterion.values.toSet(),
    comment: comment,
  );

  ContentItem _item(
    String id, {
    required ContentKind kind,
    required String author,
    required ContentTopic topic,
    required String title,
    required DateTime weekStart,
    required ContentStatus status,
    required DateTime at,
    int summary = 0,
    List<ContentReview> reviews = const [],
  }) => ContentItem(
    id: id,
    kind: kind,
    authorId: author,
    authorName: _name(author),
    topic: topic,
    title: title,
    summary: _summaries[summary % _summaries.length],
    link: kind == ContentKind.video
        ? 'https://video.aipply.uz/$id'
        : 'https://docs.google.com/document/d/$id',
    durationMinutes: kind == ContentKind.video ? 6 + summary % 4 : null,
    weekStart: weekStart,
    status: status,
    updatedAt: reviews.lastOrNull?.at ?? at,
    submittedAt: status == ContentStatus.draft ? null : at,
    reviews: reviews,
  );

  late final List<ContentItem> _items = () {
    final last = _week.subtract(const Duration(days: 7));
    final m = _topicsOf('u_madina');
    final r = _topicsOf('u_rustam', 1);
    final z = _topicsOf('u_zilola', 2);
    return <ContentItem>[
      // Madina: shu hafta 2/3 material, video qaytarilgan.
      _item(
        'cm1',
        kind: ContentKind.material,
        author: 'u_madina',
        topic: m[0],
        title: '${_topicTitle(m[0])}: ish joyidagi vazifa',
        weekStart: _week,
        status: ContentStatus.approved,
        at: _thisWeek(10, 120),
        reviews: [
          _review('u_dilnoza', ContentReviewOutcome.approve, _thisWeek(14, 90)),
        ],
      ),
      _item(
        'cm2',
        kind: ContentKind.material,
        author: 'u_madina',
        topic: m[1],
        title: '${_topicTitle(m[1])}: amaliy mashqlar',
        weekStart: _week,
        status: ContentStatus.submitted,
        at: _thisWeek(30, 60),
        summary: 1,
      ),
      _item(
        'cv1',
        kind: ContentKind.video,
        author: 'u_madina',
        topic: m[0],
        title: '${_topicTitle(m[0])}: 7 daqiqada asosiy amallar',
        weekStart: _week,
        status: ContentStatus.returned,
        at: _thisWeek(11, 100),
        summary: 2,
        reviews: [
          _review(
            'u_dilnoza',
            ContentReviewOutcome.returnForRework,
            _thisWeek(15, 80),
            comment:
                "Boshida hayotiy misol yo'q, darhol menyudan boshlanadi. "
                "Oxiriga o'zini tekshirish savolini qo'shing.",
            met: {
              AndragogyCriterion.clearGoal,
              AndragogyCriterion.shortBlocks,
              AndragogyCriterion.practiceOverTheory,
            },
          ),
        ],
      ),
      // Boshqalar: tekshiruv navbati.
      _item(
        'cm3',
        kind: ContentKind.material,
        author: 'u_rustam',
        topic: r[0],
        title: '${_topicTitle(r[0])}: buxgalter uchun misollar',
        weekStart: _week,
        status: ContentStatus.submitted,
        at: _thisWeek(20, 70),
      ),
      _item(
        'cv2',
        kind: ContentKind.video,
        author: 'u_zilola',
        topic: z[0],
        title: '${_topicTitle(z[0])}: tez boshlash',
        weekStart: _week,
        status: ContentStatus.submitted,
        at: _thisWeek(26, 50),
        summary: 1,
      ),
      _item(
        'cv3',
        kind: ContentKind.video,
        author: 'u_zilola',
        topic: z[1],
        title: '${_topicTitle(z[1])}: 3 ta foydali usul',
        weekStart: _week,
        status: ContentStatus.approved,
        at: _thisWeek(9, 140),
        reviews: [
          _review('u_feruza', ContentReviewOutcome.approve, _thisWeek(12, 110)),
        ],
      ),
      // O'tgan hafta: kutubxonadagi videolar.
      for (final (i, (author, topic, title)) in [
        ('u_madina', ContentTopic.ai, "ChatGPT'da birinchi so'rov"),
        ('u_kamron', ContentTopic.excel, 'Excelda VLOOKUP hayotiy misolda'),
        ('u_gulnora', ContentTopic.canva, 'Canvada taqdimot 5 daqiqada'),
        ('u_rustam', ContentTopic.google, 'Google qidiruvda aniq natija'),
        ('u_otabek', ContentTopic.powerPoint, 'PowerPoint: slayd tuzilishi'),
      ].indexed)
        _item(
          'cl$i',
          kind: ContentKind.video,
          author: author,
          topic: topic,
          title: title,
          weekStart: last,
          status: i == 3 ? ContentStatus.rewritten : ContentStatus.approved,
          at: _lastWeek(2 + i % 3, 11),
          summary: i,
          reviews: [
            _review(
              i.isEven ? 'u_dilnoza' : 'u_feruza',
              i == 3
                  ? ContentReviewOutcome.rewrite
                  : ContentReviewOutcome.approve,
              _lastWeek(3 + i % 3, 16),
              comment: i == 3
                  ? "Kirish qismini qisqartirib, amaliy misolni o'zim qo'shdim."
                  : '',
            ),
          ],
        ),
      _item(
        'cl9',
        kind: ContentKind.material,
        author: 'u_madina',
        topic: ContentTopic.word,
        title: 'Word: rasmiy xat namunasi',
        weekStart: last,
        status: ContentStatus.approved,
        at: _lastWeek(2, 10),
        reviews: [
          _review('u_dilnoza', ContentReviewOutcome.approve, _lastWeek(3, 12)),
        ],
      ),
    ];
  }();

  static String _topicTitle(ContentTopic t) => switch (t) {
    ContentTopic.intro => 'Kirish darsi',
    ContentTopic.google => 'Google',
    ContentTopic.word => 'Word',
    ContentTopic.excel => 'Excel',
    ContentTopic.googleApps => 'Google ilovalari',
    ContentTopic.canva => 'Canva',
    ContentTopic.powerPoint => 'PowerPoint',
    ContentTopic.ai => "Sun'iy intellekt",
  };

  List<ContentItem> get items => List.unmodifiable(_items);

  int _seq = 0;

  Result<ContentItem> save(ContentDraft d, DateTime weekStart, AppUser by) {
    final now = _now;
    if (d.id != null) {
      final i = _items.indexWhere((x) => x.id == d.id);
      if (i < 0) return const Result.err(NotFoundFailure());
      final old = _items[i];
      if (old.authorId != by.id) {
        return const Result.err(RuleFailure(ContentRule.notOwner));
      }
      if (!old.status.editable) {
        return const Result.err(RuleFailure(ContentRule.notEditable));
      }
      _items[i] = old.copyWith(
        topic: d.topic,
        title: d.title.trim(),
        summary: d.summary.trim(),
        link: d.link.trim(),
        durationMinutes: () => d.durationMinutes,
        updatedAt: now,
      );
      return Result.ok(_items[i]);
    }
    final item = ContentItem(
      id: 'cn${_seq++}',
      kind: d.kind,
      authorId: by.id,
      authorName: by.fullName,
      topic: d.topic!,
      title: d.title.trim(),
      summary: d.summary.trim(),
      link: d.link.trim(),
      durationMinutes: d.kind == ContentKind.video ? d.durationMinutes : null,
      weekStart: contentWeekOf(weekStart),
      status: ContentStatus.draft,
      updatedAt: now,
    );
    _items.add(item);
    return Result.ok(item);
  }

  Result<ContentItem> submit(String id, AppUser by) {
    final i = _items.indexWhere((x) => x.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    final old = _items[i];
    if (old.authorId != by.id) {
      return const Result.err(RuleFailure(ContentRule.notOwner));
    }
    if (!old.status.editable) {
      return const Result.err(RuleFailure(ContentRule.notEditable));
    }
    _items[i] = old.copyWith(
      status: ContentStatus.submitted,
      submittedAt: _now,
      updatedAt: _now,
    );
    _store.audit.record(
      by,
      AuditArea.quality,
      old.kind == ContentKind.video
          ? 'Video darslik yubordi'
          : 'Material yubordi',
      old.title,
      details: _items[i].late ? 'Muddatdan keyin' : null,
    );
    return Result.ok(_items[i]);
  }

  Result<ContentItem> review(String id, ContentReviewInput input, AppUser by) {
    final i = _items.indexWhere((x) => x.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    final old = _items[i];
    if (old.status != ContentStatus.submitted) {
      return const Result.err(RuleFailure(ContentRule.notSubmitted));
    }
    if (old.authorId == by.id) {
      return const Result.err(RuleFailure(ContentRule.ownItem));
    }
    final review = ContentReview(
      reviewerId: by.id,
      reviewerName: by.fullName,
      at: _now,
      outcome: input.outcome,
      met: input.met,
      comment: input.comment.trim(),
    );
    _items[i] = old.copyWith(
      status: switch (input.outcome) {
        ContentReviewOutcome.approve => ContentStatus.approved,
        ContentReviewOutcome.returnForRework => ContentStatus.returned,
        ContentReviewOutcome.rewrite => ContentStatus.rewritten,
      },
      summary: input.outcome == ContentReviewOutcome.rewrite
          ? input.summary!.trim()
          : null,
      link: input.outcome == ContentReviewOutcome.rewrite
          ? input.link!.trim()
          : null,
      updatedAt: _now,
      reviews: [...old.reviews, review],
    );
    _store.audit.record(
      by,
      AuditArea.quality,
      switch (input.outcome) {
        ContentReviewOutcome.approve => 'Materialni qabul qildi',
        ContentReviewOutcome.returnForRework => 'Materialni qaytardi',
        ContentReviewOutcome.rewrite => "Materialni o'zi tuzatdi",
      },
      '${old.authorName}: ${old.title}',
      details: review.comment.isEmpty ? null : review.comment,
    );
    return Result.ok(_items[i]);
  }

  Result<void> setTopics(
    String teacherId,
    DateTime weekStart,
    List<ContentTopic> topics,
    AppUser by,
  ) {
    if (!producers.any((p) => p.id == teacherId)) {
      return const Result.err(NotFoundFailure());
    }
    (_overrides[contentWeekOf(weekStart)] ??= {})[teacherId] =
        List.unmodifiable(topics);
    _store.audit.record(
      by,
      AuditArea.quality,
      "Haftalik mavzularni o'zgartirdi",
      _name(teacherId),
      details: topics.map(_topicTitle).join(', '),
    );
    return const Result.ok(null);
  }

  // ------------------------------------------------------------ treninglar

  ContentPerson? _host(String id) => hosts.where((h) => h.id == id).firstOrNull;

  Training _training(
    String id, {
    required String host,
    required TrainingTrack track,
    required String topic,
    required DateTime startsAt,
    String place = '204-xona',
    int minutes = 90,
    Set<String>? attended,
    List<TrainingFeedback> feedback = const [],
  }) {
    final h = _host(host) ?? qudrat;
    return Training(
      id: id,
      host: h,
      track: track,
      topic: topic,
      startsAt: startsAt,
      durationMinutes: minutes,
      place: place,
      invited: _invitees(h),
      attended: attended,
      feedback: feedback,
    );
  }

  late final List<Training> _trainings = () {
    final today = _now.dateOnly;
    // Shu hafta ichida, lekin hozirdan oldin bo'lishi kerak bo'lgan trening.
    final earlier = _now.subtract(const Duration(hours: 3));
    final tomorrow = today.add(const Duration(days: 1, hours: 16));
    return [
      _training(
        'tr1',
        host: 'u_dilnoza',
        track: TrainingTrack.ks,
        topic: 'Excel: pivot jadval bilan dars qurish',
        startsAt: _lastWeek(4, 15),
        attended: {'u_madina', 'u_rustam', 'u_jasur', 'u_malika'},
        feedback: [
          TrainingFeedback(
            authorId: 'u_madina',
            authorName: _name('u_madina'),
            rating: 5,
            note: 'Pivot misollari darhol darsga kirdi.',
            at: _lastWeek(4, 18),
          ),
          TrainingFeedback(
            authorId: 'u_jasur',
            authorName: _name('u_jasur'),
            rating: 4,
            at: _lastWeek(5, 9),
          ),
        ],
      ),
      _training(
        'tr2',
        host: hosts
            .firstWhere((h) => h.level.rank >= TeacherLevel.dictator.rank)
            .id,
        track: TrainingTrack.ai,
        topic: 'AI agentlar: darsga qanday olib kirish',
        startsAt: tomorrow,
        place: 'Onlayn',
        minutes: 60,
      ),
      _training(
        'tr3',
        host: 'u_feruza',
        track: TrainingTrack.ks,
        topic: 'Canva: taqdimot shablonlari',
        startsAt: earlier.isBefore(_week)
            ? _now.add(const Duration(hours: 2))
            : earlier,
        place: '105-xona',
      ),
    ];
  }();

  List<Training> get trainings => List.unmodifiable(_trainings);

  Result<Training> schedule(TrainingDraft d, AppUser by) {
    final host = _host(d.hostId ?? '');
    if (host == null) {
      return const Result.err(RuleFailure(TrainingRule.notHost));
    }
    final t = Training(
      id: 'trn${_seq++}',
      host: host,
      track: d.track!,
      topic: d.topic,
      startsAt: d.startsAt!,
      durationMinutes: d.durationMinutes,
      place: d.place,
      invited: _invitees(host),
    );
    _trainings.add(t);
    _store.audit.record(
      by,
      AuditArea.growth,
      'Trening belgiladi',
      t.topic,
      details: '${host.name}, ${t.invited.length} ta ustoz taklif qilindi',
    );
    return Result.ok(t);
  }

  Result<Training> _update(
    String id,
    Training Function(Training t) change,
    AppUser by,
    String action,
  ) {
    final i = _trainings.indexWhere((t) => t.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    _trainings[i] = change(_trainings[i]);
    _store.audit.record(by, AuditArea.growth, action, _trainings[i].topic);
    return Result.ok(_trainings[i]);
  }

  Result<Training> markAttendance(
    String id,
    Set<String> attended,
    AppUser by,
  ) => _update(
    id,
    (t) => t.copyWith(attended: attended),
    by,
    'Trening davomatini belgiladi',
  );

  Result<Training> feedback(String id, int rating, String? note, AppUser by) =>
      _update(
        id,
        (t) => t.copyWith(
          feedback: [
            ...t.feedback,
            TrainingFeedback(
              authorId: by.id,
              authorName: by.fullName,
              rating: rating,
              note: note,
              at: _now,
            ),
          ],
        ),
        by,
        'Trening haqida fikr qoldirdi',
      );

  Result<Training> cancel(String id, String reason, AppUser by) => _update(
    id,
    (t) => t.copyWith(cancelReason: reason),
    by,
    'Treningni bekor qildi',
  );

  // ----------------------------------------------------------------- kurslar

  CourseProposal _course(
    String id, {
    required String author,
    required String title,
    required String platform,
    required String topic,
    required CourseStatus status,
    required DateTime createdAt,
    int? price,
    String? decidedBy,
    String? note,
    int progress = 0,
    String? takeaway,
  }) {
    final t = _store.teachers.byId(author);
    return CourseProposal(
      id: id,
      authorId: author,
      authorName: _name(author),
      authorLevel: t?.level ?? TeacherLevel.teacher,
      title: title,
      platform: platform,
      link: 'https://${platform.toLowerCase()}.com/course/$id',
      price: price,
      topic: topic,
      reason:
          "Kurs bo'yicha o'rganganlarimni darslarga qo'shaman: tinglovchilar "
          "ish joyida darhol qo'llaydigan mashqlar ko'payadi.",
      status: status,
      createdAt: createdAt,
      decidedByName: decidedBy,
      decidedAt: decidedBy == null
          ? null
          : createdAt.add(const Duration(days: 1)),
      decisionNote: note,
      progress: status == CourseStatus.completed ? 100 : progress,
      takeaway: takeaway,
      completedAt: status == CourseStatus.completed
          ? createdAt.add(const Duration(days: 20))
          : null,
    );
  }

  late final List<CourseProposal> _courses = [
    _course(
      'k1',
      author: 'u_madina',
      title: 'Multi-agent orkestratsiya (LangGraph)',
      platform: 'Udemy',
      topic: 'AI, orkestratsiya',
      price: 320000,
      status: CourseStatus.pending,
      createdAt: _now.subtract(const Duration(days: 1, hours: 2)),
    ),
    _course(
      'k2',
      author: 'u_jasur',
      title: "Google Sheets to'liq kurs",
      platform: 'YouTube',
      topic: 'KS, Google ilovalari',
      status: CourseStatus.inProgress,
      progress: 60,
      decidedBy: 'Tizim',
      note: 'Tekin kurs — xarid kerak emas',
      createdAt: _now.subtract(const Duration(days: 12)),
    ),
    _course(
      'k3',
      author: 'u_madina',
      title: 'Andragogika: kattalarni o\'qitish asoslari',
      platform: 'Coursera',
      topic: 'Metodika',
      status: CourseStatus.completed,
      decidedBy: 'Tizim',
      note: 'Tekin kurs — xarid kerak emas',
      takeaway:
          "Kattalar o'z tajribasiga tayanib o'rganadi — har darsni ish joyidagi "
          'muammo bilan boshlayapman.',
      createdAt: _now.subtract(const Duration(days: 45)),
    ),
    _course(
      'k4',
      author: 'u_rustam',
      title: 'Excel Power Query professional',
      platform: 'Skillbox',
      topic: 'KS, Excel',
      price: 1900000,
      status: CourseStatus.rejected,
      decidedBy: _store.shahnoza.fullName,
      note: "Narxi yuqori; avval tekin Microsoft Learn modulini o'ting.",
      createdAt: _now.subtract(const Duration(days: 6)),
    ),
  ];

  List<CourseProposal> get courses => List.unmodifiable(_courses);

  Result<CourseProposal> propose(CourseDraft d, AppUser by) {
    final free = (d.price ?? 0) == 0;
    final c = CourseProposal(
      id: 'kn${_seq++}',
      authorId: by.id,
      authorName: by.fullName,
      authorLevel: by.level ?? TeacherLevel.teacher,
      title: d.title.trim(),
      platform: d.platform.trim(),
      link: d.link.trim(),
      price: free ? null : d.price,
      topic: d.topic.trim(),
      reason: d.reason.trim(),
      status: free ? CourseStatus.approved : CourseStatus.pending,
      createdAt: _now,
      decidedByName: free ? 'Tizim' : null,
      decidedAt: free ? _now : null,
      decisionNote: free ? 'Tekin kurs — xarid kerak emas' : null,
    );
    _courses.add(c);
    _store.audit.record(
      by,
      AuditArea.growth,
      'Kurs taklif qildi',
      c.title,
      details: free ? 'Tekin' : '${c.price} so\'m',
    );
    return Result.ok(c);
  }

  Result<CourseProposal> _updateCourse(
    String id,
    CourseProposal Function(CourseProposal c) change,
    AppUser by,
    String action, {
    String? details,
  }) {
    final i = _courses.indexWhere((c) => c.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    _courses[i] = change(_courses[i]);
    _store.audit.record(
      by,
      AuditArea.growth,
      action,
      '${_courses[i].authorName}: ${_courses[i].title}',
      details: details,
    );
    return Result.ok(_courses[i]);
  }

  Result<CourseProposal> decide(
    String id,
    bool approve,
    String? note,
    AppUser by,
  ) {
    final c = _courses.where((c) => c.id == id).firstOrNull;
    if (c == null) return const Result.err(NotFoundFailure());
    if (c.status != CourseStatus.pending) {
      return const Result.err(RuleFailure(CourseRule.notPending));
    }
    return _updateCourse(
      id,
      (c) => c.copyWith(
        status: approve ? CourseStatus.approved : CourseStatus.rejected,
        decidedByName: by.fullName,
        decidedAt: _now,
        decisionNote: note,
      ),
      by,
      approve ? 'Kurs xaridini tasdiqladi' : 'Kurs taklifini rad etdi',
      details: note,
    );
  }

  Result<CourseProposal> progress(String id, int percent, AppUser by) =>
      _updateCourse(
        id,
        (c) => c.copyWith(status: CourseStatus.inProgress, progress: percent),
        by,
        'Kurs progressini yangiladi',
        details: '$percent%',
      );

  Result<CourseProposal> complete(String id, String takeaway, AppUser by) =>
      _updateCourse(
        id,
        (c) => c.copyWith(
          status: CourseStatus.completed,
          progress: 100,
          takeaway: takeaway,
          completedAt: _now,
        ),
        by,
        'Kursni yakunladi',
      );
}
