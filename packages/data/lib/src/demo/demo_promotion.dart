import 'package:domain/domain.dart';

import 'demo_store.dart';

/// "Daraja oshirish" moduli uchun demo (Jarayon 05). Ochiq arizalar ustoz
/// profilidagi "Ochiq ariza" kartasiga ham uzatiladi; tasdiqlansa — ustoz
/// darajasi va daraja yo'li o'zgaradi.
final class DemoPromotion {
  DemoPromotion(this._store) {
    for (final a in _apps.values) {
      _sync(a);
    }
  }

  final DemoStore _store;

  DateTime get _now => _store.now;
  DateTime _day(int offset, [int hour = 10, int minute = 0]) =>
      DateTime(_now.year, _now.month, _now.day + offset, hour, minute);

  static const _titles = [
    'Joriy darajada kamida 6 oy',
    'Oxirgi 3 oy KPI 85 dan yuqori',
    "Ochiq dars, kamida 80 ball",
    'Mentorlik: kamida 1 ta ustozga yordam',
    "Dars hisobotlari 95% o'z vaqtida",
    "Ochiq intizom ishi yo'q",
    'Metodik material tayyorlagan',
  ];

  List<PromotionRequirement> _requirements(
    String prefix,
    List<String> evidence, {
    Set<int> unmet = const {},
  }) => [
    for (var i = 0; i < _titles.length; i++)
      PromotionRequirement(
        id: '${prefix}_r$i',
        title: _titles[i],
        evidence: evidence[i],
        met: !unmet.contains(i),
      ),
  ];

  PromotionApplication _app(
    String id,
    String teacherId,
    TeacherLevel from,
    TeacherLevel target,
    DateTime submittedAt,
    List<PromotionRequirement> requirements,
    List<PromotionEvaluator> evaluators, {
    LevelApplicationStatus status = LevelApplicationStatus.underReview,
    DateTime? decidedAt,
    String? decidedBy,
    String? note,
  }) {
    final t = _store.teachers.byId(teacherId)!;
    return PromotionApplication(
      id: id,
      teacherId: teacherId,
      teacherName: t.fullName,
      initials: t.initials,
      branchId: t.branchId,
      from: from,
      target: target,
      submittedAt: submittedAt,
      requirements: requirements,
      evaluators: evaluators,
      status: status,
      decidedAt: decidedAt,
      decidedByName: decidedBy,
      decisionNote: note,
    );
  }

