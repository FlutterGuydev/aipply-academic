import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Ustozlar moduli uchun demo ma'lumot (Figma, 05 · Admin Web, 2-qator).
/// Madina Karimova profili dizayndagidek to'liq; qolganlari shu namunadan
/// hosil qilinadi. Sanalar joriy vaqtga nisbatan.
final class DemoTeachers {
  DemoTeachers(this._store);

  final DemoStore _store;

  DateTime get _now => _store.now;
  DateTime _day(int offset) => _now.dateOnly.add(Duration(days: offset));

  static const directions = [
    'Prompt Engineering',
    'AI asoslari',
    "Sun'iy Intellekt Pro",
    'AI vositalari',
  ];

  static PhoneNumber _phone(String d) => PhoneNumber.parse(d).valueOrNull!;

  /// Oxirgi yakunlangan oy (dekabrda — noyabr).
  DateTime get _lastMonth => DateTime(_now.year, _now.month - 1);

  TeacherSummary _s(
    String id,
    String first,
    String last,
    String phone,
    TeacherLevel level,
    String branch, {
    TeacherStatus status = TeacherStatus.active,
    int? groups,
    double? booked,
    double? kpi,
    bool noKpi = false,
    String? mentor,
    List<String> dirs = const ['Prompt Engineering'],
  }) => TeacherSummary(
    id: id,
    firstName: first,
    lastName: last,
    phone: _phone(phone),
    level: level,
    status: status,
    branchId: branch,
    directions: dirs,
    groupCount: groups,
    bookedHours: booked,
    kpi: noKpi ? null : MonthlyKpi(month: _lastMonth, score: kpi),
    mentorId: mentor,
  );

