import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Imtihon, loyiha va kirish-chiqish uchun demo holat (TZ 3-bo'lim,
/// 4-bo'lim 2-band). Sanalar joriy vaqtga nisbatan:
/// - Madina (O'qituvchi): 1-urinish yiqilgan, 2-si o'tgan; loyiha tekshiruvda.
/// - Rustam: 3 urinish ishlatilgan — oyna tugaguncha qulf.
/// - Zilola: kecha yiqilgan, bugun 2-urinish belgilangan.
/// - Kamron: birinchi imtihon 5 kundan keyin belgilangan.
/// - Dilnoza (Master): imtihondan o'tgan, loyiha bajarilmoqda.
/// - Feruza (Master): loyiha mavzusini o'zi taklif qilgan, tasdiq kutadi.
final class DemoExams {
  DemoExams(this._store);

  final DemoStore _store;
  var _seq = 0;

  DateTime get _now => _store.now;
  DateTime get _today => _now.dateOnly;
  DateTime _day(int offset, [int hour = 0, int minute = 0]) =>
      DateTime(_today.year, _today.month, _today.day + offset, hour, minute);

  static const _nilufar = 'Nilufar Saidova';
  static const _shahnoza = 'Shahnoza Yusupova';
  static const _sardor = 'Sardor Umarov';

  /// Seed qilingan etap boshlari (kun oldin) — o'sha etapda bo'lsa.
  static const _stageAgo = {
    'u_madina': 130,
    'u_rustam': 150,
    'u_zilola': 61,
    'u_kamron': 55,
    'u_dilnoza': 75,
    'u_feruza': 40,
  };

  /// Seed paytidagi etaplar: ustoz keyingi etapga o'tsa, yangi etap bugundan.
  late final Map<String, TeacherLevel> _seedLevel = {
    for (final id in _stageAgo.keys) id: ?_store.teachers.byId(id)?.level,
  };

  static int _seed(String id) =>
      id.codeUnits.fold(7, (a, b) => (a * 31 + b) % 9973);

  DateTime _stageStart(TeacherSummary t) {
    final ago = _stageAgo[t.id];
    if (ago != null && _seedLevel[t.id] == t.level) return _day(-ago);
    if (ago != null) return _today; // Hozirgina keyingi etapga o'tgan.
    return _day(-(20 + _seed(t.id) % 170));
  }

  List<ExamCandidate> get candidates => [
    for (final t in _store.teachers.teachers)
      if (t.status == TeacherStatus.active &&
          t.level.examEveryDays != null &&
          t.level.next != null)
        ExamCandidate(
          teacherId: t.id,
          teacherName: t.fullName,
          initials: t.initials,
          branchId: t.branchId,
          level: t.level,
          stageStart: _stageStart(t),
        ),
  ];

  // ------------------------------------------------------------ imtihonlar

  StageExam _exam(
    String id,
    String teacherId, {
    required DateTime at,
    String examiner = _nilufar,
    ExamFormat format = ExamFormat.mixed,
    int? score,
    String? comment,
  }) {
    final t = _store.teachers.byId(teacherId)!;
    final e = StageExam(
      id: id,
      teacherId: t.id,
      teacherName: t.fullName,
      initials: t.initials,
      branchId: t.branchId,
      level: t.level,
      scheduledAt: at,
      examinerName: examiner,
      format: format,
      status: StageExamStatus.scheduled,
    );
    return score == null
        ? e
        : e.complete(
            ExamAttempt(
              takenAt: at,
              score: score,
              passMark: RecordExamResult.passMark,
              examinerName: examiner,
              comment: comment,
            ),
          );
  }

  late final Map<String, StageExam> _exams = {
    for (final e in [
      _exam(
        'ex_m1',
        'u_madina',
        at: _day(-70, 10),
        score: 62,
        comment: "Andragogika savollarida xato ko'p. Kolb siklini takrorlang.",
      ),
      _exam('ex_m2', 'u_madina', at: _day(-69, 11), score: 81),
      _exam(
        'ex_r1',
        'u_rustam',
        at: _day(-90, 10),
        score: 52,
        comment: 'Amaliy qism bajarilmagan: Excel jadvali yarim qolgan.',
      ),
      _exam(
        'ex_r2',
        'u_rustam',
        at: _day(-89, 10),
        score: 58,
        comment: "Metodika bo'limi zaif, dars rejasi talabga mos emas.",
      ),
      _exam(
        'ex_r3',
        'u_rustam',
        at: _day(-29, 14),
        examiner: _shahnoza,
        score: 61,
        comment: "Ochiq dars qismi o'tmadi: guruh bilan ishlash sust.",
      ),
      _exam(
        'ex_z1',
        'u_zilola',
        at: _day(-1, 15),
        format: ExamFormat.practical,
        score: 64,
        comment: "Canva topshirig'i vaqtida tugamadi, qayta topshiring.",
      ),
      _exam('ex_z2', 'u_zilola', at: _day(0, 16), format: ExamFormat.practical),
      _exam('ex_k1', 'u_kamron', at: _day(5, 10), format: ExamFormat.written),
      _exam(
        'ex_d1',
        'u_dilnoza',
        at: _day(-15, 11),
        examiner: _shahnoza,
        format: ExamFormat.oral,
        score: 88,
      ),
    ])
      e.id: e,
  };

  List<StageExam> get exams => _exams.values.toList();

  Result<StageExam> schedule(NewStageExam e, AppUser by) {
    final t = _store.teachers.byId(e.teacherId!);
    if (t == null) return const Result.err(NotFoundFailure());
    final x = _exam(
      'ex_n${_seq++}',
      t.id,
      at: e.scheduledAt!,
      examiner: e.examinerName,
      format: e.format!,
    );
    _exams[x.id] = x;
    _store.audit.record(
      by,
      AuditArea.promotion,
      'Imtihon belgiladi',
      '${t.fullName}, ${t.level.title}',
      details: '${_fmt(x.scheduledAt)}, ${e.examinerName}',
    );
    _notifyTeacher(
      t.id,
      'Imtihon belgilandi',
      '${_fmt(x.scheduledAt)}. Imtihon oluvchi: ${e.examinerName}.',
    );
    return Result.ok(x);
  }

  Result<StageExam> recordResult(String id, ExamAttempt a, AppUser by) {
    final e = _exams[id];
    if (e == null) return const Result.err(NotFoundFailure());
    final done = e.complete(a);
    _exams[id] = done;
    final verdict = a.passed ? "o'tdi" : 'yiqildi';
    _store.audit.record(
      by,
      AuditArea.promotion,
      'Imtihon natijasini kiritdi',
      '${e.teacherName}, ${e.level.title}',
      details: '${a.score}/${a.maxScore}, $verdict',
    );
    _store.teachers.log(
      e.teacherId,
      a.passed ? "Etap imtihonidan o'tdi" : 'Etap imtihonidan yiqildi',
      '${a.score}/${a.maxScore}, ${by.fullName}',
    );
    _notifyTeacher(
      e.teacherId,
      a.passed ? "Imtihondan o'tdingiz" : 'Imtihon natijasi',
      '${a.score}/${a.maxScore}${a.comment == null ? '' : '. ${a.comment}'}',
    );
    return Result.ok(done);
  }

  Result<StageExam> cancel(String id, AppUser by) {
    final e = _exams[id];
    if (e == null) return const Result.err(NotFoundFailure());
    final x = e.cancel();
    _exams[id] = x;
    _store.audit.record(
      by,
      AuditArea.promotion,
      'Imtihonni bekor qildi',
      '${e.teacherName}, ${_fmt(e.scheduledAt)}',
    );
    _notifyTeacher(
      e.teacherId,
      'Imtihon bekor qilindi',
      '${_fmt(e.scheduledAt)} dagi imtihon bekor qilindi.',
    );
    return Result.ok(x);
  }

  // --------------------------------------------------------------- loyiha

  ProjectEvent _e(
    ProjectEventKind kind,
    DateTime at,
    String by, [
    String? comment,
  ]) => ProjectEvent(kind: kind, at: at, byName: by, comment: comment);

  StageProject _project(
    String id,
    String teacherId, {
    required String title,
    required String brief,
    required ProjectStatus status,
    required List<ProjectEvent> history,
    DateTime? deadline,
    List<ProjectMilestone> milestones = const [],
    String? link,
    String? note,
  }) {
    final t = _store.teachers.byId(teacherId)!;
    return StageProject(
      id: id,
      teacherId: t.id,
      teacherName: t.fullName,
      initials: t.initials,
      branchId: t.branchId,
      level: t.level,
      title: title,
      brief: brief,
      status: status,
      history: history,
      deadline: deadline,
      milestones: milestones,
      resultLink: link,
      resultNote: note,
    );
  }

  late final Map<String, StageProject> _projects = {
    for (final p in [
      _project(
        'pr_madina',
        'u_madina',
        title: "AI vositalari bo'yicha amaliy qo'llanma",
        brief:
            "Marketing, sklad va buxgalteriya xodimlari uchun 12 ta amaliy "
            "keys: ChatGPT, Gemini va Canva AI bilan ish jarayonini "
            "avtomatlashtirish. Har bir keys andragogika qoidasi bo'yicha.",
        status: ProjectStatus.submitted,
        deadline: _day(5),
        milestones: [
          ProjectMilestone(
            title: "Keyslar ro'yxati va auditoriya",
            due: _day(-20),
            done: true,
          ),
          ProjectMilestone(
            title: 'Keyslar va yechimlar',
            due: _day(-5),
            done: true,
          ),
          ProjectMilestone(
            title: 'Pilot dars va fikrlar',
            due: _day(3),
            done: true,
          ),
        ],
        link: 'https://drive.google.com/drive/folders/ai-qollanma',
        note:
            "12 ta keys, video namuna va pilot darsdagi o'quvchi fikrlari "
            "papkada.",
        history: [
          _e(ProjectEventKind.proposed, _day(-34, 10), 'Madina Karimova'),
          _e(ProjectEventKind.approved, _day(-33, 15), _sardor),
          _e(ProjectEventKind.submitted, _day(-1, 18), 'Madina Karimova'),
        ],
      ),
      _project(
        'pr_dilnoza',
        'u_dilnoza',
        title: "Assistentlar uchun KS treninglar to'plami",
        brief:
            "Har haftalik trening uchun 8 ta mashg'ulot: Word, Excel, Google "
            "ilovalari. Har biriga topshiriq va baholash mezoni.",
        status: ProjectStatus.inProgress,
        deadline: _day(20),
        milestones: [
          ProjectMilestone(
            title: 'Mashg\'ulotlar rejasi',
            due: _day(-3),
            done: true,
          ),
          ProjectMilestone(title: '1–4-mashg\'ulotlar', due: _day(8)),
          ProjectMilestone(title: '5–8-mashg\'ulotlar', due: _day(18)),
        ],
        history: [_e(ProjectEventKind.assigned, _day(-10, 11), _shahnoza)],
      ),
      _project(
        'pr_feruza',
        'u_feruza',
        title: "O'qituvchi materiallarini tekshirish andozasi",
        brief:
            "Andragogika qoidalari bo'yicha material va video darsliklarni "
            "baholash uchun yagona chek-list va namuna izohlar.",
        status: ProjectStatus.proposed,
        history: [
          _e(
            ProjectEventKind.proposed,
            _day(-2, 9),
            _store.teachers.byId('u_feruza')!.fullName,
          ),
        ],
      ),
    ])
      p.id: p,
  };

  List<StageProject> get projects => _projects.values.toList();

  StageProject? projectById(String id) => _projects[id];

  Result<StageProject> _change(
    String id,
    AppUser by,
    String action,
    StageProject Function(StageProject p) change, {
    String? details,
  }) {
    final p = _projects[id];
    if (p == null) return const Result.err(NotFoundFailure());
    final next = change(p);
    _projects[id] = next;
    _store.audit.record(
      by,
      AuditArea.promotion,
      action,
      '${p.teacherName}: ${p.title}',
      details: details,
    );
    return Result.ok(next);
  }

  Result<StageProject> create(NewStageProject n, bool proposal, AppUser by) {
    final t = _store.teachers.byId(n.teacherId!);
    if (t == null) return const Result.err(NotFoundFailure());
    final deadline = n.deadline;
    final count = n.milestones.length;
    final p = _project(
      'pr_n${_seq++}',
      t.id,
      title: n.title,
      brief: n.brief,
      status: proposal ? ProjectStatus.proposed : ProjectStatus.inProgress,
      deadline: deadline,
      milestones: [
        for (var i = 0; i < count; i++)
          ProjectMilestone(
            title: n.milestones[i],
            due: deadline == null
                ? _today
                : _today.add(
                    Duration(
                      days:
                          (deadline.difference(_today).inDays * (i + 1)) ~/
                          count,
                    ),
                  ),
          ),
      ],
      history: [
        _e(
          proposal ? ProjectEventKind.proposed : ProjectEventKind.assigned,
          _now,
          by.fullName,
        ),
      ],
    );
    _projects[p.id] = p;
    _store.audit.record(
      by,
      AuditArea.promotion,
      proposal ? 'Loyiha mavzusini taklif qildi' : 'Loyiha berdi',
      '${t.fullName}: ${n.title}',
      details: deadline == null ? null : 'Muddat ${_fmt(deadline)}',
    );
    if (proposal) {
      _notifyStaff('Loyiha taklifi', '${t.fullName}: ${n.title}');
    } else {
      _notifyTeacher(
        t.id,
        'Yangi loyiha',
        '${n.title}. Muddat ${_fmt(deadline!)}.',
      );
    }
    return Result.ok(p);
  }

  Result<StageProject> approve(String id, DateTime deadline, AppUser by) {
    final r = _change(
      id,
      by,
      'Loyiha mavzusini tasdiqladi',
      (p) => p.copyWith(
        status: ProjectStatus.inProgress,
        deadline: deadline,
        event: _e(ProjectEventKind.approved, _now, by.fullName),
      ),
      details: 'Muddat ${_fmt(deadline)}',
    );
    if (r.valueOrNull case final p?) {
      _notifyTeacher(
        p.teacherId,
        'Loyiha mavzusi tasdiqlandi',
        '${p.title}. Muddat ${_fmt(deadline)}.',
      );
    }
    return r;
  }

  Result<StageProject> setMilestone(String id, int i, bool done) {
    final p = _projects[id];
    if (p == null) return const Result.err(NotFoundFailure());
    final ms = [...p.milestones];
    ms[i] = ms[i].toggle(done);
    return Result.ok(_projects[id] = p.copyWith(milestones: ms));
  }

  Result<StageProject> submit(String id, String link, String note, AppUser by) {
    final r = _change(
      id,
      by,
      'Loyiha natijasini yubordi',
      (p) => p.copyWith(
        status: ProjectStatus.submitted,
        resultLink: link,
        resultNote: note,
        event: _e(ProjectEventKind.submitted, _now, by.fullName),
      ),
    );
    if (r.valueOrNull case final p?) {
      _notifyStaff(
        'Loyiha tekshiruvga yuborildi',
        '${p.teacherName}: ${p.title}',
      );
    }
    return r;
  }

  Result<StageProject> review(
    String id,
    bool accept,
    String comment,
    AppUser by,
  ) {
    final r = _change(
      id,
      by,
      accept ? 'Loyihani qabul qildi' : 'Loyihani qaytardi',
      (p) => p.copyWith(
        status: accept ? ProjectStatus.accepted : ProjectStatus.returned,
        reviewComment: comment.isEmpty ? null : comment,
        event: _e(
          accept ? ProjectEventKind.accepted : ProjectEventKind.returned,
          _now,
          by.fullName,
          comment.isEmpty ? null : comment,
        ),
      ),
      details: comment.isEmpty ? null : comment,
    );
    if (r.valueOrNull case final p?) {
      if (accept) {
        _store.teachers.log(p.teacherId, 'Loyiha qabul qilindi', p.title);
      }
      _notifyTeacher(
        p.teacherId,
        accept ? 'Loyiha qabul qilindi' : 'Loyiha qaytarildi',
        accept ? p.title : comment,
      );
    }
    return r;
  }

  // ------------------------------------------------------- kirish-chiqish

  late final Map<String, LessonCheckIn> _marks = {
    // Madina SIP-24 ga 12 daqiqa oldin kelgan; Rustam PE-08 ga kech qolgan.
    for (final l in _store.lessons)
      if (switch (l.id) {
            'l_sip24_9' => l.startsAt.subtract(const Duration(minutes: 12)),
            'l_pe08_4' => l.startsAt.add(const Duration(minutes: 14)),
            _ => null,
          }
          case final at?)
        l.id: LessonCheckIn(lessonId: l.id, teacherId: l.teacherId, at: at),
  };

  /// Demo: o'tgan darslar uchun belgi seed'dan (taxminan 85% o'z vaqtida,
  /// 10% kech, 5% kelmagan). Bugungi tayanch darslar — faqat haqiqiy belgi.
  LessonCheckIn? _synthetic(Lesson l) {
    if (_store.lessons.any((x) => x.id == l.id)) return null;
    final s = _seed(l.id);
    final at = switch (s % 20) {
      0 => null,
      1 || 2 => l.startsAt.add(Duration(minutes: 6 + s % 15)),
      _ => l.startsAt.subtract(Duration(minutes: 3 + s % 20)),
    };
    if (at == null || at.isAfter(_now)) return null;
    return LessonCheckIn(lessonId: l.id, teacherId: l.teacherId, at: at);
  }

  Map<String, LessonCheckIn> checkIns(List<Lesson> lessons) => {
    for (final l in lessons) l.id: ?(_marks[l.id] ?? _synthetic(l)),
  };

  Result<LessonCheckIn> checkIn(Lesson l, DateTime at, AppUser by) {
    if (_marks.containsKey(l.id)) {
      return const Result.err(RuleFailure(ExamRule.alreadyCheckedIn));
    }
    final m = LessonCheckIn(lessonId: l.id, teacherId: by.id, at: at);
    _marks[l.id] = m;
    final late = CheckInPolicy.lateMinutes(l, at);
    if (late > 0) {
      _store.audit.record(
        by,
        AuditArea.lessons,
        'Darsga kech keldi',
        '${l.groupCode}, ${l.lessonNumber}-dars',
        details: '$late daqiqa kechikish',
      );
    }
    return Result.ok(m);
  }

  // ---------------------------------------------------------------- yordam

  static String _two(int v) => v.toString().padLeft(2, '0');
  static String _fmt(DateTime d) =>
      '${_two(d.day)}.${_two(d.month)}.${d.year}'
      '${d.hour == 0 && d.minute == 0 ? '' : ', ${_two(d.hour)}:${_two(d.minute)}'}';

  void _notifyTeacher(String teacherId, String title, String body) {
    if (teacherId != _store.madina.id) return;
    _store.notifications.insert(
      0,
      AppNotification(
        id: 'n_ex_${_seq++}',
        kind: NotificationKind.application,
        title: title,
        body: body,
        createdAt: _now,
        isRead: false,
      ),
    );
  }

  void _notifyStaff(String title, String body) {
    _store.staffNotifications.insert(
      0,
      AppNotification(
        id: 's_ex_${_seq++}',
        kind: NotificationKind.application,
        title: title,
        body: body,
        createdAt: _now,
        isRead: false,
      ),
    );
  }
}
