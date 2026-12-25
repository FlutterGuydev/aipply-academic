import 'package:equatable/equatable.dart';

import '../core/failure.dart';
import '../core/result.dart';
import 'lesson_status.dart';

/// Darsga tayyorgarlik: "5 banddan 3 tasi, 12:00 gacha".
final class LessonPreparation extends Equatable {
  const LessonPreparation({
    required this.done,
    required this.total,
    required this.deadline,
  });

  final int done;
  final int total;
  final DateTime deadline;

  double get progress => total == 0 ? 1 : done / total;
  bool get isComplete => done >= total;

  @override
  List<Object?> get props => [done, total, deadline];
}

final class Lesson extends Equatable {
  const Lesson({
    required this.id,
    required this.groupCode,
    required this.lessonNumber,
    required this.topic,
    required this.room,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    required this.teacherId,
    required this.teacherName,
    this.preparation,
    this.studentCount,
    this.absenceNote,
  });

  final String id;

  /// Guruh kodi, masalan "PE-11".
  final String groupCode;
  final int lessonNumber;
  final String topic;

  /// "204-xona" yoki "Onlayn".
  final String room;
  final DateTime startsAt;
  final DateTime endsAt;
  final LessonStatus status;
  final String teacherId;
  final String teacherName;
  final LessonPreparation? preparation;
  final int? studentCount;

  /// Ustoz kela olmasa: "Kelolmaydi, 08:40 da xabar bergan".
  final String? absenceNote;

  bool get isOnline => room.toLowerCase() == 'onlayn';

  /// Hisobot shu kuni 23:00 gacha topshirilishi kerak.
  DateTime get reportDeadline =>
      DateTime(startsAt.year, startsAt.month, startsAt.day, 23);

  Duration duration() => endsAt.difference(startsAt);

  Result<Lesson> transitionTo(LessonStatus next) {
    if (!status.canTransitionTo(next)) {
      return Result.err(InvalidTransitionFailure(status, next));
    }
    return Result.ok(copyWith(status: next));
  }

  Lesson copyWith({LessonStatus? status, LessonPreparation? preparation}) =>
      Lesson(
        id: id,
        groupCode: groupCode,
        lessonNumber: lessonNumber,
        topic: topic,
        room: room,
        startsAt: startsAt,
        endsAt: endsAt,
        status: status ?? this.status,
        teacherId: teacherId,
        teacherName: teacherName,
        preparation: preparation ?? this.preparation,
        studentCount: studentCount,
        absenceNote: absenceNote,
      );

  @override
  List<Object?> get props => [
    id,
    groupCode,
    lessonNumber,
    topic,
    room,
    startsAt,
    endsAt,
    status,
    teacherId,
    teacherName,
    preparation,
    studentCount,
    absenceNote,
  ];
}
