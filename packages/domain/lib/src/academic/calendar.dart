import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../lessons/lesson.dart';
import '../lessons/lesson_report.dart';
import '../lessons/lesson_status.dart';
import '../lessons/teacher_week.dart';
import '../performance/performance.dart';
import 'academic_rules.dart';
import 'groups.dart';

/// Admin ko'rinishidagi dars: darsning o'zi, guruhi, filiali va hisoboti.
final class CalendarLesson extends Equatable {
  const CalendarLesson({
    required this.lesson,
    required this.groupId,
    required this.branchId,
    this.report,
    this.reminderAt,
    this.cancelReason,
    this.movedFrom,
  });

  final Lesson lesson;
  final String groupId;
  final String branchId;
  final LessonReport? report;

  /// Hisobot eslatmasi oxirgi marta qachon yuborilgan.
  final DateTime? reminderAt;
  final String? cancelReason;

  /// Ko'chirilgan bo'lsa — asl vaqti.
  final DateTime? movedFrom;

  String get id => lesson.id;
  LessonStatus get status => lesson.status;

  /// Kun boshidan daqiqalar.
  int get startMinute => lesson.startsAt.hour * 60 + lesson.startsAt.minute;
  int get endMinute => startMinute + lesson.duration().inMinutes;

  bool overlaps(CalendarLesson o) =>
      lesson.startsAt.isSameDay(o.lesson.startsAt) &&
      lesson.startsAt.isBefore(o.lesson.endsAt) &&
      o.lesson.startsAt.isBefore(lesson.endsAt);

  CalendarLesson copyWith({
    Lesson? lesson,
    LessonReport? report,
    DateTime? reminderAt,
    String? cancelReason,
    DateTime? movedFrom,
  }) => CalendarLesson(
    lesson: lesson ?? this.lesson,
    groupId: groupId,
    branchId: branchId,
    report: report ?? this.report,
    reminderAt: reminderAt ?? this.reminderAt,
    cancelReason: cancelReason ?? this.cancelReason,
    movedFrom: movedFrom ?? this.movedFrom,
  );

  @override
  List<Object?> get props => [
    lesson,
    groupId,
    branchId,
    report,
    reminderAt,
    cancelReason,
    movedFrom,
  ];
}

enum ConflictKind { room, teacher }

/// To'qnashuv: bir xona yoki bir ustoz bir vaqtda ikki darsda.
final class ScheduleConflict extends Equatable {
  const ScheduleConflict({
    required this.kind,
    required this.first,
    required this.second,
  });

  final ConflictKind kind;
  final CalendarLesson first;
  final CalendarLesson second;

  bool involves(String lessonId) =>
      first.id == lessonId || second.id == lessonId;

  @override
  List<Object?> get props => [kind, first, second];
}

abstract final class ConflictDetector {
  /// Bekor qilingan darslar va onlayn "xona" hisobga olinmaydi.
  static List<ScheduleConflict> detect(Iterable<CalendarLesson> lessons) {
    final list =
        lessons.where((l) => l.status != LessonStatus.cancelled).toList()
          ..sort((a, b) => a.lesson.startsAt.compareTo(b.lesson.startsAt));
    final result = <ScheduleConflict>[];
    for (var i = 0; i < list.length; i++) {
      for (var j = i + 1; j < list.length; j++) {
        final a = list[i], b = list[j];
        if (!b.lesson.startsAt.isBefore(a.lesson.endsAt)) break;
        if (!a.overlaps(b)) continue;
        if (a.lesson.room == b.lesson.room && !a.lesson.isOnline) {
          result.add(
            ScheduleConflict(kind: ConflictKind.room, first: a, second: b),
          );
        }
        if (a.lesson.teacherId == b.lesson.teacherId) {
          result.add(
            ScheduleConflict(kind: ConflictKind.teacher, first: a, second: b),
          );
        }
      }
    }
    return result;
  }
}

/// "Darslar" sahifasi: bitta kun.
final class LessonDay extends Equatable {
  const LessonDay({required this.date, required this.lessons});

  final DateTime date;

  /// Vaqt bo'yicha tartiblangan.
  final List<CalendarLesson> lessons;

  int count(LessonStatus s) => lessons.where((l) => l.status == s).length;

  /// Bekor qilinganlar hisobga kirmaydi.
  int get active =>
      lessons.where((l) => l.status != LessonStatus.cancelled).length;

  @override
  List<Object?> get props => [date, lessons];
}

