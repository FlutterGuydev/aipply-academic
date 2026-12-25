import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Gamifikatsiya, o'quvchi baholari, madaniyat va networking (demo).
/// Darslar va xonalar mavjud repository'lardan olinadi — bu yerda faqat
/// shu bo'limning o'z holati.
final class DemoEngagement {
  DemoEngagement(this._store);

  final DemoStore _store;

  DateTime get _now => _store.now;

  // ----------------------------------------------------------------- tanga
  CoinRules rules = const CoinRules();

  final _winners = <DateTime, TeacherOfMonth>{};

  CoinRules saveRules(CoinRules r, AppUser by) {
    rules = r;
    _store.audit.record(
      by,
      AuditArea.settings,
      "Tanga qoidalarini o'zgartirdi",
      'Gamifikatsiya',
      details:
          'Hisobot ${r.reportFast}/${r.reportOnTime}, vazifa '
          '${r.taskEarly}/${r.taskOnTime}, tayyorgarlik ${r.preparationDone}',
    );
    return r;
  }

  /// Dedlayni [from, to) oralig'ida bo'lgan, topshirilgan vazifalar.
  List<TaskSubmissionRecord> taskSubmissions(DateTime from, DateTime to) => [
    for (final t in _store.tasks)
      if (!t.deadline.isBefore(from) &&
          t.deadline.isBefore(to) &&
          (t.status == TaskStatus.inReview || t.status == TaskStatus.approved))
        if (_submittedAt(t.id) case final at?)
          TaskSubmissionRecord(
            taskId: t.id,
            teacherId: t.assigneeId,
            title: t.title,
            submittedAt: at,
            deadline: t.deadline,
          ),
  ];

  DateTime? _submittedAt(String taskId) => _store.taskBook
      .detail(taskId)
      ?.history
      .where((e) => e.kind == TaskEventKind.submitted)
      .map((e) => e.at)
      .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

  TeacherOfMonth? winner(DateTime month) => _winners[month];

  TeacherOfMonth? get latestWinner {
    final keys = _winners.keys.toList()..sort();
    return keys.isEmpty ? null : _winners[keys.last];
  }

  TeacherOfMonth confirm(TeacherOfMonth w, AppUser by) {
    _winners[w.month] = w;
    _store.audit.record(
      by,
      AuditArea.kpi,
      'Oy ustozini tasdiqladi',
      w.teacherName,
      details: '${w.month.month}-oy, ${w.coins} tanga. ${w.reward}',
    );
    return w;
  }

  // -------------------------------------------------------- o'quvchi bahosi
  late final List<StudentRating> ratings = _seedRatings();
  var _ratingSeq = 0;

  static const _comments = [
    'Tushuntirishi juda aniq',
    'Amaliy misollar ko\'p, yoqdi',
    'Uy vazifasini batafsil tekshiradi',
    'Ba\'zan tez gapiradi',
    'Savollarga sabr bilan javob beradi',
    'Darsdan keyin ham yordam berdi',
  ];

  /// Madina — yuqori, Rustam — past (ogohlantirish chiqadi), qolganlar orasida.
  List<StudentRating> _seedRatings() {
    final month = DateTime(_now.year, _now.month);
    final prev = DateTime(_now.year, _now.month - 1);
    final out = <StudentRating>[];
    for (final t in _store.teachers.teachers) {
      if (t.status != TeacherStatus.active) continue;
      final seed = t.id.codeUnits.fold(7, (a, b) => (a * 31 + b) % 997);
      final groups =
          _store.teachers.profile(t.id)?.groups.map((g) => g.code).toList() ??
          const <String>[];
      final group = groups.isEmpty ? 'Guruh' : groups.first;
      // Ballar to'plami: o'rtacha shu qiymat atrofida.
      final pattern = switch (t.id) {
        'u_madina' => const [5, 5, 4, 5, 5, 5, 4, 5],
        'u_rustam' => const [3, 4, 3, 4, 3, 5, 3, 4],
        _ => [
          for (var i = 0; i < 8; i++)
            (seed + i * 7) % 5 == 0 ? 4 : 5 - (i % 3 == 2 ? 1 : 0),
        ],
      };
      for (final (m, scores) in [
        (prev, pattern),
        (month, pattern.sublist(0, 5 + seed % 3)),
      ]) {
        for (final (i, s) in scores.indexed) {
          out.add(
            StudentRating(
              id: 'sr_${t.id}_${m.month}_$i',
              teacherId: t.id,
              groupCode: groups.length > 1 && i.isOdd ? groups[1] : group,
              month: m,
              score: s,
              comment: i == 0
                  ? (s <= 3 ? _comments[3] : _comments[(seed + m.month) % 6])
                  : null,
              createdAt: m.add(Duration(days: 3 + i, hours: 10)),
            ),
          );
        }
      }
    }
    return out;
  }

