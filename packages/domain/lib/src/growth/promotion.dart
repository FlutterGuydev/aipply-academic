import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../auth/user_role.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../organization/teacher_level.dart';
import '../performance/performance.dart';
import '../teachers/teacher_profile.dart';

/// Daraja oshirish qoidalari (Jarayon 05).
enum PromotionRule {
  /// Tasdiqlash uchun kamida 2 ta ijobiy tavsiya kerak.
  notEnoughRecommendations,

  /// Barcha talablar bajarilmagan.
  requirementsNotMet,

  /// Bu odam allaqachon baholovchi.
  evaluatorAlreadyAssigned,

  /// Tavsiyani faqat biriktirilgan baholovchi yozadi.
  notAnEvaluator,

  /// Baholovchilar soni chegarada.
  tooManyEvaluators,
}

extension PromotionAccess on UserRole {
  /// Baholovchi biriktirish — metodist yoki akademik rahbar.
  bool get canAssignEvaluators =>
      this == UserRole.methodist || this == UserRole.academicLead;

  /// Yakuniy qaror — faqat akademik rahbar.
  bool get canDecidePromotion => this == UserRole.academicLead;
}

/// Talab: "Oxirgi 3 oy KPI 85 dan yuqori" — dalil bilan.
final class PromotionRequirement extends Equatable {
  const PromotionRequirement({
    required this.id,
    required this.title,
    required this.evidence,
    required this.met,
  });

  final String id;
  final String title;

  /// "KPI: 83,1 · 82,7 · 85,9".
  final String evidence;
  final bool met;

  @override
  List<Object?> get props => [id, title, evidence, met];
}

enum RecommendationVerdict { pending, recommend, notRecommend }

/// Baholovchi va uning tavsiyasi.
final class PromotionEvaluator extends Equatable {
  const PromotionEvaluator({
    required this.userId,
    required this.name,
    required this.position,
    this.verdict = RecommendationVerdict.pending,
    this.comment,
    this.at,
  });

  final String userId;
  final String name;

  /// "Metodist", "Master".
  final String position;
  final RecommendationVerdict verdict;
  final String? comment;
  final DateTime? at;

  PromotionEvaluator withVerdict(
    RecommendationVerdict v,
    String comment,
    DateTime at,
  ) => PromotionEvaluator(
    userId: userId,
    name: name,
    position: position,
    verdict: v,
    comment: comment,
    at: at,
  );

  @override
  List<Object?> get props => [userId, name, position, verdict, comment, at];
}

/// Baholovchi bo'la oladigan odam (tanlov ro'yxati uchun).
final class EvaluatorOption extends Equatable {
  const EvaluatorOption({
    required this.userId,
    required this.name,
    required this.position,
  });

  final String userId;
  final String name;
  final String position;

  @override
  List<Object?> get props => [userId, name, position];
}

enum PromotionStage { review, awaitingDecision, approved, rejected }

final class PromotionApplication extends Equatable {
  const PromotionApplication({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.initials,
    required this.branchId,
    required this.from,
    required this.target,
    required this.submittedAt,
    required this.requirements,
    required this.evaluators,
    this.status = LevelApplicationStatus.underReview,
    this.decidedAt,
    this.decidedByName,
    this.decisionNote,
  });

  static const requiredRecommendations =
      LevelApplication.requiredRecommendations;
  static const maxEvaluators = 3;

  /// Rad etilgandan keyin qayta ariza berish mumkin bo'lgan muddat.
  static const reapplyAfterDays = 90;

  final String id;
  final String teacherId;
  final String teacherName;
  final String initials;
  final String branchId;
  final TeacherLevel from;
  final TeacherLevel target;
  final DateTime submittedAt;
  final List<PromotionRequirement> requirements;
  final List<PromotionEvaluator> evaluators;
  final LevelApplicationStatus status;
  final DateTime? decidedAt;
  final String? decidedByName;
  final String? decisionNote;

  int get positive => evaluators
      .where((e) => e.verdict == RecommendationVerdict.recommend)
      .length;
  int get negative => evaluators
      .where((e) => e.verdict == RecommendationVerdict.notRecommend)
      .length;
  int get requirementsMet => requirements.where((r) => r.met).length;
  bool get allRequirementsMet => requirementsMet == requirements.length;
  bool get isOpen => status == LevelApplicationStatus.underReview;

  /// Ikkala tavsiya olingan — rahbar qarori kutilmoqda.
  PromotionStage get stage => switch (status) {
    LevelApplicationStatus.approved => PromotionStage.approved,
    LevelApplicationStatus.rejected => PromotionStage.rejected,
    _ when positive >= requiredRecommendations =>
      PromotionStage.awaitingDecision,
    _ => PromotionStage.review,
  };

