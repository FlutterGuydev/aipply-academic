import 'package:equatable/equatable.dart';

import '../organization/teacher_level.dart';

/// Etap dasturlari katalogi (docs/tz-etaplar.md, 2-bo'lim): har bir etapda
/// ustoz nima qiladi. Ilova shu katalogdan kunlik/haftalik rejani tuzadi.

/// Reja bandi turi.
enum AgendaKind {
  /// Video darslik qismi (kandidatda — KS videolari).
  video,

  /// Boshqa ustoz darsida 2 soat qatnashish (darsning ichini o'rganish).
  attendLesson,

  /// Metodika: andragogika va pedagogika materialini o'qish.
  methodology,

  /// Kunlik yoki haftalik test.
  test,

  /// Darsdan tashqari qo'shimcha dars ([ExtraLessonType]).
  extraLesson,

  /// Darsga kirib faol yordam berish.
  assistLesson,

  /// AI kursi videolari.
  aiCourseVideo,

  /// AI kursi darslarida qatnashish.
  aiCourseLesson,

  /// Mustaqil o'rganish: foydali kurs topish va taklif qilish.
  selfLearning,

  /// Andragogikaga bog'langan dars materiali tayyorlash.
  material,

  /// 5–10 daqiqalik video darslik tayyorlash.
  videoLesson,

  /// Ustozlarga trening o'tish.
  training,

  /// O'qituvchilar materiali va videolarini tekshirish.
  review,

  /// AI bo'yicha yangilik kiritish (mazmuni kelishilmoqda).
  aiInnovation,

  /// O'z guruhlarida dars berish.
  teachGroups,
}

/// Assistentning darsdan tashqari darslari (TZ 2.2, 2-band).
enum ExtraLessonType {
  /// Darsdan qolib ketganlarga, yetib olishi kerak bo'lganlarga.
  catchUp,

  /// Master-klass.
  masterClass,

  /// Guruhi oldin boshlanib, o'zi keyin kelganlarga.
  lateJoiner,

  /// Zamena: o'rinbosar bo'lib dars o'tish.
  substitute,

  /// Kovorkingda yordam va takrorlash.
  coworking,
}

/// Etapdagi bitta vazifa. [perWeek] bo'lsa — haftalik kvota, aks holda
/// har kuni (kandidat) yoki doimiy talab.
final class StageDuty extends Equatable {
  const StageDuty({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    this.perWeek,
    this.extraType,
    this.link,
    this.agreed = true,
    this.completedElsewhere = false,
  });

  final String id;
  final AgendaKind kind;
  final String title;
  final String detail;

  /// Haftasiga necha marta (masalan, 3 ta material). Null — kvota yo'q.
  final int? perWeek;

  final ExtraLessonType? extraType;

  /// Bandni bajarish sahifasi ("/content", "/trainings", "/exams", ...).
  final String? link;

  /// false — TZ'da ochiq savol ("kelishilmoqda").
  final bool agreed;

  /// Band o'z bo'limida topshiriladi (material, trening, tekshiruv) —
  /// reja uni shu yerda belgilatmaydi, faqat ko'rsatadi va havola beradi.
  final bool completedElsewhere;

  @override
  List<Object?> get props => [
    id,
    kind,
    title,
    detail,
    perWeek,
    extraType,
    link,
    agreed,
    completedElsewhere,
  ];
}

/// Etap dasturi: maqsad va vazifalar.
final class StageProgramSpec extends Equatable {
  const StageProgramSpec({
    required this.level,
    required this.purpose,
    required this.duties,
    this.notes = const [],
  });

  final TeacherLevel level;
  final String purpose;
  final List<StageDuty> duties;

  /// Qoidalar: "KS videolari 14-kungacha 100%", "6 tadan ortiq guruh yo'q".
  final List<String> notes;

  int get totalWeeks => switch (level.durationDays) {
    final d? => (d / 7).ceil(),
    null => 0,
  };

