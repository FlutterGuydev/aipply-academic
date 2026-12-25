import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../auth/user_role.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import 'comms_access.dart';

/// Uchrashuv turi.
enum MeetingKind { council, oneOnOne, training, branchMeeting }

/// Saqlanadigan holat. "Natija kutilmoqda" saqlanmaydi — vaqtdan hisoblanadi.
enum MeetingStatus { scheduled, completed, cancelled }

/// Ishtirokchi javobi.
enum Rsvp { pending, accepted, declined }

/// Ro'yxat tablari: Kelgusi / O'tgan / Bekor qilingan.
enum MeetingTab { upcoming, past, cancelled }

enum MeetingRule {
  /// Uchrashuv hali boshlanmagan — natijani yozib bo'lmaydi.
  notStartedYet,
}

final class MeetingParticipant extends Equatable {
  const MeetingParticipant({
    required this.id,
    required this.name,
    this.rsvp = Rsvp.pending,
  });

  final String id;
  final String name;
  final Rsvp rsvp;

  @override
  List<Object?> get props => [id, name, rsvp];
}

/// Natijadagi topshiriq: "Ochiq dars rejasini yuborish — Madina, 28.12".
final class ActionItem extends Equatable {
  const ActionItem({
    required this.title,
    required this.ownerId,
    required this.ownerName,
    required this.dueDate,
  });

  final String title;
  final String ownerId;
  final String ownerName;
  final DateTime dueDate;

  @override
  List<Object?> get props => [title, ownerId, ownerName, dueDate];
}

final class MeetingOutcome extends Equatable {
  const MeetingOutcome({
    required this.decisions,
    required this.actionItems,
    required this.recordedBy,
    required this.recordedAt,
  });

  final String decisions;
  final List<ActionItem> actionItems;
  final String recordedBy;
  final DateTime recordedAt;

  @override
  List<Object?> get props => [decisions, actionItems, recordedBy, recordedAt];
}

final class Meeting extends Equatable {
  const Meeting({
    required this.id,
    required this.title,
    required this.kind,
    required this.startsAt,
    required this.durationMinutes,
    required this.place,
    required this.organizerId,
    required this.organizerName,
    required this.participants,
    required this.agenda,
    this.status = MeetingStatus.scheduled,
    this.cancelReason,
    this.outcome,
  });

  final String id;
  final String title;
  final MeetingKind kind;
  final DateTime startsAt;
  final int durationMinutes;

  /// "301-xona" yoki onlayn havola.
  final String place;
  final String organizerId;
  final String organizerName;
  final List<MeetingParticipant> participants;
  final List<String> agenda;
  final MeetingStatus status;
  final String? cancelReason;
  final MeetingOutcome? outcome;

  DateTime get endsAt => startsAt.add(Duration(minutes: durationMinutes));

  bool hasStarted(DateTime now) => !now.isBefore(startsAt);

  /// Boshlangan, lekin natija hali yozilmagan.
  bool awaitsOutcome(DateTime now) =>
      status == MeetingStatus.scheduled && hasStarted(now);

  MeetingTab tabAt(DateTime now) => switch (status) {
    MeetingStatus.cancelled => MeetingTab.cancelled,
    MeetingStatus.completed => MeetingTab.past,
    MeetingStatus.scheduled =>
      now.isBefore(endsAt) ? MeetingTab.upcoming : MeetingTab.past,
  };

  int countOf(Rsvp r) => participants.where((p) => p.rsvp == r).length;

  bool overlaps(DateTime start, int minutes) {
    final end = start.add(Duration(minutes: minutes));
    return start.isBefore(endsAt) && startsAt.isBefore(end);
  }

  /// Uchrashuvni tashkilotchi yoki rahbar (menejer, akademik rahbar) boshqaradi.
  bool canBeManagedBy(AppUser user) =>
      user.id == organizerId || user.role.canManageAllMeetings;

  Meeting copyWith({
    DateTime? startsAt,
    int? durationMinutes,
    MeetingStatus? status,
    String? cancelReason,
    MeetingOutcome? outcome,
  }) => Meeting(
    id: id,
    title: title,
    kind: kind,
    startsAt: startsAt ?? this.startsAt,
    durationMinutes: durationMinutes ?? this.durationMinutes,
    place: place,
    organizerId: organizerId,
    organizerName: organizerName,
    participants: participants,
    agenda: agenda,
    status: status ?? this.status,
    cancelReason: cancelReason ?? this.cancelReason,
    outcome: outcome ?? this.outcome,
  );

