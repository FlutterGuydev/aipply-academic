import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

/// Vazifalar (admin), sifat nazorati va KPI: repository va use case'lar.
void registerQualityModule(GetIt sl, Backend backend) {
  final q = backend.quality;
  sl
    ..registerSingleton<TaskAdminRepository>(q.taskAdmin)
    ..registerSingleton<ObservationRepository>(q.observations)
    ..registerSingleton<KpiRepository>(q.kpi)
    ..registerFactory(() => GetTaskOverview(sl(), sl()))
    ..registerFactory(() => CreateTasks(sl(), sl()))
    ..registerFactory(() => ReviewTask(sl(), sl()))
    ..registerFactory(() => ExtendTaskDeadline(sl(), sl()))
    ..registerFactory(() => GetObservationBoard(sl(), sl()))
    ..registerFactory(() => GetObservationOptions(sl()))
    ..registerFactory(() => ScheduleObservation(sl(), sl()))
    ..registerFactory(() => EvaluateLesson(sl(), sl()))
    ..registerFactory(() => ResolveEvaluationAppeal(sl()))
    ..registerFactory(() => GetKpiOverview(sl()))
    ..registerFactory(() => GetKpiSettings(sl()))
    ..registerFactory(() => GetKpiAppeals(sl()))
    ..registerFactory(() => ProposeKpiWeights(sl()))
    ..registerFactory(() => DecideKpiWeights(sl()))
    ..registerFactory(() => ResolveKpiAppeal(sl()));
}
