import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

import '../auth/session_cubit.dart';
import '../files/attachment_picker.dart';
import 'modules/academic_module.dart';
import 'modules/comms_module.dart';
import 'modules/career_module.dart';
import 'modules/exams_module.dart';
import 'modules/content_module.dart';
import 'modules/engagement_module.dart';
import 'modules/growth_module.dart';
import 'modules/lesson_work_module.dart';
import 'modules/quality_module.dart';
import 'modules/teacher_growth_module.dart';

/// Kompozitsiya ildizi (composition root). Qaysi implementatsiya ishlatilishi
/// faqat shu yerda hal qilinadi; qolgan kod faqat abstraksiyalarni so'raydi.
abstract final class ServiceLocator {
  static GetIt get I => GetIt.I;

  static void configure({
    required Backend backend,
    required AppAudience audience,
    Clock clock = const SystemClock(),
    AttachmentPicker attachmentPicker = const SystemAttachmentPicker(),
  }) {
    final sl = GetIt.I;
    sl
      ..registerSingleton<Backend>(backend)
      ..registerSingleton<Clock>(clock)
      ..registerSingleton<AttachmentPicker>(attachmentPicker)
      ..registerSingleton<AuthRepository>(backend.auth)
      ..registerSingleton<BranchRepository>(backend.branches)
      ..registerSingleton<LessonRepository>(backend.lessons)
      ..registerSingleton<SubstitutionRepository>(backend.substitutions)
      ..registerSingleton<TaskRepository>(backend.tasks)
      ..registerSingleton<NotificationRepository>(backend.notifications)
      ..registerSingleton<AnnouncementRepository>(backend.announcements)
      ..registerSingleton<PerformanceRepository>(backend.performance)
      ..registerSingleton<DashboardRepository>(backend.dashboard)
      ..registerSingleton<TeacherRepository>(backend.teachers)
      ..registerSingleton<TeacherRecordsRepository>(backend.teacherRecords)
      ..registerSingleton<OnboardingRepository>(backend.onboarding)
      ..registerSingleton<OnboardingReviewRepository>(backend.onboardingReview)
      // Use case'lar — holatsiz, shuning uchun factory.
      ..registerFactory(() => RequestLoginCode(sl(), audience: audience))
      ..registerFactory(() => VerifyLoginCode(sl(), audience: audience))
      ..registerFactory(() => SignOut(sl()))
      ..registerFactory(
        () => GetTeacherHome(
          lessons: sl(),
          tasks: sl(),
          performance: sl(),
          notifications: sl(),
          announcements: sl(),
          clock: sl(),
        ),
      )
      ..registerFactory(() => GetNotifications(sl()))
      ..registerFactory(() => GetTaskBoard(sl(), sl()))
      ..registerFactory(() => GetTaskDetail(sl()))
      ..registerFactory(() => StartTask(sl(), sl()))
      ..registerFactory(() => SubmitTask(sl(), sl()))
      ..registerFactory(() => GetTeacherWeek(sl(), sl()))
      ..registerFactory(() => MarkNotificationRead(sl()))
      ..registerFactory(() => GetAdminDashboard(sl(), sl()))
      ..registerFactory(() => GetSubstituteCandidates(sl()))
      ..registerFactory(() => SendSubstituteOffer(sl()))
      ..registerFactory(() => GetTeachers(sl()))
      ..registerFactory(() => GetTeacherProfile(sl()))
      ..registerFactory(() => GetTeacherFormOptions(sl(), sl()))
      ..registerFactory(() => AddCandidate(sl(), sl()))
      ..registerFactory(() => UpdateTeacherProfile(sl()))
      ..registerFactory(() => GetTeacherWorkload(sl()))
      ..registerFactory(() => GetTeacherKpi(sl()))
      ..registerFactory(() => GetTeacherEvaluations(sl()))
      ..registerFactory(() => GetDevelopmentPlan(sl()))
      ..registerFactory(() => GetLevelPath(sl()))
      ..registerFactory(() => GetTeacherActivity(sl(), sl()))
      ..registerFactory(() => GetOnboardingOverview(sl()))
      ..registerFactory(() => GetOnboardingProgram(sl()))
      ..registerFactory(() => SaveProgramDraft(sl()))
      ..registerFactory(() => PublishProgram(sl()))
      ..registerFactory(() => GetCandidateOnboarding(sl()))
      ..registerFactory(() => GetOnboardingVideos(sl()))
      ..registerFactory(() => GetOnboardingTest(sl()))
      ..registerFactory(() => GetPracticalTask(sl()))
      ..registerFactory(() => GetDemoLesson(sl()))
      ..registerFactory(() => ReviewPracticalTask(sl(), sl(), sl()))
      ..registerFactory(() => SubmitDemoEvaluation(sl(), sl()))
      ..registerFactory(() => RescheduleDemo(sl(), sl(), sl()))
      ..registerFactory(() => GetDecisionEvidence(sl()))
      ..registerFactory(() => DecideOnboarding(sl(), sl()))
      ..registerFactory(() => ChangeCandidateMentor(sl()))
      ..registerLazySingleton(
        () => SessionCubit(sl(), sl(), audience: audience),
      );
    // Admin modullari: har biri o'z repository va use case'larini qo'shadi.
    registerAcademicModule(sl, backend);
    registerQualityModule(sl, backend);
    registerGrowthModule(sl, backend);
    registerCommsModule(sl, backend);
    // Ustoz ilovasi: Rivojlanish bo'limi, dars tayyorgarligi va hisoboti.
    registerTeacherGrowthModule(sl, backend);
    registerLessonWorkModule(sl, backend);
    registerCareerModule(sl, backend);
    registerExamsModule(sl, backend);
    registerContentModule(sl, backend);
    registerEngagementModule(sl, backend);
  }
}
