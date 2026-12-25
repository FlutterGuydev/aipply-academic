import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

/// Guruhlar, o'quv dasturlari, darslar va jadval: repository'lar va use case'lar.
void registerAcademicModule(GetIt sl, Backend backend) {
  sl
    ..registerSingleton<GroupRepository>(backend.academic.groups)
    ..registerSingleton<CurriculumRepository>(backend.academic.curricula)
    ..registerSingleton<LessonCalendarRepository>(backend.academic.calendar)
    ..registerFactory(() => GetGroups(sl()))
    ..registerFactory(() => GetGroupDetail(sl()))
    ..registerFactory(() => GetGroupFormOptions(sl()))
    ..registerFactory(() => CreateGroup(sl(), sl()))
    ..registerFactory(() => ChangeGroupTeacher(sl()))
    ..registerFactory(() => RescheduleGroup(sl()))
    ..registerFactory(() => GetCourses(sl()))
    ..registerFactory(() => GetCourseDetail(sl()))
    ..registerFactory(() => CreateCurriculumDraft(sl()))
    ..registerFactory(() => EditCurriculumDraft(sl()))
    ..registerFactory(() => SubmitCurriculumForReview(sl(), sl()))
    ..registerFactory(() => ReviewCurriculumVersion(sl(), sl()))
    ..registerFactory(() => GetLessonDay(sl()))
    ..registerFactory(() => GetScheduleWeek(sl()))
    ..registerFactory(() => CancelLesson(sl()))
    ..registerFactory(() => RemindLessonReport(sl(), sl()))
    ..registerFactory(() => AcceptLessonReport(sl()))
    ..registerFactory(() => MoveLesson(sl(), sl()));
}
