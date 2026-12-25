import 'package:domain/domain.dart';

import 'demo_store.dart';
import 'demo_teachers.dart';

/// Onbording moduli uchun demo ma'lumot (Figma, 05 · Admin Web, 3-qator).
///
/// Uchta nomzod jarayonni turli nuqtada ko'rsatadi, shunda butun oqimni
/// demo'da boshidan oxirigacha bosib o'tish mumkin:
/// - Bekzod Aliyev — 6-kun, bilim testi (1-urinish o'tmagan);
/// - Sevara Rustamova — amaliy topshiriq metodist tekshiruvida;
/// - Zarina Holmatova — demo dars bahosini kutmoqda, keyin rahbar qarori.
final class DemoOnboarding {
  DemoOnboarding(this._store);

  final DemoStore _store;

  DemoTeachers get _teachers => _store.teachers;
  DateTime get _now => _store.now;
  DateTime _day(int offset) => _now.dateOnly.add(Duration(days: offset));
  DateTime _at(DateTime day, int h, [int m = 0]) =>
      day.add(Duration(hours: h, minutes: m));

  /// Audit jurnaliga: obyekt — nomzod ismi.
  void _audit(AppUser by, String id, String action, [String? details]) =>
      _store.audit.record(
        by,
        AuditArea.onboarding,
        action,
        _teachers.byId(id)?.fullName ?? id,
        details: details,
      );

  // --------------------------------------------------------------- dastur

  static const _stages = [
    ProgramStage(
      id: 'personal',
      title: "Shaxsiy ma'lumotlar",
      day: 1,
      type: StageType.info,
    ),
    ProgramStage(
      id: 'intro',
      title: 'Akademiya bilan tanishuv',
      day: 1,
      type: StageType.info,
    ),
    ProgramStage(
      id: 'ethics',
      title: 'Odob-axloq qoidalari',
      day: 2,
      type: StageType.info,
    ),
    ProgramStage(
      id: 'method',
      title: 'Metodika bilan tanishuv',
      day: 2,
      type: StageType.info,
    ),
    ProgramStage(
      id: 'videos',
      title: 'Majburiy videodarslar',
      day: 4,
      type: StageType.videos,
      note: '5 ta video',
    ),
    ProgramStage(
      id: 'test',
      title: 'Bilim testi',
      day: 6,
      type: StageType.test,
    ),
    ProgramStage(
      id: 'observe',
      title: 'Dars kuzatuvi',
      day: 7,
      type: StageType.observation,
    ),
    ProgramStage(
      id: 'report',
      title: 'Kuzatuv hisoboti',
      day: 8,
      type: StageType.report,
    ),
    ProgramStage(
      id: 'practical',
      title: 'Amaliy topshiriq',
      day: 10,
      type: StageType.practical,
      note: 'metodist tekshiradi',
    ),
    ProgramStage(
      id: 'demo',
      title: 'Demo dars',
      day: 12,
      type: StageType.demoLesson,
      kind: StageKind.strict,
    ),
    ProgramStage(
      id: 'conclusion',
      title: 'Metodist xulosasi',
      day: 13,
      type: StageType.conclusion,
    ),
    ProgramStage(
      id: 'decision',
      title: 'Yakuniy tasdiq',
      day: 14,
      type: StageType.decision,
      kind: StageKind.strict,
      note: 'rahbar qarori',
    ),
  ];

  late OnboardingProgram _published = const OnboardingProgram(
    version: ProgramVersion(1, 2),
    stages: _stages,
    settings: ProgramSettings(),
    published: true,
  );

  /// Dizayndagidek: 1.3 qoralamasi ustida ish ketmoqda.
  OnboardingProgram? _draft = const OnboardingProgram(
    version: ProgramVersion(1, 3),
    stages: _stages,
    settings: ProgramSettings(),
  );

  /// Boshlagan nomzodlar o'z versiyasida qoladi.
  late final _versions = <ProgramVersion, OnboardingProgram>{
    _published.version: _published,
  };

  ProgramSet get program => ProgramSet(published: _published, draft: _draft);

  ProgramSet saveDraft(OnboardingProgram draft, AppUser by) {
    _draft = draft;
    _store.audit.record(
      by,
      AuditArea.onboarding,
      'Dastur qoralamasini saqladi',
      'Onbording dasturi ${draft.version}',
    );
    return program;
  }

