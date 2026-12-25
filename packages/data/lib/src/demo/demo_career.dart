import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Etap dasturlari (demo): kim qaysi etapda, nima bajarilgan, testlar.
/// Etap va boshlanish kuni mavjud ma'lumotdan olinadi — ustozlar ro'yxati,
/// daraja tarixi va onbording. Kandidat tasdiqlansa (Faol + Assistent),
/// assistent dasturi shu kundan o'zi boshlanadi.
final class DemoCareer {
  DemoCareer(this._store);

  final DemoStore _store;

  DateTime get _now => _store.now;

  final _completions = <String, Map<String, int>>{};
  final _tests = <String, List<StageTestResult>>{};
  final _observations = <String, Map<String, LessonObservation>>{};
  final _seeded = <String>{};

  // ------------------------------------------------------------ etapdagi o'rin

  List<CareerEnrollment> enrollments() => [
    for (final t in _store.teachers.teachers)
      if (t.status == TeacherStatus.active ||
          t.status == TeacherStatus.onboarding)
        _enrollmentOf(t),
  ];

  CareerEnrollment? enrollment(String id) {
    final t = _store.teachers.byId(id);
    return t == null ? null : _enrollmentOf(t);
  }

  CareerEnrollment _enrollmentOf(TeacherSummary t) {
    final level = t.level;
    final start = level == TeacherLevel.candidate
        ? _store.onboarding.candidate(t.id)?.startDate ??
              _store.teachers.joinedAt(t.id) ??
              _now.dateOnly
        : _store.teachers.profile(t.id)?.levelSince ?? _now.dateOnly;
    return CareerEnrollment(
      teacherId: t.id,
      fullName: t.fullName,
      level: level,
      status: t.status,
      branchId: t.branchId,
      stageStart: start,
      groupCount: t.groupCount ?? 0,
    );
  }

  // --------------------------------------------------------------- bajarilgan

  CareerProgress? progress(String id) {
    final e = enrollment(id);
    if (e == null) return null;
    _seed(e);
    final level = e.level;
    return CareerProgress(
      teacherId: id,
      completions: Map.unmodifiable(_completions[id] ?? const {}),
      tests: List.unmodifiable(_tests[id] ?? const []),
      ksBase: level == TeacherLevel.candidate ? 0 : StageCatalog.ksParts,
      aiBase: _aiBase(e),
      lessonPlan: level == TeacherLevel.candidate ? _lessonPlan(e) : const {},
      observations: Map.unmodifiable(_observations[id] ?? const {}),
    );
  }

  Result<CareerProgress> observe(
    String id,
    String itemId,
    LessonObservation o,
    AppUser by,
  ) {
    final e = enrollment(id);
    if (e == null) return const Result.err(NotFoundFailure());
    _seed(e);
    _observations.putIfAbsent(id, () => {})[itemId] = o;
    final map = _completions.putIfAbsent(id, () => {});
    map[itemId] = (map[itemId] ?? 0) + 1;
    _store.audit.record(
      by,
      AuditArea.onboarding,
      'Darsga kirdi',
      e.fullName,
      details:
          '$itemId: ${o.covered.length}/'
          '${StageCatalog.observationChecklist.length}',
    );
    return Result.ok(progress(id)!);
  }

  Result<CareerProgress> complete(String id, String itemId, AppUser by) {
    final e = enrollment(id);
    if (e == null) return const Result.err(NotFoundFailure());
    _seed(e);
    final map = _completions.putIfAbsent(id, () => {});
    map[itemId] = (map[itemId] ?? 0) + 1;
    _store.audit.record(
      by,
      e.level == TeacherLevel.candidate
          ? AuditArea.onboarding
          : AuditArea.growth,
      'Reja bandini bajardi',
      e.fullName,
      details: itemId,
    );
    return Result.ok(progress(id)!);
  }

  // --------------------------------------------------------------------- test

