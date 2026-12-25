import 'package:domain/domain.dart';

import 'demo/demo_repositories.dart';
import 'demo/demo_store.dart';
import 'modules/academic_backend.dart';
import 'modules/comms_backend.dart';
import 'modules/career_backend.dart';
import 'modules/exams_backend.dart';
import 'modules/content_backend.dart';
import 'modules/engagement_backend.dart';
import 'modules/growth_backend.dart';
import 'modules/live_dashboard.dart';
import 'modules/quality_backend.dart';

export 'modules/academic_backend.dart' show AcademicBackend;
export 'modules/comms_backend.dart' show CommsBackend;
export 'modules/career_backend.dart' show CareerBackend;
export 'modules/exams_backend.dart' show ExamsBackend;
export 'modules/content_backend.dart' show ContentBackend;
export 'modules/engagement_backend.dart' show EngagementBackend;
export 'modules/growth_backend.dart' show GrowthBackend;
export 'modules/quality_backend.dart' show QualityBackend;

/// Ilovaga kerak bo'lgan barcha repository'lar to'plami (Abstract Factory).
///
/// Ilova faqat shu interfeysni biladi. Demo va Firebase implementatsiyalari
/// bir-birini almashtira oladi (Liskov) — ilova kodi o'zgarmaydi.
abstract interface class Backend {
  /// Darslar, vazifalar va boshqa ma'lumotlar demo — UI'dagi "Demo ma'lumot" belgisi.
  bool get isDemo;

  /// Kirish ham demo (Telegram'siz, kod doim bir xil) — login sahifasidagi maslahat.
  bool get isDemoAuth;

  AuthRepository get auth;
  BranchRepository get branches;
  LessonRepository get lessons;
  SubstitutionRepository get substitutions;
  TaskRepository get tasks;
  NotificationRepository get notifications;
  AnnouncementRepository get announcements;
  PerformanceRepository get performance;
  DashboardRepository get dashboard;
  TeacherRepository get teachers;
  TeacherRecordsRepository get teacherRecords;
  OnboardingRepository get onboarding;
  OnboardingReviewRepository get onboardingReview;

  /// Guruhlar, o'quv dasturlari, darslar, dars jadvali.
  AcademicBackend get academic;

  /// Vazifalar (admin), sifat nazorati, KPI.
  QualityBackend get quality;

  /// Rivojlanish, daraja oshirish, intizom.
  GrowthBackend get growth;

  /// Uchrashuvlar, e'lonlar, hisobotlar, audit jurnali, sozlamalar.
  CommsBackend get comms;

  /// Etap dasturlari: kunlik/haftalik reja, kandidat 14 kun, assistent, o'qituvchi, master, diktator.
  CareerBackend get career;

  /// Imtihon (har 2 oyda, 3 urinish), loyiha (Project), dars intizomi (kirish-chiqish).
  ExamsBackend get exams;

  /// Dars materiallari va video darsliklar (mavzu taqsimoti, master tekshiruvi), treninglar, kurs takliflari.
  ContentBackend get content;

  /// Gamifikatsiya (tanga, reyting, oy ustozi), o'quvchi bahosi, madaniyat (qadriyatlar, odob-axloq, networking), xonalar grafigi va eslatmalar.
  EngagementBackend get engagement;
}

final class DemoBackend implements Backend {
  DemoBackend({Clock clock = const SystemClock()}) : _store = DemoStore(clock);

  final DemoStore _store;

  @override
  bool get isDemo => true;

  @override
  bool get isDemoAuth => true;

  @override
  late final AuthRepository auth = DemoAuthRepository(_store);
  @override
  late final BranchRepository branches = DemoBranchRepository(_store);
  @override
  late final LessonRepository lessons = DemoLessonRepository(_store);
  @override
  late final SubstitutionRepository substitutions = DemoSubstitutionRepository(
    _store,
  );
  @override
  late final TaskRepository tasks = DemoTaskRepository(_store);
  @override
  late final NotificationRepository notifications = DemoNotificationRepository(
    _store,
  );
  @override
  late final AnnouncementRepository announcements = DemoAnnouncementRepository(
    _store,
  );
  @override
  late final PerformanceRepository performance = DemoPerformanceRepository(
    _store,
  );
  @override
  late final DashboardRepository dashboard = DemoLiveDashboardRepository(
    _store,
    academic: academic,
    quality: quality,
    growth: growth,
    comms: comms,
    onboarding: onboarding,
  );
  @override
  late final TeacherRepository teachers = DemoTeacherRepository(_store);
  @override
  late final TeacherRecordsRepository teacherRecords =
      DemoTeacherRecordsRepository(_store);
  @override
  late final OnboardingRepository onboarding = DemoOnboardingRepository(_store);
  @override
  late final OnboardingReviewRepository onboardingReview =
      DemoOnboardingReviewRepository(_store);
  @override
  late final AcademicBackend academic = DemoAcademicBackend(_store);
  @override
  late final QualityBackend quality = DemoQualityBackend(_store);
  @override
  late final GrowthBackend growth = DemoGrowthBackend(_store);
  @override
  late final CommsBackend comms = DemoCommsBackend(_store);
  @override
  late final CareerBackend career = DemoCareerBackend(_store);
  @override
  late final ExamsBackend exams = DemoExamsBackend(_store);
  @override
  late final ContentBackend content = DemoContentBackend(_store);
  @override
  late final EngagementBackend engagement = DemoEngagementBackend(_store);
}
