import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../auth/user_role.dart';
import '../core/failure.dart';
import '../core/result.dart';
import 'comms_access.dart';

final class Room extends Equatable {
  const Room({
    required this.id,
    required this.name,
    required this.capacity,
    this.active = true,
  });

  final String id;
  final String name;
  final int capacity;
  final bool active;

  Room copyWith({String? name, int? capacity, bool? active}) => Room(
    id: id,
    name: name ?? this.name,
    capacity: capacity ?? this.capacity,
    active: active ?? this.active,
  );

  @override
  List<Object?> get props => [id, name, capacity, active];
}

final class BranchSetup extends Equatable {
  const BranchSetup({
    required this.id,
    required this.name,
    this.rooms = const [],
    this.online = false,
  });

  final String id;
  final String name;
  final List<Room> rooms;

  /// Onlayn filialda xona bo'lmaydi.
  final bool online;

  int get activeRooms => rooms.where((r) => r.active).length;

  BranchSetup withRooms(List<Room> rooms) =>
      BranchSetup(id: id, name: name, rooms: rooms, online: online);

  @override
  List<Object?> get props => [id, name, rooms, online];
}

/// Dars qoidalari: hisobot muddati, tayyorgarlik, o'rinbosar xabarlari.
final class LessonRules extends Equatable {
  const LessonRules({
    this.reportDeadlineHour = 23,
    this.preparationHoursBefore = 2,
    this.firstAlertHours = 4,
    this.secondAlertHours = 2,
    this.lessonMinutes = 90,
  });

  /// Dars hisoboti dars kuni shu soatgacha.
  final int reportDeadlineHour;

  /// Tayyorgarlik darsdan necha soat oldin tugashi kerak.
  final int preparationHoursBefore;

  /// O'rinbosar topilmasa, menejerga darsdan N soat oldin xabar.
  final int firstAlertHours;
  final int secondAlertHours;
  final int lessonMinutes;

  static const reportHourRange = (min: 18, max: 23);
  static const preparationRange = (min: 1, max: 24);
  static const alertRange = (min: 1, max: 24);
  static const lessonRange = (min: 45, max: 180);

  LessonRules copyWith({
    int? reportDeadlineHour,
    int? preparationHoursBefore,
    int? firstAlertHours,
    int? secondAlertHours,
    int? lessonMinutes,
  }) => LessonRules(
    reportDeadlineHour: reportDeadlineHour ?? this.reportDeadlineHour,
    preparationHoursBefore:
        preparationHoursBefore ?? this.preparationHoursBefore,
    firstAlertHours: firstAlertHours ?? this.firstAlertHours,
    secondAlertHours: secondAlertHours ?? this.secondAlertHours,
    lessonMinutes: lessonMinutes ?? this.lessonMinutes,
  );

  @override
  List<Object?> get props => [
    reportDeadlineHour,
    preparationHoursBefore,
    firstAlertHours,
    secondAlertHours,
    lessonMinutes,
  ];
}

/// Bildirishnoma yuboriladigan hodisalar.
enum NotifyEvent {
  substituteMissing,
  lessonReportMissing,
  taskOverdue,
  evaluationPublished,
  appealSubmitted,
  levelApplication,
  announcement,
}

final class ChannelPrefs extends Equatable {
  const ChannelPrefs({this.telegram = true, this.app = true});

  final bool telegram;
  final bool app;

  bool get muted => !telegram && !app;

  ChannelPrefs copyWith({bool? telegram, bool? app}) =>
      ChannelPrefs(telegram: telegram ?? this.telegram, app: app ?? this.app);

  @override
  List<Object?> get props => [telegram, app];
}

/// Admin panel xodimi (faqat ko'rish uchun ro'yxat).
final class StaffMember extends Equatable {
  const StaffMember({
    required this.id,
    required this.name,
    required this.role,
    required this.branchNames,
  });

  final String id;
  final String name;
  final UserRole role;
  final List<String> branchNames;