  StageTest? test(String id, String periodKey) {
    final e = enrollment(id);
    if (e == null) return null;
    _seed(e);
    final picked = _pick(_bankOf(e.level), periodKey);
    final n = periodKey.split('.').last.substring(1);
    return StageTest(
      periodKey: periodKey,
      level: e.level,
      title: switch (_candidateDayOf(periodKey)) {
        final d? => '$n-kun: ${d.testTitle}',
        null => '$n-hafta testi',
      },
      questions: [
        for (final (i, q) in picked)
          TestQuestion(id: 'q$i', text: q.text, options: q.options),
      ],
      results: [
        for (final r in _tests[id] ?? const <StageTestResult>[])
          if (r.periodKey == periodKey) r,
      ],
    );
  }

  /// Testlar uchun: savol id → to'g'ri variant.
  Map<String, int> answerKey(String id, String periodKey) {
    final e = enrollment(id);
    if (e == null) return const {};
    return {
      for (final (i, q) in _pick(_bankOf(e.level), periodKey)) 'q$i': q.correct,
    };
  }

  Result<StageTestResult> submitTest(
    String id,
    String periodKey,
    Map<String, int> answers,
    AppUser by,
  ) {
    final t = test(id, periodKey);
    final e = enrollment(id);
    if (t == null || e == null) return const Result.err(NotFoundFailure());
    if (t.passed) {
      return const Result.err(RuleFailure(CareerRule.testAlreadyPassed));
    }
    if (t.attemptsLeft == 0) {
      return const Result.err(RuleFailure(CareerRule.noAttemptsLeft));
    }
    final picked = _pick(_bankOf(e.level), periodKey);
    final correct = picked
        .where((p) => answers['q${p.$1}'] == p.$2.correct)
        .length;
    final r = StageTestResult(
      periodKey: periodKey,
      correct: correct,
      total: picked.length,
      takenAt: _now,
      attempt: t.attemptsUsed + 1,
    );
    _tests.putIfAbsent(id, () => []).add(r);
    _store.audit.record(
      by,
      e.level == TeacherLevel.candidate
          ? AuditArea.onboarding
          : AuditArea.growth,
      r.passed ? 'Testdan o\'tdi' : 'Testdan o\'tmadi',
      e.fullName,
      details: '${t.title}: ${r.score}%',
    );
    return Result.ok(r);
  }

  static CandidateDay? _candidateDayOf(String periodKey) {
    if (!periodKey.startsWith('candidate.d')) return null;
    final d = int.tryParse(periodKey.substring('candidate.d'.length));
    if (d == null || d < 1 || d > StageCatalog.candidateDays.length) {
      return null;
    }
    return StageCatalog.candidateDays[d - 1];
  }

  static int _countOf(String periodKey) =>
      _candidateDayOf(periodKey)?.questionCount ?? 5;

  /// Davr savollari (bir davr — doim bir xil savollar): kandidatda kun
  /// rejasidagi son (10/20/30), qolganlarda 5 ta. Variantlar tartibi davrga
  /// qarab aralashadi.
  static List<(int, _Q)> _pick(List<_Q> bank, String periodKey) {
    final seed = periodKey.codeUnits.fold(3, (a, b) => (a * 17 + b) % 997);
    final want = _countOf(periodKey);
    final count = bank.length < want ? bank.length : want;
    return [
      for (var i = 0; i < count; i++)
        (
          (seed + i) % bank.length,
          bank[(seed + i) % bank.length].rotated(seed + i),
        ),
    ];
  }

  // ---------------------------------------------------------- demo to'ldirish

  int _hash(String id) => id.codeUnits.fold(11, (a, b) => (a * 29 + b) % 7919);

