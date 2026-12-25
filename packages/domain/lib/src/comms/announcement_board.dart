import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../organization/branch.dart';
import '../organization/teacher_level.dart';
import '../teachers/teacher.dart';
import 'comms_access.dart';

/// Kimga: barcha ustozlar, bitta filial yoki bitta daraja.
enum AudienceKind { all, branch, level }

final class AnnouncementAudience extends Equatable {
  const AnnouncementAudience.all()
    : kind = AudienceKind.all,
      branchId = null,
      level = null;
  const AnnouncementAudience.branch(String this.branchId)
    : kind = AudienceKind.branch,
      level = null;
  const AnnouncementAudience.level(TeacherLevel this.level)
    : kind = AudienceKind.level,
      branchId = null;

  final AudienceKind kind;
  final String? branchId;
  final TeacherLevel? level;

  /// E'lon faqat ishlayotgan ustozlarga boradi (faol va moslashuvdagi).
  bool includes(TeacherSummary t) {
    if (t.status == TeacherStatus.archived ||
        t.status == TeacherStatus.inactive) {
      return false;
    }
    return switch (kind) {
      AudienceKind.all => true,
      AudienceKind.branch => t.branchId == branchId,
      AudienceKind.level => t.level == level,
    };
  }

  @override
  List<Object?> get props => [kind, branchId, level];
}

/// E'lon oluvchi va u tasdiqlagan vaqt.
final class AnnouncementRecipient extends Equatable {
  const AnnouncementRecipient({
    required this.id,
    required this.name,
    this.acknowledgedAt,
  });

  final String id;
  final String name;
  final DateTime? acknowledgedAt;

  bool get acknowledged => acknowledgedAt != null;

  AnnouncementRecipient acknowledge(DateTime at) =>
      AnnouncementRecipient(id: id, name: name, acknowledgedAt: at);

  @override
  List<Object?> get props => [id, name, acknowledgedAt];
}

/// Faol / Muddati o'tgan / Arxivda — saqlanmaydi, hisoblanadi.
enum AnnouncementState { active, expired, archived }

enum AnnouncementRule {
  /// Tanlangan auditoriyada birorta ustoz yo'q.
  noRecipients,

  /// Hamma tasdiqlagan yoki tasdiq talab qilinmaydi — eslatma kerak emas.
  nothingToRemind,
}

final class AnnouncementPost extends Equatable {
  const AnnouncementPost({
    required this.id,
    required this.title,
    required this.body,
    required this.audience,
    required this.createdAt,
    required this.authorName,
    required this.recipients,
    this.requiresConfirmation = true,
    this.confirmBy,
    this.archived = false,
    this.lastReminderAt,
  });

  final String id;
  final String title;
  final String body;
  final AnnouncementAudience audience;
  final DateTime createdAt;
  final String authorName;

  /// Chiqarilgan paytdagi oluvchilar ro'yxati.
  final List<AnnouncementRecipient> recipients;
  final bool requiresConfirmation;

  /// Shu kun oxirigacha tasdiqlash kerak.
  final DateTime? confirmBy;
  final bool archived;
  final DateTime? lastReminderAt;

  int get total => recipients.length;
  int get acknowledgedCount => recipients.where((r) => r.acknowledged).length;
  double get ratio => total == 0 ? 0 : acknowledgedCount / total;

  List<AnnouncementRecipient> get pending =>
      recipients.where((r) => !r.acknowledged).toList();

  AnnouncementState stateAt(DateTime now) {
    if (archived) return AnnouncementState.archived;
    final by = confirmBy;
    if (by != null && now.isAfter(DateTime(by.year, by.month, by.day + 1))) {
      return AnnouncementState.expired;
    }
    return AnnouncementState.active;
  }

  bool isFor(String userId) => recipients.any((r) => r.id == userId);

  bool acknowledgedBy(String userId) =>
      recipients.any((r) => r.id == userId && r.acknowledged);

