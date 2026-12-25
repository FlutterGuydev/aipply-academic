import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

/// Etap dasturlari: kunlik/haftalik reja, kandidat 14 kun, assistent,
/// o'qituvchi, master, diktator — repository'lar va use case'lar.
void registerCareerModule(GetIt sl, Backend backend) {
  sl
    ..registerSingleton<CareerRepository>(backend.career.career)
    ..registerFactory(() => GetTeacherAgenda(sl(), sl()))
    ..registerFactory(() => GetMyAgenda(sl()))
    ..registerFactory(() => CompleteAgendaItem(sl(), sl()))
    ..registerFactory(() => SubmitLessonObservation(sl(), sl()))
    ..registerFactory(() => GetStageTest(sl(), sl()))
    ..registerFactory(() => SubmitStageTest(sl(), sl()))
    ..registerFactory(() => GetStageOverview(sl(), sl()))
    ..registerFactory(() => GetCareerDetail(sl(), sl()));
}