  /// Tasdiqlashga to'sqinlik qiladigan qoida (null — tasdiqlash mumkin).
  PromotionRule? get approvalBlocker => positive < requiredRecommendations
      ? PromotionRule.notEnoughRecommendations
      : !allRequirementsMet
      ? PromotionRule.requirementsNotMet
      : null;

  /// Rad etilganda: qachondan qayta ariza berish mumkin.
  DateTime? get reapplyFrom => status == LevelApplicationStatus.rejected
      ? decidedAt?.add(const Duration(days: reapplyAfterDays))
      : null;

  PromotionEvaluator? evaluatorOf(String userId) =>
      evaluators.where((e) => e.userId == userId).firstOrNull;

  /// Ustoz profilidagi "Ochiq ariza" kartasi uchun.
  LevelApplication toLevelApplication() => LevelApplication(
    id: id,
    target: target,
    status: status,
    submittedAt: submittedAt,
    recommendations: positive,
    requirementsMet: requirementsMet,
    requirementsTotal: requirements.length,
  );

  PromotionApplication copyWith({
    List<PromotionEvaluator>? evaluators,
    LevelApplicationStatus? status,
    DateTime? decidedAt,
    String? decidedByName,
    String? decisionNote,
  }) => PromotionApplication(
    id: id,
    teacherId: teacherId,
    teacherName: teacherName,
    initials: initials,
    branchId: branchId,
    from: from,
    target: target,
    submittedAt: submittedAt,
    requirements: requirements,
    evaluators: evaluators ?? this.evaluators,
    status: status ?? this.status,
    decidedAt: decidedAt ?? this.decidedAt,
    decidedByName: decidedByName ?? this.decidedByName,
    decisionNote: decisionNote ?? this.decisionNote,
  );

  @override
  List<Object?> get props => [
    id,
    teacherId,
    teacherName,
    initials,
    branchId,
    from,
    target,
    submittedAt,
    requirements,
    evaluators,
    status,
    decidedAt,
    decidedByName,
    decisionNote,
  ];
}

/// "Daraja oshirish" ro'yxati: uchta bo'lim.
final class PromotionBoard extends Equatable {
  const PromotionBoard(this.all);

  final List<PromotionApplication> all;

  List<PromotionApplication> of(PromotionStage stage) =>
      all.where((a) => a.stage == stage).toList();

  List<PromotionApplication> get finished => all
      .where(
        (a) =>
            a.stage == PromotionStage.approved ||
            a.stage == PromotionStage.rejected,
      )
      .toList();

  PromotionBoard forBranch(String? branchId) => branchId == null
      ? this
      : PromotionBoard(all.where((a) => a.branchId == branchId).toList());

  @override
  List<Object?> get props => [all];
}

abstract interface class PromotionRepository {
  Future<Result<List<PromotionApplication>>> applications();
  Future<Result<PromotionApplication>> application(String id);
  Future<Result<List<EvaluatorOption>>> evaluatorOptions();
  Future<Result<PromotionApplication>> assignEvaluator(
    String id,
    EvaluatorOption evaluator, {
    required AppUser by,
  });
  Future<Result<PromotionApplication>> recommend(
    String id,
    RecommendationVerdict verdict,
    String comment, {
    required AppUser by,
  });

  /// Tasdiqlansa — ustoz darajasi [PromotionApplication.target] ga o'zgaradi.
  Future<Result<PromotionApplication>> decide(
    String id, {
    required bool approve,
    required String note,
    required AppUser by,
  });
}

// ---------------------------------------------------------------- use case

final class GetPromotionBoard {
  const GetPromotionBoard(this._repo);
  final PromotionRepository _repo;

  /// Ochiq arizalar eskisidan, yakunlanganlar yangisidan.
  Future<Result<PromotionBoard>> call() async =>
      (await _repo.applications()).map((list) {
        final open = list.where((a) => a.isOpen).toList()
          ..sort((a, b) => a.submittedAt.compareTo(b.submittedAt));
        final closed = list.where((a) => !a.isOpen).toList()
          ..sort(
            (a, b) => (b.decidedAt ?? b.submittedAt).compareTo(
              a.decidedAt ?? a.submittedAt,
            ),
          );
        return PromotionBoard([...open, ...closed]);
      });
}

final class GetPromotionApplication {
  const GetPromotionApplication(this._repo);
  final PromotionRepository _repo;

