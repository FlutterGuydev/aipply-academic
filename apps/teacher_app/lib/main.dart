import 'package:app_core/app_core.dart';
import 'package:domain/domain.dart';
import 'package:firebase_backend/firebase_backend.dart';
import 'package:material_ui/material_ui.dart';

import 'app/teacher_app.dart';

/// Backend build paytida tanlanadi (BackendFactory):
///   flutter run                                 → demo, internetsiz
///   flutter run --dart-define=BACKEND=emulator  → Firebase emulyatori + Telegram kodi
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ServiceLocator.configure(
    backend: await BackendFactory.fromEnvironment(),
    audience: AppAudience.teacherApp,
  );
  runApp(const TeacherApp());
}
