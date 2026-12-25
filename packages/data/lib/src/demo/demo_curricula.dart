import 'package:domain/domain.dart';

import 'demo_store.dart';

/// O'quv dasturlari: 6 ta kurs va ularning versiyalari.
/// "Prompt Engineering 2.2.0" tekshiruvda — boshqaruv panelidagi "Qaror kutmoqda".
final class DemoCurricula {
  DemoCurricula(this._store);

  final DemoStore _store;

  static const courses = [
    Course(id: 'pe', name: 'Prompt Engineering', prefix: 'PE', lessonCount: 24),
    Course(id: 'aif', name: 'AI asoslari', prefix: 'AIF', lessonCount: 12),
    Course(
      id: 'sip',
      name: "Sun'iy Intellekt Pro",
      prefix: 'SIP',
      lessonCount: 24,
    ),
    Course(id: 'av', name: 'AI vositalari', prefix: 'AV', lessonCount: 12),
    // "Sun'iy intellekt" ikkiga bo'lingan: Founder (biznes) va Creator (kontent).
    Course(
      id: 'ai_founder',
      name: "Sun'iy intellekt: Founder",
      prefix: 'SIF',
      lessonCount: 12,
      price: aiCoursePrice,
    ),
    Course(
      id: 'ai_creator',
      name: "Sun'iy intellekt: Creator",
      prefix: 'SIC',
      lessonCount: 12,
      price: aiCoursePrice,
    ),
  ];

  /// Founder va Creator kurslari narxi: 3 840 000 so'm.
  static const aiCoursePrice = 3840000;

  static Course? course(String id) =>
      courses.where((c) => c.id == id).firstOrNull;

  static const _pe = {
    'Prompt asoslari': [
      'Prompt nima va u qanday ishlaydi',
      'Prompt tuzilmasi',
      "Aniq ko'rsatma berish",
      'Rol va vazifa berish',
      'Format talablari',
      "Misollar bilan o'rgatish",
    ],
    'Kontekst va fikrlash': [
      'Zanjirli fikrlash',
      'Bosqichma-bosqich vazifalar',
      'Cheklovlarni belgilash',
      'Ohang va uslub',
      'Natijani baholash',
      'Kontekst bilan ishlash',
    ],
    "Amaliy qo'llash": [
      'Matn yozish uchun promptlar',
      'Tahlil va xulosa',
      "Jadval va ma'lumot",
      'Kod yozishda yordam',
      "Ta'lim uchun promptlar",
      'Oraliq loyiha',
    ],
    "Ilg'or usullar": [
      'Prompt shablonlari',
      'Xatolarni tuzatish',
      'Xavfsizlik va etika',
      'Avtomatlashtirish',
      'Yakuniy loyiha tayyorlash',
      'Yakuniy loyiha himoyasi',
    ],
  };

  static const _aif = {
    'AI bilan tanishuv': [
      'AI nima?',
      "Ma'lumot va model",
      'AI modellarining cheklovlari',
      'AI qanday ishlaydi',
    ],
    'Kundalik vositalar': [
      'Chat yordamchilar',
      'Rasm yaratish',
      'Ovoz va tarjima',
      'Xavfsiz foydalanish',
    ],
    'Amaliyot': ['AI va etika', 'Ishda AI', 'Mini loyiha', 'Yakuniy taqdimot'],
  };

  static const _sip = {
    'Kirish': [
      "Aniq vazifa qo'yish",
      'Prompt tuzilishi',
      "Misollar bilan o'qitish",
      'Natijani baholash',
      'Xatolarni tuzatish',
      'Takrorlash va mini test',
    ],
    "Ilg'or prompt": [
      'Kontekst oynasi',
      "Rol o'ynash",
      "Promptni bosqichlarga bo'lish",
      'Natijani tekshirish',
      'Formatlash',
      'Oraliq nazorat',
    ],
    'Matn bilan ishlash': [
      'Xulosa yozish',
      'Matnni tahrirlash',
      'Tarjima va moslashtirish',
      'Kontent reja',
      'Ijtimoiy tarmoq uchun matn',
      'Amaliy loyiha',
    ],
    'Loyiha': [
      'Agentlar bilan tanishuv',
      'Ish jarayonini avtomatlashtirish',
      "Ma'lumot tahlili",
      'Taqdimot tayyorlash',
      'Yakuniy loyiha',
      'Himoya',
    ],
  };

  static const _av = {
    'Ofis vositalari': [
      'AI bilan hujjat yozish',
      'Jadval bilan ishlash',
      'Taqdimot tayyorlash',
      'Pochta va xatlar',
    ],
    'Ijodiy vositalar': [
      'Rasm yaratish',
      'Video va ovoz',
      'Dizayn shablonlari',
      'Brend uslubi',
    ],
    'Amaliyot': [
      'Ish jarayonini rejalash',
      'Amaliy loyiha',
      'Natijani taqdim etish',
      'Yakuniy nazorat',
    ],
  };

