import 'package:domain/domain.dart';

import '../demo/demo_meetings.dart';
import '../demo/demo_reports.dart';
import '../demo/demo_settings.dart';
import '../demo/demo_store.dart';

/// Uchrashuvlar, E'lonlar, Hisobotlar, Audit jurnali, Sozlamalar modullari
/// repository'lari (Abstract Factory'ning bo'lagi).
/// [Backend.comms] orqali olinadi; Firebase ulanganda shu interfeys almashadi.
abstract interface class CommsBackend {
  MeetingRepository get meetings;
  AnnouncementBoardRepository get announcementBoard;
  ReportRepository get reports;
  AuditRepository get audit;
  SettingsRepository get settings;
}

Future<T> _delay<T>(T Function() body) =>
    Future.delayed(DemoStore.latency, body);

final class DemoCommsBackend implements CommsBackend {
  DemoCommsBackend(this._store);

  final DemoStore _store;

  @override
  late final MeetingRepository meetings = _DemoMeetingRepository(
    DemoMeetings(_store),
  );
  @override
  late final AnnouncementBoardRepository announcementBoard =
      _DemoAnnouncementBoardRepository(_store);
  @override
  late final ReportRepository reports = _DemoReportRepository(
    DemoReports(_store),
  );
  @override
  late final AuditRepository audit = _DemoAuditRepository(_store);
  @override
  late final SettingsRepository settings = _DemoSettingsRepository(
    DemoSettings(_store),
  );
}

final class _DemoMeetingRepository implements MeetingRepository {
  _DemoMeetingRepository(this._data);
  final DemoMeetings _data;

  @override
  Future<Result<List<Meeting>>> meetings() =>
      _delay(() => Result.ok(_data.meetings));

  @override
  Future<Result<List<MeetingPerson>>> people() =>
      _delay(() => Result.ok(_data.people));

  @override
  Future<Result<Meeting>> create(MeetingDraft draft, {required AppUser by}) =>
      _delay(() => _data.create(draft, by));

  @override
  Future<Result<Meeting>> reschedule(
    String id, {
    required DateTime startsAt,
    required int durationMinutes,
    required AppUser by,
  }) => _delay(() => _data.reschedule(id, startsAt, durationMinutes, by));

  @override
  Future<Result<Meeting>> cancel(
    String id, {
    required String reason,
    required AppUser by,
  }) => _delay(() => _data.cancel(id, reason, by));

  @override
  Future<Result<Meeting>> recordOutcome(
    String id,
    OutcomeDraft outcome, {
    required AppUser by,
  }) => _delay(() => _data.recordOutcome(id, outcome, by));
}

final class _DemoAnnouncementBoardRepository
    implements AnnouncementBoardRepository {
  _DemoAnnouncementBoardRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<List<AnnouncementPost>>> posts() =>
      _delay(() => Result.ok(_store.announcementBoard.posts));

  @override
  Future<Result<AudienceOptions>> audienceOptions() => _delay(
    () => Result.ok(
      AudienceOptions(
        branches: _store.branches,
        teachers: List.unmodifiable(_store.teachers.teachers),
      ),
    ),
  );

  @override
  Future<Result<AnnouncementPost>> create(
    AnnouncementDraft draft, {
    required AppUser by,
  }) => _delay(() => _store.announcementBoard.create(draft, by));

  @override
  Future<Result<AnnouncementPost>> remind(String id, {required AppUser by}) =>
      _delay(() => _store.announcementBoard.remind(id, by));

  @override
  Future<Result<AnnouncementPost>> archive(String id, {required AppUser by}) =>
      _delay(() => _store.announcementBoard.archive(id, by));
}

final class _DemoReportRepository implements ReportRepository {
  _DemoReportRepository(this._data);
  final DemoReports _data;

  @override
  Future<Result<AcademicReport>> report(
    ReportKind kind,
    ReportPeriod period, {
    String? branchId,
  }) => _delay(() => Result.ok(_data.report(kind, period, branchId: branchId)));
}

final class _DemoAuditRepository implements AuditRepository {
  _DemoAuditRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<List<AuditEntry>>> entries() =>
      _delay(() => Result.ok(_store.audit.entries));
}

final class _DemoSettingsRepository implements SettingsRepository {
  _DemoSettingsRepository(this._data);
  final DemoSettings _data;

  @override
  Future<Result<AcademySettings>> settings() =>
      _delay(() => Result.ok(_data.settings));

  @override
  Future<Result<AcademySettings>> addBranch(
    String name, {
    required AppUser by,
  }) => _delay(() => Result.ok(_data.addBranch(name, by)));

  @override
  Future<Result<AcademySettings>> saveRoom(
    String branchId, {
    String? roomId,
    required String name,
    required int capacity,
    required AppUser by,
  }) => _delay(
    () => Result.ok(_data.saveRoom(branchId, roomId, name, capacity, by)),
  );

  @override
  Future<Result<AcademySettings>> setRoomActive(
    String branchId,
    String roomId, {
    required bool active,
    required AppUser by,
  }) => _delay(
    () => Result.ok(_data.setRoomActive(branchId, roomId, active, by)),
  );

  @override
  Future<Result<AcademySettings>> saveRules(
    LessonRules rules, {
    required AppUser by,
  }) => _delay(() => Result.ok(_data.saveRules(rules, by)));

  @override
  Future<Result<AcademySettings>> saveNotifications(
    Map<NotifyEvent, ChannelPrefs> prefs, {
    required AppUser by,
  }) => _delay(() => Result.ok(_data.saveNotifications(prefs, by)));
}