  AnnouncementPost copyWith({
    List<AnnouncementRecipient>? recipients,
    bool? archived,
    DateTime? lastReminderAt,
  }) => AnnouncementPost(
    id: id,
    title: title,
    body: body,
    audience: audience,
    createdAt: createdAt,
    authorName: authorName,
    recipients: recipients ?? this.recipients,
    requiresConfirmation: requiresConfirmation,
    confirmBy: confirmBy,
    archived: archived ?? this.archived,
    lastReminderAt: lastReminderAt ?? this.lastReminderAt,
  );

  @override
  List<Object?> get props => [
    id,
    title,
    body,
    audience,
    createdAt,
    authorName,
    recipients,
    requiresConfirmation,
    confirmBy,
    archived,
    lastReminderAt,
  ];
}

/// Auditoriya ro'yxatidagi ustozlar.
List<TeacherSummary> announcementRecipients(
  AnnouncementAudience audience,
  Iterable<TeacherSummary> teachers,
) => teachers.where(audience.includes).toList();

final class AnnouncementDraft extends Equatable {
  const AnnouncementDraft({
    this.title = '',
    this.body = '',
    this.audienceKind = AudienceKind.all,
    this.branchId,
    this.level,
    this.requiresConfirmation = true,
    this.confirmBy,
  });

  final String title;
  final String body;
  final AudienceKind audienceKind;
  final String? branchId;
  final TeacherLevel? level;
  final bool requiresConfirmation;
  final DateTime? confirmBy;

  /// To'liq tanlangan auditoriya; tanlanmagan bo'lsa — null.
  AnnouncementAudience? get audience => switch (audienceKind) {
    AudienceKind.all => const AnnouncementAudience.all(),
    AudienceKind.branch =>
      branchId == null ? null : AnnouncementAudience.branch(branchId!),
    AudienceKind.level =>
      level == null ? null : AnnouncementAudience.level(level!),
  };

  AnnouncementDraft copyWith({
    String? title,
    String? body,
    AudienceKind? audienceKind,
    String? Function()? branchId,
    TeacherLevel? Function()? level,
    bool? requiresConfirmation,
    DateTime? Function()? confirmBy,
  }) => AnnouncementDraft(
    title: title ?? this.title,
    body: body ?? this.body,
    audienceKind: audienceKind ?? this.audienceKind,
    branchId: branchId != null ? branchId() : this.branchId,
    level: level != null ? level() : this.level,
    requiresConfirmation: requiresConfirmation ?? this.requiresConfirmation,
    confirmBy: confirmBy != null ? confirmBy() : this.confirmBy,
  );

  @override
  List<Object?> get props => [
    title,
    body,
    audienceKind,
    branchId,
    level,
    requiresConfirmation,
    confirmBy,
  ];
}

/// Forma uchun: filiallar va ustozlar (auditoriya hajmini oldindan ko'rsatish).
final class AudienceOptions extends Equatable {
  const AudienceOptions({required this.branches, required this.teachers});

  final List<Branch> branches;
  final List<TeacherSummary> teachers;

  int countFor(AnnouncementAudience a) =>
      announcementRecipients(a, teachers).length;

  @override
  List<Object?> get props => [branches, teachers];
}

abstract interface class AnnouncementBoardRepository {
  Future<Result<List<AnnouncementPost>>> posts();
  Future<Result<AudienceOptions>> audienceOptions();
  Future<Result<AnnouncementPost>> create(
    AnnouncementDraft draft, {
    required AppUser by,
  });

  /// Tasdiqlamaganlarga eslatma yuboradi.
  Future<Result<AnnouncementPost>> remind(String id, {required AppUser by});
  Future<Result<AnnouncementPost>> archive(String id, {required AppUser by});
}

final class GetAnnouncementBoard {
  const GetAnnouncementBoard(this._repo);
  final AnnouncementBoardRepository _repo;

  /// Yangisi birinchi.
  Future<Result<List<AnnouncementPost>>> call() async => (await _repo.posts())
      .map((l) => [...l]..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
}

final class GetAudienceOptions {
  const GetAudienceOptions(this._repo);
  final AnnouncementBoardRepository _repo;