  List<StageDuty> get weekly => [
    for (final d in duties)
      if (d.perWeek != null) d,
  ];

  @override
  List<Object?> get props => [level, purpose, duties, notes];
}

/// Kandidatning bir kuni: A — video, B — darsga kirish, C — metodika,
/// D — test (TZ 2.1) va kunning qo'shimcha tadbiri.
final class CandidateDay extends Equatable {
  const CandidateDay({
    required this.day,
    required this.videoTopic,
    required this.methodologyTopic,
    this.testTitle = 'Kunlik test',
    this.questionCount = 10,
    this.event,
    this.miniLesson = false,
  });

  final int day;

  /// KS video darsligining shu kungi qismi ([day]/14 — jamlanma foiz).
  final String videoTopic;

  /// Andragogika yoki pedagogika materiali.
  final String methodologyTopic;

  final String testTitle;
  final int questionCount;

  /// Qo'shimcha tadbir: networking, trening, mentor suhbati, qaror.
  final String? event;

  /// B bandi o'rniga kandidat o'zi 15 daqiqalik mini-dars beradi.
  final bool miniLesson;

  /// KS videolari jamlanma foizi shu kun oxirida.
  int get ksPercent => (day * 100 / StageCatalog.ksParts).round();

  @override
  List<Object?> get props => [
    day,
    videoTopic,
    methodologyTopic,
    testTitle,
    questionCount,
    event,
    miniLesson,
  ];
}

abstract final class StageCatalog {
  /// Kunlik/haftalik test o'tish chegarasi (foiz).
  static const passScore = 70;

  /// Bir davr (kun yoki hafta) testiga urinishlar soni.
  static const testAttempts = 3;

  /// Kandidatlik oxirigacha KS videolari 100% bo'lishi shart.
  static const ksParts = 14;

  /// AI kursi videolari: assistentlikda boshlanadi, o'qituvchida tugaydi.
  static const aiParts = 16;

  /// Darsga kirish davomiyligi (kandidat).
  static const attendHours = 2;

  /// Kandidatlikda darslarda o'tkaziladigan jami soat (14 × 2).
  static const candidateLessonHours = 28;

  /// Mini-dars kuni va o'tish bahosi.
  static const miniLessonDay = 13;
  static const miniLessonPass = 70;

  /// B bandi: darsni kuzatish chek-listi.
  static const observationChecklist = [
    'Darsning boshlanishi',
    'Tushuntirish',
    'Amaliyot',
    'Savol-javob',
    'Xulosa va uy vazifasi',
  ];

