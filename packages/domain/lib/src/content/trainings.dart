import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../organization/teacher_level.dart';
import 'topics.dart';

/// Haftalik treninglar (TZ 2.4, 2-band; 2.5, 2-band):
/// - master — o'qituvchi va assistentlarga KS yoki AI bo'yicha;
/// - diktator — ustozlararo AI treningi.
/// Har bir trener haftasiga kamida bitta trening o'tishi kerak.

enum TrainingTrack { ks, ai }

enum TrainingAudience {
  /// Master treningi: o'qituvchilar va assistentlar.
  teachersAndAssistants,

  /// Diktator treningi: barcha ustozlar (o'qituvchi va undan yuqori).
  allTeachers;

  static TrainingAudience forHost(TeacherLevel level) =>
      level.rank >= TeacherLevel.dictator.rank
      ? allTeachers
      : teachersAndAssistants;

  bool includes(TeacherLevel level) => switch (this) {
    teachersAndAssistants =>
      level == TeacherLevel.assistant || level == TeacherLevel.teacher,
    allTeachers => level.rank >= TeacherLevel.teacher.rank,
  };
}

enum TrainingState { upcoming, awaitingAttendance, held, cancelled }

enum TrainingRule {
  /// Trener emas (master yoki diktator emas).
  notHost,

  /// Diktator faqat AI bo'yicha trening o'tadi.
  dictatorAiOnly,

  /// O'zi yoki xodimgina boshqaradi.
  notManager,

  /// Trening hali boshlanmagan.
  notStartedYet,

  /// Bekor qilingan.
  cancelled,

  /// O'tgan treningni bekor qilib bo'lmaydi.
  alreadyStarted,

  /// Fikrni faqat qatnashgan ustoz qoldiradi.
  notAttended,

  /// Fikr bir marta qoldiriladi.
  feedbackTwice,
}

final class TrainingFeedback extends Equatable {
  const TrainingFeedback({
    required this.authorId,
    required this.authorName,
    required this.rating,
    required this.at,
    this.note,
  });

  final String authorId;
  final String authorName;

  /// 1–5.
  final int rating;
  final String? note;
  final DateTime at;

  @override
  List<Object?> get props => [authorId, authorName, rating, note, at];
}

final class Training extends Equatable {
  const Training({
    required this.id,
    required this.host,
    required this.track,
    required this.topic,
    required this.startsAt,
    required this.durationMinutes,
    required this.place,
    required this.invited,
    this.attended,
    this.feedback = const [],
    this.cancelReason,
  });

  final String id;
  final ContentPerson host;
  final TrainingTrack track;
  final String topic;
  final DateTime startsAt;
  final int durationMinutes;

  /// Xona yoki "Onlayn".
  final String place;
  final List<ContentPerson> invited;

  /// null — davomat hali belgilanmagan.
  final Set<String>? attended;
  final List<TrainingFeedback> feedback;
  final String? cancelReason;

  DateTime get endsAt => startsAt.add(Duration(minutes: durationMinutes));
  TrainingAudience get audience => TrainingAudience.forHost(host.level);
  bool get isCancelled => cancelReason != null;

  TrainingState stateAt(DateTime now) => isCancelled
      ? TrainingState.cancelled
      : attended != null
      ? TrainingState.held
      : now.isBefore(startsAt)
      ? TrainingState.upcoming
      : TrainingState.awaitingAttendance;

  bool attendedBy(String id) => attended?.contains(id) ?? false;
  bool invites(String id) => invited.any((p) => p.id == id);

  double? get averageRating => feedback.isEmpty
      ? null
      : feedback.fold(0, (s, f) => s + f.rating) / feedback.length;

  Training copyWith({
    Set<String>? attended,
    List<TrainingFeedback>? feedback,
    String? cancelReason,
  }) => Training(
    id: id,
    host: host,
    track: track,
    topic: topic,
    startsAt: startsAt,
    durationMinutes: durationMinutes,
    place: place,
    invited: invited,
    attended: attended ?? this.attended,
    feedback: feedback ?? this.feedback,
    cancelReason: cancelReason ?? this.cancelReason,
  );

