import 'package:equatable/equatable.dart';

import '../core/clock.dart';
import '../organization/teacher_level.dart';
import 'stage_catalog.dart';

/// Ustozning etapdagi o'rni: qaysi etap va qachondan beri.
final class CareerEnrollment extends Equatable {
  const CareerEnrollment({
    required this.teacherId,
    required this.fullName,
    required this.level,
    required this.status,
    required this.branchId,
    required this.stageStart,
    this.groupCount = 0,
  });

  final String teacherId;
  final String fullName;
  final TeacherLevel level;
  final TeacherStatus status;
  final String branchId;

  /// Etap boshlangan kun (kandidatda — onbording boshlangan kun).
  final DateTime stageStart;
  final int groupCount;

  @override
  List<Object?> get props => [
    teacherId,
    fullName,
    level,
    status,
    branchId,
    stageStart,
    groupCount,
  ];
}

/// Kandidat qatnashadigan dars. [miniLesson] bo'lsa — kandidat o'zi dars
/// beradi, [teacherName] esa baholovchi.
final class LessonHint extends Equatable {
  const LessonHint({
    required this.teacherName,
    required this.groupCode,
    required this.room,
    required this.startsAt,
    this.teacherLevel,
    this.endsAt,
    this.miniLesson = false,
  });

  final String teacherName;
  final TeacherLevel? teacherLevel;
  final String groupCode;
  final String room;
  final DateTime startsAt;
  final DateTime? endsAt;
  final bool miniLesson;

  @override
  List<Object?> get props => [
    teacherName,
    teacherLevel,
    groupCode,
    room,
    startsAt,
    endsAt,
    miniLesson,
  ];
}

/// B bandi: darsni kuzatish. [covered] — [StageCatalog.observationChecklist]
/// indekslari.
final class LessonObservation extends Equatable {
  const LessonObservation({
    required this.checkedIn,
    this.covered = const {},
    this.note = '',
  });

  /// "Darsga keldim".
  final bool checkedIn;
  final Set<int> covered;

  /// "Bugun o'rgangan eng foydali usul".
  final String note;

  @override
  List<Object?> get props => [checkedIn, covered, note];
}

/// Kun yoki hafta testining natijasi. [score] — foiz.
final class StageTestResult extends Equatable {
  const StageTestResult({
    required this.periodKey,
    required this.correct,
    required this.total,
    required this.takenAt,
    required this.attempt,
  });

  final String periodKey;
  final int correct;
  final int total;
  final DateTime takenAt;

  /// Nechanchi urinish (1 dan).
  final int attempt;

  int get score => total == 0 ? 0 : (correct * 100 / total).round();
  bool get passed => score >= StageCatalog.passScore;

  @override
  List<Object?> get props => [periodKey, correct, total, takenAt, attempt];
}

/// Bajarilganlar: band id → necha marta, test natijalari, bugungi dars.
/// Band id: `candidate.d6.video`, `assistant.w3.extra` — etap nomi bilan,
/// shuning uchun etap almashganda yozuvlar aralashmaydi.
final class CareerProgress extends Equatable {
  const CareerProgress({
    required this.teacherId,
    this.completions = const {},
    this.tests = const [],
    this.ksBase = 0,
    this.aiBase = 0,
    this.attendHint,
    this.lessonPlan = const {},
    this.observations = const {},
    this.miniLessonScore,
    this.leadApproved,
  });

  final String teacherId;
  final Map<String, int> completions;
  final List<StageTestResult> tests;

  /// Platformadan oldin ko'rilgan videolar (demo yoki import).
  final int ksBase;
  final int aiBase;
  final LessonHint? attendHint;

  /// Kandidat: kun → qaysi darsga kiradi.
  final Map<int, LessonHint> lessonPlan;

  /// Band id → darsni kuzatish yozuvi.
  final Map<String, LessonObservation> observations;

  /// 13-kun mini-dars bahosi (hali baholanmagan — null).
  final int? miniLessonScore;

  /// Akademik rahbar qarori (kutilmoqda — null).
  final bool? leadApproved;

  int countOf(String id) => completions[id] ?? 0;

  /// Ko'rilgan KS video qismlari (ko'pi bilan [StageCatalog.ksParts]).
  int get ksDone {
    final n =
        ksBase +
        completions.entries
            .where(
              (e) => e.key.startsWith('candidate.') && e.key.endsWith('.video'),
            )
            .length;
    return n.clamp(0, StageCatalog.ksParts);
  }