  int _aiBase(CareerEnrollment e) {
    final week = ProgramEngine.dayIndexOf(e.stageStart, _now) ~/ 7;
    return switch (e.level) {
      TeacherLevel.candidate => 0,
      TeacherLevel.assistant => (week * 2).clamp(0, StageCatalog.aiParts - 2),
      _ when e.teacherId == 'u_madina' => StageCatalog.aiParts,
      // Har uchinchi o'qituvchi AI videolarini hali tugatmagan.
      TeacherLevel.teacher when _hash(e.teacherId) % 3 == 0 =>
        StageCatalog.aiParts - 4,
      _ => StageCatalog.aiParts,
    };
  }

  /// Kandidatning 14 kunlik darsga kirish rejasi (dizayn maketi). Maketdagi
  /// KS guruhlari va diktator demo'da yo'q — shu ustozning (yoki eng yaqin
  /// etapdagi ustozning) mavjud guruhi olingan: KS-03 → PE-16 (Jasur),
  /// KS-05 → PE-11 (Madina), KS-07 → AIF-08, PE-11 (3-kun) → AIF-05
  /// (Nilufar), Qudrat (Diktator) · SIP-21 → Dilnoza (Master) · SIP-22.
  static const _plan = [
    ('u_jasur', 'PE-16', '205-xona', 14 * 60, 120),
    ('u_madina', 'PE-11', '204-xona', 14 * 60, 120),
    ('u_nilufar_t', 'AIF-05', '202-xona', 9 * 60, 120),
    ('u_jasur', 'PE-16', '205-xona', 14 * 60, 120),
    ('u_dilnoza', 'SIP-22', '201-xona', 11 * 60, 120),
    ('u_madina', 'PE-11', '204-xona', 14 * 60, 120),
    ('u_nilufar_t', 'AIF-08', '203-xona', 14 * 60, 120),
    ('u_jasur', 'PE-16', '205-xona', 14 * 60, 120),
    ('u_madina', 'PE-11', '204-xona', 14 * 60, 120),
    ('u_dilnoza', 'SIP-22', '201-xona', 11 * 60, 120),
    ('u_nilufar_t', 'AIF-08', '203-xona', 14 * 60, 120),
    ('u_madina', 'PE-11', '204-xona', 14 * 60, 120),
    // 13-kun: kandidat PE-16 da 15 daqiqalik mini-dars beradi, Nilufar
    // Saidova (Master) baholaydi.
    ('u_nilufar_t', 'PE-16', '205-xona', 14 * 60, 15),
    ('u_dilnoza', 'SIP-22', '201-xona', 11 * 60, 120),
  ];

  Map<int, LessonHint> _lessonPlan(CareerEnrollment e) {
    final start = e.stageStart.dateOnly;
    return {
      for (final (i, (host, group, room, minute, length)) in _plan.indexed)
        if (_store.teachers.byId(host) case final t?)
          i + 1: () {
            final at = start.add(Duration(days: i, minutes: minute));
            return LessonHint(
              teacherName: t.fullName,
              teacherLevel: t.level,
              groupCode: group,
              room: room,
              startsAt: at,
              endsAt: at.add(Duration(minutes: length)),
              miniLesson: StageCatalog.candidateDays[i].miniLesson,
            );
          }(),
    };
  }

  static const _notes = [
    "O'quvchilarga savolni ismini aytib berish",
    'Amaliyotni 3 qadamga bo\'lib tushuntirish',
    'Dars boshida o\'tgan mavzuni 2 daqiqada takrorlash',
    'Xulosani o\'quvchilarning o\'ziga aytdirish',
  ];