  late final List<TeacherSummary> teachers = [
    _s(
      'u_madina',
      'Madina',
      'Karimova',
      '901234567',
      TeacherLevel.teacher,
      'b1',
      groups: 4,
      booked: 38,
      kpi: 85.9,
      mentor: 'u_dilnoza',
      dirs: const ['Prompt Engineering', 'AI asoslari'],
    ),
    _s(
      'u_dilnoza',
      'Dilnoza',
      'Rahimova',
      '901110002',
      TeacherLevel.master,
      'b1',
      groups: 4,
      booked: 34,
      kpi: 90.2,
      dirs: const ["Sun'iy Intellekt Pro", 'Prompt Engineering'],
    ),
    _s(
      'u_rustam',
      'Rustam',
      'Qodirov',
      '901110003',
      TeacherLevel.teacher,
      'b1',
      groups: 5,
      booked: 44.8,
      kpi: 78.1,
    ),
    _s(
      'u_kamron',
      'Kamron',
      "Yo'ldoshev",
      '901110004',
      TeacherLevel.teacher,
      'b2',
      groups: 3,
      booked: 24,
      kpi: 72.1,
      dirs: const ["Sun'iy Intellekt Pro"],
    ),
    _s(
      'u_nilufar_t',
      'Nilufar',
      'Saidova',
      '935550011',
      TeacherLevel.master,
      'b1',
      groups: 3,
      booked: 30,
      kpi: 88.4,
      dirs: const ['AI asoslari'],
    ),
    _s(
      'u_zilola',
      'Zilola',
      'Ergasheva',
      '901110006',
      TeacherLevel.teacher,
      'b2',
      groups: 3,
      booked: 29.6,
      kpi: 82.4,
      mentor: 'u_feruza',
      dirs: const ['AI vositalari'],
    ),
    _s(
      'u_jasur',
      'Jasur',
      'Toshmatov',
      '901110007',
      TeacherLevel.assistant,
      'b1',
      groups: 2,
      booked: 23.2,
      mentor: 'u_dilnoza',
    ),
    _s(
      'u_bekzod',
      'Bekzod',
      'Aliyev',
      '901110008',
      TeacherLevel.candidate,
      'b1',
      status: TeacherStatus.onboarding,
      noKpi: true,
      mentor: 'u_dilnoza',
    ),
    _s(
      'u_laylo',
      'Laylo',
      'Normatova',
      '901110009',
      TeacherLevel.teacher,
      'b2',
      status: TeacherStatus.inactive,
      kpi: 80.6,
      dirs: const ['AI asoslari'],
    ),
    _s(
      'u_akmal',
      'Akmal',
      'Rasulov',
      '901110010',
      TeacherLevel.teacher,
      'b2',
      groups: 3,
      booked: 31,
      kpi: 79.5,
      dirs: const ['AI vositalari', 'AI asoslari'],
    ),
    _s(
      'u_gulnora',
      'Gulnora',
      'Yusupova',
      '901110011',
      TeacherLevel.teacher,
      'b1',
      groups: 3,
      booked: 28,
      kpi: 83,
      mentor: 'u_nilufar_t',
      dirs: const ['AI asoslari'],
    ),
    _s(
      'u_otabek',
      'Otabek',
      'Nazarov',
      '901110012',
      TeacherLevel.teacher,
      'online',
      groups: 2,
      booked: 22,
      kpi: 76.4,
      mentor: 'u_kamola',
    ),
    _s(
      'u_shahzoda',
      'Shahzoda',
      'Mirzayeva',
      '901110013',
      TeacherLevel.assistant,
      'b2',
      groups: 2,
      booked: 20,
      kpi: 74.8,
      mentor: 'u_feruza',
      dirs: const ['AI vositalari'],
    ),
    _s(
      'u_feruza',
      'Feruza',
      'Abdullayeva',
      '901110014',
      TeacherLevel.master,
      'b2',
      groups: 4,
      booked: 36,
      kpi: 87.1,
      dirs: const ['AI vositalari', "Sun'iy Intellekt Pro"],
    ),
    _s(
      'u_zarina',
      'Zarina',
      'Holmatova',
      '901110015',
      TeacherLevel.candidate,
      'b2',
      status: TeacherStatus.onboarding,
      noKpi: true,
      mentor: 'u_feruza',
      dirs: const ['AI vositalari'],
    ),
    _s(
      'u_sevara',
      'Sevara',
      'Rustamova',
      '901110020',
      TeacherLevel.candidate,
      'b1',
      status: TeacherStatus.onboarding,
      noKpi: true,
      mentor: 'u_nilufar_t',
      dirs: const ['AI asoslari'],
    ),
    _s(
      'u_sanjar',
      'Sanjar',
      'Ismoilov',
      '901110016',
      TeacherLevel.teacher,
      'online',
      groups: 3,
      booked: 26,
      kpi: 80.2,
      mentor: 'u_kamola',
      dirs: const ['AI asoslari'],
    ),
    _s(
      'u_malika',
      'Malika',
      'Tursunova',
      '901110017',
      TeacherLevel.assistant,
      'b1',
      groups: 2,
      booked: 18,
      kpi: 75.6,
      mentor: 'u_nilufar_t',
    ),
    _s(
      'u_doniyor',
      'Doniyor',
      'Qosimov',
      '901110018',
      TeacherLevel.teacher,
      'b2',
      groups: 3,
      booked: 27,
      kpi: 81.7,
      mentor: 'u_feruza',
      dirs: const ["Sun'iy Intellekt Pro"],
    ),
    _s(
      'u_kamola',
      'Kamola',
      'Rahmonova',
      '901110019',
      TeacherLevel.master,
      'online',
      groups: 4,
      booked: 35,
      kpi: 89,
      dirs: const ['Prompt Engineering', 'AI vositalari'],
    ),
  ];

  /// Tasdiq kutayotgan haftalik chegara so'rovlari: ustoz → soat.
  final pendingLimits = <String, double>{};

  // --------------------------------------- rivojlanish va daraja (admin)

  /// "Rivojlanish" moduli o'zgartirgan rejalar: ustoz → reja.
  final planOverrides = <String, DevelopmentPlan>{};

  /// "Daraja oshirish" moduli: ustoz → ariza (null — ochiq ariza yo'q).
  final applicationOverrides = <String, LevelApplication?>{};

  /// Tasdiqlangan daraja oshirishlar: ustoz → yangi bosqichlar.
  final _promotions = <String, List<LevelMilestone>>{};

  /// Ustoz shu darajaga qachondan beri (daraja oshirilgan bo'lsa).
  DateTime? promotedAt(String id) => _promotions[id]?.last.from;

  /// Rahbar qarori bilan darajani o'zgartiradi va daraja yo'liga yozadi.
  void promote(String id, TeacherLevel level, {required String note}) {
    final i = teachers.indexWhere((t) => t.id == id);
    if (i < 0) return;
    teachers[i] = teachers[i].copyWith(level: level);
    (_promotions[id] ??= []).add(
      LevelMilestone(level: level, from: _now, note: note),
    );
  }

