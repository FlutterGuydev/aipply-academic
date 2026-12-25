import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

/// Imtihon (har 2 oyda, 3 urinish), loyiha (Project), dars intizomi
/// (kirish-chiqish): repository'lar va use case'lar.
void registerExamsModule(GetIt sl, Backend backend) {
  final exams = backend.exams;
  sl
    ..registerSingleton<ExamRepository>(exams.exams)
    ..registerSingleton<ProjectRepository>(exams.projects)
    ..registerSingleton<CheckInRepository>(exams.checkIns)
    // Imtihon.
    ..registerFactory(() => GetExamBoard(sl(), sl(), sl()))
    ..registerFactory(() => GetTeacherExamStatus(sl(), sl(), sl()))
    ..registerFactory(() => ScheduleStageExam(sl(), sl(), sl()))
    ..registerFactory(() => RecordExamResult(sl(), sl(), sl()))
    ..registerFactory(() => CancelStageExam(sl()))
    // Loyiha.
    ..registerFactory(() => CreateStageProject(sl(), sl(), sl()))
    ..registerFactory(() => ApproveStageProject(sl(), sl()))
    ..registerFactory(() => ToggleProjectMilestone(sl()))
    ..registerFactory(() => SubmitStageProject(sl()))
    ..registerFactory(() => ReviewStageProject(sl()))
    // Kirish-chiqish (dars jadvali academic modulida).
    ..registerFactory(() => CheckInToLesson(sl(), sl()))
    ..registerFactory(() => GetLessonCheckIn(sl()))
    ..registerFactory(() => GetCheckInDay(sl(), sl(), sl()))
    ..registerFactory(() => GetMonthlyPunctuality(sl(), sl(), sl()));
}