  void _seed(CareerEnrollment e) {
    final id = e.teacherId;
    if (!_seeded.add(id)) return;
    final map = _completions.putIfAbsent(id, () => {});
    final tests = _tests.putIfAbsent(id, () => []);
    final day = ProgramEngine.dayIndexOf(e.stageStart, _now);

    if (e.level == TeacherLevel.candidate) {
      // Bekzod — 5-kun metodikasi qolgan; Sevara — KS videolarida orqada;
      // Zarina — oxirgi kun, KS 100% emas.
      final skip = switch (id) {
        'u_bekzod' => {'candidate.d5.method'},
        'u_sevara' => {'candidate.d9.video', 'candidate.d10.video'},
        'u_zarina' => {'candidate.d13.video'},
        _ => <String>{},
      };
      if (!{'u_bekzod', 'u_sevara', 'u_zarina'}.contains(id)) return;
      final today = day.clamp(1, StageCatalog.candidateDays.length);
      final seen = _observations.putIfAbsent(id, () => {});
      void attend(int d) {
        final item = '${ProgramEngine.dayKey(d)}.lesson';
        map[item] = 1;
        seen[item] = LessonObservation(
          checkedIn: true,
          covered: {
            for (var i = 0; i < StageCatalog.observationChecklist.length; i++)
              if ((i + d) % 6 != 0) i,
          },
          note: _notes[(d + _hash(id)) % _notes.length],
        );
      }

      for (var d = 1; d < today; d++) {
        final key = ProgramEngine.dayKey(d);
        for (final part in const ['video', 'method']) {
          if (!skip.contains('$key.$part')) map['$key.$part'] = 1;
        }
        attend(d);
        final total = StageCatalog.candidateDays[d - 1].questionCount;
        // 3-kun testi birinchi urinishda o'tilmagan.
        if (d == 3) tests.add(_result(key, total ~/ 2, total, d, 1));
        tests.add(
          _result(key, total * (8 + d % 2) ~/ 10, total, d, d == 3 ? 2 : 1),
        );
      }
      if (id == 'u_zarina') attend(today);
      return;
    }

    final spec = StageCatalog.of(e.level);
    final week = (day - 1) ~/ 7 + 1;
    final current = spec.totalWeeks == 0
        ? week
        : week.clamp(1, spec.totalWeeks);
    final h = _hash(id);
    // O'tgan hafta: hammasi bajarilgan, har uchinchisida bitta band kam.
    if (current > 1) {
      final key = ProgramEngine.weekKey(e.level, current - 1);
      var first = true;
      for (final d in spec.weekly) {
        if (d.kind == AgendaKind.test) continue;
        final short = first && !d.completedElsewhere && h % 3 == 0;
        if (!d.completedElsewhere) first = false;
        map['$key.${d.id}'] = d.perWeek! - (short ? 1 : 0);
      }
      tests.add(
        StageTestResult(
          periodKey: key,
          correct: 4,
          total: 5,
          takenAt: _now.dateOnly.subtract(Duration(days: 3 + h % 3)),
          attempt: 1,
        ),
      );
    }
    // Joriy hafta: qisman. Madina — 2 ta material, 1 ta video, kurs hali yo'q.
    final key = ProgramEngine.weekKey(e.level, current);
    if (id == 'u_madina') {
      map['$key.material'] = 2;
      map['$key.video'] = 1;
      return;
    }
    for (final (i, d) in spec.weekly.indexed) {
      if (d.kind == AgendaKind.test) continue;
      final n = (h + i) % (d.perWeek! + 1);
      if (n > 0) map['$key.${d.id}'] = n;
    }
  }

  StageTestResult _result(
    String key,
    int correct,
    int total,
    int day,
    int attempt,
  ) => StageTestResult(
    periodKey: key,
    correct: correct,
    total: total,
    takenAt: _now.dateOnly
        .subtract(Duration(days: 14 - day))
        .add(Duration(hours: 17, minutes: attempt * 10)),
    attempt: attempt,
  );

  // ------------------------------------------------------------ savollar banki

  static List<_Q> _bankOf(TeacherLevel l) => switch (l) {
    TeacherLevel.candidate => _candidateBank,
    TeacherLevel.assistant => _assistantBank,
    TeacherLevel.teacher => _teacherBank,
    TeacherLevel.master => _masterBank,
    TeacherLevel.dictator || TeacherLevel.dictatorPro => _aiBank,
  };

