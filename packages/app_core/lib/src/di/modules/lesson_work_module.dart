import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

import '../../lessons/lesson_draft_store.dart';

/// Darsga tayyorgarlik va dars hisoboti (Jarayon 03).
///
/// Qoralamalar telefon xotirasida saqlanadi. Testlar `configure` dan oldin
/// o'z [LessonDraftStore] ini ro'yxatga olishi mumkin — u almashtirilmaydi.
void registerLessonWorkModule(GetIt sl, Backend backend) {
  if (!sl.isRegistered<LessonDraftStore>()) {
    sl.registerSingleton<LessonDraftStore>(DeviceLessonDraftStore());
  }
  sl
    ..registerSingleton<LessonWorkRepository>(backend.academic.lessonWork)
    ..registerFactory(() => GetLessonWork(sl()))
    ..registerFactory(() => StartPreparation(sl()))
    ..registerFactory(() => TogglePreparationItem(sl()))
    ..registerFactory(() => SubmitLessonReport(sl(), sl()));
}