  @override
  List<Object?> get props => [id, name, role, branchNames];
}

final class AcademySettings extends Equatable {
  const AcademySettings({
    required this.branches,
    required this.rules,
    required this.notifications,
    required this.staff,
  });

  final List<BranchSetup> branches;
  final LessonRules rules;
  final Map<NotifyEvent, ChannelPrefs> notifications;
  final List<StaffMember> staff;

  BranchSetup? branch(String id) =>
      branches.where((b) => b.id == id).firstOrNull;

  @override
  List<Object?> get props => [branches, rules, notifications, staff];
}

enum SettingsRule {
  /// O'rinbosar topilmagani haqidagi xabarni butunlay o'chirib bo'lmaydi.
  criticalEventMuted,

  /// Ikkinchi eslatma birinchisidan keyin (darsga yaqinroq) bo'lishi kerak.
  alertOrder,

  /// Onlayn filialga xona qo'shilmaydi.
  onlineBranchRooms,
}

abstract interface class SettingsRepository {
  Future<Result<AcademySettings>> settings();
  Future<Result<AcademySettings>> addBranch(String name, {required AppUser by});

  /// [roomId] null — yangi xona.
  Future<Result<AcademySettings>> saveRoom(
    String branchId, {
    String? roomId,
    required String name,
    required int capacity,
    required AppUser by,
  });
  Future<Result<AcademySettings>> setRoomActive(
    String branchId,
    String roomId, {
    required bool active,
    required AppUser by,
  });
  Future<Result<AcademySettings>> saveRules(
    LessonRules rules, {
    required AppUser by,
  });
  Future<Result<AcademySettings>> saveNotifications(
    Map<NotifyEvent, ChannelPrefs> prefs, {
    required AppUser by,
  });
}

final class GetSettings {
  const GetSettings(this._repo);
  final SettingsRepository _repo;

  Future<Result<AcademySettings>> call() => _repo.settings();
}

String _norm(String s) =>
    s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Avval joriy sozlamalarni oladi (nom takrorlanmasligini tekshirish uchun).
Future<Result<AcademySettings>> _editable(
  SettingsRepository repo,
  AppUser by,
) async {
  if (!by.role.canEditSettings) {
    return const Result.err(PermissionDeniedFailure());
  }
  return repo.settings();
}

final class AddBranch {
  const AddBranch(this._repo);
  final SettingsRepository _repo;

  static const nameField = 'branchName';

  static ValidationReason? validate(String name, AcademySettings s) {
    if (name.trim().isEmpty) return ValidationReason.empty;
    if (s.branches.any((b) => _norm(b.name) == _norm(name))) {
      return ValidationReason.invalidFormat;
    }
    return null;
  }

  Future<Result<AcademySettings>> call(
    String name, {
    required AppUser by,
  }) async {
    final cur = await _editable(_repo, by);
    if (cur case Err(:final failure)) return Result.err(failure);
    final reason = validate(name, cur.valueOrNull!);
    if (reason != null) return Result.err(ValidationFailure(nameField, reason));
    return _repo.addBranch(name.trim(), by: by);
  }
}

final class SaveRoom {
  const SaveRoom(this._repo);
  final SettingsRepository _repo;

  static const nameField = 'roomName';
  static const capacityField = 'roomCapacity';
  static const capacityRange = (min: 1, max: 200);

  static Map<String, ValidationReason> validate(
    BranchSetup branch, {
    String? roomId,
    required String name,
    required int? capacity,
  }) {
    final errors = <String, ValidationReason>{};
    if (name.trim().isEmpty) {
      errors[nameField] = ValidationReason.empty;
    } else if (branch.rooms.any(
      (r) => r.id != roomId && _norm(r.name) == _norm(name),
    )) {
      errors[nameField] = ValidationReason.invalidFormat;
    }
    if (capacity == null) {
      errors[capacityField] = ValidationReason.empty;
    } else if (capacity < capacityRange.min || capacity > capacityRange.max) {
      errors[capacityField] = ValidationReason.invalidFormat;
    }
    return errors;
  }

