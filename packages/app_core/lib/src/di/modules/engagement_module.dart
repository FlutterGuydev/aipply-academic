import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

/// Gamifikatsiya (tanga, reyting, oy ustozi), o'quvchi bahosi, madaniyat
/// (qadriyatlar, odob-axloq, networking), xonalar grafigi va eslatmalar:
/// repository'lar va use case'lar.
void registerEngagementModule(GetIt sl, Backend backend) {
  sl
    ..registerSingleton<EngagementRepository>(backend.engagement.engagement)
    // Tangalar va "Oy ustozi".
    ..registerFactory(() => GetCoinBoard(sl(), sl(), sl(), sl()))
    ..registerFactory(() => ConfirmTeacherOfMonth(sl(), sl()))
    ..registerFactory(() => SaveCoinRules(sl()))
    // O'quvchi baholari.
    ..registerFactory(() => GetRatingBoard(sl(), sl(), sl()))
    ..registerFactory(() => GetTeacherRating(sl(), sl()))
    ..registerFactory(() => AddStudentRatings(sl(), sl()))
    // Madaniyat va networking.
    ..registerFactory(() => GetCulture(sl()))
    ..registerFactory(() => GetCultureAcks(sl(), sl()))
    ..registerFactory(() => PublishCultureDoc(sl()))
    ..registerFactory(() => AcknowledgeCulture(sl()))
    ..registerFactory(() => GetStaffDirectory(sl()))
    ..registerFactory(() => UpdateStaffProfile(sl()))
    // Xonalar grafigi va eslatmalar.
    ..registerFactory(() => GetRoomBoard(sl(), sl()))
    ..registerFactory(() => GetLessonReminders(sl(), sl()));
}