  /// Ko'rilgan AI kursi video qismlari.
  int get aiDone {
    final n =
        aiBase +
        completions.entries
            .where((e) => e.key.endsWith('.aivideo'))
            .fold<int>(0, (s, e) => s + e.value);
    return n.clamp(0, StageCatalog.aiParts);
  }

  List<StageTestResult> testsOf(String periodKey) => [
    for (final t in tests)
      if (t.periodKey == periodKey) t,
  ];

  bool passed(String periodKey) => testsOf(periodKey).any((t) => t.passed);

  @override
  List<Object?> get props => [
    teacherId,
    completions,
    tests,
    ksBase,
    aiBase,
    attendHint,
    lessonPlan,
    observations,
    miniLessonScore,
    leadApproved,
  ];
}

/// Rejadagi band. [quota] bo'lsa — haftalik kvota ([done]/[quota]).
final class AgendaItem extends Equatable {
  const AgendaItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    this.done = 0,
    this.quota,
    this.extraType,
    this.link,
    this.agreed = true,
    this.completedElsewhere = false,
    this.periodKey,
  });

  final String id;
  final AgendaKind kind;
  final String title;
  final String detail;
  final int done;
  final int? quota;
  final ExtraLessonType? extraType;
  final String? link;
  final bool agreed;
  final bool completedElsewhere;

  /// Test bandi: qaysi kun/hafta testi.
  final String? periodKey;

  bool get isTest => kind == AgendaKind.test;
  bool get isDone => done >= (quota ?? 1);

  /// Reja ichida belgilanadi (test va boshqa bo'limdagi ishlardan tashqari).
  bool get markable => !isTest && !completedElsewhere && agreed;

  @override
  List<Object?> get props => [
    id,
    kind,
    title,
    detail,
    done,
    quota,
    extraType,
    link,
    agreed,
    completedElsewhere,
    periodKey,
  ];
}

enum CareerWarningKind {
  /// Kandidat KS videolarida rejadan orqada.
  ksBehind,

  /// KS videolari 100% emas (kandidatlik oxiri yoki assistent).
  ksIncomplete,

  /// O'tgan kun/hafta bandlari bajarilmagan.
  overdue,

  /// Etap muddati tugadi — keyingi etap yoki imtihon.
  stageOver,

  /// Guruhlar etap chegarasidan ko'p.
  groupsOverLimit,
}

final class CareerWarning extends Equatable {
  const CareerWarning(this.kind, [this.count = 0]);
  final CareerWarningKind kind;

  /// Masalan, orqada qolgan video qismlari yoki kechikkan bandlar soni.
  final int count;

  @override
  List<Object?> get props => [kind, count];
}

enum PlanDayState { done, past, today, upcoming }

/// Kandidat 14 kunlik rejasining bir kuni: mavzular, dars, bandlar holati.
final class CandidatePlanDay extends Equatable {
  const CandidatePlanDay({
    required this.spec,
    required this.date,
    required this.items,
    required this.state,
    this.lesson,
  });

  final CandidateDay spec;
  final DateTime date;
  final List<AgendaItem> items;
  final PlanDayState state;
  final LessonHint? lesson;

  int get day => spec.day;
  int get doneCount => items.where((i) => i.isDone).length;

  @override
  List<Object?> get props => [spec, date, items, state, lesson];
}

enum CandidateCriterionKind {
  /// KS videolari 100%.
  ksVideos,

  /// Kunlik testlar o'rtachasi ≥ 70%.
  testAverage,

  /// Darslarda 28 soat.
  lessonHours,

  /// Mini-dars bahosi ≥ 70.
  miniLesson,

  /// Akademik rahbar qarori.
  leadDecision,
}

/// Kandidatlikdan o'tish mezoni: [value] (yo'q — null) va [target].
final class CandidateCriterion extends Equatable {
  const CandidateCriterion(this.kind, this.value, this.target);
  final CandidateCriterionKind kind;
  final int? value;
  final int target;

  bool get met => switch (value) {
    final v? => v >= target,
    null => false,
  };

  @override
  List<Object?> get props => [kind, value, target];
}

