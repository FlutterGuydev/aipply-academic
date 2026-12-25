import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';

/// Uchrashuvlar, e'lonlar, hisobotlar, audit jurnali va sozlamalar:
/// repository'lar va use case'lar.
void registerCommsModule(GetIt sl, Backend backend) {
  final comms = backend.comms;
  sl
    ..registerSingleton<MeetingRepository>(comms.meetings)
    ..registerSingleton<AnnouncementBoardRepository>(comms.announcementBoard)
    ..registerSingleton<ReportRepository>(comms.reports)
    ..registerSingleton<AuditRepository>(comms.audit)
    ..registerSingleton<SettingsRepository>(comms.settings)
    // Uchrashuvlar.
    ..registerFactory(() => GetMeetingBoard(sl(), sl()))
    ..registerFactory(() => GetMeetingPeople(sl()))
    ..registerFactory(() => CreateMeeting(sl(), sl()))
    ..registerFactory(() => RescheduleMeeting(sl(), sl()))
    ..registerFactory(() => CancelMeeting(sl()))
    ..registerFactory(() => RecordMeetingOutcome(sl(), sl()))
    // E'lonlar.
    ..registerFactory(() => GetAnnouncementBoard(sl()))
    ..registerFactory(() => GetAudienceOptions(sl()))
    ..registerFactory(() => CreateAnnouncement(sl(), sl()))
    ..registerFactory(() => SendAnnouncementReminder(sl(), sl()))
    ..registerFactory(() => ArchiveAnnouncement(sl()))
    // Hisobotlar va audit.
    ..registerFactory(() => GetReport(sl()))
    ..registerFactory(() => GetAuditLog(sl()))
    // Sozlamalar.
    ..registerFactory(() => GetSettings(sl()))
    ..registerFactory(() => AddBranch(sl()))
    ..registerFactory(() => SaveRoom(sl()))
    ..registerFactory(() => SetRoomActive(sl()))
    ..registerFactory(() => SaveLessonRules(sl()))
    ..registerFactory(() => SaveNotificationPrefs(sl()));
}