/// "Dars jadvali": dushanbadan yakshanbagacha va to'qnashuvlar.
final class ScheduleWeekView extends Equatable {
  const ScheduleWeekView({
    required this.start,
    required this.days,
    required this.conflicts,
  });

  final DateTime start;

  /// 7 ta kun, har biri vaqt bo'yicha tartiblangan.
  final List<List<CalendarLesson>> days;
  final List<ScheduleConflict> conflicts;

  DateTime get end => start.add(const Duration(days: 6));

  Iterable<CalendarLesson> get all => days.expand((d) => d);

  bool hasConflict(String lessonId) =>
      conflicts.any((c) => c.involves(lessonId));

  @override
  List<Object?> get props => [start, days, conflicts];
}

/// Darsni yangi vaqt yoki xonaga ko'chirish.
final class LessonMove extends Equatable {
  const LessonMove({
    required this.date,
    required this.startMinute,
    required this.room,
  });

  final DateTime date;
  final int startMinute;
  final String room;

  DateTime get startsAt =>
      DateTime(date.year, date.month, date.day, 0, startMinute);

  @override
  List<Object?> get props => [date, startMinute, room];
}

abstract interface class LessonCalendarRepository {
  /// [from] (kiradi) va [to] (kirmaydi) oralig'idagi darslar.
  Future<Result<List<CalendarLesson>>> between(
    DateTime from,
    DateTime to, {
    String? branchId,
  });

  /// Ustozning haftalik yuklamasi (null — yuklama yo'q).
  Future<Result<Workload?>> teacherWorkload(String teacherId);

  Future<Result<CalendarLesson>> cancel(
    String lessonId, {
    required String reason,
    required AppUser by,
  });

  Future<Result<CalendarLesson>> remindReport(
    String lessonId, {
    required AppUser by,
  });

  Future<Result<CalendarLesson>> acceptReport(
    String lessonId, {
    required AppUser by,
  });

  Future<Result<CalendarLesson>> move(
    String lessonId,
    LessonMove to, {
    required AppUser by,
  });
}

final class GetLessonDay {
  const GetLessonDay(this._repo);
  final LessonCalendarRepository _repo;

  Future<Result<LessonDay>> call(DateTime date, {String? branchId}) async {
    final day = date.dateOnly;
    final r = await _repo.between(
      day,
      DateTime(day.year, day.month, day.day + 1),
      branchId: branchId,
    );
    return r.map(
      (list) => LessonDay(
        date: day,
        lessons: [...list]
          ..sort((a, b) => a.lesson.startsAt.compareTo(b.lesson.startsAt)),
      ),
    );
  }
}

final class GetScheduleWeek {
  const GetScheduleWeek(this._repo);
  final LessonCalendarRepository _repo;

  Future<Result<ScheduleWeekView>> call(
    DateTime anyDay, {
    String? branchId,
  }) async {
    final start = weekStart(anyDay);
    final r = await _repo.between(
      start,
      DateTime(start.year, start.month, start.day + 7),
      branchId: branchId,
    );
    return r.map((list) {
      final sorted = [...list]
        ..sort((a, b) => a.lesson.startsAt.compareTo(b.lesson.startsAt));
      return ScheduleWeekView(
        start: start,
        days: [
          for (var i = 0; i < 7; i++)
            sorted
                .where(
                  (l) => l.lesson.startsAt.isSameDay(
                    DateTime(start.year, start.month, start.day + i),
                  ),
                )
                .toList(),
        ],
        conflicts: ConflictDetector.detect(sorted),
      );
    });
  }
}

/// Darsni bekor qilish: sabab majburiy, yakunlangan dars bekor qilinmaydi.
final class CancelLesson {
  const CancelLesson(this._repo);
  final LessonCalendarRepository _repo;

  static const reasonField = 'cancelReason';
  static const reasonMin = 10;

  Future<Result<CalendarLesson>> call(
    CalendarLesson lesson,
    String reason, {
    required AppUser by,
  }) async {
    if (!by.role.canCancelLessons) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (!lesson.status.canTransitionTo(LessonStatus.cancelled)) {
      return Result.err(
        InvalidTransitionFailure(lesson.status, LessonStatus.cancelled),
      );
    }
    final r = reason.trim();
    if (r.length < reasonMin) {
      return Result.err(
        InvalidFormFailure({
          reasonField: r.isEmpty
              ? ValidationReason.empty
              : ValidationReason.tooShort,
        }),
      );
    }
    return _repo.cancel(lesson.id, reason: r, by: by);
  }
}