/// Ustozning bugungi (kandidat) yoki shu haftalik (qolganlar) rejasi.
final class StageAgenda extends Equatable {
  const StageAgenda({
    required this.enrollment,
    required this.spec,
    required this.date,
    required this.dayIndex,
    required this.weekIndex,
    required this.items,
    required this.overdue,
    required this.standing,
    required this.ksDone,
    required this.aiDone,
    required this.warnings,
    required this.testPeriodKey,
    this.candidateDay,
    this.attendHint,
    this.testResults = const [],
    this.plan = const [],
    this.criteria = const [],
    this.dayScores = const {},
  });

  final CareerEnrollment enrollment;
  final StageProgramSpec spec;
  final DateTime date;

  /// Etapning nechanchi kuni (1 dan).
  final int dayIndex;
  final int weekIndex;

  /// Kandidatda — bugungi 4 band, qolganlarda — shu haftaning kvotalari.
  final List<AgendaItem> items;

  /// O'tgan kun/hafta bajarilmagan bandlari.
  final List<AgendaItem> overdue;

  /// Kvotasiz doimiy vazifalar (guruhlar, kelishilayotganlar).
  final List<StageDuty> standing;

  final int ksDone;
  final int aiDone;
  final List<CareerWarning> warnings;

  /// Joriy test davri: `candidate.d6` yoki `teacher.w3`.
  final String testPeriodKey;
  final CandidateDay? candidateDay;
  final LessonHint? attendHint;
  final List<StageTestResult> testResults;

  /// Kandidat: 14 kunlik reja (qolganlarda bo'sh).
  final List<CandidatePlanDay> plan;

  /// Kandidat: o'tish mezonlari.
  final List<CandidateCriterion> criteria;

  /// Kandidat: kun → shu kungi testning eng yaxshi bali (grafik uchun).
  final Map<int, int> dayScores;

  /// Bugungi qo'shimcha tadbir.
  String? get event => candidateDay?.event;

  String get teacherId => enrollment.teacherId;
  TeacherLevel get level => enrollment.level;
  bool get isDaily => level == TeacherLevel.candidate;

  int? get totalDays => level.durationDays;
  int get totalWeeks => spec.totalWeeks;

  /// Etap tugashiga qolgan kunlar (oxirgi etapda — null).
  int? get daysLeft => switch (totalDays) {
    final t? => (t - dayIndex + 1).clamp(0, t),
    null => null,
  };

  int get doneCount => items.where((i) => i.isDone).length;
  double get progress => items.isEmpty ? 0 : doneCount / items.length;

  AgendaItem? item(String id) =>
      [...items, ...overdue].where((i) => i.id == id).firstOrNull;

  bool get testPassed => testResults.any((t) => t.passed);

  @override
  List<Object?> get props => [
    enrollment,
    spec,
    date,
    dayIndex,
    weekIndex,
    items,
    overdue,
    standing,
    ksDone,
    aiDone,
    warnings,
    testPeriodKey,
    candidateDay,
    attendHint,
    testResults,
    plan,
    criteria,
    dayScores,
  ];
}

/// Rejani tuzadi: etap + boshlangan kun + bajarilganlar → bugungi bandlar.
/// Sof funksiya — UI ham, admin ham, test ham bir xil natija oladi.
abstract final class ProgramEngine {
  static int dayIndexOf(DateTime stageStart, DateTime now) {
    final d = now.dateOnly.difference(stageStart.dateOnly).inDays + 1;
    return d < 1 ? 1 : d;
  }

  static String dayKey(int day) => 'candidate.d$day';
  static String weekKey(TeacherLevel l, int week) => '${l.name}.w$week';