  ProgramSet publish(AppUser by) {
    final d = _draft;
    if (d != null) {
      _published = d.copyWith(published: true);
      _versions[_published.version] = _published;
      _draft = null;
      _store.audit.record(
        by,
        AuditArea.onboarding,
        'Dastur versiyasini chiqardi',
        'Onbording dasturi ${d.version}',
      );
    }
    return program;
  }

  /// Oxirgi yakunlangan 5 nomzod, yangisi birinchi.
  final recentDurations = const [13, 14, 12, 13, 13];

  // -------------------------------------------------------------- nomzodlar

  final _state = <String, CandidateOnboarding>{};

  List<CandidateOnboarding> candidates() => [
    for (final t in _teachers.teachers)
      if (t.status == TeacherStatus.onboarding) ?candidate(t.id),
  ];

  /// Qaror chiqqan nomzod ham ochiladi (12-ekran: "Tasdiqlandi").
  CandidateOnboarding? candidate(String id) {
    final t = _teachers.byId(id);
    if (t == null) return null;
    var c = _state[id];
    if (c == null) {
      if (t.status != TeacherStatus.onboarding) return null;
      c = _state[id] = switch (id) {
        'u_bekzod' => _seed(t, approved: 5, current: StageStatus.open),
        'u_sevara' => _seed(t, approved: 8, current: StageStatus.inReview),
        'u_zarina' => _seed(t, approved: 9, current: StageStatus.inReview),
        _ => _seed(t, approved: 0, current: StageStatus.open),
      };
    }
    final mentor = t.mentorId == null ? null : _teachers.byId(t.mentorId!);
    return c.copyWith(
      candidate: t,
      mentorName: mentor?.fullName,
      mentorLevel: mentor?.level,
    );
  }

  CandidateOnboarding _seed(
    TeacherSummary t, {
    required int approved,
    required StageStatus current,
  }) {
    final start = _teachers.joinedAt(t.id) ?? _now.dateOnly;
    final program = _published;
    final stages = [
      for (final (i, s) in program.stages.indexed)
        StageProgress(
          stage: s,
          status: i < approved
              ? StageStatus.approved
              : i == approved
              ? current
              : StageStatus.locked,
          dueDate: start.add(Duration(days: s.day - 1)),
          completedAt: i < approved
              ? _at(start.add(Duration(days: s.day - 1)), 16, 30)
              : null,
        ),
    ];
    return CandidateOnboarding(
      candidate: t,
      programVersion: program.version,
      startDate: start,
      durationDays: program.settings.durationDays,
      stages: stages,
      lastActivity: approved == 0 ? null : _at(_day(0), 9, 40),
    );
  }

  void _update(
    String id,
    List<StageProgress> Function(List<StageProgress>) change, {
    OnboardingDecision? decision,
  }) {
    final c = _state[id]!;
    _state[id] = c.copyWith(
      stages: change([...c.stages]),
      lastActivity: _now,
      decisions: [...c.decisions, ?decision],
    );
  }

  int _indexOf(String id, StageType type) =>
      _state[id]!.stages.indexWhere((s) => s.stage.type == type);

  /// Bosqich tasdiqlanadi va keyingisi ochiladi.
  List<StageProgress> _approve(List<StageProgress> s, int i) {
    s[i] = s[i].withStatus(StageStatus.approved, at: _now);
    if (i + 1 < s.length && s[i + 1].status == StageStatus.locked) {
      s[i + 1] = s[i + 1].withStatus(StageStatus.open);
    }
    return s;
  }

  Result<CandidateOnboarding> changeMentor(
    String id,
    String mentorId,
    AppUser by,
  ) {
    if (candidate(id) == null) return const Result.err(NotFoundFailure());
    _teachers.setMentor(id, mentorId);
    final mentor = _teachers.byId(mentorId);
    _teachers.log(
      id,
      'Mentor almashtirildi',
      '${by.fullName}: ${mentor?.fullName ?? mentorId}',
    );
    _audit(by, id, 'Mentorni almashtirdi', mentor?.fullName);
    return Result.ok(candidate(id)!);
  }

