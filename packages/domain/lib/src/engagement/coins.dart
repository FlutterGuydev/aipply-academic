import 'package:equatable/equatable.dart';

import '../academic/calendar.dart';
import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../lessons/lesson_status.dart';
import '../organization/teacher_level.dart';
import '../teachers/teacher.dart';
import '../teachers/teacher_repository.dart';
import 'engagement_access.dart';
import 'engagement_repository.dart';

/// Tanga qayerdan keladi (TZ 4.7: dedlaynni o'z vaqtida bajarish).
enum CoinSource { lessonReport, task, preparation }

/// Topshirish vaqti dedlaynga nisbatan.
enum CoinOutcome { early, onTime, late }

/// Tanga qoidalari jadvali. Qiymatlar 0..[max] oralig'ida.
final class CoinRules extends Equatable {
  const CoinRules({
    this.reportFast = 15,
    this.reportOnTime = 10,
    this.taskEarly = 15,
    this.taskOnTime = 10,
    this.preparationDone = 5,
  });

  /// Hisobot dars tugagach [fastReportWindow] ichida yuborilsa.
  final int reportFast;

  /// Hisobot shu kuni 23:00 gacha yuborilsa.
  final int reportOnTime;

  /// Vazifa dedlayndan kamida [earlyTaskLead] oldin topshirilsa.
  final int taskEarly;

  /// Vazifa dedlayngacha topshirilsa.
  final int taskOnTime;

  /// Tayyorgarlik chek-listi muddatigacha to'liq bajarilsa.
  final int preparationDone;

  static const max = 100;
  static const fastReportWindow = Duration(hours: 2);
  static const earlyTaskLead = Duration(hours: 24);

  static const reportFastField = 'reportFast';
  static const reportOnTimeField = 'reportOnTime';
  static const taskEarlyField = 'taskEarly';
  static const taskOnTimeField = 'taskOnTime';
  static const preparationField = 'preparationDone';

  Map<String, int> get asMap => {
    reportFastField: reportFast,
    reportOnTimeField: reportOnTime,
    taskEarlyField: taskEarly,
    taskOnTimeField: taskOnTime,
    preparationField: preparationDone,
  };

  /// Kech topshirilgan ish tanga bermaydi.
  CoinEntry score(CoinActivity a) {
    final late = a.doneAt.isAfter(a.deadline);
    final (outcome, coins) = switch (a.source) {
      _ when late => (CoinOutcome.late, 0),
      CoinSource.lessonReport
          when a.startedFrom != null &&
              !a.doneAt.isAfter(a.startedFrom!.add(fastReportWindow)) =>
        (CoinOutcome.early, reportFast),
      CoinSource.lessonReport => (CoinOutcome.onTime, reportOnTime),
      CoinSource.task
          when !a.doneAt.isAfter(a.deadline.subtract(earlyTaskLead)) =>
        (CoinOutcome.early, taskEarly),
      CoinSource.task => (CoinOutcome.onTime, taskOnTime),
      CoinSource.preparation => (CoinOutcome.onTime, preparationDone),
    };
    return CoinEntry(activity: a, outcome: outcome, coins: coins);
  }

  @override
  List<Object?> get props => [
    reportFast,
    reportOnTime,
    taskEarly,
    taskOnTime,
    preparationDone,
  ];
}

/// Dedlaynli bitta bajarilgan ish (hisobot, vazifa, tayyorgarlik).
final class CoinActivity extends Equatable {
  const CoinActivity({
    required this.teacherId,
    required this.source,
    required this.title,
    required this.doneAt,
    required this.deadline,
    this.startedFrom,
  });

  final String teacherId;
  final CoinSource source;

  /// "PE-11, 12-dars hisoboti", "Haftalik bilim testi".
  final String title;
  final DateTime doneAt;
  final DateTime deadline;

  /// Hisobot uchun — dars tugagan vaqt ("tezkor hisobot" shundan sanaladi).
  final DateTime? startedFrom;

  @override
  List<Object?> get props => [
    teacherId,
    source,
    title,
    doneAt,
    deadline,
    startedFrom,
  ];
}

/// Tanga daftaridagi yozuv.
final class CoinEntry extends Equatable {
  const CoinEntry({
    required this.activity,
    required this.outcome,
    required this.coins,
  });

  final CoinActivity activity;
  final CoinOutcome outcome;
  final int coins;

  @override
  List<Object?> get props => [activity, outcome, coins];
}

/// Reytingdagi bitta qator.
final class CoinStanding extends Equatable {
  const CoinStanding({
    required this.teacherId,
    required this.name,
    required this.initials,
    required this.level,
    required this.branchId,
    required this.coins,
    required this.onTime,
    required this.late,
    required this.rank,
  });

  final String teacherId;
  final String name;
  final String initials;
  final TeacherLevel level;
  final String branchId;
  final int coins;