  Future<Result<AudienceOptions>> call() => _repo.audienceOptions();
}

final class CreateAnnouncement {
  const CreateAnnouncement(this._repo, this._clock);

  final AnnouncementBoardRepository _repo;
  final Clock _clock;

  static const titleField = 'announcementTitle';
  static const bodyField = 'announcementBody';
  static const audienceField = 'announcementAudience';
  static const confirmByField = 'announcementConfirmBy';

  static const titleMin = 3;
  static const bodyMin = 20;

  static Map<String, ValidationReason> validate(
    AnnouncementDraft d,
    DateTime now,
  ) {
    final errors = <String, ValidationReason>{};
    final title = d.title.trim();
    if (title.isEmpty) {
      errors[titleField] = ValidationReason.empty;
    } else if (title.length < titleMin) {
      errors[titleField] = ValidationReason.tooShort;
    }
    final body = d.body.trim();
    if (body.isEmpty) {
      errors[bodyField] = ValidationReason.empty;
    } else if (body.length < bodyMin) {
      errors[bodyField] = ValidationReason.tooShort;
    }
    if (d.audience == null) errors[audienceField] = ValidationReason.empty;
    if (d.requiresConfirmation) {
      final by = d.confirmBy;
      if (by == null) {
        errors[confirmByField] = ValidationReason.empty;
      } else if (by.dateOnly.isBefore(now.dateOnly)) {
        errors[confirmByField] = ValidationReason.inPast;
      }
    }
    return errors;
  }

  Future<Result<AnnouncementPost>> call(
    AnnouncementDraft draft, {
    required AppUser by,
  }) {
    if (!by.role.canPublishAnnouncements) {
      return Future.value(const Result.err(PermissionDeniedFailure()));
    }
    final errors = validate(draft, _clock.now());
    if (errors.isNotEmpty) {
      return Future.value(Result.err(InvalidFormFailure(errors)));
    }
    return _repo.create(draft, by: by);
  }
}

Future<Result<AnnouncementPost>> _post(
  AnnouncementBoardRepository repo,
  String id,
) async => (await repo.posts()).fold(
  (f) => Result.err(f),
  (l) => switch (l.where((p) => p.id == id).firstOrNull) {
    final p? => Result.ok(p),
    null => const Result.err(NotFoundFailure()),
  },
);

final class SendAnnouncementReminder {
  const SendAnnouncementReminder(this._repo, this._clock);

  final AnnouncementBoardRepository _repo;
  final Clock _clock;

  Future<Result<AnnouncementPost>> call(
    String id, {
    required AppUser by,
  }) async {
    if (!by.role.canPublishAnnouncements) {
      return const Result.err(PermissionDeniedFailure());
    }
    final found = await _post(_repo, id);
    if (found case Err(:final failure)) return Result.err(failure);
    final p = found.valueOrNull!;
    final state = p.stateAt(_clock.now());
    if (state != AnnouncementState.active) {
      return Result.err(InvalidTransitionFailure(state, 'remind'));
    }
    if (!p.requiresConfirmation || p.pending.isEmpty) {
      return const Result.err(RuleFailure(AnnouncementRule.nothingToRemind));
    }
    return _repo.remind(id, by: by);
  }
}

final class ArchiveAnnouncement {
  const ArchiveAnnouncement(this._repo);

  final AnnouncementBoardRepository _repo;

  Future<Result<AnnouncementPost>> call(
    String id, {
    required AppUser by,
  }) async {
    if (!by.role.canPublishAnnouncements) {
      return const Result.err(PermissionDeniedFailure());
    }
    final found = await _post(_repo, id);
    if (found case Err(:final failure)) return Result.err(failure);
    if (found.valueOrNull!.archived) {
      return const Result.err(
        InvalidTransitionFailure(
          AnnouncementState.archived,
          AnnouncementState.archived,
        ),
      );
    }
    return _repo.archive(id, by: by);
  }
}