  /// Daraja yo'liga tasdiqlangan oshirishlarni qo'shadi.
  List<LevelMilestone> _withPromotions(String id, List<LevelMilestone> base) {
    final extra = _promotions[id];
    if (extra == null) return base;
    final result = [...base];
    for (final m in extra) {
      final open = result.lastIndexWhere((x) => x.to == null);
      if (open >= 0) {
        final o = result[open];
        result[open] = LevelMilestone(
          level: o.level,
          from: o.from,
          to: m.from,
          note: o.note,
        );
      }
      result.add(m);
    }
    return result;
  }

  /// Ish jarayonida qo'shilgan faoliyat yozuvlari.
  final _extraActivity = <String, List<ActivityRecord>>{};

  /// Onbording boshlangan sana (demo nomzodlar va yangi qo'shilganlar).
  late final _joinedAt = <String, DateTime>{
    'u_bekzod': _day(-5),
    'u_sevara': _day(-10),
    'u_zarina': _day(-13),
  };

  DateTime? joinedAt(String id) => _joinedAt[id];

  /// Onbording yakuni: tasdiqda — Faol va Assistent, rad etishda — arxiv.
  void finishOnboarding(
    String id, {
    required bool approved,
    String? mentorId,
    required String title,
    required String details,
  }) {
    final i = teachers.indexWhere((t) => t.id == id);
    if (i < 0) return;
    final t = teachers[i];
    teachers[i] = approved
        ? t.copyWith(
            status: TeacherStatus.active,
            level: TeacherLevel.assistant,
            mentorId: () => mentorId ?? t.mentorId,
          )
        : t.copyWith(status: TeacherStatus.archived);
    if (approved) _joinedAt[id] = _now.dateOnly;
    log(id, title, details);
  }

  void setMentor(String id, String mentorId) {
    final i = teachers.indexWhere((t) => t.id == id);
    if (i >= 0) teachers[i] = teachers[i].copyWith(mentorId: () => mentorId);
  }

  TeacherSummary? byId(String id) =>
      teachers.where((t) => t.id == id).firstOrNull;

  // ------------------------------------------------------------- o'zgarish

  Result<TeacherSummary> addCandidate(NewCandidate c, AppUser by) {
    final dup = teachers.where((t) => t.phone == c.phone).firstOrNull;
    if (dup != null) {
      return Result.err(AlreadyExistsFailure(AddCandidate.phoneField, dup.id));
    }
    final t = TeacherSummary(
      id: 'u_${c.phone.digits}',
      firstName: c.firstName,
      lastName: c.lastName,
      phone: c.phone,
      level: TeacherLevel.candidate,
      status: TeacherStatus.onboarding,
      branchId: c.branchId,
      directions: [c.direction],
      mentorId: c.mentorId,
    );
    teachers.add(t);
    _joinedAt[t.id] = c.startDate;
    log(
      t.id,
      'Nomzod sifatida qo\'shildi',
      '${by.fullName}. Onbording ${_date(c.startDate)} dan, '
          '${AddCandidate.programDays} kunlik dastur',
    );
    _store.audit.record(
      by,
      AuditArea.teachers,
      "Nomzod qo'shdi",
      t.fullName,
      details: '${c.direction}, onbording ${_date(c.startDate)} dan',
    );
    return Result.ok(t);
  }

