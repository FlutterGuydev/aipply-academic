import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

/// Dars materiallari va video darsliklar (mavzu taqsimoti, master
/// tekshiruvi), treninglar, kurs takliflari: repository'lar va use case'lar.
/// Ustoz ilovasi va admin panel bir xil repository'lardan foydalanadi.
void registerContentModule(GetIt sl, Backend backend) {
  final content = backend.content;
  sl
    ..registerSingleton<ContentRepository>(content.content)
    ..registerSingleton<TrainingRepository>(content.trainings)
    ..registerSingleton<CourseProposalRepository>(content.courses)
    // Material va video.
    ..registerFactory(() => GetContentWeek(sl(), sl()))
    ..registerFactory(() => GetMyContent(sl(), sl()))
    ..registerFactory(() => GetContentReviewQueue(sl()))
    ..registerFactory(() => GetVideoLibrary(sl()))
    ..registerFactory(() => SaveContentItem(sl(), sl()))
    ..registerFactory(() => SubmitContentItem(sl()))
    ..registerFactory(() => ReviewContentItem(sl()))
    ..registerFactory(() => SetWeekTopics(sl(), sl()))
    // Treninglar.
    ..registerFactory(() => GetTrainingBoard(sl(), sl()))
    ..registerFactory(() => GetMyTrainings(sl(), sl()))
    ..registerFactory(() => ScheduleTraining(sl(), sl()))
    ..registerFactory(() => MarkTrainingAttendance(sl(), sl()))
    ..registerFactory(() => LeaveTrainingFeedback(sl()))
    ..registerFactory(() => CancelTraining(sl(), sl()))
    // Kurs takliflari.
    ..registerFactory(() => GetCourseProposals(sl()))
    ..registerFactory(() => GetMyCourses(sl()))
    ..registerFactory(() => ProposeCourse(sl()))
    ..registerFactory(() => DecideCourseProposal(sl()))
    ..registerFactory(() => UpdateCourseProgress(sl()))
    ..registerFactory(() => CompleteCourse(sl()));
}