  static const _founder = {
    'AI va biznes': [
      'AI biznesda: imkoniyatlar',
      "G'oyani AI bilan tekshirish",
      'Bozor va raqobat tahlili',
      'Biznes reja tuzish',
    ],
    'Jarayonlarni avtomatlashtirish': [
      'Sotuv va mijozlar bilan ishlash',
      'Hujjat va hisobotlar',
      'Jamoa uchun AI yordamchilar',
      'Xarajat va samaradorlik',
    ],
    'Loyiha': [
      "Startap g'oyasi taqdimoti",
      'Pitch-deck tayyorlash',
      'Yakuniy loyiha',
      'Himoya',
    ],
  };

  static const _creator = {
    'AI va kontent': [
      'Kontent yaratishda AI',
      'Matn va ssenariy yozish',
      'Rasm yaratish',
      'Brend uslubi',
    ],
    'Video va ovoz': [
      'Video montaj AI bilan',
      'Ovoz va musiqa',
      'Qisqa videolar (Reels)',
      'Kontent reja',
    ],
    'Loyiha': [
      'Shaxsiy brend',
      'Portfolio tayyorlash',
      'Yakuniy loyiha',
      'Himoya',
    ],
  };

  static List<CurriculumModule> _modules(
    String vid,
    Map<String, List<String>> plan,
  ) {
    var n = 0;
    var m = 0;
    return [
      for (final e in plan.entries)
        CurriculumModule(
          id: '${vid}_m${++m}',
          title: e.key,
          lessons: [
            for (final t in e.value)
              CurriculumLesson(
                id: '${vid}_l${++n}',
                title: t,
                materials: 2 + n % 4,
              ),
          ],
        ),
    ];
  }

  static Map<String, List<String>> _edit(
    Map<String, List<String>> plan,
    Map<String, List<String> Function(List<String>)> changes,
  ) => {
    for (final e in plan.entries)
      e.key: changes[e.key]?.call(e.value) ?? e.value,
  };

  late final List<CurriculumVersion> versions = [
    _v(
      'pe_2_0',
      'pe',
      '2.0.0',
      VersionStatus.archived,
      _edit(_pe, {
        "Amaliy qo'llash": (l) => [...l]..remove("Ta'lim uchun promptlar"),
        "Ilg'or usullar": (l) => [...l]..remove('Avtomatlashtirish'),
      }),
      author: 'Dilnoza Rahimova',
      updatedDays: -300,
      published: -300,
    ),
    _v(
      'pe_2_1',
      'pe',
      '2.1.0',
      VersionStatus.published,
      _pe,
      author: 'Nilufar Saidova',
      updatedDays: -120,
      published: -118,
      note: "Amaliy qo'llash moduliga ta'lim uchun promptlar qo'shildi.",
    ),
    _v(
      'pe_2_2',
      'pe',
      '2.2.0',
      VersionStatus.inReview,
      _edit(_pe, {
        'Kontekst va fikrlash': (l) => [
          ...l,
          'Uzun kontekst bilan ishlash',
          'Hujjatlar asosida javob',
        ],
        "Ilg'or usullar": (l) => [...l]..remove('Avtomatlashtirish'),
      }),
      author: 'Nilufar Saidova',
      updatedDays: 0,
      updatedHours: -5,
      note:
          'Kontekst moduli kengaytirildi: 2 ta yangi amaliy dars. '
          "Avtomatlashtirish darsi SIP kursiga o'tkazildi.",
    ),
    _v(
      'aif_1_3',
      'aif',
      '1.3.0',
      VersionStatus.published,
      _aif,
      author: 'Nilufar Saidova',
      updatedDays: -90,
      published: -88,
    ),
    _v(
      'aif_1_4',
      'aif',
      '1.4.0',
      VersionStatus.draft,
      _edit(_aif, {
        'Amaliyot': (l) => [...l]..insert(2, "AI bilan o'qish"),
      }),
      author: 'Nilufar Saidova',
      updatedDays: -3,
    ),
    _v(
      'sip_2_4',
      'sip',
      '2.4.0',
      VersionStatus.archived,
      _edit(_sip, {
        'Loyiha': (l) => [
          'Agentlar bilan tanishuv',
          'Chat-botlar yaratish',
          "Ma'lumot tahlili",
          'Taqdimot tayyorlash',
          'Yakuniy loyiha',
          'Himoya',
        ],
      }),
      author: 'Dilnoza Rahimova',
      updatedDays: -260,
      published: -258,
    ),
    _v(
      'sip_3_0',
      'sip',
      '3.0.0',
      VersionStatus.published,
      _sip,
      author: 'Dilnoza Rahimova',
      updatedDays: -150,
      published: -148,
      note: "Loyiha moduli agentlar va avtomatlashtirishga yo'naltirildi.",
    ),
    _v(
      'av_1_1',
      'av',
      '1.1.0',
      VersionStatus.published,
      _av,
      author: 'Nilufar Saidova',
      updatedDays: -200,
      published: -198,
    ),
    _v(
      'ai_founder_1_0',
      'ai_founder',
      '1.0.0',
      VersionStatus.published,
      _founder,
      author: 'Dilnoza Rahimova',
      updatedDays: -12,
      published: -10,
      note: "Sun'iy intellekt kursidan ajratildi: biznes yo'nalishi.",
    ),
    _v(
      'ai_creator_1_0',
      'ai_creator',
      '1.0.0',
      VersionStatus.published,
      _creator,
      author: 'Dilnoza Rahimova',
      updatedDays: -12,
      published: -10,
      note: "Sun'iy intellekt kursidan ajratildi: kontent yo'nalishi.",
    ),
  ];