  /// O'z vaqtida (erta yoki muddatida) bajarilgan ishlar soni.
  final int onTime;
  final int late;
  final int rank;

  int get total => onTime + late;

  @override
  List<Object?> get props => [
    teacherId,
    name,
    initials,
    level,
    branchId,
    coins,
    onTime,
    late,
    rank,
  ];
}

/// Tasdiqlangan "Oy ustozi".
final class TeacherOfMonth extends Equatable {
  const TeacherOfMonth({
    required this.month,
    required this.teacherId,
    required this.teacherName,
    required this.coins,
    required this.reward,
    required this.confirmedBy,
    required this.confirmedAt,
  });

  final DateTime month;
  final String teacherId;
  final String teacherName;
  final int coins;

  /// "100 $ lik abonement" — mukofot hali kelishilmoqda (TZ 6-bo'lim).
  final String reward;
  final String confirmedBy;
  final DateTime confirmedAt;

  static const defaultReward = "100 \$ lik abonement (kelishilmoqda)";

  @override
  List<Object?> get props => [
    month,
    teacherId,
    teacherName,
    coins,
    reward,
    confirmedBy,
    confirmedAt,
  ];
}

/// Oy bo'yicha tangalar: reyting, daftar, "Oy ustozi".
final class CoinBoard extends Equatable {
  const CoinBoard({
    required this.month,
    required this.now,
    required this.rules,
    required this.standings,
    required this.entries,
    this.teacherOfMonth,
  });

  final DateTime month;
  final DateTime now;
  final CoinRules rules;
  final List<CoinStanding> standings;

  /// Yangidan eskiga.
  final List<CoinEntry> entries;
  final TeacherOfMonth? teacherOfMonth;

  bool get monthFinished => !EngagementDates.next(month).isAfter(now);

  /// Tanga yig'gan birinchi ustoz — "Oy ustozi" nomzodi.
  CoinStanding? get leader => standings.where((s) => s.coins > 0).firstOrNull;

  bool get canConfirm =>
      monthFinished && teacherOfMonth == null && leader != null;

  CoinStanding? standingOf(String teacherId) =>
      standings.where((s) => s.teacherId == teacherId).firstOrNull;

  List<CoinEntry> entriesOf(String teacherId) => [
    for (final e in entries)
      if (e.activity.teacherId == teacherId) e,
  ];

  @override
  List<Object?> get props => [
    month,
    now,
    rules,
    standings,
    entries,
    teacherOfMonth,
  ];
}

/// Oy reytingini yig'adi: darslar hisobotlari va tayyorgarligi (jadvaldan),
/// vazifalar (topshirish vaqti bilan) va faol ustozlar ro'yxati.
final class GetCoinBoard {
  const GetCoinBoard(this._repo, this._calendar, this._teachers, this._clock);

  final EngagementRepository _repo;
  final LessonCalendarRepository _calendar;
  final TeacherRepository _teachers;
  final Clock _clock;

  Future<Result<CoinBoard>> call({DateTime? month, String? branchId}) async {
    final now = _clock.now();
    final from = EngagementDates.monthOf(month ?? now);
    final to = EngagementDates.next(from);
    final (rulesR, lessonsR, tasksR, teachersR, tomR) = await (
      _repo.coinRules(),
      _calendar.between(from, to, branchId: branchId),
      _repo.taskSubmissions(from, to),
      _teachers.teachers(),
      _repo.teacherOfMonth(from),
    ).wait;
    final failure =
        rulesR.failureOrNull ??
        lessonsR.failureOrNull ??
        tasksR.failureOrNull ??
        teachersR.failureOrNull ??
        tomR.failureOrNull;
    if (failure != null) return Result.err(failure);
    final rules = rulesR.valueOrNull!;
    final teachers = [
      for (final t in teachersR.valueOrNull!)
        if (t.status == TeacherStatus.active &&
            (branchId == null || t.branchId == branchId))
          t,
    ];
    final ids = {for (final t in teachers) t.id};
    final activities = <CoinActivity>[
      ...activitiesFromLessons(lessonsR.valueOrNull!, now),
      for (final s in tasksR.valueOrNull!)
        if (!s.submittedAt.isAfter(now))
          CoinActivity(
            teacherId: s.teacherId,
            source: CoinSource.task,
            title: s.title,
            doneAt: s.submittedAt,
            deadline: s.deadline,
          ),
    ].where((a) => ids.contains(a.teacherId));
    final entries = [for (final a in activities) rules.score(a)]
      ..sort((a, b) => b.activity.doneAt.compareTo(a.activity.doneAt));
    return Result.ok(
      CoinBoard(
        month: from,
        now: now,
        rules: rules,
        standings: rank(teachers, entries),
        entries: entries,
        teacherOfMonth: tomR.valueOrNull,
      ),
    );
  }

