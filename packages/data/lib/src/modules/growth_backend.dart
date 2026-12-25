import 'package:domain/domain.dart';

import '../demo/demo_development.dart';
import '../demo/demo_discipline.dart';
import '../demo/demo_promotion.dart';
import '../demo/demo_store.dart';

/// Rivojlanish, Daraja oshirish, Intizom modullari repository'lari (Abstract
/// Factory'ning bo'lagi). [Backend.growth] orqali olinadi; Firebase
/// ulanganda shu interfeys almashadi.
abstract interface class GrowthBackend {
  DevelopmentRepository get development;
  PromotionRepository get promotion;
  DisciplineRepository get discipline;

  /// Ustoz ilovasi: maqsad dalilini tekshiruvga yuborish.
  GoalEvidenceRepository get goalEvidence;
}

final class DemoGrowthBackend implements GrowthBackend {
  /// Holat darhol quriladi: ochiq arizalar ustoz profiliga shu yerda uzatiladi.
  DemoGrowthBackend(DemoStore store) : this._(store, DemoDevelopment(store));

  DemoGrowthBackend._(DemoStore store, DemoDevelopment plans)
    : development = DemoDevelopmentRepository(plans),
      goalEvidence = DemoGoalEvidenceRepository(plans),
      promotion = DemoPromotionRepository(DemoPromotion(store)),
      discipline = DemoDisciplineRepository(DemoDiscipline(store));

  @override
  final DevelopmentRepository development;
  @override
  final PromotionRepository promotion;
  @override
  final DisciplineRepository discipline;
  @override
  final GoalEvidenceRepository goalEvidence;
}

Future<T> _delay<T>(T Function() body) =>
    Future.delayed(DemoStore.latency, body);

Result<T> _found<T extends Object>(T? v) =>
    v == null ? const Result.err(NotFoundFailure()) : Result.ok(v);

final class DemoDevelopmentRepository implements DevelopmentRepository {
  DemoDevelopmentRepository(this._d);
  final DemoDevelopment _d;

  @override
  Future<Result<List<PlanOverview>>> plans() =>
      _delay(() => Result.ok(_d.all()));

  @override
  Future<Result<PlanOverview>> plan(String teacherId) =>
      _delay(() => _found(_d.overview(teacherId)));

  @override
  Future<Result<PlanOverview>> addGoal(
    String teacherId,
    NewGoal goal, {
    required AppUser by,
  }) => _delay(() => _d.addGoal(teacherId, goal, by));

  @override
  Future<Result<PlanOverview>> setGoalStatus(
    String teacherId,
    String goalId,
    GoalStatus next, {
    String? evidenceNote,
    required AppUser by,
  }) =>
      _delay(() => _d.setGoalStatus(teacherId, goalId, next, evidenceNote, by));

  @override
  Future<Result<PlanOverview>> updateMentorNote(
    String teacherId, {
    required String note,
    DateTime? nextMeeting,
    required AppUser by,
  }) => _delay(() => _d.updateMentorNote(teacherId, note, nextMeeting, by));
}

final class DemoGoalEvidenceRepository implements GoalEvidenceRepository {
  DemoGoalEvidenceRepository(this._d);
  final DemoDevelopment _d;

  @override
  Future<Result<PlanOverview>> submitEvidence(
    String teacherId,
    String goalId,
    String note, {
    required AppUser by,
  }) => _delay(() => _d.submitEvidence(teacherId, goalId, note, by));
}

final class DemoPromotionRepository implements PromotionRepository {
  DemoPromotionRepository(this._p);
  final DemoPromotion _p;

  @override
  Future<Result<List<PromotionApplication>>> applications() =>
      _delay(() => Result.ok(_p.all));

  @override
  Future<Result<PromotionApplication>> application(String id) =>
      _delay(() => _found(_p.byId(id)));

  @override
  Future<Result<List<EvaluatorOption>>> evaluatorOptions() =>
      _delay(() => Result.ok(_p.evaluatorOptions()));

  @override
  Future<Result<PromotionApplication>> assignEvaluator(
    String id,
    EvaluatorOption evaluator, {
    required AppUser by,
  }) => _delay(() => _p.assign(id, evaluator, by));

  @override
  Future<Result<PromotionApplication>> recommend(
    String id,
    RecommendationVerdict verdict,
    String comment, {
    required AppUser by,
  }) => _delay(() => _p.recommend(id, verdict, comment, by));

  @override
  Future<Result<PromotionApplication>> decide(
    String id, {
    required bool approve,
    required String note,
    required AppUser by,
  }) => _delay(() => _p.decide(id, approve, note, by));
}

final class DemoDisciplineRepository implements DisciplineRepository {
  DemoDisciplineRepository(this._d);
  final DemoDiscipline _d;

  @override
  Future<Result<List<DisciplineCase>>> cases() =>
      _delay(() => Result.ok(_d.all));

  @override
  Future<Result<DisciplineCase>> caseById(String id) =>
      _delay(() => _found(_d.byId(id)));

  @override
  Future<Result<DisciplineCase>> open(
    NewDisciplineCase c, {
    required AppUser by,
  }) => _delay(() => _d.open(c, by));

  @override
  Future<Result<DisciplineCase>> requestExplanation(
    String id, {
    required DateTime due,
    required AppUser by,
  }) => _delay(() => _d.requestExplanation(id, due, by));

  @override
  Future<Result<DisciplineCase>> recordExplanation(
    String id,
    String text, {
    required AppUser by,
  }) => _delay(() => _d.recordExplanation(id, text, by));

  @override
  Future<Result<DisciplineCase>> decide(
    String id,
    DisciplineMeasure measure,
    String note, {
    required AppUser by,
  }) => _delay(() => _d.decide(id, measure, note, by));

  @override
  Future<Result<DisciplineCase>> appeal(
    String id,
    String note, {
    required AppUser by,
  }) => _delay(() => _d.appeal(id, note, by));

  @override
  Future<Result<DisciplineCase>> resolveAppeal(
    String id, {
    required bool keep,
    required String note,
    required AppUser by,
  }) => _delay(() => _d.resolveAppeal(id, keep, note, by));

  @override
  Future<Result<DisciplineCase>> close(String id, {required AppUser by}) =>
      _delay(() => _d.close(id, by));
}