  Result<CandidateOnboarding> decide(
    String id,
    OnboardingDecision d,
    AppUser by,
  ) {
    if (candidate(id) == null) return const Result.err(NotFoundFailure());
    final last = _state[id]!.stages.length - 1;
    switch (d.kind) {
      case OnboardingDecisionKind.approve:
        _update(id, (s) => _approve(s, last), decision: d);
        _teachers.finishOnboarding(
          id,
          approved: true,
          mentorId: d.mentorId,
          title: 'Onbording yakunlandi',
          details:
              '${by.fullName}: tasdiqlandi, Assistent. '
              'Mentori ${d.mentorName ?? '—'}',
        );
      case OnboardingDecisionKind.reject:
        _update(id, (s) {
          s[last] = s[last].withStatus(StageStatus.rejected);
          return s;
        }, decision: d);
        _teachers.finishOnboarding(
          id,
          approved: false,
          title: 'Nomzod rad etildi',
          details: '${by.fullName}: ${d.comment}',
        );
      case OnboardingDecisionKind.returnToStage:
        final back = d.stageOrder! - 1;
        _update(id, (s) {
          for (var i = back; i < s.length; i++) {
            s[i] = i == back
                ? s[i].withStatus(StageStatus.rework, due: _day(2))
                : s[i].withStatus(StageStatus.locked);
          }
          return s;
        }, decision: d);
        _teachers.log(
          id,
          'Bosqichga qaytarildi',
          '${by.fullName}: ${d.stageOrder}-bosqich. ${d.comment}',
        );
    }
    _audit(by, id, switch (d.kind) {
      OnboardingDecisionKind.approve => 'Nomzodni tasdiqladi',
      OnboardingDecisionKind.reject => 'Nomzodni rad etdi',
      OnboardingDecisionKind.returnToStage => 'Bosqichga qaytardi',
    }, d.comment);
    return Result.ok(candidate(id)!);
  }

  // ------------------------------------------------------------- videolar

  static const _videos = [
    ('Dars boshlanishini qanday tuzamiz', 9),
    ('Savol berish usullari', 11),
    ('Amaliy darsni qanday tuzamiz', 12),
    ('Guruhda ishlash', 8),
    ('Darsni yakunlash va hisobot', 10),
  ];

  List<VideoProgress>? videos(String id) {
    final c = candidate(id);
    if (c == null) return null;
    final stage = c.stages.firstWhere((s) => s.stage.type == StageType.videos);
    final done = stage.status == StageStatus.approved;
    final start = c.startDate;
    return [
      for (final (i, (title, minutes)) in _videos.indexed)
        done
            ? VideoProgress(
                title: title,
                minutes: minutes,
                watched: const [1.0, 1.0, 0.96, 1.0, 0.94][i],
                quizAttempt: i == 3 ? 2 : 1,
                watchedAt: _at(start.add(Duration(days: i < 2 ? 2 : 3)), 18),
              )
            : VideoProgress(
                title: title,
                minutes: minutes,
                watched: stage.status == StageStatus.open && i == 0 ? 0.4 : 0,
              ),
    ];
  }

  // ----------------------------------------------------------------- test

  TestReport? test(String id) {
    final c = candidate(id);
    if (c == null) return null;
    final settings = (_versions[c.programVersion] ?? _published).settings;
    final testStage = c.stages.firstWhere(
      (s) => s.stage.type == StageType.test,
    );
    final passed = testStage.status == StageStatus.approved;
    final (attempts, topics) = switch (id) {
      'u_bekzod' => (
        [
          TestAttempt(
            number: 1,
            at: _at(_day(-1), 17, 20),
            correct: 14,
            total: 20,
            minutes: 27,
          ),
        ],
        const [
          TopicScore(name: 'Metodika', correct: 5, total: 6),
          TopicScore(name: 'Odob-axloq qoidalari', correct: 4, total: 5),
          TopicScore(name: 'Kurs mazmuni', correct: 3, total: 6),
          TopicScore(name: 'Dars vaqtini rejalash', correct: 2, total: 3),
        ],
      ),
      _ when passed => (
        [
          TestAttempt(
            number: 1,
            at: _at(c.startDate.add(const Duration(days: 4)), 16, 5),
            correct: 14,
            total: 20,
            minutes: 29,
          ),
          TestAttempt(
            number: 2,
            at: _at(c.startDate.add(const Duration(days: 5)), 17, 20),
            correct: 17,
            total: 20,
            minutes: 24,
          ),
        ],
        const [
          TopicScore(name: 'Metodika', correct: 6, total: 6),
          TopicScore(name: 'Odob-axloq qoidalari', correct: 5, total: 5),
          TopicScore(name: 'Kurs mazmuni', correct: 4, total: 6),
          TopicScore(name: 'Dars vaqtini rejalash', correct: 2, total: 3),
        ],
      ),
      _ => (const <TestAttempt>[], const <TopicScore>[]),
    };
    return TestReport(
      attempts: attempts,
      topics: topics,
      passPercent: settings.testPassPercent,
      maxAttempts: settings.testAttempts,
      gapHours: settings.attemptGapHours,
    );
  }

