import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../auth/user_role.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../teachers/teacher_records.dart';

/// Rivojlanish moduli qoidalari (matn — taqdimot qatlamida).
enum GrowthRule {
  /// Bir chorakda ko'pi bilan [AddDevelopmentGoal.maxGoals] ta maqsad.
  goalLimit,

  /// Dalil allaqachon yuborilgan — mentor tasdig'i kutilmoqda.
  evidenceAlreadySent,
}

/// Kim nimani qila oladi (Rivojlanish).
extension GrowthAccess on UserRole {
  /// Maqsad qo'shish, mentor izohi va suhbat sanasi.
  bool get canPlanGrowth => isStaff || this == UserRole.mentor;

  /// Maqsadni tasdiqlash — mentor, metodist yoki akademik rahbar.
  /// Ustoz o'z maqsadini o'zi tasdiqlay olmaydi.
  bool get canApproveGoals =>
      this == UserRole.mentor ||
      this == UserRole.methodist ||
      this == UserRole.academicLead;
}

enum PlanHealth {
  /// Maqsad hali qo'yilmagan.
  noGoals,

  /// Muddati o'tgan, tasdiqlanmagan maqsad bor.
  behind,
  onTrack,

  /// Hamma maqsad tasdiqlangan.
  completed,
}

/// Ro'yxatdagi bitta ustozning choraklik rejasi.
final class PlanOverview extends Equatable {
  const PlanOverview({
    required this.teacherId,
    required this.teacherName,
    required this.initials,
    required this.branchId,
    required this.plan,
  });

  final String teacherId;
  final String teacherName;
  final String initials;
  final String branchId;
  final DevelopmentPlan plan;

  int get done => plan.approvedCount;
  int get total => plan.goals.length;
  double get progress => total == 0 ? 0 : done / total;

  List<DevelopmentGoal> overdueGoals(DateTime now) => [
    for (final g in plan.goals)
      if (g.status != GoalStatus.approved && g.dueDate.isBefore(now.dateOnly))
        g,
  ];

  PlanHealth health(DateTime now) => total == 0
      ? PlanHealth.noGoals
      : done == total
      ? PlanHealth.completed
      : overdueGoals(now).isNotEmpty
      ? PlanHealth.behind
      : PlanHealth.onTrack;

  @override
  List<Object?> get props => [teacherId, teacherName, initials, branchId, plan];
}

/// "Rivojlanish" bosh sahifasi: barcha rejalar va ko'rsatkichlar.
final class GrowthOverview extends Equatable {
  const GrowthOverview({required this.plans, required this.now});

  final List<PlanOverview> plans;
  final DateTime now;

  int get withPlan => plans.where((p) => p.total > 0).length;
  int get goalsTotal => plans.fold(0, (s, p) => s + p.total);
  int get goalsDone => plans.fold(0, (s, p) => s + p.done);
  double get completion => goalsTotal == 0 ? 0 : goalsDone / goalsTotal;
  int get overdueGoals =>
      plans.fold(0, (s, p) => s + p.overdueGoals(now).length);

  /// Shu haftada (dushanba–yakshanba) bo'ladigan mentor suhbatlari.
  int get meetingsThisWeek {
    final start = now.dateOnly.subtract(Duration(days: now.weekday - 1));
    final end = start.add(const Duration(days: 7));
    return plans.where((p) {
      final m = p.plan.nextMeeting;
      return m != null && !m.isBefore(start) && m.isBefore(end);
    }).length;
  }

  GrowthOverview forBranch(String? branchId) => branchId == null
      ? this
      : GrowthOverview(
          plans: plans.where((p) => p.branchId == branchId).toList(),
          now: now,
        );

  @override
  List<Object?> get props => [plans, now];
}

final class NewGoal extends Equatable {
  const NewGoal({
    required this.title,
    required this.evidence,
    required this.dueDate,
  });

  final String title;
  final String evidence;
  final DateTime dueDate;

  @override
  List<Object?> get props => [title, evidence, dueDate];
}

abstract interface class DevelopmentRepository {
  /// Joriy chorak: faol va moslashuvdagi ustozlar rejalari.
  Future<Result<List<PlanOverview>>> plans();
  Future<Result<PlanOverview>> plan(String teacherId);
  Future<Result<PlanOverview>> addGoal(
    String teacherId,
    NewGoal goal, {
    required AppUser by,
  });
  Future<Result<PlanOverview>> setGoalStatus(
    String teacherId,
    String goalId,
    GoalStatus next, {
    String? evidenceNote,
    required AppUser by,
  });
  Future<Result<PlanOverview>> updateMentorNote(
    String teacherId, {
    required String note,
    DateTime? nextMeeting,
    required AppUser by,
  });
}

// ---------------------------------------------------------------- use case

final class GetGrowthOverview {
  const GetGrowthOverview(this._repo, this._clock);
  final DevelopmentRepository _repo;
  final Clock _clock;

  /// Orqada qolganlar tepada, keyin bajarilishi past bo'lganlar.
  Future<Result<GrowthOverview>> call() async {
    final now = _clock.now();
    return (await _repo.plans()).map((list) {
      int rank(PlanOverview p) => switch (p.health(now)) {
        PlanHealth.behind => 0,
        PlanHealth.noGoals => 1,
        PlanHealth.onTrack => 2,
        PlanHealth.completed => 3,
      };
      final sorted = [...list]
        ..sort((a, b) {
          final r = rank(a).compareTo(rank(b));
          return r != 0 ? r : a.progress.compareTo(b.progress);
        });
      return GrowthOverview(plans: sorted, now: now);
    });
  }
}