  static const _candidateBank = [
    _Q('Faylni nusxalash uchun qaysi tugmalar ishlatiladi?', [
      'Ctrl + C',
      'Ctrl + X',
      'Ctrl + Z',
      'Ctrl + P',
    ], 0),
    _Q("Google Drive'da fayl kimga ko'rinishini qayerdan belgilaysiz?", [
      'Ulashish (Share) tugmasi',
      'Yuklab olish',
      'Nomini o\'zgartirish',
      'Savatcha',
    ], 0),
    _Q("Excel'da yig'indini hisoblaydigan funksiya qaysi?", [
      'SUM',
      'COUNT',
      'IF',
      'LEN',
    ], 0),
    _Q("Word'da sarlavha uslubi nima uchun kerak?", [
      'Mundarija avtomatik tuziladi',
      'Matn rangini o\'zgartiradi',
      'Faylni siqadi',
      'Imloni tekshiradi',
    ], 0),
    _Q('Andragogikaning asosiy tamoyili qaysi?', [
      'Kattalar o\'z tajribasiga tayanib o\'rganadi',
      'Faqat yodlash',
      'O\'qituvchi doim gapiradi',
      'Baho asosiy maqsad',
    ], 0),
    _Q('Kattalar qachon yaxshi o\'rganadi?', [
      'Bilim hayotiy muammoni hal qilsa',
      'Faqat nazariya berilsa',
      'Uyga ko\'p vazifa berilsa',
      'Savol berish taqiqlansa',
    ], 0),
    _Q('Dars rejasi nimadan boshlanadi?', [
      'Dars maqsadi va kutilgan natijadan',
      'Uy vazifasidan',
      'Davomatdan',
      'Imtihondan',
    ], 0),
    _Q("Gmail'da xatni keyinroq yuborish funksiyasi qaysi?", [
      'Yuborishni rejalashtirish',
      'Arxivlash',
      'Spam',
      'Qoralama',
    ], 0),
    _Q('Brauzerda yangi tab ochish tugmalari?', [
      'Ctrl + T',
      'Ctrl + N',
      'Ctrl + W',
      'Ctrl + H',
    ], 0),
    _Q('Qayta aloqa (feedback) qanday berilgani yaxshi?', [
      'Aniq, o\'z vaqtida va yechim bilan',
      'Faqat xatoni aytib',
      'Hamma oldida tanqid bilan',
      'Oy oxirida bir marta',
    ], 0),
    _Q("PowerPoint'da bitta slaydga qancha asosiy fikr sig'ishi kerak?", [
      'Bitta asosiy fikr',
      'Iloji boricha ko\'p',
      'Kamida beshta',
      'Faqat matn',
    ], 0),
    _Q('Canva nimaga mo\'ljallangan?', [
      'Grafik dizayn va vizual materiallar',
      'Buxgalteriya',
      'Dasturlash',
      'Ma\'lumotlar bazasi',
    ], 0),
    _Q('Qoloq o\'quvchiga birinchi navbatda nima qilinadi?', [
      'Qaysi joyda qolib ketganini aniqlash',
      'Guruhdan chiqarish',
      'Baho tushirish',
      'E\'tiborsiz qoldirish',
    ], 0),
    _Q("Sun'iy intellektga savol (prompt) qanday bo'lishi kerak?", [
      'Aniq, kontekst va format bilan',
      'Iloji boricha qisqa va noaniq',
      'Faqat bitta so\'z',
      'Faqat ingliz tilida',
    ], 0),
    _Q('Darsda vaqtni boshqarishning yaxshi usuli?', [
      'Har bosqichga vaqt ajratish',
      'Kechikib boshlash',
      'Tanaffussiz ishlash',
      'Rejasiz dars',
    ], 0),
    _Q("Windows'da yangi papka yaratish tugmalari?", [
      'Ctrl + Shift + N',
      'Ctrl + N',
      'Alt + F4',
      'Ctrl + W',
    ], 0),
    _Q("O'chirilgan fayl avval qayerga tushadi?", [
      'Savatcha (Recycle Bin)',
      'Yuklamalar',
      "Ish stoli",
      'Hujjatlar',
    ], 0),
    _Q('Google qidiruvda aniq iborani topish uchun nima qilinadi?', [
      "Iborani qo'shtirnoqqa olish",
      'Hammasini katta harf bilan yozish',
      "So'zlar orasiga vergul qo'yish",
      'Iborani ikki marta yozish',
    ], 0),
    _Q("Excel'da o'rtacha qiymatni hisoblaydigan funksiya?", [
      'AVERAGE',
      'SUM',
      'MAX',
      'ROUND',
    ], 0),
    _Q("Excel'da formula qaysi belgidan boshlanadi?", ['=', '#', '@', '&'], 0),
    _Q('Google Forms nimaga ishlatiladi?', [
      "So'rovnoma va test tuzishga",
      'Video montajga',
      'Rasm chizishga',
      'Pochta yuborishga',
    ], 0),
    _Q("Word'da jadval qaysi menyudan qo'shiladi?", [
      'Insert (Qo\'shish)',
      'View (Ko\'rinish)',
      'Review (Tekshirish)',
      'File (Fayl)',
    ], 0),
    _Q('Aipply qadriyatlariga mos xatti-harakat qaysi?', [
      "Darsga o'z vaqtida va tayyor kelish",
      "O'quvchining savolini keyinga qoldirish",
      'Dars rejasisiz kirish',
      'Guruh chatiga javob bermaslik',
    ], 0),
    _Q('Pedagogika va andragogikaning asosiy farqi?', [
      "Andragogika kattalar ta'limiga qaratilgan",
      "Andragogika faqat bolalar uchun",
      "Ikkalasi bir xil narsa",
      "Pedagogika faqat onlayn ta'lim",
    ], 0),
    _Q('Faol o\'qitish usuliga misol?', [
      'Juftlikda amaliy topshiriq',
      "Butun darsni o'qib berish",
      'Faqat slayd ko\'rsatish',
      'Uy vazifasiz dars',
    ], 0),
    _Q('Ochiq savolga misol?', [
      'Bu usulni qayerda qo\'llagan bo\'lardingiz?',
      'Tushundingizmi?',
      'Hammasi aniqmi?',
      'Savol bormi?',
    ], 0),
    _Q('Darsning to\'g\'ri tuzilmasi qaysi?', [
      'Kirish → tushuntirish → amaliyot → xulosa',
      'Amaliyot → kirish → xulosa',
      'Xulosa → tushuntirish → kirish',
      'Faqat tushuntirish',
    ], 0),
    _Q("Canva'da bir xil uslubni saqlash uchun nima ishlatiladi?", [
      'Shablon va brend ranglari',
      "Har slaydda yangi shrift",
      'Faqat rasm',
      'Tasodifiy ranglar',
    ], 0),
    _Q('Mini-dars rejasida albatta bo\'lishi kerak?', [
      'Maqsad va kutilgan natija',
      "O'quvchilar ro'yxati",
      'Xona raqami',
      'Ustozning maoshi',
    ], 0),
    _Q("Sun'iy intellekt javobini qanday ishlatish kerak?", [
      'Tekshirib, keyin foydalanish',
      "Tekshirmasdan ko'chirish",
      'Umuman ishlatmaslik',
      'Faqat ingliz tilida',
    ], 0),
  ];