  List<StudentRating> addRatings(List<StudentRating> list, AppUser by) {
    final saved = [
      for (final r in list)
        StudentRating(
          id: 'sr_new_${_ratingSeq++}',
          teacherId: r.teacherId,
          groupCode: r.groupCode,
          month: r.month,
          score: r.score,
          comment: r.comment,
          createdAt: r.createdAt,
        ),
    ];
    ratings.addAll(saved);
    final name = _store.teachers.byId(list.first.teacherId)?.fullName ?? '';
    _store.audit.record(
      by,
      AuditArea.quality,
      "O'quvchi baholarini kiritdi",
      name,
      details: '${list.first.groupCode}, ${list.length} ta baho',
    );
    return saved;
  }

  // ------------------------------------------------------------- madaniyat
  late final Map<CultureKind, CultureDoc> docs = {
    CultureKind.coreValues: CultureDoc(
      kind: CultureKind.coreValues,
      version: 1,
      publishedAt: DateTime(_now.year, _now.month, 1, 10),
      publishedBy: _store.shahnoza.fullName,
      items: const [
        CultureItem(
          title: "O'quvchi natijasi birinchi",
          body:
              "Har bir qarorni o'quvchi nimani o'rganadi degan savol bilan "
              'tekshiramiz.',
        ),
        CultureItem(
          title: "Doimiy o'sish",
          body:
              "Har etapda yangi bilim: KS, AI, andragogika. Haftalik test — "
              "o'zimizni tekshirish usuli.",
        ),
        CultureItem(
          title: "Ochiqlik va halollik",
          body:
              "Muammoni yashirmaymiz: kechiksak — oldindan aytamiz, xato "
              'qilsak — tuzatamiz.',
        ),
        CultureItem(
          title: "Jamoa bo'lib ishlash",
          body:
              "Assistent, o'qituvchi, master va diktator bir-biriga yordam "
              "beradi: zamena, trening, material tekshiruvi.",
        ),
        CultureItem(
          title: "AI bilan oldinda",
          body:
              "Sun'iy intellektni darsda ham, ishda ham birinchi bo'lib "
              "qo'llaymiz va o'quvchiga o'rgatamiz.",
        ),
      ],
    ),
    CultureKind.ethics: CultureDoc(
      kind: CultureKind.ethics,
      version: 1,
      publishedAt: DateTime(_now.year, _now.month, 1, 10),
      publishedBy: _store.shahnoza.fullName,
      items: const [
        CultureItem(
          title: 'Vaqtga rioya',
          body:
              "Darsga kamida 10 daqiqa oldin kelamiz, darsni o'z vaqtida "
              'tugatamiz.',
        ),
        CultureItem(
          title: 'Hurmat',
          body:
              "O'quvchi va hamkasbga ovozni ko'tarmaymiz, kamsitmaymiz, "
              'shaxsiy hayotiga aralashmaymiz.',
        ),
        CultureItem(
          title: "Kiyinish va ko'rinish",
          body: 'Ish joyida ozoda va ishchan kiyinamiz.',
        ),
        CultureItem(
          title: 'Telefon va chalg\'ish',
          body:
              "Dars paytida shaxsiy telefon ishlatilmaydi (faqat dars "
              'uchun).',
        ),
        CultureItem(
          title: 'Maxfiylik',
          body:
              "O'quvchi ma'lumotlari, baholar va ichki hujjatlar "
              'tashqariga chiqarilmaydi.',
        ),
        CultureItem(
          title: 'Muloqot kanali',
          body:
              "Ish masalalari Telegram guruhlarida, ish vaqtida "
              'yoziladi.',
        ),
      ],
    ),
  };

  /// Madina qadriyatlarni tasdiqlagan, odob-axloqni hali yo'q.
  late final Map<CultureKind, Map<String, int>> acks = {
    CultureKind.coreValues: {
      for (final t in _store.teachers.teachers)
        if (t.status == TeacherStatus.active) t.id: 1,
    },
    CultureKind.ethics: {
      for (final t in _store.teachers.teachers.take(12))
        if (t.status == TeacherStatus.active && t.id != _store.madina.id)
          t.id: 1,
    },
  };

