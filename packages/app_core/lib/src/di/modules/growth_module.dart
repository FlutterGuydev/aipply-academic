import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

/// Rivojlanish, Daraja oshirish, Intizom: repository'lar va use case'lar.
void registerGrowthModule(GetIt sl, Backend backend) {
  final growth = backend.growth;
  sl
    ..registerSingleton<DevelopmentRepository>(growth.development)
    ..registerSingleton<PromotionRepository>(growth.promotion)
    ..registerSingleton<DisciplineRepository>(growth.discipline)
    // Rivojlanish
    ..registerFactory(() => GetGrowthOverview(sl(), sl()))
    ..registerFactory(() => GetTeacherPlan(sl()))
    ..registerFactory(() => AddDevelopmentGoal(sl(), sl()))
    ..registerFactory(() => ChangeGoalStatus(sl()))
    ..registerFactory(() => UpdateMentorNote(sl(), sl()))
    // Daraja oshirish
    ..registerFactory(() => GetPromotionBoard(sl()))
    ..registerFactory(() => GetPromotionApplication(sl()))
    ..registerFactory(() => GetEvaluatorOptions(sl()))
    ..registerFactory(() => AssignPromotionEvaluator(sl()))
    ..registerFactory(() => RecordRecommendation(sl()))
    ..registerFactory(() => DecidePromotion(sl()))
    // Intizom
    ..registerFactory(() => GetDisciplineBoard(sl(), sl()))
    ..registerFactory(() => GetDisciplineCase(sl()))
    ..registerFactory(() => OpenDisciplineCase(sl(), sl()))
    ..registerFactory(() => RequestExplanation(sl(), sl()))
    ..registerFactory(() => RecordExplanation(sl()))
    ..registerFactory(() => DecideDisciplineCase(sl(), sl()))
    ..registerFactory(() => RegisterDisciplineAppeal(sl(), sl()))
    ..registerFactory(() => ResolveDisciplineAppeal(sl()))
    ..registerFactory(() => CloseDisciplineCase(sl()));
}