  Future<Result<AcademySettings>> call(
    String branchId, {
    String? roomId,
    required String name,
    required int? capacity,
    required AppUser by,
  }) async {
    final cur = await _editable(_repo, by);
    if (cur case Err(:final failure)) return Result.err(failure);
    final branch = cur.valueOrNull!.branch(branchId);
    if (branch == null) return const Result.err(NotFoundFailure());
    if (branch.online) {
      return const Result.err(RuleFailure(SettingsRule.onlineBranchRooms));
    }
    if (roomId != null && !branch.rooms.any((r) => r.id == roomId)) {
      return const Result.err(NotFoundFailure());
    }
    final errors = validate(
      branch,
      roomId: roomId,
      name: name,
      capacity: capacity,
    );
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.saveRoom(
      branchId,
      roomId: roomId,
      name: name.trim(),
      capacity: capacity!,
      by: by,
    );
  }
}

final class SetRoomActive {
  const SetRoomActive(this._repo);
  final SettingsRepository _repo;

  Future<Result<AcademySettings>> call(
    String branchId,
    String roomId, {
    required bool active,
    required AppUser by,
  }) async {
    final cur = await _editable(_repo, by);
    if (cur case Err(:final failure)) return Result.err(failure);
    final room = cur.valueOrNull!
        .branch(branchId)
        ?.rooms
        .where((r) => r.id == roomId)
        .firstOrNull;
    if (room == null) return const Result.err(NotFoundFailure());
    return _repo.setRoomActive(branchId, roomId, active: active, by: by);
  }
}

final class SaveLessonRules {
  const SaveLessonRules(this._repo);
  final SettingsRepository _repo;

  static const reportHourField = 'rulesReportHour';
  static const preparationField = 'rulesPreparation';
  static const firstAlertField = 'rulesFirstAlert';
  static const secondAlertField = 'rulesSecondAlert';
  static const lessonField = 'rulesLessonMinutes';

  static bool _in(int v, ({int min, int max}) r) => v >= r.min && v <= r.max;

  static Map<String, ValidationReason> validate(LessonRules r) => {
    if (!_in(r.reportDeadlineHour, LessonRules.reportHourRange))
      reportHourField: ValidationReason.invalidFormat,
    if (!_in(r.preparationHoursBefore, LessonRules.preparationRange))
      preparationField: ValidationReason.invalidFormat,
    if (!_in(r.firstAlertHours, LessonRules.alertRange))
      firstAlertField: ValidationReason.invalidFormat,
    if (!_in(r.secondAlertHours, LessonRules.alertRange))
      secondAlertField: ValidationReason.invalidFormat,
    if (!_in(r.lessonMinutes, LessonRules.lessonRange))
      lessonField: ValidationReason.invalidFormat,
  };

  Future<Result<AcademySettings>> call(
    LessonRules rules, {
    required AppUser by,
  }) async {
    if (!by.role.canEditSettings) {
      return const Result.err(PermissionDeniedFailure());
    }
    final errors = validate(rules);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    if (rules.secondAlertHours >= rules.firstAlertHours) {
      return const Result.err(RuleFailure(SettingsRule.alertOrder));
    }
    return _repo.saveRules(rules, by: by);
  }
}

final class SaveNotificationPrefs {
  const SaveNotificationPrefs(this._repo);
  final SettingsRepository _repo;

  Future<Result<AcademySettings>> call(
    Map<NotifyEvent, ChannelPrefs> prefs, {
    required AppUser by,
  }) async {
    if (!by.role.canEditSettings) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (prefs[NotifyEvent.substituteMissing]?.muted ?? false) {
      return const Result.err(RuleFailure(SettingsRule.criticalEventMuted));
    }
    return _repo.saveNotifications(prefs, by: by);
  }
}