  // ------------------------------------------------------- amaliy topshiriq

  static const _criteria = [
    Criterion(id: 'structure', name: 'Dars tuzilishi', weight: 40),
    Criterion(id: 'practice', name: 'Amaliy topshiriq', weight: 35),
    Criterion(id: 'rubric', name: 'Baholash mezoni', weight: 25),
  ];

  static const _files = [
    TaskFile('Dars-rejasi.docx', 340),
    TaskFile('Amaliy-topshiriq.pdf', 5939),
  ];

  static List<PlanItem> _plan(int practice) => [
    const PlanItem('Kirish', 10),
    const PlanItem('Yangi mavzu', 35),
    PlanItem("Amaliy mashg'ulot", practice, practice: true),
    const PlanItem('Xulosa va uy vazifasi', 20),
  ];

  final _tasks = <String, PracticalTask>{};

  PracticalTask? practical(String id) {
    final c = candidate(id);
    if (c == null) return null;
    final existing = _tasks[id];
    if (existing != null) return existing;
    final submit = c.startDate.add(const Duration(days: 9));
    final versions = switch (id) {
      'u_sevara' => [
        TaskVersion(
          number: 1,
          submittedAt: _at(_day(-1), 16, 30),
          plan: _plan(30),
          files: _files,
        ),
      ],
      'u_zarina' => [
        TaskVersion(
          number: 1,
          submittedAt: _at(submit, 11, 10),
          plan: _plan(30),
          files: _files,
          review: PracticalReview(
            scores: const {'structure': 2, 'practice': 3, 'rubric': 4},
            score: 57,
            outcome: ReviewOutcome.rework,
            byName: 'Nilufar Saidova',
            at: _at(submit, 15, 0),
            comment: "Amaliy mashg'ulotga kamida 50 daqiqa ajrating",
            newDeadline: _at(submit.add(const Duration(days: 1)), 18),
          ),
        ),
        TaskVersion(
          number: 2,
          submittedAt: _at(submit.add(const Duration(days: 1)), 12, 40),
          plan: _plan(55),
          files: _files,
          review: PracticalReview(
            scores: const {'structure': 4, 'practice': 4, 'rubric': 5},
            score: 85,
            outcome: ReviewOutcome.approved,
            byName: 'Nilufar Saidova',
            at: _at(submit.add(const Duration(days: 1)), 17, 15),
          ),
        ),
      ],
      _ => const <TaskVersion>[],
    };
    if (versions.isEmpty) return null;
    return _tasks[id] = PracticalTask(
      title: '2 soatlik dars rejasi',
      description:
          "«Prompt tuzilmasi» mavzusiga to'liq dars rejasi, amaliy topshiriq "
          'va baholash mezoni.',
      criteria: _criteria,
      versions: versions,
    );
  }