  /// Hisobotlar (yuborilgan vaqti bilan) va to'liq bajarilgan tayyorgarlik.
  static List<CoinActivity> activitiesFromLessons(
    List<CalendarLesson> lessons,
    DateTime now,
  ) => [
    for (final l in lessons)
      if (l.status != LessonStatus.cancelled) ...[
        if (l.report case final r? when !r.submittedAt.isAfter(now))
          CoinActivity(
            teacherId: l.lesson.teacherId,
            source: CoinSource.lessonReport,
            title:
                '${l.lesson.groupCode}, ${l.lesson.lessonNumber}-dars '
                'hisoboti',
            doneAt: r.submittedAt,
            deadline: l.lesson.reportDeadline,
            startedFrom: l.lesson.endsAt,
          ),
        if (l.lesson.preparation case final p?
            when p.total > 0 && p.done >= p.total)
          CoinActivity(
            teacherId: l.lesson.teacherId,
            source: CoinSource.preparation,
            title:
                '${l.lesson.groupCode}, ${l.lesson.lessonNumber}-darsga '
                'tayyorgarlik',
            // Chek-list to'liq — muddatgacha bajarilgan deb hisoblanadi.
            doneAt: p.deadline,
            deadline: p.deadline,
          ),
      ],
  ];

  /// Ko'p tanga → yuqori o'rin; teng bo'lsa — kam kechikkan, keyin ism.
  static List<CoinStanding> rank(
    List<TeacherSummary> teachers,
    List<CoinEntry> entries,
  ) {
    final rows =
        [
          for (final t in teachers)
            () {
              final mine = entries.where((e) => e.activity.teacherId == t.id);
              return (
                t: t,
                coins: mine.fold(0, (s, e) => s + e.coins),
                onTime: mine.where((e) => e.outcome != CoinOutcome.late).length,
                late: mine.where((e) => e.outcome == CoinOutcome.late).length,
              );
            }(),
        ]..sort((a, b) {
          final byCoins = b.coins.compareTo(a.coins);
          if (byCoins != 0) return byCoins;
          final byLate = a.late.compareTo(b.late);
          return byLate != 0 ? byLate : a.t.fullName.compareTo(b.t.fullName);
        });
    return [
      for (final (i, r) in rows.indexed)
        CoinStanding(
          teacherId: r.t.id,
          name: r.t.fullName,
          initials: r.t.initials,
          level: r.t.level,
          branchId: r.t.branchId,
          coins: r.coins,
          onTime: r.onTime,
          late: r.late,
          rank: i + 1,
        ),
    ];
  }
}

/// Yakunlangan oyning yetakchisini "Oy ustozi" deb tasdiqlaydi.
final class ConfirmTeacherOfMonth {
  const ConfirmTeacherOfMonth(this._repo, this._clock);

  final EngagementRepository _repo;
  final Clock _clock;

  Future<Result<TeacherOfMonth>> call(
    CoinBoard board, {
    required AppUser by,
  }) async {
    if (!by.role.canManageEngagement) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (!board.monthFinished) {
      return const Result.err(RuleFailure(EngagementRule.monthNotFinished));
    }
    if (board.teacherOfMonth != null) {
      return const Result.err(RuleFailure(EngagementRule.alreadyConfirmed));
    }
    final leader = board.leader;
    if (leader == null) {
      return const Result.err(RuleFailure(EngagementRule.noCandidate));
    }
    return _repo.confirmTeacherOfMonth(
      TeacherOfMonth(
        month: board.month,
        teacherId: leader.teacherId,
        teacherName: leader.name,
        coins: leader.coins,
        reward: TeacherOfMonth.defaultReward,
        confirmedBy: by.fullName,
        confirmedAt: _clock.now(),
      ),
      by: by,
    );
  }
}

/// Tanga qoidalarini saqlaydi (har biri 0..100).
final class SaveCoinRules {
  const SaveCoinRules(this._repo);

  final EngagementRepository _repo;

  Future<Result<CoinRules>> call(
    Map<String, int?> values, {
    required AppUser by,
  }) async {
    if (!by.role.canManageEngagement) {
      return const Result.err(PermissionDeniedFailure());
    }
    final errors = <String, ValidationReason>{
      for (final MapEntry(:key, :value) in values.entries)
        if (value == null)
          key: ValidationReason.empty
        else if (value < 0 || value > CoinRules.max)
          key: ValidationReason.invalidFormat,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final rules = CoinRules(
      reportFast: values[CoinRules.reportFastField] ?? 15,
      reportOnTime: values[CoinRules.reportOnTimeField] ?? 10,
      taskEarly: values[CoinRules.taskEarlyField] ?? 15,
      taskOnTime: values[CoinRules.taskOnTimeField] ?? 10,
      preparationDone: values[CoinRules.preparationField] ?? 5,
    );
    return _repo.saveCoinRules(rules, by: by);
  }
}
