import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../organization/teacher_level.dart';
import '../teachers/teacher_records.dart';
import '../teachers/teacher_repository.dart';
import 'development.dart';
import 'discipline.dart';
import 'promotion.dart';

/// Ustoz ilovasining "Rivojlanish" bo'limi: o'z darajasi, KPI, rejasi va
/// intizom ishlari. Ustoz faqat o'z yozuvlari bilan ishlaydi — use case
/// har doim `by.id` ni egasi bilan solishtiradi.

/// Matnli maydon: bo'sh emas va kamida [min] belgi.
Map<String, ValidationReason> _text(String field, String? v, int min) {
  final t = v?.trim() ?? '';
  return {
    if (t.isEmpty)
      field: ValidationReason.empty
    else if (t.length < min)
      field: ValidationReason.tooShort,
  };
}

// ------------------------------------------------------------------ daraja

/// "Daraja" bo'limi: daraja yo'li va oxirgi ariza (talablar, tavsiyalar).
final class MyLevel extends Equatable {
  const MyLevel({
    required this.current,
    required this.since,
    required this.steps,
    this.application,
  });

  final TeacherLevel current;
  final DateTime since;
  final List<LevelStep> steps;

  /// Ochiq ariza, bo'lmasa — eng oxirgi ko'rib chiqilgan ariza.
  final PromotionApplication? application;

  LevelStep? get next =>
      steps.where((s) => s.state == LevelStepState.next).firstOrNull;

  @override
  List<Object?> get props => [current, since, steps, application];
}

final class GetMyLevel {
  const GetMyLevel(this._teachers, this._records, this._promotion);
  final TeacherRepository _teachers;
  final TeacherRecordsRepository _records;
  final PromotionRepository _promotion;

  Future<Result<MyLevel>> call(AppUser me) async {
    final profile = await _teachers.profile(me.id);
    if (profile.failureOrNull case final f?) return Result.err(f);
    final history = await _records.levelHistory(me.id);
    if (history.failureOrNull case final f?) return Result.err(f);
    final apps = await _promotion.applications();
    if (apps.failureOrNull case final f?) return Result.err(f);

    final mine = apps.valueOrNull!.where((a) => a.teacherId == me.id).toList()
      ..sort((a, b) {
        if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
        return b.submittedAt.compareTo(a.submittedAt);
      });
    final app = mine.firstOrNull;
    final p = profile.valueOrNull!;
    return Result.ok(
      MyLevel(
        current: p.summary.level,
        since: p.levelSince,
        steps: LevelPath.build(
          current: p.summary.level,
          milestones: history.valueOrNull!,
          application: app != null && app.isOpen
              ? app.toLevelApplication()
              : null,
        ),
        application: app,
      ),
    );
  }
}

// --------------------------------------------------------------------- KPI

extension KpiTrend on KpiReport {
  /// Oxirgi ikki yakunlangan oy farqi.
  double? get delta {
    final f = finalized;
    if (f.length < 2) return null;
    return ((f.last.score! - f[f.length - 2].score!) * 10).roundToDouble() / 10;
  }
}

// ------------------------------------------------------------------- reja

extension GoalReview on DevelopmentGoal {
  /// Ustoz dalil yubordi — mentor yoki metodist tasdig'i kutilmoqda.
  bool get evidenceSubmitted =>
      status == GoalStatus.inProgress && evidenceNote != null;
}

/// Ustoz maqsad dalilini yuboradi (tasdiqlash — faqat mentor/metodist).
abstract interface class GoalEvidenceRepository {
  Future<Result<PlanOverview>> submitEvidence(
    String teacherId,
    String goalId,
    String note, {
    required AppUser by,
  });
}

final class GetMyPlan {
  const GetMyPlan(this._repo);
  final DevelopmentRepository _repo;

  /// Maqsadlar muddati bo'yicha.
  Future<Result<DevelopmentPlan>> call(AppUser me) async =>
      (await _repo.plan(me.id)).map(
        (o) => DevelopmentPlan(
          year: o.plan.year,
          quarter: o.plan.quarter,
          goals: [...o.plan.goals]
            ..sort((a, b) => a.dueDate.compareTo(b.dueDate)),
          mentorName: o.plan.mentorName,
          mentorNote: o.plan.mentorNote,
          nextMeeting: o.plan.nextMeeting,
        ),
      );
}

Future<Result<DevelopmentGoal>> _ownGoal(
  DevelopmentRepository repo,
  AppUser by,
  String goalId,
) async {
  final current = await repo.plan(by.id);
  if (current.failureOrNull case final f?) return Result.err(f);
  final goal = current.valueOrNull!.plan.goals
      .where((g) => g.id == goalId)
      .firstOrNull;
  // Boshqa ustozning maqsadi ustoz rejasida topilmaydi.
  return goal == null ? const Result.err(NotFoundFailure()) : Result.ok(goal);
}

/// Boshlanmagan → Bajarilmoqda (o'z maqsadi).
final class StartOwnGoal {
  const StartOwnGoal(this._repo);
  final DevelopmentRepository _repo;