  CurriculumVersion _v(
    String id,
    String course,
    String version,
    VersionStatus status,
    Map<String, List<String>> plan, {
    required String author,
    required int updatedDays,
    int updatedHours = 0,
    int? published,
    String? note,
  }) => CurriculumVersion(
    id: id,
    courseId: course,
    version: version,
    status: status,
    modules: _modules(id, plan),
    authorName: author,
    updatedAt: _store.at(Duration(days: updatedDays, hours: updatedHours)),
    publishedAt: published == null
        ? null
        : _store.at(Duration(days: published)),
    changeNote: note,
  );

  CurriculumVersion? byId(String id) =>
      versions.where((v) => v.id == id).firstOrNull;

  /// Yangisidan eskisiga (versiya raqami bo'yicha).
  List<CurriculumVersion> ofCourse(String courseId) =>
      versions.where((v) => v.courseId == courseId).toList()
        ..sort((a, b) => _cmp(b.version, a.version));

  CurriculumVersion? publishedOf(String courseId) =>
      ofCourse(courseId)
          .where((v) => v.status == VersionStatus.published)
          .firstOrNull;

  static int _cmp(String a, String b) {
    final pa = a.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final pb = b.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final d = (i < pa.length ? pa[i] : 0) - (i < pb.length ? pb[i] : 0);
      if (d != 0) return d;
    }
    return 0;
  }

  String _target(CurriculumVersion v) =>
      '${course(v.courseId)?.name ?? v.courseId} ${v.version}';

  Result<CurriculumVersion> createDraft(String courseId, AppUser by) {
    final list = ofCourse(courseId);
    if (list.isEmpty) return const Result.err(NotFoundFailure());
    if (list.any((v) => v.status.isWorking)) {
      return const Result.err(RuleFailure(AcademicRule.draftExists));
    }
    final base = publishedOf(courseId) ?? list.first;
    final version = CurriculumVersion.nextMinor(list.first.version);
    final id = '${courseId}_${version.replaceAll('.', '_')}';
    var n = 0;
    final draft = CurriculumVersion(
      id: id,
      courseId: courseId,
      version: version,
      status: VersionStatus.draft,
      modules: [
        for (final m in base.modules)
          CurriculumModule(
            id: '${id}_${m.id.split('_').last}',
            title: m.title,
            lessons: [
              for (final l in m.lessons)
                CurriculumLesson(
                  id: '${id}_l${++n}',
                  title: l.title,
                  minutes: l.minutes,
                  materials: l.materials,
                ),
            ],
          ),
      ],
      authorName: by.fullName,
      updatedAt: _store.now,
    );
    versions.add(draft);
    _store.audit.record(
      by,
      AuditArea.curricula,
      'Qoralama ochdi',
      _target(draft),
      details: '${base.version} asosida',
    );
    return Result.ok(draft);
  }

  Result<CurriculumVersion> save(
    CurriculumVersion v,
    AppUser by,
    String action,
  ) {
    final i = versions.indexWhere((x) => x.id == v.id);
    if (i < 0) return const Result.err(NotFoundFailure());
    final old = versions[i];
    // Server ham holat o'tishini qayta tekshiradi.
    if (old.status != v.status && !old.status.canTransitionTo(v.status)) {
      return Result.err(InvalidTransitionFailure(old.status, v.status));
    }
    if (old.status == v.status && old.status != VersionStatus.draft) {
      return const Result.err(RuleFailure(AcademicRule.versionNotEditable));
    }
    final saved = v.copyWith(updatedAt: _store.now);
    versions[i] = saved;
    if (saved.status == VersionStatus.published) {
      for (var j = 0; j < versions.length; j++) {
        final x = versions[j];
        if (j != i &&
            x.courseId == saved.courseId &&
            x.status == VersionStatus.published) {
          versions[j] = x.copyWith(status: VersionStatus.archived);
        }
      }
    }
    _store.audit.record(
      by,
      AuditArea.curricula,
      action,
      _target(saved),
      details:
          old.status == VersionStatus.inReview &&
              saved.status == VersionStatus.draft
          ? saved.reviewNote
          : saved.status == VersionStatus.inReview
          ? saved.changeNote
          : null,
    );
    return Result.ok(saved);
  }
}