  static const _assistantBank = [
    _Q(
      'Darsdan qolib ketgan o\'quvchi bilan qo\'shimcha darsda nima qilinadi?',
      [
        'O\'tkazib yuborilgan mavzu amaliyot bilan takrorlanadi',
        'Keyingi mavzu o\'tiladi',
        'Faqat test olinadi',
        'Uyga yuboriladi',
      ],
      0,
    ),
    _Q('Assistent darsda qanday yordam beradi?', [
      'Qiynalayotgan o\'quvchilarga yakka yordam beradi',
      'Darsni o\'zi boshqaradi',
      'Faqat davomat oladi',
      'Xonadan chiqib turadi',
    ], 0),
    _Q('Master-klassning maqsadi nima?', [
      'Bitta ko\'nikmani chuqur amaliy o\'rgatish',
      'Imtihon olish',
      'Davomatni tekshirish',
      'Uy vazifasini tekshirish',
    ], 0),
    _Q('Zamena (o\'rinbosar) darsidan oldin nima qilinadi?', [
      'Guruhning qayerda qolgani va dastur ko\'riladi',
      'Hech narsa',
      'Yangi dastur tuziladi',
      'Dars bekor qilinadi',
    ], 0),
    _Q("Katta yoshli o'quvchini nima ko'proq motivatsiya qiladi?", [
      'Bilimni ishida darhol qo\'llay olishi',
      'Baho',
      'Uzun ma\'ruza',
      'Jazo',
    ], 0),
    _Q('Foydali kurs taklif qilishda nimani ko\'rsatish kerak?', [
      'Qanday bilim beradi va produktga foydasi',
      'Faqat narxini',
      'Faqat nomini',
      'Hech narsa',
    ], 0),
    _Q('Prompt\'da rol berish nimaga kerak?', [
      'Javob uslubi va chuqurligi aniqlashadi',
      'Javob qisqaradi',
      'Model tezlashadi',
      'Hech qanday ta\'siri yo\'q',
    ], 0),
    _Q("Kovorkingda o'quvchiga yordamning eng yaxshi usuli?", [
      'Yo\'naltiruvchi savollar bilan o\'zi topishiga yordam berish',
      'Ishini o\'rniga qilib berish',
      'E\'tiborsiz qoldirish',
      'Faqat javobni aytish',
    ], 0),
  ];