  Result<PracticalTask> reviewPractical(
    String id,
    PracticalReview r,
    AppUser by,
  ) {
    final task = practical(id);
    final latest = task?.latest;
    if (task == null || latest == null) {
      return const Result.err(NotFoundFailure());
    }
    final updated = PracticalTask(
      title: task.title,
      description: task.description,
      criteria: task.criteria,
      minPracticeMinutes: task.minPracticeMinutes,
      versions: [
        ...task.versions.take(task.versions.length - 1),
        latest.withReview(r),
      ],
    );
    _tasks[id] = updated;
    final i = _indexOf(id, StageType.practical);
    _update(id, (s) {
      switch (r.outcome) {
        case ReviewOutcome.approved:
          _approve(s, i);
        case ReviewOutcome.rework:
          s[i] = s[i].withStatus(StageStatus.rework, due: r.newDeadline);
        case ReviewOutcome.rejected:
          s[i] = s[i].withStatus(StageStatus.rejected);
      }
      return s;
    });
    _teachers.log(id, switch (r.outcome) {
      ReviewOutcome.approved => 'Amaliy topshiriq tasdiqlandi',
      ReviewOutcome.rework => 'Amaliy topshiriq qayta ishlashga yuborildi',
      ReviewOutcome.rejected => 'Amaliy topshiriq rad etildi',
    }, '${by.fullName}, ${latest.number}-versiya, ${r.score} ball');
    _audit(
      by,
      id,
      'Amaliy topshiriqni baholadi',
      '${latest.number}-versiya, ${r.score} ball',
    );
    return Result.ok(updated);
  }

  // ------------------------------------------------------------- demo dars

  static const _demoCriteria = [
    Criterion(id: 'explain', name: 'Mavzuni tushuntirish', weight: 25),
    Criterion(id: 'structure', name: 'Dars tuzilishi', weight: 20),
    Criterion(id: 'group', name: 'Guruh bilan ishlash', weight: 20),
    Criterion(id: 'practice', name: "Amaliy mashg'ulot", weight: 20),
    Criterion(id: 'time', name: 'Vaqtni boshqarish', weight: 15),
  ];

  final _demos = <String, DemoLesson>{};

  DemoLesson? demoLesson(String id) {
    final c = candidate(id);
    if (c == null) return null;
    final existing = _demos[id];
    if (existing != null) return existing;
    if (id != 'u_zarina') return null;
    return _demos[id] = DemoLesson(
      groupLabel: 'AV-03, mehmon dars',
      heldAt: _at(_day(-1), 15, 0),
      minutes: 40,
      criteria: _demoCriteria,
      passScore:
          (_versions[c.programVersion] ?? _published).settings.demoPassScore,
    );
  }

  Result<DemoLesson> submitDemo(String id, DemoEvaluation e, AppUser by) {
    final demo = demoLesson(id);
    if (demo == null) return const Result.err(NotFoundFailure());
    final updated = DemoLesson(
      groupLabel: demo.groupLabel,
      heldAt: demo.heldAt,
      minutes: demo.minutes,
      criteria: demo.criteria,
      passScore: demo.passScore,
      scores: e.scores,
      conclusion: e.conclusion,
      recommendation: e.recommendation,
      evaluatedBy: by.fullName,
    );
    _demos[id] = updated;
    final i = _indexOf(id, StageType.demoLesson);
    _update(id, (s) {
      _approve(s, i);
      _approve(s, i + 1);
      // Yakuniy qaror rahbar navbatiga o'tadi.
      s[i + 2] = s[i + 2].withStatus(StageStatus.inReview);
      return s;
    });
    _teachers.log(
      id,
      'Demo dars baholandi',
      '${by.fullName}, ${updated.score} ball. Xulosa rahbarga yuborildi',
    );
    _audit(by, id, 'Demo darsni baholadi', '${updated.score} ball');
    return Result.ok(updated);
  }

  Result<DemoLesson> rescheduleDemo(String id, DateTime at, AppUser by) {
    final demo = demoLesson(id);
    if (demo == null) return const Result.err(NotFoundFailure());
    final updated = DemoLesson(
      groupLabel: demo.groupLabel,
      heldAt: at,
      minutes: demo.minutes,
      criteria: demo.criteria,
      passScore: demo.passScore,
    );
    _demos[id] = updated;
    final i = _indexOf(id, StageType.demoLesson);
    _update(id, (s) {
      s[i] = s[i].withStatus(StageStatus.open, due: at.dateOnly);
      return s;
    });
    _teachers.log(
      id,
      'Qayta demo dars belgilandi',
      '${by.fullName}, ${_date(at)}',
    );
    _audit(by, id, 'Qayta demo dars belgiladi', _date(at));
    return Result.ok(updated);
  }

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}