  @override
  List<Object?> get props => [
    id,
    host,
    track,
    topic,
    startsAt,
    durationMinutes,
    place,
    invited,
    attended,
    feedback,
    cancelReason,
  ];
}

final class TrainingDraft extends Equatable {
  const TrainingDraft({
    this.hostId,
    this.track,
    this.topic = '',
    this.startsAt,
    this.durationMinutes = 90,
    this.place = '',
  });

  final String? hostId;
  final TrainingTrack? track;
  final String topic;
  final DateTime? startsAt;
  final int durationMinutes;
  final String place;

  @override
  List<Object?> get props => [
    hostId,
    track,
    topic,
    startsAt,
    durationMinutes,
    place,
  ];
}

/// Trenerning haftalik majburiyati.
enum ObligationState { held, scheduled, missing }

final class TrainingObligation extends Equatable {
  const TrainingObligation({
    required this.host,
    required this.weekStart,
    required this.held,
    required this.scheduled,
  });

  final ContentPerson host;
  final DateTime weekStart;
  final int held;

  /// Belgilangan, lekin hali o'tmagan yoki davomati belgilanmagan.
  final int scheduled;

  ObligationState get state => held > 0
      ? ObligationState.held
      : scheduled > 0
      ? ObligationState.scheduled
      : ObligationState.missing;

  @override
  List<Object?> get props => [host, weekStart, held, scheduled];
}

List<TrainingObligation> trainingObligations(
  List<ContentPerson> hosts,
  List<Training> trainings,
  DateTime now,
) {
  final week = contentWeekOf(now);
  final end = week.add(const Duration(days: 7));
  return [
    for (final h in hosts)
      () {
        final mine = trainings.where(
          (t) =>
              t.host.id == h.id &&
              !t.isCancelled &&
              !t.startsAt.isBefore(week) &&
              t.startsAt.isBefore(end),
        );
        return TrainingObligation(
          host: h,
          weekStart: week,
          held: mine.where((t) => t.attended != null).length,
          scheduled: mine.where((t) => t.attended == null).length,
        );
      }(),
  ];
}

final class TrainingBoard extends Equatable {
  const TrainingBoard({
    required this.now,
    required this.trainings,
    required this.hosts,
  });

  final DateTime now;
  final List<Training> trainings;
  final List<ContentPerson> hosts;

  List<Training> get upcoming => [
    for (final t in trainings)
      if (t.stateAt(now) == TrainingState.upcoming) t,
  ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  /// O'tgan (davomat kutilayotganlar birinchi).
  List<Training> get past => [
    for (final t in trainings)
      if (t.stateAt(now) == TrainingState.awaitingAttendance ||
          t.stateAt(now) == TrainingState.held)
        t,
  ]..sort((a, b) => b.startsAt.compareTo(a.startsAt));

  List<Training> get cancelled => [
    for (final t in trainings)
      if (t.isCancelled) t,
  ];

  int get awaitingAttendance => trainings
      .where((t) => t.stateAt(now) == TrainingState.awaitingAttendance)
      .length;

  List<TrainingObligation> get obligations =>
      trainingObligations(hosts, trainings, now);

  @override
  List<Object?> get props => [now, trainings, hosts];
}

abstract interface class TrainingRepository {
  Future<Result<List<Training>>> trainings();

  /// Master va diktatorlar (faol).
  Future<Result<List<ContentPerson>>> hosts();

  Future<Result<Training>> schedule(TrainingDraft draft, {required AppUser by});

  Future<Result<Training>> markAttendance(
    String id,
    Set<String> attended, {
    required AppUser by,
  });

  Future<Result<Training>> leaveFeedback(
    String id,
    int rating,
    String? note, {
    required AppUser by,
  });

  Future<Result<Training>> cancel(
    String id,
    String reason, {
    required AppUser by,
  });
}

final class GetTrainingBoard {
  const GetTrainingBoard(this._repo, this._clock);
  final TrainingRepository _repo;
  final Clock _clock;