  Future<Result<PlanOverview>> call(
    String goalId, {
    required AppUser by,
  }) async {
    final goal = await _ownGoal(_repo, by, goalId);
    if (goal.failureOrNull case final f?) return Result.err(f);
    final g = goal.valueOrNull!;
    if (g.status != GoalStatus.notStarted) {
      return Result.err(
        InvalidTransitionFailure(g.status, GoalStatus.inProgress),
      );
    }
    return _repo.setGoalStatus(by.id, goalId, GoalStatus.inProgress, by: by);
  }
}

/// Dalilni tekshiruvga yuborish. Maqsad "Bajarilmoqda"da qoladi va admin
/// "Rivojlanish" sahifasida tasdiq kutayotgan bo'lib ko'rinadi.
final class SubmitGoalEvidence {
  const SubmitGoalEvidence(this._plans, this._evidence);
  final DevelopmentRepository _plans;
  final GoalEvidenceRepository _evidence;

  static const noteField = 'goalSubmitNote';
  static const noteMin = ChangeGoalStatus.noteMin;

  Map<String, ValidationReason> validate(String note) =>
      _text(noteField, note, noteMin);

  Future<Result<PlanOverview>> call(
    String goalId,
    String note, {
    required AppUser by,
  }) async {
    final goal = await _ownGoal(_plans, by, goalId);
    if (goal.failureOrNull case final f?) return Result.err(f);
    final g = goal.valueOrNull!;
    if (g.status != GoalStatus.inProgress) {
      return Result.err(
        InvalidTransitionFailure(g.status, GoalStatus.approved),
      );
    }
    if (g.evidenceSubmitted) {
      return const Result.err(RuleFailure(GrowthRule.evidenceAlreadySent));
    }
    final errors = validate(note);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _evidence.submitEvidence(by.id, goalId, note.trim(), by: by);
  }
}

// ----------------------------------------------------------------- intizom

/// Ustozning intizom ishlari: faollari tepada, keyin eng yangisi.
final class GetMyDisciplineCases {
  const GetMyDisciplineCases(this._repo);
  final DisciplineRepository _repo;

  Future<Result<List<DisciplineCase>>> call(AppUser me) async =>
      (await _repo.cases()).map(
        (list) =>
            list.where((c) => c.teacherId == me.id).toList()..sort((a, b) {
              final aw = _waitsForTeacher(a), bw = _waitsForTeacher(b);
              if (aw != bw) return aw ? -1 : 1;
              return b.openedAt.compareTo(a.openedAt);
            }),
      );

  static bool _waitsForTeacher(DisciplineCase c) =>
      c.status == DisciplineStatus.explanationRequested ||
      c.status == DisciplineStatus.decided;
}

/// Ish holati va egasini tekshiradi.
Future<Result<DisciplineCase>> _ownCase(
  DisciplineRepository repo,
  String id,
  AppUser by,
  DisciplineStatus next,
) async {
  final current = await repo.caseById(id);
  if (current.failureOrNull case final f?) return Result.err(f);
  final c = current.valueOrNull!;
  if (c.teacherId != by.id) return const Result.err(PermissionDeniedFailure());
  if (!c.status.canTransitionTo(next)) {
    return Result.err(InvalidTransitionFailure(c.status, next));
  }
  return Result.ok(c);
}

/// Ustoz tushuntirishini o'zi yozadi — muddat ichida.
final class SubmitOwnExplanation {
  const SubmitOwnExplanation(this._repo, this._clock);
  final DisciplineRepository _repo;
  final Clock _clock;

  static const field = 'ownDisciplineExplanation';
  static const min = 20;

  Map<String, ValidationReason> validate(String text) =>
      _text(field, text, min);

  Future<Result<DisciplineCase>> call(
    String id,
    String text, {
    required AppUser by,
  }) async {
    final own = await _ownCase(
      _repo,
      id,
      by,
      DisciplineStatus.explanationReceived,
    );
    if (own.failureOrNull case final f?) return Result.err(f);
    if (own.valueOrNull!.explanationOverdue(_clock.now())) {
      return const Result.err(
        RuleFailure(DisciplineRule.explanationDeadlinePassed),
      );
    }
    final errors = validate(text);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.recordExplanation(id, text.trim(), by: by);
  }
}

/// Qarorga e'tiroz: [DisciplineCase.appealWorkDays] ish kuni ichida,
/// "Chora yo'q" bo'lmasa.
final class AppealOwnDecision {
  const AppealOwnDecision(this._repo, this._clock);
  final DisciplineRepository _repo;
  final Clock _clock;

  static const field = 'ownDisciplineAppeal';
  static const min = 20;

  Map<String, ValidationReason> validate(String note) =>
      _text(field, note, min);

  Future<Result<DisciplineCase>> call(
    String id,
    String note, {
    required AppUser by,
  }) async {
    final own = await _ownCase(_repo, id, by, DisciplineStatus.appealed);
    if (own.failureOrNull case final f?) return Result.err(f);
    final c = own.valueOrNull!;
    if (c.measure == DisciplineMeasure.none) {
      return const Result.err(RuleFailure(DisciplineRule.nothingToAppeal));
    }
    if (!c.appealOpen(_clock.now())) {
      return const Result.err(RuleFailure(DisciplineRule.appealWindowClosed));
    }
    final errors = validate(note);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.appeal(id, note.trim(), by: by);
  }
}