  /// Kandidatning 14 kunlik rejasi (dizayn maketi asosida; metodist bilan
  /// kelishiladi — TZ 6-bo'lim, 5-savol).
  static const candidateDays = [
    CandidateDay(
      day: 1,
      videoTopic: 'Kompyuter savodxonligiga kirish',
      methodologyTopic: 'Aipply qadriyatlari va odob-axloq',
      testTitle: 'Kirish testi',
      event: 'Jamoa bilan tanishuv (Networking)',
    ),
    CandidateDay(
      day: 2,
      videoTopic: 'Windows: fayl va papkalar',
      methodologyTopic: 'Pedagogika va andragogika farqi',
    ),
    CandidateDay(
      day: 3,
      videoTopic: 'Internet va Google qidiruv',
      methodologyTopic: 'Kattalar qanday o\'rganadi: 6 tamoyil',
    ),
    CandidateDay(
      day: 4,
      videoTopic: 'Gmail va Google Drive',
      methodologyTopic:
          'Dars tuzilmasi: kirish, tushuntirish, amaliyot, xulosa',
      event: 'Master treningi (KS), 17:00',
    ),
    CandidateDay(
      day: 5,
      videoTopic: 'Word: matn va formatlash',
      methodologyTopic: 'Faol o\'qitish usullari',
    ),
    CandidateDay(
      day: 6,
      videoTopic: 'Word: jadval, rasm, hujjat',
      methodologyTopic: 'Savol berish texnikasi',
    ),
    CandidateDay(
      day: 7,
      videoTopic: 'Excel: jadval va formulalar asosi',
      methodologyTopic: '1-hafta refleksiyasi',
      testTitle: 'Haftalik test',
      questionCount: 20,
      event: 'Mentor bilan 1-hafta suhbati',
    ),
    CandidateDay(
      day: 8,
      videoTopic: 'Excel: funksiyalar va diagrammalar',
      methodologyTopic: 'Guruhni boshqarish va vaqt',
    ),
    CandidateDay(
      day: 9,
      videoTopic: 'Google Docs, Sheets, Forms',
      methodologyTopic: 'Qiyin vaziyatlar, qoloq o\'quvchilar',
    ),
    CandidateDay(
      day: 10,
      videoTopic: 'Canva: dizayn asoslari',
      methodologyTopic: 'Baholash va fikr-mulohaza',
      event: 'AI treningi, 18:00',
    ),
    CandidateDay(
      day: 11,
      videoTopic: 'PowerPoint: taqdimot',
      methodologyTopic: 'Dars rejasi va chek-list',
      event: 'Master treningi (KS), 17:00',
    ),
    CandidateDay(
      day: 12,
      videoTopic: "Sun'iy intellekt asoslari",
      methodologyTopic: 'Amaliy topshiriq: mini-dars rejasi',
      event: 'Mini-dars rejasini topshirish',
    ),
    CandidateDay(
      day: 13,
      videoTopic: 'AI vositalari va prompt',
      methodologyTopic: 'Demo dars tahlili',
      event: 'Mini-dars bahosi',
      miniLesson: true,
    ),
    CandidateDay(
      day: 14,
      videoTopic: 'Yakuniy takrorlash',
      methodologyTopic: 'Yakuniy refleksiya',
      testTitle: 'Yakuniy test',
      questionCount: 30,
      event: 'Akademik rahbar qarori: Assistent etapi',
    ),
  ];

  /// Assistentning qo'shimcha darslari haftalar bo'yicha almashadi.
  static const extraRotation = [
    ExtraLessonType.catchUp,
    ExtraLessonType.coworking,
    ExtraLessonType.lateJoiner,
    ExtraLessonType.masterClass,
    ExtraLessonType.substitute,
  ];

  static StageProgramSpec of(TeacherLevel level) => switch (level) {
    TeacherLevel.candidate => _candidate,
    TeacherLevel.assistant => _assistant,
    TeacherLevel.teacher => _teacher,
    TeacherLevel.master => _master,
    TeacherLevel.dictator => _dictator,
    TeacherLevel.dictatorPro => _dictatorPro,
  };

  static const _candidate = StageProgramSpec(
    level: TeacherLevel.candidate,
    purpose:
        'Darsning ichini o\'rganish, bilimni kuchaytirish va dars berishga '
        'tayyorlanish.',
    duties: [
      StageDuty(
        id: 'video',
        kind: AgendaKind.video,
        title: 'A. KS video darsligi',
        detail: 'Bilimni kuchaytirish uchun: kunlik qismni oxirigacha ko\'ring',
      ),
      StageDuty(
        id: 'lesson',
        kind: AgendaKind.attendLesson,
        title: 'B. Darsga kirish (2 soat)',
        detail:
            'Assistent, o\'qituvchi, master yoki diktator darsida — darsning '
            'ichini o\'rganish uchun',
      ),
      StageDuty(
        id: 'method',
        kind: AgendaKind.methodology,
        title: 'C. Metodika',
        detail:
            'Andragogika va pedagogika materiali — keyinchalik dars berish '
            'uchun',
      ),
      StageDuty(
        id: 'test',
        kind: AgendaKind.test,
        title: 'D. Test',
        detail: '10 ta savol, o\'tish 70%',
      ),
    ],
    notes: [
      'Har kuni 4 ta vazifa: video, darsga kirish, metodika, test',
      'KS videolari kandidatlik oxirigacha 100% ko\'rib bo\'linadi',
      'Test har kuni yechiladi: 7-kun — 20 savol, 14-kun — 30 savol',
      '13-kun: kandidat 15 daqiqalik mini-dars beradi, master baholaydi',
      'O\'tish: KS 100%, test o\'rtachasi ≥70%, darslarda 28 soat, '
          'mini-dars ≥70, akademik rahbar qarori',
    ],
  );