  late final Map<String, PromotionApplication> _apps = {
    for (final a in [
      _app(
        'app_madina',
        'u_madina',
        TeacherLevel.teacher,
        TeacherLevel.master,
        _day(-2, 16, 10),
        _requirements('madina', const [
          "O'qituvchi darajasida 14.05.2026 dan",
          'KPI: 83,1 · 82,7 · 85,9 (o\'rtacha 83,9 → noyabr 85,9)',
          'PE-11, 11-dars: 86 ball (Nilufar Saidova)',
          '1 ta mentorlik hisoboti, 10.12.2026',
          "Oxirgi 30 kun: 96% o'z vaqtida",
          "Ochiq intizom ishi yo'q",
          "3-modul uy vazifalari to'plami, metodist tasdig'i",
        ]),
        [
          PromotionEvaluator(
            userId: 'u_nilufar',
            name: 'Nilufar Saidova',
            position: 'Metodist',
            verdict: RecommendationVerdict.recommend,
            comment:
                'Ochiq darsi kuchli: amaliy qism va baholash mezonlari aniq. '
                'Katta o\'qituvchi darajasiga tayyor.',
            at: _day(-1, 11, 20),
          ),
          PromotionEvaluator(
            userId: 'u_dilnoza',
            name: 'Dilnoza Rahimova',
            position: "Master, mentor",
            verdict: RecommendationVerdict.recommend,
            comment:
                'Yosh ustozlarga yordam beradi, guruh natijalari barqaror. '
                'Tavsiya qilaman.',
            at: _day(-1, 15, 5),
          ),
        ],
      ),
      _app(
        'app_zilola',
        'u_zilola',
        TeacherLevel.teacher,
        TeacherLevel.teacher,
        _day(-6, 9, 40),
        _requirements(
          'zilola',
          const [
            "O'qituvchi etapida 7 oy",
            "KPI: 81,0 · 81,9 · 82,4 — chegara O'qituvchi uchun 80",
            "Ochiq dars rejalashtirilgan, hali o'tilmagan",
            '1 ta assistentga yordam',
            "Oxirgi 30 kun: 97% o'z vaqtida",
            "Ochiq intizom ishi yo'q",
            'AI vositalari: 2 ta amaliy topshiriq',
          ],
          unmet: const {2},
        ),
        [
          PromotionEvaluator(
            userId: 'u_nilufar',
            name: 'Nilufar Saidova',
            position: 'Metodist',
            verdict: RecommendationVerdict.recommend,
            comment:
                "Darslari tartibli, o'quvchilar bilan muloqoti yaxshi. "
                'Ochiq darsdan keyin tasdiqlash mumkin.',
            at: _day(-3, 14),
          ),
          const PromotionEvaluator(
            userId: 'u_shahnoza',
            name: 'Shahnoza Yusupova',
            position: 'Akademik rahbar',
          ),
        ],
      ),
      _app(
        'app_kamola',
        'u_kamola',
        TeacherLevel.teacher,
        TeacherLevel.master,
        _day(-130, 12),
        _requirements('kamola', const [
          "O'qituvchi darajasida 11 oy",
          "KPI: 88,2 · 88,9 · 89,0",
          'PE-14, 6-dars: 91 ball',
          '2 ta mentorlik hisoboti',
          "98% o'z vaqtida",
          "Ochiq intizom ishi yo'q",
          "Prompt Engineering: amaliy ishlar to'plami",
        ]),
        [
          PromotionEvaluator(
            userId: 'u_nilufar',
            name: 'Nilufar Saidova',
            position: 'Metodist',
            verdict: RecommendationVerdict.recommend,
            comment: 'Barcha talablar dalil bilan bajarilgan, tavsiya qilaman.',
            at: _day(-125),
          ),
          PromotionEvaluator(
            userId: 'u_dilnoza',
            name: 'Dilnoza Rahimova',
            position: "Master",
            verdict: RecommendationVerdict.recommend,
            comment: 'Onlayn guruhlarda natijalar eng yuqori, tavsiya qilaman.',
            at: _day(-124),
          ),
        ],
        status: LevelApplicationStatus.approved,
        decidedAt: _day(-120, 15, 30),
        decidedBy: 'Shahnoza Yusupova',
        note: 'Talablar bajarilgan, ikkala tavsiya ijobiy.',
      ),
      _app(
        'app_rustam',
        'u_rustam',
        TeacherLevel.teacher,
        TeacherLevel.master,
        _day(-48, 11),
        _requirements(
          'rustam',
          const [
            "O'qituvchi darajasida 9 oy",
            'KPI: 79,4 · 78,0 · 78,1',
            'PE-08, 2-dars: 74 ball',
            "Mentorlik yo'q",
            "91% o'z vaqtida",
            "Ochiq intizom ishi yo'q",
            'Yo\'q',
          ],
          unmet: const {1, 2, 3, 4, 6},
        ),
        [
          PromotionEvaluator(
            userId: 'u_nilufar',
            name: 'Nilufar Saidova',
            position: 'Metodist',
            verdict: RecommendationVerdict.notRecommend,
            comment:
                "KPI va ochiq dars bali chegaradan past. Avval rivojlanish "
                'rejasini bajarish kerak.',
            at: _day(-44),
          ),
        ],
        status: LevelApplicationStatus.rejected,
        decidedAt: _day(-40, 16),
        decidedBy: 'Shahnoza Yusupova',
        note:
            'KPI oxirgi 3 oyda 80 dan past, ochiq dars bali 74. Mentor bilan '
            'rivojlanish rejasi tuzildi.',
      ),
    ])
      a.id: a,
  };

  List<PromotionApplication> get all => _apps.values.toList();

  PromotionApplication? byId(String id) => _apps[id];