  Result<TeacherSummary> updateProfile(
    String id,
    ProfileChanges ch,
    double? requestedLimit,
    AppUser by,
  ) {
    final i = teachers.indexWhere((t) => t.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    final old = teachers[i];
    final next = old.copyWith(
      firstName: ch.firstName,
      lastName: ch.lastName,
      branchId: ch.branchId,
      directions: ch.directions,
      mentorId: () => ch.mentorId,
      status: ch.status,
    );
    teachers[i] = next;
    final changed = [
      if (old.firstName != next.firstName || old.lastName != next.lastName)
        'ism',
      if (old.branchId != next.branchId) 'filial',
      if (old.directions.join() != next.directions.join()) "yo'nalish",
      if (old.mentorId != next.mentorId) 'mentor',
      if (old.status != next.status) 'holat',
      if (requestedLimit != null) 'haftalik chegara (tasdiq kutmoqda)',
    ];
    if (requestedLimit != null) pendingLimits[id] = requestedLimit;
    if (changed.isNotEmpty) {
      log(id, 'Profil tahrirlandi', '${by.fullName}: ${changed.join(', ')}');
      _store.audit.record(
        by,
        AuditArea.teachers,
        'Profilni tahrirladi',
        next.fullName,
        details: changed.join(', '),
      );
    }
    return Result.ok(next);
  }

  void log(String id, String title, String details) =>
      (_extraActivity[id] ??= []).add(
        ActivityRecord(
          id: 'x${_extraActivity[id]!.length}_$id',
          at: _now,
          title: title,
          details: details,
        ),
      );

  // ---------------------------------------------------------------- profil

  TeacherProfile? profile(String id) {
    final t = byId(id);
    if (t == null) return null;
    final mentorName = t.mentorId == null ? null : byId(t.mentorId!)?.fullName;
    if (id == 'u_madina') {
      return TeacherProfile(
        summary: t,
        levelSince: promotedAt(id) ?? DateTime(2026, 5, 14),
        mentorName: mentorName,
        kpiDelta: 2.8,
        qualityScore: 84,
        reportRate: 0.96,
        groups: _groups(t),
        competencies: const [
          Competency(name: 'Fan bilimi', score: 4),
          Competency(name: 'Metodika', score: 4),
          Competency(name: 'Muloqot', score: 5),
          Competency(name: 'Vaqtni boshqarish', score: 3),
        ],
        upcoming: [
          UpcomingDeadline(
            id: 'mu1',
            kind: DeadlineKind.task,
            title: 'Haftalik bilim testi',
            dueAt: DateTime(_now.year, _now.month, _now.day, 20),
          ),
          UpcomingDeadline(
            id: 'mu2',
            kind: DeadlineKind.development,
            title: 'Dars vaqtini rejalash treningi',
            dueAt: _day(3).add(const Duration(hours: 10)),
          ),
        ],
        application: applicationOverrides.containsKey(id)
            ? applicationOverrides[id]
            : LevelApplication(
                id: 'app_madina',
                target: TeacherLevel.master,
                status: LevelApplicationStatus.underReview,
                submittedAt: _day(-2)
                    .add(const Duration(hours: 16, minutes: 10)),
                recommendations: 2,
                requirementsMet: 7,
                requirementsTotal: 7,
              ),
        pendingLimitHours: pendingLimits[id],
      );
    }
    final seed = _seed(id);
    final kpi = t.kpi?.score;
    return TeacherProfile(
      summary: t,
      levelSince: _levelSince(t),
      mentorName: mentorName,
      kpiDelta: kpi == null ? null : ((seed % 7) - 2) / 2,
      qualityScore: kpi == null ? null : (kpi - 1).roundToDouble(),
      reportRate: t.groupCount == null ? null : 0.86 + (seed % 12) / 100,
      groups: _groups(t),
      competencies: t.status == TeacherStatus.onboarding
          ? const []
          : [
              Competency(name: 'Fan bilimi', score: 3 + seed % 3),
              Competency(name: 'Metodika', score: 3 + (seed ~/ 3) % 3),
              Competency(name: 'Muloqot', score: 3 + (seed ~/ 5) % 3),
              Competency(name: 'Vaqtni boshqarish', score: 3 + (seed ~/ 7) % 2),
            ],
      upcoming: [
        if (t.status == TeacherStatus.active)
          UpcomingDeadline(
            id: 'up_$id',
            kind: DeadlineKind.task,
            title: 'Haftalik bilim testi',
            dueAt: DateTime(_now.year, _now.month, _now.day, 20),
          ),
        if (t.status == TeacherStatus.onboarding)
          UpcomingDeadline(
            id: 'up_$id',
            kind: DeadlineKind.development,
            title: 'Onbording: bilim testi',
            dueAt: _day(2).add(const Duration(hours: 18)),
          ),
      ],
      application: applicationOverrides[id],
      pendingLimitHours: pendingLimits[id],
    );
  }

  int _seed(String id) => id.codeUnits.fold(7, (a, b) => (a * 31 + b) % 9973);

  DateTime _levelSince(TeacherSummary t) =>
      promotedAt(t.id) ?? _joinedAt[t.id] ?? _day(-(60 + _seed(t.id) % 200));

  static const _courses = {
    'Prompt Engineering': ('PE', 24),
    'AI asoslari': ('AIF', 12),
    "Sun'iy Intellekt Pro": ('SIP', 24),
    'AI vositalari': ('AV', 12),
  };

  List<TeacherGroup> _groups(TeacherSummary t) {
    if (t.id == 'u_madina') {
      return const [
        TeacherGroup(
          code: 'SIP-24',
          course: "Sun'iy Intellekt Pro",
          weekdays: [1, 3, 5],
          startMinute: 9 * 60,
          lessonsDone: 9,
          lessonsTotal: 24,
          risk: GroupRisk.low,
        ),
        TeacherGroup(
          code: 'PE-11',
          course: 'Prompt Engineering',
          weekdays: [1, 3, 5],
          startMinute: 14 * 60,
          lessonsDone: 12,
          lessonsTotal: 24,
          risk: GroupRisk.low,
        ),
        TeacherGroup(
          code: 'AIF-07',
          course: 'AI asoslari',
          weekdays: [1, 3, 5],
          startMinute: 18 * 60 + 30,
          lessonsDone: 3,
          lessonsTotal: 12,
          risk: GroupRisk.low,
        ),
        TeacherGroup(
          code: 'AV-03',
          course: 'AI vositalari',
          weekdays: [2, 4, 6],
          startMinute: 10 * 60,
          lessonsDone: 8,
          lessonsTotal: 12,
          risk: GroupRisk.high,
        ),
      ];
    }
    final n = t.groupCount ?? 0;
    final seed = _seed(t.id);
    const slots = [9 * 60, 11 * 60, 14 * 60, 16 * 60, 18 * 60 + 30];
    return [
      for (var i = 0; i < n; i++)
        () {
          final course = t.directions[i % t.directions.length];
          final (prefix, total) = _courses[course] ?? ('GR', 12);
          final done = 1 + (seed + i * 5) % (total - 1);
          return TeacherGroup(
            code: '$prefix-${10 + (seed + i * 7) % 20}',
            course: course,
            weekdays: i.isEven ? const [1, 3, 5] : const [2, 4, 6],
            startMinute: slots[(i ~/ 2 + seed) % slots.length],
            lessonsDone: done,
            lessonsTotal: total,
            risk: (seed + i) % 9 == 0
                ? GroupRisk.high
                : (seed + i) % 4 == 0
                ? GroupRisk.medium
                : GroupRisk.low,
          );
        }(),
    ];
  }

  // -------------------------------------------------------------- yuklama

  static const _rooms = {
    'SIP-24': '201-xona',
    'PE-11': '204-xona',
    'AIF-07': 'Onlayn',
    'AV-03': '202-xona',
  };

  static const _topics = {
    'SIP-24': {
      1: 'Aniq vazifa qo\'yish',
      3: "Promptni bosqichlarga bo'lish",
      5: 'Natijani tekshirish',
    },
    'PE-11': {
      1: 'Prompt tuzilmasi',
      3: 'Kontekst bilan ishlash',
      5: 'Misollar bilan o\'rgatish',
    },
    'AIF-07': {
      1: 'AI qanday ishlaydi',
      3: 'AI modellarining cheklovlari',
      5: 'Xavfsiz foydalanish',
    },
    'AV-03': {
      2: 'Jadval bilan ishlash',
      4: 'Taqdimot tayyorlash',
      6: 'Amaliy loyiha',
    },
  };

  WorkloadBreakdown? workload(String id) {
    final t = byId(id);
    final w = t?.workload;
    if (t == null || w == null) return null;
    final booked = w.bookedHours;
    double half(double v) => (v * 2).roundToDouble() / 2;
    final parts = id == 'u_madina'
        ? const {
            WorkloadPart.teaching: 24.0,
            WorkloadPart.preparation: 6.0,
            WorkloadPart.reviewing: 4.0,
            WorkloadPart.meetings: 4.0,
          }
        : {
            WorkloadPart.teaching: half(booked * 0.62),
            WorkloadPart.preparation: half(booked * 0.16),
            WorkloadPart.reviewing: half(booked * 0.11),
            WorkloadPart.meetings:
                booked -
                half(booked * 0.62) -
                half(booked * 0.16) -
                half(booked * 0.11),
          };
    final monday = _now.dateOnly.subtract(Duration(days: _now.weekday - 1));
    const madinaWeeks = [32.0, 34.0, 36.0, 35.0, 37.0, 38.0];
    final seed = _seed(id);
    return WorkloadBreakdown(
      workload: w,
      parts: parts,
      history: [
        for (var i = 0; i < 6; i++)
          WeeklyHours(
            weekStart: monday.subtract(Duration(days: 7 * (5 - i))),
            hours: id == 'u_madina'
                ? madinaWeeks[i]
                : half(booked - (5 - i) * ((seed % 3) / 2) + (i.isOdd ? 1 : 0)),
          ),
      ],
      lessons: [
        for (final g in _groups(t))
          for (final day in g.weekdays)
            WeeklyLesson(
              weekday: day,
              groupCode: g.code,
              startMinute: g.startMinute,
              durationMinutes: 90,
              room: _rooms[g.code] ?? '${200 + (_seed(g.code) % 8)}-xona',
              topic: _topics[g.code]?[day] ?? '${g.course}: amaliy mashg\'ulot',
            ),
      ],
    );
  }

  // ------------------------------------------------------------------ KPI

  KpiReport? kpi(String id) {
    final t = byId(id);
    if (t == null) return null;
    if (t.kpi == null) return const KpiReport(months: [], scores: {});
    final last = _lastMonth;
    DateTime month(int back) => DateTime(last.year, last.month - back);
    if (id == 'u_madina') {
      const values = [79.8, 81.2, 80.4, 82.7, 83.1, 85.9];
      return KpiReport(
        months: [
          for (var i = 0; i < 6; i++)
            MonthlyKpi(month: month(5 - i), score: values[i]),
        ],
        scores: const {
          KpiComponent.lessonQuality: 84,
          KpiComponent.studentResults: 86,
          KpiComponent.reportsAndDiscipline: 96,
          KpiComponent.tasks: 88,
          KpiComponent.development: 70,
        },
      );
    }
    final score = t.kpi!.score;
    final seed = _seed(id);
    if (score == null) {
      // Assistent, birinchi oylar: dalil yetarli emas.
      return KpiReport(
        months: [for (var i = 0; i < 3; i++) MonthlyKpi(month: month(2 - i))],
        scores: const {
          KpiComponent.lessonQuality: 78,
          KpiComponent.reportsAndDiscipline: 92,
        },
      );
    }
    // Vaznli yig'indisi 0 ga teng siljishlar — jami ball o'zgarmaydi.
    const offsets = [-1.0, 0.0, 5.0, 2.0, -8.5];
    double clamp(double v) => v > 100 ? 100 : v;
    return KpiReport(
      months: [
        for (var i = 0; i < 6; i++)
          MonthlyKpi(
            month: month(5 - i),
            score: i == 5
                ? score
                : ((score - (5 - i) * 0.8 + ((seed + i) % 5 - 2) * 0.6) * 10)
                          .roundToDouble() /
                      10,
          ),
      ],
      scores: {
        for (var i = 0; i < KpiComponent.values.length; i++)
          KpiComponent.values[i]: clamp(score + offsets[i]),
      },
      openAppeals: id == 'u_rustam' ? 1 : 0,
    );
  }

  // ------------------------------------------------------------- baholash

  /// Sifat nazoratidan kelgan yangi va qayta ko'rilgan baholashlar:
  /// ustoz → baholash id → yozuv. Profilning "Baholash" bo'limida ko'rinadi.
  final evaluationUpdates = <String, Map<String, LessonEvaluation>>{};

  List<LessonEvaluation> evaluations(String id) {
    final updates = evaluationUpdates[id] ?? const {};
    final base = _baseEvaluations(id);
    return [
      for (final e in updates.values)
        if (!base.any((b) => b.id == e.id)) e,
      for (final e in base) updates[e.id] ?? e,
    ]..sort((a, b) => b.date.compareTo(a.date));
  }

  List<LessonEvaluation> _baseEvaluations(String id) {
    final t = byId(id);
    if (t == null || t.status == TeacherStatus.onboarding) return const [];
    if (id == 'u_madina') {
      return [
        LessonEvaluation(
          id: 'e1',
          date: _day(-2),
          groupCode: 'PE-11',
          lessonNumber: 11,
          evaluatorName: 'Nilufar Saidova',
          evaluatorRole: UserRole.methodist,
          score: 86,
          status: EvaluationStatus.newResult,
        ),
        LessonEvaluation(
          id: 'e2',
          date: _day(-21),
          groupCode: 'SIP-24',
          lessonNumber: 3,
          evaluatorName: 'Nilufar Saidova',
          evaluatorRole: UserRole.methodist,
          score: 84,
          status: EvaluationStatus.finalized,
        ),
        LessonEvaluation(
          id: 'e3',
          date: _day(-42),
          groupCode: 'PE-11',
          lessonNumber: 2,
          evaluatorName: 'Dilnoza Rahimova',
          evaluatorRole: UserRole.methodist,
          score: 82,
          status: EvaluationStatus.finalized,
        ),
        LessonEvaluation(
          id: 'e4',
          date: _day(-70),
          groupCode: 'AV-03',
          lessonNumber: 1,
          evaluatorName: 'Dilnoza Rahimova',
          evaluatorRole: UserRole.methodist,
          score: 81,
          status: EvaluationStatus.finalized,
        ),
      ];
    }
    final groups = _groups(t);
    if (groups.isEmpty) return const [];
    final base = (t.kpi?.score ?? 78).round();
    final seed = _seed(id);
    return [
      for (var i = 0; i < 3; i++)
        LessonEvaluation(
          id: 'e_${id}_$i',
          date: _day(-(5 + i * 24 + seed % 6)),
          groupCode: groups[i % groups.length].code,
          lessonNumber: 2 + (seed + i * 3) % 9,
          evaluatorName: i.isEven ? 'Nilufar Saidova' : 'Dilnoza Rahimova',
          evaluatorRole: UserRole.methodist,
          score: base - i + (seed % 3),
          status: id == 'u_rustam' && i == 0
              ? EvaluationStatus.appealed
              : EvaluationStatus.finalized,
        ),
    ];
  }

  // ---------------------------------------------------------- rivojlanish

  DevelopmentPlan? developmentPlan(String id) {
    if (planOverrides[id] case final plan?) return plan;
    final t = byId(id);
    if (t == null) return null;
    final quarter = (_now.month - 1) ~/ 3 + 1;
    final mentor = t.mentorId == null ? null : byId(t.mentorId!)?.fullName;
    if (id == 'u_madina') {
      return DevelopmentPlan(
        year: _now.year,
        quarter: quarter,
        mentorName: mentor,
        mentorNote:
            'Dars vaqtini rejalashga e\'tibor bering. Amaliy qismga kamida '
            '50 daqiqa qoldiring.',
        nextMeeting: _day(6),
        goals: [
          DevelopmentGoal(
            id: 'g1',
            title: 'Mentorlik qilish',
            evidence: '1 mentorlik hisoboti',
            dueDate: _day(-13),
            status: GoalStatus.approved,
          ),
          DevelopmentGoal(
            id: 'g2',
            title: "Ochiq dars o'tish",
            evidence: 'Kuzatuv, 86 ball',
            dueDate: _day(-2),
            status: GoalStatus.approved,
          ),
          DevelopmentGoal(
            id: 'g3',
            title: 'Vaqtni rejalash treningi',
            evidence: 'Sertifikat',
            dueDate: _day(5),
            status: GoalStatus.inProgress,
          ),
          DevelopmentGoal(
            id: 'g4',
            title: "2 ta trening o'tish",
            evidence: 'Trening rejasi va fikrlar',
            dueDate: _day(28),
            status: GoalStatus.notStarted,
          ),
        ],
      );
    }
    if (t.status == TeacherStatus.onboarding) {
      return DevelopmentPlan(
        year: _now.year,
        quarter: quarter,
        mentorName: mentor,
        goals: [
          DevelopmentGoal(
            id: 'g_${id}_1',
            title: 'Onbording dasturini tugatish',
            evidence: 'Yakuniy tasdiq',
            dueDate: _levelSince(t)
                .add(const Duration(days: AddCandidate.programDays)),
            status: GoalStatus.inProgress,
          ),
        ],
      );
    }
    final seed = _seed(id);
    return DevelopmentPlan(
      year: _now.year,
      quarter: quarter,
      mentorName: mentor,
      mentorNote: mentor == null
          ? null
          : "Guruh bilan muloqotda savol-javob qismini ko'paytiring.",
      nextMeeting: mentor == null ? null : _day(4 + seed % 10),
      goals: [
        DevelopmentGoal(
          id: 'g_${id}_1',
          title: "Ochiq dars o'tish",
          evidence: 'Kuzatuv natijasi',
          dueDate: _day(-10 - seed % 20),
          status: GoalStatus.approved,
        ),
        DevelopmentGoal(
          id: 'g_${id}_2',
          title: 'Metodika treningi',
          evidence: 'Sertifikat',
          dueDate: _day(7 + seed % 14),
          status: GoalStatus.inProgress,
        ),
        DevelopmentGoal(
          id: 'g_${id}_3',
          title: 'Yangi dars materiali tayyorlash',
          evidence: 'Metodist tasdig\'i',
          dueDate: _day(30 + seed % 20),
          status: GoalStatus.notStarted,
        ),
      ],
    );
  }

  // --------------------------------------------------------- daraja tarixi

  List<LevelMilestone> levelHistory(String id) {
    final t = byId(id);
    if (t == null) return const [];
    if (id == 'u_madina') {
      return _withPromotions(id, [
        LevelMilestone(
          level: TeacherLevel.candidate,
          from: DateTime(2025, 11, 17),
          to: DateTime(2025, 11, 30),
          note: 'Onbording 13 kunda yakunlangan',
        ),
        LevelMilestone(
          level: TeacherLevel.assistant,
          from: DateTime(2025, 12),
          to: DateTime(2026, 2),
        ),
        LevelMilestone(
          level: TeacherLevel.teacher,
          from: DateTime(2026, 2),
          to: DateTime(2026, 5, 14),
        ),
        LevelMilestone(
          level: TeacherLevel.teacher,
          from: DateTime(2026, 5, 14),
        ),
      ]);
    }
    // Har bir oldingi daraja ~3 oy davom etgan.
    final since = _levelSince(t);
    return [
      for (final level in TeacherLevel.values)
        if (level.rank <= t.level.rank)
          () {
            final back = t.level.rank - level.rank;
            final from = level == t.level
                ? since
                : DateTime(since.year, since.month - back * 3, since.day);
            return LevelMilestone(
              level: level,
              from: from,
              to: level == t.level
                  ? null
                  : DateTime(
                      since.year,
                      since.month - (back - 1) * 3,
                      since.day,
                    ),
              note: level == TeacherLevel.candidate && level != t.level
                  ? 'Onbording ${12 + _seed(id) % 3} kunda yakunlangan'
                  : null,
            );
          }(),
    ];
  }

  // ------------------------------------------------------------- faoliyat

  List<ActivityRecord> activity(String id) {
    final t = byId(id);
    if (t == null) return const [];
    DateTime at(int days, int h, int m) =>
        _day(days).add(Duration(hours: h, minutes: m));
    final base = id == 'u_madina'
        ? [
            ActivityRecord(
              id: 'm1',
              at: at(0, 10, 32),
              title: 'SIP-24 darsini yakunladi',
              details: 'Hisobot kutilmoqda, muddat bugun 23:00',
            ),
            ActivityRecord(
              id: 'm2',
              at: at(-2, 16, 10),
              title: "Master darajasiga ariza topshirdi",
              details: '7 ta dalil biriktirilgan',
            ),
            ActivityRecord(
              id: 'm3',
              at: at(-2, 14, 0),
              title: 'PE-11 darsi baholandi',
              details: 'Nilufar Saidova, 86 ball',
            ),
            ActivityRecord(
              id: 'm4',
              at: at(-5, 18, 20),
              title: 'Vazifani topshirdi',
              details: '2-modul test savollari, tasdiqlangan',
            ),
            ActivityRecord(
              id: 'm5',
              at: at(-9, 9, 15),
              title: 'AV-03 guruhiga biriktirildi',
              details: 'Sardor Umarov, sabab: ustoz almashdi',
            ),
            ActivityRecord(
              id: 'm6',
              at: at(-22, 12, 0),
              title: 'Noyabr KPI yakunlandi',
              details: '85,9 ball',
            ),
            ActivityRecord(
              id: 'm7',
              at: at(-48, 11, 30),
              title: 'Oktabr KPI yakunlandi',
              details: '83,1 ball',
            ),
          ]
        : [
            if (t.status == TeacherStatus.onboarding)
              ActivityRecord(
                id: 'a_${id}_0',
                at: (_joinedAt[id] ?? _day(-3)).add(const Duration(hours: 10)),
                title: 'Onbording boshlandi',
                details: 'Sardor Umarov, 14 kunlik dastur',
              )
            else ...[
              ActivityRecord(
                id: 'a_${id}_1',
                at: at(-1, 15, 40),
                title: 'Dars hisobotini topshirdi',
                details: _groups(t).firstOrNull?.code,
              ),
              ActivityRecord(
                id: 'a_${id}_2',
                at: at(-6, 11, 5),
                title: 'Vazifani topshirdi',
                details: 'Haftalik bilim testi',
              ),
              if (t.kpi?.score != null)
                ActivityRecord(
                  id: 'a_${id}_3',
                  at: at(-22, 12, 0),
                  title: 'Oylik KPI yakunlandi',
                  details: '${_comma(t.kpi!.score!)} ball',
                ),
            ],
          ];
    return [...base, ...?_extraActivity[id]];
  }

  static String _comma(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}