  static StageAgenda build({
    required CareerEnrollment enrollment,
    required CareerProgress progress,
    required DateTime now,
  }) {
    final level = enrollment.level;
    final spec = StageCatalog.of(level);
    final day = dayIndexOf(enrollment.stageStart, now);
    final week = (day - 1) ~/ 7 + 1;
    final warnings = <CareerWarning>[];

    if (level == TeacherLevel.candidate) {
      final last = StageCatalog.candidateDays.length;
      final today = day.clamp(1, last);
      List<AgendaItem> dayItems(int d) => _candidateDay(
        spec,
        d,
        progress,
        progress.lessonPlan[d] ?? (d == today ? progress.attendHint : null),
      );
      final items = dayItems(today);
      final overdue = [
        for (var d = 1; d < today; d++) ...dayItems(d).where((i) => !i.isDone),
      ];
      final plan = [
        for (final c in StageCatalog.candidateDays)
          () {
            final its = c.day == today ? items : dayItems(c.day);
            final done = its.every((i) => i.isDone);
            return CandidatePlanDay(
              spec: c,
              date: enrollment.stageStart.dateOnly.add(
                Duration(days: c.day - 1),
              ),
              items: its,
              lesson:
                  progress.lessonPlan[c.day] ??
                  (c.day == today ? progress.attendHint : null),
              state: done
                  ? PlanDayState.done
                  : c.day < today
                  ? PlanDayState.past
                  : c.day == today
                  ? PlanDayState.today
                  : PlanDayState.upcoming,
            );
          }(),
      ];
      final ks = progress.ksDone;
      if (day >= last && ks < StageCatalog.ksParts) {
        warnings.add(
          CareerWarning(
            CareerWarningKind.ksIncomplete,
            StageCatalog.ksParts - ks,
          ),
        );
      } else if (ks < today - 1) {
        warnings.add(CareerWarning(CareerWarningKind.ksBehind, today - 1 - ks));
      }
      if (overdue.isNotEmpty) {
        warnings.add(CareerWarning(CareerWarningKind.overdue, overdue.length));
      }
      if (day > last) {
        warnings.add(const CareerWarning(CareerWarningKind.stageOver));
      }
      final key = dayKey(today);
      return StageAgenda(
        enrollment: enrollment,
        spec: spec,
        date: now.dateOnly,
        dayIndex: day,
        weekIndex: week,
        items: items,
        overdue: overdue,
        standing: const [],
        ksDone: ks,
        aiDone: progress.aiDone,
        warnings: warnings,
        testPeriodKey: key,
        candidateDay: StageCatalog.candidateDays[today - 1],
        attendHint: progress.lessonPlan[today] ?? progress.attendHint,
        testResults: progress.testsOf(key),
        plan: plan,
        criteria: _criteria(progress, plan),
        dayScores: {
          for (var d = 1; d <= last; d++)
            if (progress.testsOf(dayKey(d)) case final ts when ts.isNotEmpty)
              d: ts.map((t) => t.score).reduce((a, b) => a > b ? a : b),
        },
      );
    }

    // Haftalik etaplar.
    final weeks = spec.totalWeeks;
    final current = weeks == 0 ? week : week.clamp(1, weeks);
    final items = _week(spec, level, current, progress);
    final overdue = current > 1
        ? _week(
            spec,
            level,
            current - 1,
            progress,
          ).where((i) => !i.isDone && (i.markable || i.isTest)).toList()
        : <AgendaItem>[];
    if (progress.ksDone < StageCatalog.ksParts &&
        level == TeacherLevel.assistant) {
      warnings.add(
        CareerWarning(
          CareerWarningKind.ksIncomplete,
          StageCatalog.ksParts - progress.ksDone,
        ),
      );
    }
    if (overdue.isNotEmpty) {
      warnings.add(CareerWarning(CareerWarningKind.overdue, overdue.length));
    }
    if (level.durationDays case final d? when day > d) {
      warnings.add(const CareerWarning(CareerWarningKind.stageOver));
    }
    if (enrollment.groupCount > level.maxGroups) {
      warnings.add(
        CareerWarning(
          CareerWarningKind.groupsOverLimit,
          enrollment.groupCount - level.maxGroups,
        ),
      );
    }
    final key = weekKey(level, current);
    return StageAgenda(
      enrollment: enrollment,
      spec: spec,
      date: now.dateOnly,
      dayIndex: day,
      weekIndex: week,
      items: items,
      overdue: overdue,
      standing: [
        for (final d in spec.duties)
          if (d.perWeek == null) d,
      ],
      ksDone: progress.ksDone,
      aiDone: progress.aiDone,
      warnings: warnings,
      testPeriodKey: key,
      testResults: progress.testsOf(key),
    );
  }

  static List<CandidateCriterion> _criteria(
    CareerProgress p,
    List<CandidatePlanDay> plan,
  ) {
    final best = <String, int>{};
    for (final t in p.tests) {
      if (!t.periodKey.startsWith('candidate.d')) continue;
      final b = best[t.periodKey];
      if (b == null || t.score > b) best[t.periodKey] = t.score;
    }
    final lessons = plan
        .expand((d) => d.items)
        .where((i) => i.kind == AgendaKind.attendLesson && i.isDone)
        .length;
    return [
      CandidateCriterion(
        CandidateCriterionKind.ksVideos,
        (p.ksDone * 100 / StageCatalog.ksParts).round(),
        100,
      ),
      CandidateCriterion(
        CandidateCriterionKind.testAverage,
        best.isEmpty
            ? null
            : (best.values.fold<int>(0, (s, v) => s + v) / best.length).round(),
        StageCatalog.passScore,
      ),
      CandidateCriterion(
        CandidateCriterionKind.lessonHours,
        lessons * StageCatalog.attendHours,
        StageCatalog.candidateLessonHours,
      ),
      CandidateCriterion(
        CandidateCriterionKind.miniLesson,
        p.miniLessonScore,
        StageCatalog.miniLessonPass,
      ),
      CandidateCriterion(
        CandidateCriterionKind.leadDecision,
        switch (p.leadApproved) {
          true => 1,
          false => 0,
          null => null,
        },
        1,
      ),
    ];
  }