  Future<Result<PromotionApplication>> call(String id) => _repo.application(id);
}

final class GetEvaluatorOptions {
  const GetEvaluatorOptions(this._repo);
  final PromotionRepository _repo;

  /// Arizadagi ustozning o'zi va allaqachon biriktirilganlar chiqmaydi.
  Future<Result<List<EvaluatorOption>>> call(PromotionApplication a) async =>
      (await _repo.evaluatorOptions()).map(
        (list) => [
          for (final o in list)
            if (o.userId != a.teacherId && a.evaluatorOf(o.userId) == null) o,
        ],
      );
}

final class AssignPromotionEvaluator {
  const AssignPromotionEvaluator(this._repo);
  final PromotionRepository _repo;

  Future<Result<PromotionApplication>> call(
    String id,
    EvaluatorOption evaluator, {
    required AppUser by,
  }) async {
    if (!by.role.canAssignEvaluators) {
      return const Result.err(PermissionDeniedFailure());
    }
    final current = await _repo.application(id);
    if (current.failureOrNull case final f?) return Result.err(f);
    final a = current.valueOrNull!;
    if (!a.isOpen) {
      return Result.err(InvalidTransitionFailure(a.status, 'assignEvaluator'));
    }
    if (a.evaluatorOf(evaluator.userId) != null) {
      return const Result.err(
        RuleFailure(PromotionRule.evaluatorAlreadyAssigned),
      );
    }
    if (a.evaluators.length >= PromotionApplication.maxEvaluators) {
      return const Result.err(RuleFailure(PromotionRule.tooManyEvaluators));
    }
    return _repo.assignEvaluator(id, evaluator, by: by);
  }
}

final class RecordRecommendation {
  const RecordRecommendation(this._repo);
  final PromotionRepository _repo;

  static const verdictField = 'recommendationVerdict';
  static const commentField = 'recommendationComment';
  static const commentMin = 20;

  Map<String, ValidationReason> validate(
    RecommendationVerdict? verdict,
    String comment,
  ) {
    final c = comment.trim();
    return {
      if (verdict == null || verdict == RecommendationVerdict.pending)
        verdictField: ValidationReason.empty,
      if (c.isEmpty)
        commentField: ValidationReason.empty
      else if (c.length < commentMin)
        commentField: ValidationReason.tooShort,
    };
  }

  Future<Result<PromotionApplication>> call(
    String id,
    RecommendationVerdict? verdict,
    String comment, {
    required AppUser by,
  }) async {
    final current = await _repo.application(id);
    if (current.failureOrNull case final f?) return Result.err(f);
    final a = current.valueOrNull!;
    if (!a.isOpen) {
      return Result.err(InvalidTransitionFailure(a.status, 'recommend'));
    }
    final me = a.evaluatorOf(by.id);
    if (me == null) {
      return const Result.err(RuleFailure(PromotionRule.notAnEvaluator));
    }
    if (me.verdict != RecommendationVerdict.pending) {
      return Result.err(InvalidTransitionFailure(me.verdict, verdict!));
    }
    final errors = validate(verdict, comment);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.recommend(id, verdict!, comment.trim(), by: by);
  }
}

final class DecidePromotion {
  const DecidePromotion(this._repo);
  final PromotionRepository _repo;

  static const noteField = 'promotionNote';
  static const rejectNoteMin = 20;

  Map<String, ValidationReason> validate({
    required bool approve,
    required String note,
  }) {
    final n = note.trim();
    if (approve) return const {};
    return {
      if (n.isEmpty)
        noteField: ValidationReason.empty
      else if (n.length < rejectNoteMin)
        noteField: ValidationReason.tooShort,
    };
  }

  Future<Result<PromotionApplication>> call(
    String id, {
    required bool approve,
    String note = '',
    required AppUser by,
  }) async {
    if (!by.role.canDecidePromotion) {
      return const Result.err(PermissionDeniedFailure());
    }
    final current = await _repo.application(id);
    if (current.failureOrNull case final f?) return Result.err(f);
    final a = current.valueOrNull!;
    if (!a.isOpen) {
      return Result.err(
        InvalidTransitionFailure(
          a.status,
          approve
              ? LevelApplicationStatus.approved
              : LevelApplicationStatus.rejected,
        ),
      );
    }
    if (approve && a.approvalBlocker != null) {
      return Result.err(RuleFailure(a.approvalBlocker!));
    }
    final errors = validate(approve: approve, note: note);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.decide(id, approve: approve, note: note.trim(), by: by);
  }
}