  @override
  List<Object?> get props => [
    id,
    title,
    kind,
    startsAt,
    durationMinutes,
    place,
    organizerId,
    organizerName,
    participants,
    agenda,
    status,
    cancelReason,
    outcome,
  ];
}

/// Uchrashuvga taklif qilinadigan odam: ustoz yoki xodim.
final class MeetingPerson extends Equatable {
  const MeetingPerson({required this.id, required this.name, this.role});

  final String id;
  final String name;

  /// Xodimlar uchun lavozim; ustozlar uchun null.
  final UserRole? role;

  @override
  List<Object?> get props => [id, name, role];
}

/// Vaqt to'qnashuvi: ishtirokchining shu vaqtda boshqa uchrashuvi bor.
final class MeetingConflict extends Equatable {
  const MeetingConflict({required this.personName, required this.meeting});

  final String personName;
  final Meeting meeting;

  @override
  List<Object?> get props => [personName, meeting];
}

/// Rejalashtirilgan uchrashuvlar orasidan to'qnashuvlarni topadi. Bu taqiq
/// emas — ogohlantirish: tashkilotchi baribir saqlashi mumkin.
List<MeetingConflict> meetingConflicts(
  Iterable<Meeting> all, {
  required Set<String> participantIds,
  required DateTime start,
  required int minutes,
  String? excludeId,
}) => [
  for (final m in all)
    if (m.id != excludeId &&
        m.status == MeetingStatus.scheduled &&
        m.overlaps(start, minutes))
      for (final p in m.participants)
        if (participantIds.contains(p.id))
          MeetingConflict(personName: p.name, meeting: m),
];

final class MeetingDraft extends Equatable {
  const MeetingDraft({
    this.title = '',
    this.kind,
    this.startsAt,
    this.durationMinutes = 60,
    this.place = '',
    this.participantIds = const {},
    this.agenda = const [],
  });

  final String title;
  final MeetingKind? kind;
  final DateTime? startsAt;
  final int durationMinutes;
  final String place;
  final Set<String> participantIds;
  final List<String> agenda;

  /// Bo'sh qatorlarsiz kun tartibi.
  List<String> get cleanAgenda =>
      agenda.map((a) => a.trim()).where((a) => a.isNotEmpty).toList();

  @override
  List<Object?> get props => [
    title,
    kind,
    startsAt,
    durationMinutes,
    place,
    participantIds,
    agenda,
  ];
}

final class OutcomeDraft extends Equatable {
  const OutcomeDraft({this.decisions = '', this.actionItems = const []});

  final String decisions;
  final List<ActionItem> actionItems;

  @override
  List<Object?> get props => [decisions, actionItems];
}

abstract interface class MeetingRepository {
  Future<Result<List<Meeting>>> meetings();
  Future<Result<List<MeetingPerson>>> people();
  Future<Result<Meeting>> create(MeetingDraft draft, {required AppUser by});
  Future<Result<Meeting>> reschedule(
    String id, {
    required DateTime startsAt,
    required int durationMinutes,
    required AppUser by,
  });
  Future<Result<Meeting>> cancel(
    String id, {
    required String reason,
    required AppUser by,
  });
  Future<Result<Meeting>> recordOutcome(
    String id,
    OutcomeDraft outcome, {
    required AppUser by,
  });
}

/// Tablar bo'yicha taqsimlangan ro'yxat.
final class MeetingBoard extends Equatable {
  const MeetingBoard({
    required this.upcoming,
    required this.past,
    required this.cancelled,
    required this.now,
  });

  /// Eng yaqini birinchi.
  final List<Meeting> upcoming;

  /// Natija kutayotganlari birinchi, keyin yangisidan eskisiga.
  final List<Meeting> past;
  final List<Meeting> cancelled;
  final DateTime now;

  List<Meeting> of(MeetingTab tab) => switch (tab) {
    MeetingTab.upcoming => upcoming,
    MeetingTab.past => past,
    MeetingTab.cancelled => cancelled,
  };