  static List<AgendaItem> _candidateDay(
    StageProgramSpec spec,
    int day,
    CareerProgress p,
    LessonHint? hint,
  ) {
    final plan = StageCatalog.candidateDays[day - 1];
    final key = dayKey(day);
    return [
      for (final d in spec.duties)
        AgendaItem(
          id: '$key.${d.id}',
          kind: d.kind,
          title: switch (d.kind) {
            AgendaKind.attendLesson when plan.miniLesson =>
              'B. Mini-dars (15 daqiqa)',
            AgendaKind.test => 'D. ${plan.testTitle}',
            _ => d.title,
          },
          detail: switch (d.kind) {
            AgendaKind.video =>
              '$day/${StageCatalog.ksParts}-qism: ${plan.videoTopic}',
            AgendaKind.methodology => plan.methodologyTopic,
            AgendaKind.attendLesson => switch (hint) {
              final h? when h.miniLesson =>
                '${h.groupCode}, ${h.room}, soat ${_hhmm(h.startsAt)} · '
                    'baholaydi: ${h.teacherName}${_levelOf(h)}',
              final h? =>
                '${h.teacherName}${_levelOf(h)} · ${h.groupCode} · '
                    '${h.room} · ${_hhmm(h.startsAt)}'
                    '${h.endsAt == null ? '' : '–${_hhmm(h.endsAt!)}'}',
              null => d.detail,
            },
            AgendaKind.test =>
              '${plan.questionCount} ta savol, o\'tish '
                  '${StageCatalog.passScore}%',
            _ => d.detail,
          },
          done: d.kind == AgendaKind.test
              ? (p.passed(key) ? 1 : 0)
              : p.countOf('$key.${d.id}').clamp(0, 1),
          periodKey: d.kind == AgendaKind.test ? key : null,
        ),
    ];
  }

  static List<AgendaItem> _week(
    StageProgramSpec spec,
    TeacherLevel level,
    int week,
    CareerProgress p,
  ) {
    final key = weekKey(level, week);
    return [
      for (final d in spec.weekly)
        // AI videolari tugagan bo'lsa, o'qituvchida bu band chiqmaydi.
        if (!(d.kind == AgendaKind.aiCourseVideo &&
            level != TeacherLevel.assistant &&
            p.aiDone >= StageCatalog.aiParts))
          AgendaItem(
            id: '$key.${d.id}',
            kind: d.kind,
            title: d.kind == AgendaKind.extraLesson
                ? '${d.title}: ${_extraName(_extraOf(week))}'
                : d.title,
            detail: d.detail,
            quota: d.perWeek,
            done: d.kind == AgendaKind.test
                ? (p.passed(key) ? 1 : 0)
                : p.countOf('$key.${d.id}').clamp(0, d.perWeek!),
            extraType: d.kind == AgendaKind.extraLesson ? _extraOf(week) : null,
            link: d.link,
            agreed: d.agreed,
            completedElsewhere: d.completedElsewhere,
            periodKey: d.kind == AgendaKind.test ? key : null,
          ),
    ];
  }

  static String _levelOf(LessonHint h) => switch (h.teacherLevel) {
    final l? => ' (${l.title})',
    null => '',
  };

  static String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';

  static ExtraLessonType _extraOf(int week) =>
      StageCatalog.extraRotation[(week - 1) %
          StageCatalog.extraRotation.length];

  static String _extraName(ExtraLessonType t) => switch (t) {
    ExtraLessonType.catchUp => 'qolib ketganlar',
    ExtraLessonType.masterClass => 'master-klass',
    ExtraLessonType.lateJoiner => 'keyin kelganlar',
    ExtraLessonType.substitute => 'zamena',
    ExtraLessonType.coworking => 'kovorking',
  };
}