  static const _assistant = StageProgramSpec(
    level: TeacherLevel.assistant,
    purpose: 'Darsga yordam berish va bilimni kuchaytirish.',
    duties: [
      StageDuty(
        id: 'groups',
        kind: AgendaKind.teachGroups,
        title: 'Guruhlar (ko\'pi bilan 3 ta)',
        detail: 'Dars berilishi mumkin — kelishilmoqda',
        agreed: false,
      ),
      StageDuty(
        id: 'extra',
        kind: AgendaKind.extraLesson,
        title: 'Qo\'shimcha dars',
        detail:
            'Qolib ketganlar, master-klass, keyin kelganlar, zamena, kovorking',
        perWeek: 2,
      ),
      StageDuty(
        id: 'assist',
        kind: AgendaKind.assistLesson,
        title: 'Darsga kirib yordam berish',
        detail: 'Darsda faol yordam bering',
        perWeek: 3,
      ),
      StageDuty(
        id: 'aivideo',
        kind: AgendaKind.aiCourseVideo,
        title: 'AI kursi videolari',
        detail: 'KS videolari tugagan — endi AI kursi',
        perWeek: 2,
      ),
      StageDuty(
        id: 'ailesson',
        kind: AgendaKind.aiCourseLesson,
        title: 'AI kursi darsiga kirish',
        detail: 'AI kursi darsida qatnashing',
        perWeek: 1,
      ),
      StageDuty(
        id: 'method',
        kind: AgendaKind.methodology,
        title: 'Andragogika',
        detail: 'Haftalik andragogika materiali',
        perWeek: 1,
      ),
      StageDuty(
        id: 'self',
        kind: AgendaKind.selfLearning,
        title: 'Qo\'shimcha bilim: kurs topish',
        detail:
            'YouTube yoki pullik kurs topib taklif qiling — foydali bo\'lsa '
            'akademiya sotib oladi',
        perWeek: 1,
        link: '/courses',
      ),
      StageDuty(
        id: 'test',
        kind: AgendaKind.test,
        title: 'Haftalik test',
        detail: 'Hafta bo\'yicha test',
        perWeek: 1,
      ),
    ],
    notes: [
      'KS videolari kandidatlikda tugagan bo\'lishi kerak',
      'Assistentlik davrida AI kursi videolari ko\'riladi',
      'Test har hafta yechiladi',
    ],
  );

  static const _teacher = StageProgramSpec(
    level: TeacherLevel.teacher,
    purpose: 'Dars berish, material va video darsliklar tayyorlash.',
    duties: [
      StageDuty(
        id: 'groups',
        kind: AgendaKind.teachGroups,
        title: '6 ta guruh',
        detail: 'Kuniga 3 ta dars — 6 soat',
      ),
      StageDuty(
        id: 'aivideo',
        kind: AgendaKind.aiCourseVideo,
        title: 'AI videolarini tugatish',
        detail: 'Agar hali tugatilmagan bo\'lsa',
        perWeek: 2,
      ),
      StageDuty(
        id: 'material',
        kind: AgendaKind.material,
        title: 'Dars materiali (andragogika)',
        detail:
            'Kirish, Google, Word, Excel, Google ilovalari, Canva, PowerPoint, '
            "Sun'iy intellekt — mavzu tizim tomonidan taqsimlanadi",
        perWeek: 3,
        link: '/content',
        completedElsewhere: true,
      ),
      StageDuty(
        id: 'video',
        kind: AgendaKind.videoLesson,
        title: 'Video darslik (5–10 daqiqa)',
        detail: 'Keyingi assistentlar va o\'quvchilar uchun',
        perWeek: 3,
        link: '/content',
        completedElsewhere: true,
      ),
      StageDuty(
        id: 'self',
        kind: AgendaKind.selfLearning,
        title: 'Qo\'shimcha bilim: kurs',
        detail: 'Tekin yoki sotib olinadigan foydali kurs',
        perWeek: 1,
        link: '/courses',
      ),
      StageDuty(
        id: 'test',
        kind: AgendaKind.test,
        title: 'Haftalik test',
        detail: 'Hafta bo\'yicha test',
        perWeek: 1,
      ),
    ],
    notes: [
      'Imtihon har 2 oyda, 6 oyda 3 ta urinish',
      'Masterga o\'tish uchun loyiha (Project) kerak',
      'Hech kimga 6 tadan ortiq guruh yuklanmaydi',
    ],
  );