/// Hisobot eslatmasi: faqat "Hisobot kutilmoqda" darsiga, soatiga bir marta.
final class RemindLessonReport {
  const RemindLessonReport(this._repo, this._clock);
  final LessonCalendarRepository _repo;
  final Clock _clock;

  static const interval = Duration(hours: 1);

  Future<Result<CalendarLesson>> call(
    CalendarLesson lesson, {
    required AppUser by,
  }) async {
    if (!by.role.canReviewReports) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (lesson.status != LessonStatus.awaitingReport) {
      return const Result.err(RuleFailure(AcademicRule.reportNotAwaited));
    }
    final last = lesson.reminderAt;
    if (last != null && _clock.now().difference(last) < interval) {
      return const Result.err(RuleFailure(AcademicRule.reminderTooSoon));
    }
    return _repo.remindReport(lesson.id, by: by);
  }
}

/// Topshirilgan hisobotni qabul qilish.
final class AcceptLessonReport {
  const AcceptLessonReport(this._repo);
  final LessonCalendarRepository _repo;

  Future<Result<CalendarLesson>> call(
    CalendarLesson lesson, {
    required AppUser by,
  }) async {
    if (!by.role.canReviewReports) {
      return const Result.err(PermissionDeniedFailure());
    }
    final report = lesson.report;
    if (report == null || report.accepted) {
      return const Result.err(RuleFailure(AcademicRule.reportNotPending));
    }
    return _repo.acceptReport(lesson.id, by: by);
  }
}

/// Darsni ko'chirish: xona va ustoz bandligi, yuklama chegarasi tekshiriladi.
final class MoveLesson {
  const MoveLesson(this._repo, this._clock);
  final LessonCalendarRepository _repo;
  final Clock _clock;

  static const dateField = 'moveDate';
  static const timeField = 'moveTime';
  static const roomField = 'moveRoom';

  /// Faqat hali boshlanmagan darslar ko'chiriladi.
  static bool canMove(LessonStatus s) => const {
    LessonStatus.planned,
    LessonStatus.preparing,
    LessonStatus.substituteNeeded,
  }.contains(s);

  Future<Result<CalendarLesson>> call(
    CalendarLesson lesson,
    LessonMove to, {
    required AppUser by,
  }) async {
    if (!by.role.canManageGroups) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (!canMove(lesson.status)) {
      return Result.err(
        InvalidTransitionFailure(lesson.status, LessonStatus.planned),
      );
    }
    final duration = lesson.lesson.duration().inMinutes;
    final slot = WeeklySlot(
      weekdays: [to.date.weekday],
      startMinute: to.startMinute,
      durationMinutes: duration,
    );
    final errors = {
      if (to.startsAt.isBefore(_clock.now()))
        dateField: ValidationReason.inPast,
      if (!slot.withinDay) timeField: ValidationReason.invalidFormat,
      if (to.room.trim().isEmpty) roomField: ValidationReason.empty,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));

    final day = to.date.dateOnly;
    final others = await _repo.between(
      day,
      DateTime(day.year, day.month, day.day + 1),
    );
    if (others case Err(:final failure)) return Result.err(failure);
    final moved = lesson.copyWith(
      lesson: Lesson(
        id: lesson.id,
        groupCode: lesson.lesson.groupCode,
        lessonNumber: lesson.lesson.lessonNumber,
        topic: lesson.lesson.topic,
        room: to.room.trim(),
        startsAt: to.startsAt,
        endsAt: to.startsAt.add(Duration(minutes: duration)),
        status: lesson.status,
        teacherId: lesson.lesson.teacherId,
        teacherName: lesson.lesson.teacherName,
      ),
    );
    final clashes = ConflictDetector.detect([
      moved,
      ...others.valueOrNull!.where((l) => l.id != lesson.id),
    ]).where((c) => c.involves(lesson.id));
    if (clashes.any((c) => c.kind == ConflictKind.room)) {
      return const Result.err(RuleFailure(AcademicRule.roomBusy));
    }
    if (clashes.any((c) => c.kind == ConflictKind.teacher)) {
      return const Result.err(RuleFailure(AcademicRule.teacherBusy));
    }
    // Boshqa haftaga ko'chirish o'sha haftaga soat qo'shadi.
    if (weekStart(to.date) != weekStart(lesson.lesson.startsAt)) {
      final w = await _repo.teacherWorkload(lesson.lesson.teacherId);
      if (w.valueOrNull?.level == WorkloadLevel.over) {
        return const Result.err(RuleFailure(AcademicRule.teacherOverloaded));
      }
    }
    return _repo.move(lesson.id, to, by: by);
  }
}