  /// Ustoz profilidagi "Ochiq ariza" kartasi.
  void _sync(PromotionApplication a) {
    _store.teachers.applicationOverrides[a.teacherId] = a.isOpen
        ? a.toLevelApplication()
        : null;
  }

  PromotionApplication _save(PromotionApplication a) {
    _apps[a.id] = a;
    _sync(a);
    return a;
  }

  /// Baholovchi bo'la oladiganlar: metodist, akademik rahbar va katta
  /// o'qituvchilar (ism takrorlanmaydi).
  List<EvaluatorOption> evaluatorOptions() {
    final staff = [
      for (final u in [_store.nilufar, _store.shahnoza])
        EvaluatorOption(
          userId: u.id,
          name: u.fullName,
          position: u.role == UserRole.methodist
              ? 'Metodist'
              : 'Akademik rahbar',
        ),
    ];
    final names = {for (final s in staff) s.name};
    return [
      ...staff,
      for (final t in _store.teachers.teachers)
        if (t.status == TeacherStatus.active &&
            t.level.rank >= TeacherLevel.master.rank &&
            !names.contains(t.fullName))
          EvaluatorOption(
            userId: t.id,
            name: t.fullName,
            position: t.level == TeacherLevel.dictator ? "Diktator" : "Master",
          ),
    ];
  }

  Result<PromotionApplication> assign(
    String id,
    EvaluatorOption e,
    AppUser by,
  ) {
    final a = _apps[id];
    if (a == null) return const Result.err(NotFoundFailure());
    final next = _save(
      a.copyWith(
        evaluators: [
          ...a.evaluators,
          PromotionEvaluator(
            userId: e.userId,
            name: e.name,
            position: e.position,
          ),
        ],
      ),
    );
    _store.audit.record(
      by,
      AuditArea.promotion,
      'Baholovchi biriktirdi',
      '${a.teacherName}, ${_level(a.target)}',
      details: e.name,
    );
    return Result.ok(next);
  }

  Result<PromotionApplication> recommend(
    String id,
    RecommendationVerdict v,
    String comment,
    AppUser by,
  ) {
    final a = _apps[id];
    if (a == null) return const Result.err(NotFoundFailure());
    final next = _save(
      a.copyWith(
        evaluators: [
          for (final e in a.evaluators)
            e.userId == by.id ? e.withVerdict(v, comment, _now) : e,
        ],
      ),
    );
    final positive = v == RecommendationVerdict.recommend;
    _store.audit.record(
      by,
      AuditArea.promotion,
      positive ? 'Tavsiya berdi' : 'Tavsiya etmadi',
      '${a.teacherName}, ${_level(a.target)}',
      details: comment,
    );
    _store.teachers.log(
      a.teacherId,
      positive
          ? 'Daraja arizasiga tavsiya olindi'
          : 'Daraja arizasi tavsiya etilmadi',
      by.fullName,
    );
    return Result.ok(next);
  }

  Result<PromotionApplication> decide(
    String id,
    bool approve,
    String note,
    AppUser by,
  ) {
    final a = _apps[id];
    if (a == null) return const Result.err(NotFoundFailure());
    final next = _save(
      a.copyWith(
        status: approve
            ? LevelApplicationStatus.approved
            : LevelApplicationStatus.rejected,
        decidedAt: _now,
        decidedByName: by.fullName,
        decisionNote: note.isEmpty ? null : note,
      ),
    );
    final level = _level(a.target);
    if (approve) {
      _store.teachers.promote(
        a.teacherId,
        a.target,
        note: 'Ariza asosida, ${by.fullName} qarori',
      );
    }
    _store.audit.record(
      by,
      AuditArea.promotion,
      approve ? 'Darajani tasdiqladi' : 'Arizani rad etdi',
      '${a.teacherName}, $level',
      details: note.isEmpty ? null : note,
    );
    _store.teachers.log(
      a.teacherId,
      approve ? '$level darajasi tasdiqlandi' : '$level arizasi rad etildi',
      approve
          ? '${by.fullName} qarori'
          : '${by.fullName}: $note. Qayta ariza '
                '${PromotionApplication.reapplyAfterDays} kundan keyin',
    );
    return Result.ok(next);
  }

  static String _level(TeacherLevel l) => l.title;
}