  static const _teacherBank = [
    _Q('Andragogikaga bog\'langan material qanday tuziladi?', [
      'Hayotiy vaziyat → amaliyot → xulosa',
      'Faqat ta\'riflar ro\'yxati',
      'Faqat test',
      'Uzun nazariya',
    ], 0),
    _Q('Video darslik uchun maqbul davomiylik?', [
      '5–10 daqiqa',
      '1 soat',
      '30 soniya',
      '2 soat',
    ], 0),
    _Q("Bir xil mavzuda material takrorlanmasligi uchun nima qilinadi?", [
      'Mavzular tizim orqali taqsimlanadi',
      'Har kim xohlaganini yozadi',
      'Material yozilmaydi',
      'Faqat bitta ustoz yozadi',
    ], 0),
    _Q('Guruhda turli darajadagi o\'quvchilar bo\'lsa?', [
      'Vazifalar darajalarga moslab beriladi',
      'Faqat kuchlilar bilan ishlanadi',
      'Faqat kuchsizlar bilan ishlanadi',
      'Hammaga bir xil murakkab vazifa',
    ], 0),
    _Q("O'quvchi biznesiga mos AI misol tanlash nima beradi?", [
      'Bilim darhol ishda qo\'llanadi',
      'Dars uzayadi',
      'Hech narsa',
      'Faqat qiziqarli bo\'ladi',
    ], 0),
    _Q('Imtihon qancha muddatda bir olinadi?', [
      'Har 2 oyda',
      'Har yili',
      'Har hafta',
      'Faqat bir marta',
    ], 0),
    _Q('Excel darsida "Kirish" materialining maqsadi?', [
      'Nega kerakligini hayotiy misolda ko\'rsatish',
      'Barcha funksiyalarni sanab o\'tish',
      'Imtihon',
      'Uy vazifasi',
    ], 0),
    _Q("Darsni yakunlashda nima qilinadi?", [
      'Qisqa xulosa va keyingi qadam',
      'Darhol chiqib ketish',
      'Yangi mavzu boshlash',
      'Hech narsa',
    ], 0),
  ];