  static const _master = StageProgramSpec(
    level: TeacherLevel.master,
    purpose: 'Ustozlarni o\'qitish va sifatni nazorat qilish.',
    duties: [
      StageDuty(
        id: 'groups',
        kind: AgendaKind.teachGroups,
        title: '6 ta guruh',
        detail: 'Kuniga 3 ta dars',
      ),
      StageDuty(
        id: 'training',
        kind: AgendaKind.training,
        title: 'Trening: KS va AI',
        detail: 'O\'qituvchi va assistentlar uchun, haftasiga 1 marta',
        perWeek: 1,
        link: '/trainings',
        completedElsewhere: true,
      ),
      StageDuty(
        id: 'review',
        kind: AgendaKind.review,
        title: 'Material va videolarni tekshirish',
        detail:
            'Andragogika qoidalari bo\'yicha: xato bo\'lsa tuzating yoki qayta '
            'yozdiring',
        perWeek: 3,
        link: '/content',
        completedElsewhere: true,
      ),
      StageDuty(
        id: 'test',
        kind: AgendaKind.test,
        title: 'Haftalik test',
        detail: 'Hafta bo\'yicha test',
        perWeek: 1,
      ),
    ],
    notes: [
      'Imtihon har 2 oyda',
      'Diktatorga o\'tish uchun loyiha (Project) kerak',
    ],
  );

  static const _dictator = StageProgramSpec(
    level: TeacherLevel.dictator,
    purpose: 'AI bo\'yicha ustozlararo bilim almashinuvi.',
    duties: [
      StageDuty(
        id: 'groups',
        kind: AgendaKind.teachGroups,
        title: '6 ta guruh',
        detail: 'Kuniga 3 ta dars',
      ),
      StageDuty(
        id: 'training',
        kind: AgendaKind.training,
        title: 'Ustozlararo AI treningi',
        detail: 'Haftasiga 1 marta',
        perWeek: 1,
        link: '/trainings',
        completedElsewhere: true,
      ),
      StageDuty(
        id: 'innovation',
        kind: AgendaKind.aiInnovation,
        title: 'AI bo\'yicha yangilik kiritish',
        detail: 'Aniq natija kelishilmoqda',
        agreed: false,
      ),
      StageDuty(
        id: 'test',
        kind: AgendaKind.test,
        title: 'Haftalik test',
        detail: 'Hafta bo\'yicha test',
        perWeek: 1,
      ),
    ],
    notes: ['Imtihon har 2 oyda'],
  );

  static const _dictatorPro = StageProgramSpec(
    level: TeacherLevel.dictatorPro,
    purpose: 'Vazifalar kelishilmoqda.',
    duties: [
      StageDuty(
        id: 'groups',
        kind: AgendaKind.teachGroups,
        title: '6 ta guruh',
        detail: 'Kuniga 3 ta dars',
      ),
      StageDuty(
        id: 'test',
        kind: AgendaKind.test,
        title: 'Haftalik test',
        detail: 'Hafta bo\'yicha test',
        perWeek: 1,
      ),
    ],
    notes: ['Qolgan vazifalar kelishilmoqda'],
  );
}