  int get awaitingOutcome => past.where((m) => m.awaitsOutcome(now)).length;

  /// Keyingi 7 kundagi uchrashuvlar.
  int get thisWeek => upcoming
      .where((m) => m.startsAt.isBefore(now.add(const Duration(days: 7))))
      .length;

  List<Meeting> get all => [...upcoming, ...past, ...cancelled];

  @override
  List<Object?> get props => [upcoming, past, cancelled, now];
}

final class GetMeetingBoard {
  const GetMeetingBoard(this._repo, this._clock);

  final MeetingRepository _repo;
  final Clock _clock;

  Future<Result<MeetingBoard>> call() async {
    final r = await _repo.meetings();
    final now = _clock.now();
    return r.map((list) {
      List<Meeting> tab(MeetingTab t) =>
          list.where((m) => m.tabAt(now) == t).toList();
      return MeetingBoard(
        upcoming: tab(MeetingTab.upcoming)
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt)),
        past: tab(MeetingTab.past)
          ..sort((a, b) {
            final w = (b.awaitsOutcome(now) ? 1 : 0).compareTo(
              a.awaitsOutcome(now) ? 1 : 0,
            );
            return w != 0 ? w : b.startsAt.compareTo(a.startsAt);
          }),
        cancelled: tab(MeetingTab.cancelled)
          ..sort((a, b) => b.startsAt.compareTo(a.startsAt)),
        now: now,
      );
    });
  }
}

final class GetMeetingPeople {
  const GetMeetingPeople(this._repo);
  final MeetingRepository _repo;

  Future<Result<List<MeetingPerson>>> call() => _repo.people();
}

final class CreateMeeting {
  const CreateMeeting(this._repo, this._clock);

  final MeetingRepository _repo;
  final Clock _clock;

  static const titleField = 'meetingTitle';
  static const kindField = 'meetingKind';
  static const startField = 'meetingStart';
  static const durationField = 'meetingDuration';
  static const placeField = 'meetingPlace';
  static const participantsField = 'meetingParticipants';
  static const agendaField = 'meetingAgenda';

  static const titleMin = 3;
  static const durationRange = (min: 15, max: 240);

  static Map<String, ValidationReason> validate(MeetingDraft d, DateTime now) {
    final errors = <String, ValidationReason>{};
    final title = d.title.trim();
    if (title.isEmpty) {
      errors[titleField] = ValidationReason.empty;
    } else if (title.length < titleMin) {
      errors[titleField] = ValidationReason.tooShort;
    }
    if (d.kind == null) errors[kindField] = ValidationReason.empty;
    final start = d.startsAt;
    if (start == null) {
      errors[startField] = ValidationReason.empty;
    } else if (!start.isAfter(now)) {
      errors[startField] = ValidationReason.inPast;
    }
    if (d.durationMinutes < durationRange.min ||
        d.durationMinutes > durationRange.max) {
      errors[durationField] = ValidationReason.invalidFormat;
    }
    if (d.place.trim().isEmpty) errors[placeField] = ValidationReason.empty;
    if (d.participantIds.isEmpty) {
      errors[participantsField] = ValidationReason.empty;
    } else if (d.kind == MeetingKind.oneOnOne && d.participantIds.length != 1) {
      // Yakkama-yakka suhbat — tashkilotchi va bitta ustoz.
      errors[participantsField] = ValidationReason.invalidFormat;
    }
    if (d.cleanAgenda.isEmpty) errors[agendaField] = ValidationReason.empty;
    return errors;
  }

  Future<Result<Meeting>> call(MeetingDraft draft, {required AppUser by}) {
    if (!by.role.isStaff) {
      return Future.value(const Result.err(PermissionDeniedFailure()));
    }
    final errors = validate(draft, _clock.now());
    if (errors.isNotEmpty) {
      return Future.value(Result.err(InvalidFormFailure(errors)));
    }
    return _repo.create(draft, by: by);
  }
}

/// Uchrashuvni topib, boshqarish huquqini tekshiradi.
Future<Result<Meeting>> _managed(
  MeetingRepository repo,
  String id,
  AppUser by,
) async {
  final r = await repo.meetings();
  return r.fold((f) => Result.err(f), (list) {
    final m = list.where((m) => m.id == id).firstOrNull;
    if (m == null) return const Result.err(NotFoundFailure());
    if (!m.canBeManagedBy(by)) {
      return const Result.err(PermissionDeniedFailure());
    }
    return Result.ok(m);
  });
}