  static const _masterBank = [
    _Q('Materialni tekshirishda birinchi mezon?', [
      'Andragogika qoidalariga mosligi',
      'Shrift o\'lchami',
      'Sahifalar soni',
      'Muallif darajasi',
    ], 0),
    _Q('Materialda xato topilsa?', [
      'O\'zi tuzatadi yoki izoh bilan qayta yozdiradi',
      'E\'tiborsiz qoldiradi',
      'Darhol o\'chiradi',
      'Hech kimga aytmaydi',
    ], 0),
    _Q('Ustozlar uchun treningning yaxshi formati?', [
      'Qisqa nazariya + amaliy mashq + muhokama',
      'Faqat ma\'ruza',
      'Faqat test',
      'Faqat video',
    ], 0),
    _Q('Trening qancha muddatda bir o\'tiladi?', [
      'Haftasiga bir marta',
      'Oyiga bir marta',
      'Yiliga bir marta',
      'Kerak bo\'lganda',
    ], 0),
    _Q('Video darslikni tekshirishda nimaga qaraladi?', [
      'Aniqlik, davomiylik va amaliy misol',
      'Faqat ovoz balandligi',
      'Faqat fon rangi',
      'Faqat sarlavha',
    ], 0),
    _Q('Diktatorga o\'tish uchun nima talab qilinadi?', [
      'Imtihon va loyiha (Project)',
      'Faqat staj',
      'Faqat tavsiya',
      'Hech narsa',
    ], 0),
  ];

  static const _aiBank = [
    _Q('AI agent oddiy chat-botdan nimasi bilan farq qiladi?', [
      'Vositalardan foydalanib vazifani bosqichma-bosqich bajaradi',
      'Faqat matn yozadi',
      'Internetsiz ishlaydi',
      'Farqi yo\'q',
    ], 0),
    _Q('Ustozlararo AI treningida nimaga e\'tibor beriladi?', [
      'Yangi vositalarni darsda qo\'llash',
      'Faqat tarix',
      'Faqat nazariya',
      'Davomat',
    ], 0),
    _Q("Marketing bilan shug'ullanadigan o'quvchiga qaysi AI misol mos?", [
      'Reklama matni va kontent rejasi tuzish',
      'Ombor hisobini yuritish',
      'Kod kompilyatsiyasi',
      'Hech biri',
    ], 0),
    _Q('AI javobini tekshirish nima uchun kerak?', [
      'AI xato yoki to\'qima ma\'lumot berishi mumkin',
      'Kerak emas',
      'Faqat uzunligi uchun',
      'Faqat imlo uchun',
    ], 0),
    _Q('Orkestratsiya deganda nima tushuniladi?', [
      'Bir nechta AI vosita va qadamlarni bitta jarayonga ulash',
      'Musiqa yozish',
      'Faqat bitta prompt',
      'Kompyuterni tozalash',
    ], 0),
    _Q('Yangi AI usulini darsga kiritishdan oldin nima qilinadi?', [
      'Sinab ko\'rilib, ustozlar bilan bo\'lishiladi',
      'Darhol hamma guruhda qo\'llanadi',
      'Hech kimga aytilmaydi',
      'Dastur o\'chiriladi',
    ], 0),
  ];
}

/// Savol va to'g'ri javob (faqat serverda).
final class _Q {
  const _Q(this.text, this.options, this.correct);
  final String text;
  final List<String> options;
  final int correct;

  /// Variantlarni [by] qadamga suradi; to'g'ri javob o'rni ham suriladi.
  _Q rotated(int by) {
    final n = options.length;
    final r = by % n;
    return _Q(text, [
      for (var j = 0; j < n; j++) options[(j + r) % n],
    ], (correct - r + n) % n);
  }
}