  CultureDoc publish(CultureKind kind, List<CultureItem> items, AppUser by) {
    final doc = CultureDoc(
      kind: kind,
      version: docs[kind]!.version + 1,
      items: List.unmodifiable(items),
      publishedAt: _now,
      publishedBy: by.fullName,
    );
    docs[kind] = doc;
    _store.audit.record(
      by,
      AuditArea.announcements,
      'Yangi versiyani chiqardi',
      kind == CultureKind.coreValues ? 'Aipply qadriyatlari' : 'Odob-axloq',
      details: '${doc.version}-versiya, ${items.length} band',
    );
    return doc;
  }

  void acknowledge(CultureKind kind, int version, AppUser by) =>
      (acks[kind] ??= {})[by.id] = version;

  // ------------------------------------------------------------ networking
  late final Map<String, StaffProfile> _staff = {
    for (final p in _seedStaff()) p.id: p,
  };

  List<StaffProfile> get staff => _staff.values.toList();

  String _branchNames(List<String> ids) => [
    for (final b in _store.branches)
      if (ids.contains(b.id)) b.name,
  ].join(', ');

  static String _telegram(String first, String last) {
    String latin(String s) => s.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
    var handle =
        '${latin(first)}_${latin(last).isEmpty ? 'a' : latin(last)[0]}';
    if (handle.length < 6) handle = '${handle}_ai';
    return '@$handle';
  }

  List<StaffProfile> _seedStaff() {
    final staff = _store.usersByPhone.values.where((u) => u.role.isStaff);
    return [
      for (final u in staff)
        StaffProfile(
          id: u.id,
          name: u.fullName,
          initials: '${u.firstName[0]}${u.lastName[0]}',
          position: switch (u.role) {
            UserRole.manager => "O'quv ishlari menejeri",
            UserRole.academicLead => 'Akademik rahbar',
            UserRole.methodist => 'Metodist',
            _ => 'Administrator',
          },
          duties: switch (u.role) {
            UserRole.manager =>
              "Dars jadvali, o'rinbosarlar, vazifalar va hisobotlar nazorati",
            UserRole.academicLead =>
              "Etaplar, imtihonlar, daraja oshirish va o'quv dasturlari "
                  "bo'yicha yakuniy qaror",
            UserRole.methodist =>
              "Dars kuzatuvi, metodika va andragogika, materiallar sifati",
            _ => 'Tizim sozlamalari',
          },
          branchNames: _branchNames(u.branchIds).split(', '),
          isTeacher: false,
          telegram: _telegram(u.firstName, u.lastName),
        ),
      for (final t in _store.teachers.teachers)
        if (t.status == TeacherStatus.active ||
            t.status == TeacherStatus.onboarding)
          StaffProfile(
            id: t.id,
            name: t.fullName,
            initials: t.initials,
            position: [
              t.level.title,
              if (t.directions.isNotEmpty) t.directions.first,
            ].join(' · '),
            duties: switch (t.level) {
              TeacherLevel.candidate =>
                "Kunlik video, darsga kirish, metodika va test (14 kun)",
              TeacherLevel.assistant =>
                "Qo'shimcha darslar, zamena, darsda yordam, AI kursi",
              TeacherLevel.teacher =>
                "6 guruh, haftasiga 3 material va 3 video darslik",
              TeacherLevel.master =>
                "6 guruh, haftalik trening, materiallarni tekshirish",
              _ => "6 guruh, ustozlararo AI treningi",
            },
            branchNames: [
              _branchNames([t.branchId]),
            ],
            isTeacher: true,
            telegram: _telegram(t.firstName, t.lastName),
          ),
    ];
  }

  Result<StaffProfile> updateStaff(
    String id, {
    required String position,
    required String duties,
    required String? telegram,
    required AppUser by,
  }) {
    final old = _staff[id];
    if (old == null) return const Result.err(NotFoundFailure());
    final next = old.copyWith(
      position: position,
      duties: duties,
      telegram: telegram,
    );
    _staff[id] = next;
    _store.audit.record(
      by,
      AuditArea.teachers,
      'Networking kartasini tahrirladi',
      old.name,
      details: position,
    );
    return Result.ok(next);
  }
}