final class RescheduleMeeting {
  const RescheduleMeeting(this._repo, this._clock);

  final MeetingRepository _repo;
  final Clock _clock;

  Future<Result<Meeting>> call(
    String id, {
    required DateTime? startsAt,
    required int durationMinutes,
    required AppUser by,
  }) async {
    final found = await _managed(_repo, id, by);
    if (found case Err(:final failure)) return Result.err(failure);
    final m = found.valueOrNull!;
    if (m.status != MeetingStatus.scheduled) {
      return Result.err(InvalidTransitionFailure(m.status, 'reschedule'));
    }
    final errors = <String, ValidationReason>{};
    if (startsAt == null) {
      errors[CreateMeeting.startField] = ValidationReason.empty;
    } else if (!startsAt.isAfter(_clock.now())) {
      errors[CreateMeeting.startField] = ValidationReason.inPast;
    }
    const r = CreateMeeting.durationRange;
    if (durationMinutes < r.min || durationMinutes > r.max) {
      errors[CreateMeeting.durationField] = ValidationReason.invalidFormat;
    }
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.reschedule(
      id,
      startsAt: startsAt!,
      durationMinutes: durationMinutes,
      by: by,
    );
  }
}

final class CancelMeeting {
  const CancelMeeting(this._repo);

  final MeetingRepository _repo;

  static const reasonField = 'meetingCancelReason';
  static const reasonMin = 10;

  Future<Result<Meeting>> call(
    String id, {
    required String reason,
    required AppUser by,
  }) async {
    final found = await _managed(_repo, id, by);
    if (found case Err(:final failure)) return Result.err(failure);
    final m = found.valueOrNull!;
    if (m.status != MeetingStatus.scheduled) {
      return Result.err(
        InvalidTransitionFailure(m.status, MeetingStatus.cancelled),
      );
    }
    final text = reason.trim();
    if (text.length < reasonMin) {
      return Result.err(
        ValidationFailure(
          reasonField,
          text.isEmpty ? ValidationReason.empty : ValidationReason.tooShort,
        ),
      );
    }
    return _repo.cancel(id, reason: text, by: by);
  }
}

final class RecordMeetingOutcome {
  const RecordMeetingOutcome(this._repo, this._clock);

  final MeetingRepository _repo;
  final Clock _clock;

  static const decisionsField = 'meetingDecisions';
  static const actionItemsField = 'meetingActionItems';
  static const decisionsMin = 20;

  static Map<String, ValidationReason> validate(OutcomeDraft d, DateTime now) {
    final errors = <String, ValidationReason>{};
    final text = d.decisions.trim();
    if (text.isEmpty) {
      errors[decisionsField] = ValidationReason.empty;
    } else if (text.length < decisionsMin) {
      errors[decisionsField] = ValidationReason.tooShort;
    }
    for (final a in d.actionItems) {
      if (a.title.trim().isEmpty || a.ownerId.isEmpty) {
        errors[actionItemsField] = ValidationReason.empty;
        break;
      }
      if (a.dueDate.dateOnly.isBefore(now.dateOnly)) {
        errors[actionItemsField] = ValidationReason.inPast;
        break;
      }
    }
    return errors;
  }

  Future<Result<Meeting>> call(
    String id,
    OutcomeDraft outcome, {
    required AppUser by,
  }) async {
    final found = await _managed(_repo, id, by);
    if (found case Err(:final failure)) return Result.err(failure);
    final m = found.valueOrNull!;
    if (m.status != MeetingStatus.scheduled) {
      return Result.err(
        InvalidTransitionFailure(m.status, MeetingStatus.completed),
      );
    }
    final now = _clock.now();
    if (!m.hasStarted(now)) {
      return const Result.err(RuleFailure(MeetingRule.notStartedYet));
    }
    final errors = validate(outcome, now);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.recordOutcome(
      id,
      OutcomeDraft(
        decisions: outcome.decisions.trim(),
        actionItems: outcome.actionItems,
      ),
      by: by,
    );
  }
}
