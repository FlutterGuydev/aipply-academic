import 'package:equatable/equatable.dart';

import '../academic/calendar.dart';
import '../comms/academy_settings.dart';
import '../core/clock.dart';
import '../core/result.dart';
import '../lessons/lesson_status.dart';
import 'engagement_access.dart';

/// Xona qatori: xona va shu kungi darslari (vaqt bo'yicha).
final class RoomRow extends Equatable {
  const RoomRow({
    required this.name,
    required this.capacity,
    required this.lessons,
  });

  final String name;

  /// Sozlamalarda yo'q xona (masalan, "Onlayn") — null.
  final int? capacity;
  final List<CalendarLesson> lessons;

  /// Band daqiqalar (bekor qilinganlar hisobga olinmaydi).
  int get busyMinutes =>
      lessons.fold(0, (s, l) => s + l.endMinute - l.startMinute);

  @override
  List<Object?> get props => [name, capacity, lessons];
}

/// Xonalar grafigi (TZ 4.8): bir kun, bir filial, faqat ko'rish uchun.
final class RoomBoard extends Equatable {
  const RoomBoard({
    required this.day,
    required this.branchId,
    required this.rows,
    this.startHour = 8,
    this.endHour = 22,
  });

  final DateTime day;
  final String branchId;
  final List<RoomRow> rows;
  final int startHour;
  final int endHour;

  int get lessonCount => rows.fold(0, (s, r) => s + r.lessons.length);

  /// Shu vaqtda bo'sh xonalar.
  List<RoomRow> freeAt(DateTime t) {
    final m = t.hour * 60 + t.minute;
    return [
      for (final r in rows)
        if (r.capacity != null &&
            !r.lessons.any((l) => l.startMinute <= m && m < l.endMinute))
          r,
    ];
  }

  @override
  List<Object?> get props => [day, branchId, rows, startHour, endHour];
}

final class GetRoomBoard {
  const GetRoomBoard(this._settings, this._calendar);

  final SettingsRepository _settings;
  final LessonCalendarRepository _calendar;

  Future<Result<RoomBoard>> call(
    DateTime day, {
    required String branchId,
  }) async {
    final from = DateTime(day.year, day.month, day.day);
    final to = DateTime(day.year, day.month, day.day + 1);
    final (settingsR, lessonsR) = await (
      _settings.settings(),
      _calendar.between(from, to, branchId: branchId),
    ).wait;
    if (settingsR.failureOrNull case final f?) return Result.err(f);
    if (lessonsR.failureOrNull case final f?) return Result.err(f);
    final rooms = [
      for (final r
          in settingsR.valueOrNull!.branch(branchId)?.rooms ?? const <Room>[])
        if (r.active) r,
    ];
    final lessons = [
      for (final l in lessonsR.valueOrNull!)
        if (l.status != LessonStatus.cancelled) l,
    ]..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    final known = {for (final r in rooms) r.name};
    final other = {
      for (final l in lessons)
        if (!known.contains(l.lesson.room)) l.lesson.room,
    }.toList()..sort();
    return Result.ok(
      RoomBoard(
        day: from,
        branchId: branchId,
        rows: [
          for (final r in rooms)
            RoomRow(
              name: r.name,
              capacity: r.capacity,
              lessons: [
                for (final l in lessons)
                  if (l.lesson.room == r.name) l,
              ],
            ),
          for (final name in other)
            RoomRow(
              name: name,
              capacity: null,
              lessons: [
                for (final l in lessons)
                  if (l.lesson.room == name) l,
              ],
            ),
        ],
      ),
    );
  }
}

/// "Ertaga soat 14:00 da darsingiz bor (PE-11, 204-xona)".
final class LessonReminder extends Equatable {
  const LessonReminder(this.lesson);

  final CalendarLesson lesson;

  String get message {
    final l = lesson.lesson;
    return 'Ertaga soat ${EngagementDates.hhmm(l.startsAt)} da darsingiz bor '
        '(${l.groupCode}, ${l.room})';
  }

  @override
  List<Object?> get props => [lesson];
}

/// Ustozning ertangi darslari bo'yicha eslatmalar.
final class GetLessonReminders {
  const GetLessonReminders(this._calendar, this._clock);

  final LessonCalendarRepository _calendar;
  final Clock _clock;

  Future<Result<List<LessonReminder>>> call(String teacherId) async {
    final now = _clock.now();
    final from = DateTime(now.year, now.month, now.day + 1);
    final to = DateTime(now.year, now.month, now.day + 2);
    return (await _calendar.between(from, to)).map((all) {
      final mine = [
        for (final l in all)
          if (l.lesson.teacherId == teacherId &&
              l.status != LessonStatus.cancelled)
            l,
      ]..sort((a, b) => a.lesson.startsAt.compareTo(b.lesson.startsAt));
      return [for (final l in mine) LessonReminder(l)];
    });
  }
}