  Future<Result<TrainingBoard>> call() async {
    final (t, h) = await (_repo.trainings(), _repo.hosts()).wait;
    if (t.failureOrNull case final f?) return Result.err(f);
    if (h.failureOrNull case final f?) return Result.err(f);
    return Result.ok(
      TrainingBoard(
        now: _clock.now(),
        trainings: t.valueOrNull!,
        hosts: h.valueOrNull!,
      ),
    );
  }
}

/// Ustoz ilovasi: men taklif qilingan yoki o'zim o'tadigan treninglar.
final class MyTrainings extends Equatable {
  const MyTrainings({
    required this.now,
    required this.me,
    required this.trainings,
    this.obligation,
  });

  final DateTime now;
  final AppUser me;
  final List<Training> trainings;

  /// Trener bo'lsa — shu haftalik majburiyati.
  final TrainingObligation? obligation;

  bool get isHost => obligation != null;

  List<Training> get upcoming => [
    for (final t in trainings)
      if (t.stateAt(now) == TrainingState.upcoming) t,
  ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  List<Training> get past => [
    for (final t in trainings)
      if (t.stateAt(now) == TrainingState.held ||
          t.stateAt(now) == TrainingState.awaitingAttendance)
        t,
  ]..sort((a, b) => b.startsAt.compareTo(a.startsAt));

  Training? get next => upcoming.firstOrNull;

  @override
  List<Object?> get props => [now, me, trainings, obligation];
}

final class GetMyTrainings {
  const GetMyTrainings(this._repo, this._clock);
  final TrainingRepository _repo;
  final Clock _clock;

  Future<Result<MyTrainings>> call(AppUser me) async {
    final t = await _repo.trainings();
    if (t.failureOrNull case final f?) return Result.err(f);
    final now = _clock.now();
    final all = t.valueOrNull!;
    final mine = [
      for (final x in all)
        if (!x.isCancelled && (x.host.id == me.id || x.invites(me.id))) x,
    ];
    TrainingObligation? obligation;
    if (ContentAccess.hostsTrainings(me.level)) {
      obligation = trainingObligations(
        [ContentPerson(id: me.id, name: me.fullName, level: me.level!)],
        all,
        now,
      ).first;
    }
    return Result.ok(
      MyTrainings(now: now, me: me, trainings: mine, obligation: obligation),
    );
  }
}

Map<String, ValidationReason> _text(String field, String? v, int min) {
  final t = v?.trim() ?? '';
  return {
    if (t.isEmpty)
      field: ValidationReason.empty
    else if (t.length < min)
      field: ValidationReason.tooShort,
  };
}

final class ScheduleTraining {
  const ScheduleTraining(this._repo, this._clock);
  final TrainingRepository _repo;
  final Clock _clock;

  static const hostField = 'training.host';
  static const trackField = 'training.track';
  static const topicField = 'training.topic';
  static const startsAtField = 'training.startsAt';
  static const placeField = 'training.place';
  static const topicMin = 5;

  Future<Result<Training>> call(
    TrainingDraft draft, {
    required AppUser by,
  }) async {
    final staff = ContentAccess.managesTrainings(by);
    // Trener o'zi uchun belgilaydi; xodim — tanlangan trener nomidan.
    final hostId = staff ? draft.hostId : by.id;
    if (!staff && !ContentAccess.hostsTrainings(by.level)) {
      return const Result.err(RuleFailure(TrainingRule.notHost));
    }
    final now = _clock.now();
    final errors = <String, ValidationReason>{
      if (hostId == null) hostField: ValidationReason.empty,
      if (draft.track == null) trackField: ValidationReason.empty,
      ..._text(topicField, draft.topic, topicMin),
      if (draft.startsAt == null)
        startsAtField: ValidationReason.empty
      else if (!draft.startsAt!.isAfter(now))
        startsAtField: ValidationReason.inPast,
      if (draft.place.trim().isEmpty) placeField: ValidationReason.empty,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));