final class GetTeacherPlan {
  const GetTeacherPlan(this._repo);
  final DevelopmentRepository _repo;

  Future<Result<PlanOverview>> call(String teacherId) => _repo.plan(teacherId);
}

final class AddDevelopmentGoal {
  const AddDevelopmentGoal(this._repo, this._clock);
  final DevelopmentRepository _repo;
  final Clock _clock;

  static const titleField = 'goalTitle';
  static const evidenceField = 'goalEvidence';
  static const dueField = 'goalDue';
  static const titleMin = 3;
  static const maxGoals = 6;

  Map<String, ValidationReason> validate(NewGoal g) {
    final today = _clock.now().dateOnly;
    final title = g.title.trim();
    return {
      if (title.isEmpty)
        titleField: ValidationReason.empty
      else if (title.length < titleMin)
        titleField: ValidationReason.tooShort,
      if (g.evidence.trim().isEmpty) evidenceField: ValidationReason.empty,
      if (g.dueDate.dateOnly.isBefore(today)) dueField: ValidationReason.inPast,
    };
  }

  Future<Result<PlanOverview>> call(
    String teacherId,
    NewGoal goal, {
    required AppUser by,
  }) async {
    if (!by.role.canPlanGrowth) {
      return const Result.err(PermissionDeniedFailure());
    }
    final errors = validate(goal);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final current = await _repo.plan(teacherId);
    if (current.failureOrNull case final f?) return Result.err(f);
    if (current.valueOrNull!.total >= maxGoals) {
      return const Result.err(RuleFailure(GrowthRule.goalLimit));
    }
    return _repo.addGoal(
      teacherId,
      NewGoal(
        title: goal.title.trim(),
        evidence: goal.evidence.trim(),
        dueDate: goal.dueDate.dateOnly,
      ),
      by: by,
    );
  }
}

/// Maqsad holati: Boshlanmagan → Bajarilmoqda → Tasdiqlangan.
final class ChangeGoalStatus {
  const ChangeGoalStatus(this._repo);
  final DevelopmentRepository _repo;

  static const noteField = 'goalEvidenceNote';
  static const noteMin = 10;

  static bool canTransition(GoalStatus from, GoalStatus to) => switch (from) {
    GoalStatus.notStarted => to == GoalStatus.inProgress,
    GoalStatus.inProgress => to == GoalStatus.approved,
    GoalStatus.approved => false,
  };

  Map<String, ValidationReason> validate(GoalStatus next, String? note) {
    if (next != GoalStatus.approved) return const {};
    final n = note?.trim() ?? '';
    return {
      if (n.isEmpty)
        noteField: ValidationReason.empty
      else if (n.length < noteMin)
        noteField: ValidationReason.tooShort,
    };
  }

  Future<Result<PlanOverview>> call(
    String teacherId,
    String goalId,
    GoalStatus next, {
    String? evidenceNote,
    required AppUser by,
  }) async {
    final allowed = next == GoalStatus.approved
        ? by.role.canApproveGoals
        : by.role.canPlanGrowth;
    if (!allowed) return const Result.err(PermissionDeniedFailure());
    final current = await _repo.plan(teacherId);
    if (current.failureOrNull case final f?) return Result.err(f);
    final goal = current.valueOrNull!.plan.goals
        .where((g) => g.id == goalId)
        .firstOrNull;
    if (goal == null) return const Result.err(NotFoundFailure());
    if (!canTransition(goal.status, next)) {
      return Result.err(InvalidTransitionFailure(goal.status, next));
    }
    final errors = validate(next, evidenceNote);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.setGoalStatus(
      teacherId,
      goalId,
      next,
      evidenceNote: evidenceNote?.trim(),
      by: by,
    );
  }
}

final class UpdateMentorNote {
  const UpdateMentorNote(this._repo, this._clock);
  final DevelopmentRepository _repo;
  final Clock _clock;

  static const noteField = 'mentorNote';
  static const meetingField = 'nextMeeting';
  static const noteMin = 10;
  static const noteMax = 500;

  Map<String, ValidationReason> validate(String note, DateTime? meeting) {
    final n = note.trim();
    return {
      if (n.isEmpty)
        noteField: ValidationReason.empty
      else if (n.length < noteMin)
        noteField: ValidationReason.tooShort
      else if (n.length > noteMax)
        noteField: ValidationReason.invalidFormat,
      if (meeting != null && meeting.dateOnly.isBefore(_clock.now().dateOnly))
        meetingField: ValidationReason.inPast,
    };
  }

  Future<Result<PlanOverview>> call(
    String teacherId, {
    required String note,
    DateTime? nextMeeting,
    required AppUser by,
  }) async {
    if (!by.role.canPlanGrowth) {
      return const Result.err(PermissionDeniedFailure());
    }
    final errors = validate(note, nextMeeting);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.updateMentorNote(
      teacherId,
      note: note.trim(),
      nextMeeting: nextMeeting,
      by: by,
    );
  }
}
