import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart' show FirebaseFunctions;
import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_auth_repository.dart';

/// Firebase backend. Hozircha faqat kirish haqiqiy (Telegram kodi + Firebase Auth);
/// darslar, vazifalar va boshqa ma'lumotlar [data] dan (demo) keladi. Har bir
/// repository Firestore'ga ko'chirilganda shu yerda bittadan almashtiriladi.
final class FirebaseBackend implements Backend {
  FirebaseBackend._({required this.auth, required this._data});

  final Backend _data;

  /// Cloud Functions joylashgan region (server: setGlobalOptions).
  static const region = 'europe-west1';

  /// Mahalliy emulyator: `firebase emulators:start` (loyiha: demo-aipply).
  ///
  /// [host] — veb va iOS simulyator uchun 127.0.0.1, Android emulyator
  /// uchun 10.0.2.2, haqiqiy telefon uchun kompyuterning tarmoqdagi IP'si.
  static Future<FirebaseBackend> emulator({
    String host = '127.0.0.1',
    required Backend data,
  }) async {
    final app = await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'demo-api-key',
        appId: '1:000000000000:web:0000000000000000000000',
        messagingSenderId: '000000000000',
        projectId: 'demo-aipply',
      ),
    );
    final auth = FirebaseAuth.instanceFor(app: app);
    final db = FirebaseFirestore.instanceFor(app: app);
    final functions = FirebaseFunctions.instanceFor(app: app, region: region);
    await auth.useAuthEmulator(host, 9099);
    db.useFirestoreEmulator(host, 8080);
    functions.useFunctionsEmulator(host, 5001);
    return FirebaseBackend._(
      auth: FirebaseAuthRepository(auth: auth, db: db, functions: functions),
      data: data,
    );
  }

  /// Haqiqiy Firebase loyihasi. [options] — `flutterfire configure` yaratgan
  /// `DefaultFirebaseOptions.currentPlatform`.
  static Future<FirebaseBackend> production({
    required FirebaseOptions options,
    required Backend data,
  }) async {
    final app = await Firebase.initializeApp(options: options);
    final db = FirebaseFirestore.instanceFor(app: app)
      ..settings = const Settings(persistenceEnabled: true);
    return FirebaseBackend._(
      auth: FirebaseAuthRepository(
        auth: FirebaseAuth.instanceFor(app: app),
        db: db,
        functions: FirebaseFunctions.instanceFor(app: app, region: region),
      ),
      data: data,
    );
  }

  @override
  bool get isDemo => _data.isDemo;

  @override
  bool get isDemoAuth => false;

  @override
  final AuthRepository auth;
  @override
  BranchRepository get branches => _data.branches;
  @override
  LessonRepository get lessons => _data.lessons;
  @override
  SubstitutionRepository get substitutions => _data.substitutions;
  @override
  TaskRepository get tasks => _data.tasks;
  @override
  NotificationRepository get notifications => _data.notifications;
  @override
  AnnouncementRepository get announcements => _data.announcements;
  @override
  PerformanceRepository get performance => _data.performance;
  @override
  DashboardRepository get dashboard => _data.dashboard;
  @override
  TeacherRepository get teachers => _data.teachers;
  @override
  TeacherRecordsRepository get teacherRecords => _data.teacherRecords;

  @override
  OnboardingRepository get onboarding => _data.onboarding;

  @override
  OnboardingReviewRepository get onboardingReview => _data.onboardingReview;

  @override
  AcademicBackend get academic => _data.academic;
  @override
  QualityBackend get quality => _data.quality;
  @override
  GrowthBackend get growth => _data.growth;
  @override
  CommsBackend get comms => _data.comms;
  @override
  CareerBackend get career => _data.career;
  @override
  ExamsBackend get exams => _data.exams;
  @override
  ContentBackend get content => _data.content;
  @override
  EngagementBackend get engagement => _data.engagement;
}

/// Ilova qaysi backend bilan ishlashi — build paytida tanlanadi:
///
///   flutter run                                   → demo (internetsiz)
///   flutter run --dart-define=BACKEND=emulator    → Firebase emulyatori + Telegram
///   --dart-define=EMULATOR_HOST=192.168.1.10      → telefon uchun kompyuter IP'si
abstract final class BackendFactory {
  static const mode = String.fromEnvironment('BACKEND', defaultValue: 'demo');
  static const emulatorHost = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: '127.0.0.1',
  );

  static Future<Backend> fromEnvironment() async => switch (mode) {
    'emulator' => await FirebaseBackend.emulator(
      host: emulatorHost,
      data: DemoBackend(),
    ),
    'demo' => DemoBackend(),
    _ => throw UnsupportedError(
      "BACKEND=$mode qo'llab-quvvatlanmaydi (demo | emulator). "
      'Haqiqiy loyiha flutterfire configure dan keyin qo\'shiladi.',
    ),
  };
}