    final hosts = await _repo.hosts();
    if (hosts.failureOrNull case final f?) return Result.err(f);
    final host = hosts.valueOrNull!.where((h) => h.id == hostId).firstOrNull;
    if (host == null) {
      return const Result.err(RuleFailure(TrainingRule.notHost));
    }
    if (host.level.rank >= TeacherLevel.dictator.rank &&
        draft.track != TrainingTrack.ai) {
      return const Result.err(RuleFailure(TrainingRule.dictatorAiOnly));
    }
    return _repo.schedule(
      TrainingDraft(
        hostId: host.id,
        track: draft.track,
        topic: draft.topic.trim(),
        startsAt: draft.startsAt,
        durationMinutes: draft.durationMinutes,
        place: draft.place.trim(),
      ),
      by: by,
    );
  }
}

Future<Result<Training>> _find(TrainingRepository repo, String id) async {
  final all = await repo.trainings();
  if (all.failureOrNull case final f?) return Result.err(f);
  final t = all.valueOrNull!.where((t) => t.id == id).firstOrNull;
  return t == null ? const Result.err(NotFoundFailure()) : Result.ok(t);
}

bool _canManage(Training t, AppUser by) =>
    t.host.id == by.id || ContentAccess.managesTrainings(by);

final class MarkTrainingAttendance {
  const MarkTrainingAttendance(this._repo, this._clock);
  final TrainingRepository _repo;
  final Clock _clock;

  Future<Result<Training>> call(
    String id,
    Set<String> attended, {
    required AppUser by,
  }) async {
    final r = await _find(_repo, id);
    if (r.failureOrNull case final f?) return Result.err(f);
    final t = r.valueOrNull!;
    if (!_canManage(t, by)) {
      return const Result.err(RuleFailure(TrainingRule.notManager));
    }
    if (t.isCancelled) {
      return const Result.err(RuleFailure(TrainingRule.cancelled));
    }
    if (_clock.now().isBefore(t.startsAt)) {
      return const Result.err(RuleFailure(TrainingRule.notStartedYet));
    }
    final valid = {
      for (final p in t.invited)
        if (attended.contains(p.id)) p.id,
    };
    return _repo.markAttendance(id, valid, by: by);
  }
}

final class LeaveTrainingFeedback {
  const LeaveTrainingFeedback(this._repo);
  final TrainingRepository _repo;

  static const ratingField = 'training.rating';

  Future<Result<Training>> call(
    String id,
    int rating,
    String? note, {
    required AppUser by,
  }) async {
    if (rating < 1 || rating > 5) {
      return const Result.err(
        ValidationFailure(ratingField, ValidationReason.invalidFormat),
      );
    }
    final r = await _find(_repo, id);
    if (r.failureOrNull case final f?) return Result.err(f);
    final t = r.valueOrNull!;
    if (!t.attendedBy(by.id)) {
      return const Result.err(RuleFailure(TrainingRule.notAttended));
    }
    if (t.feedback.any((f) => f.authorId == by.id)) {
      return const Result.err(RuleFailure(TrainingRule.feedbackTwice));
    }
    final n = note?.trim();
    return _repo.leaveFeedback(
      id,
      rating,
      n == null || n.isEmpty ? null : n,
      by: by,
    );
  }
}

final class CancelTraining {
  const CancelTraining(this._repo, this._clock);
  final TrainingRepository _repo;
  final Clock _clock;

  static const reasonField = 'training.cancelReason';
  static const reasonMin = 10;

  Future<Result<Training>> call(
    String id,
    String reason, {
    required AppUser by,
  }) async {
    final r = await _find(_repo, id);
    if (r.failureOrNull case final f?) return Result.err(f);
    final t = r.valueOrNull!;
    if (!_canManage(t, by)) {
      return const Result.err(RuleFailure(TrainingRule.notManager));
    }
    if (t.isCancelled) {
      return const Result.err(RuleFailure(TrainingRule.cancelled));
    }
    if (!_clock.now().isBefore(t.startsAt)) {
      return const Result.err(RuleFailure(TrainingRule.alreadyStarted));
    }
    final errors = _text(reasonField, reason, reasonMin);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.cancel(id, reason.trim(), by: by);
  }
}
