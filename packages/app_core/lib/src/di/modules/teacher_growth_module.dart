import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

/// Ustoz ilovasining "Rivojlanish" bo'limi: daraja, KPI, baholashlar, reja
/// va intizom. Admin modullari bilan bir xil repository'lar — ustoz amali
/// admin panelda ko'rinadi.
void registerTeacherGrowthModule(GetIt sl, Backend backend) {
  sl
    ..registerSingleton<MyEvaluationsRepository>(backend.quality.myEvaluations)
    ..registerSingleton<GoalEvidenceRepository>(backend.growth.goalEvidence)
    ..registerFactory(() => GetMyLevel(sl(), sl(), sl()))
    ..registerFactory(() => GetMyEvaluations(sl()))
    ..registerFactory(() => AcceptEvaluation(sl()))
    ..registerFactory(() => AppealEvaluation(sl(), sl()))
    ..registerFactory(() => GetMyPlan(sl()))
    ..registerFactory(() => StartOwnGoal(sl()))
    ..registerFactory(() => SubmitGoalEvidence(sl(), sl()))
    ..registerFactory(() => GetMyDisciplineCases(sl()))
    ..registerFactory(() => SubmitOwnExplanation(sl(), sl()))
    ..registerFactory(() => AppealOwnDecision(sl(), sl()));
}
