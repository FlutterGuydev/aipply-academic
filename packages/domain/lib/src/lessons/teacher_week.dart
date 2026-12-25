import 'package:equatable/equatable.dart';

import '../core/clock.dart';
import '../core/result.dart';
import 'lesson.dart';
import 'lesson_repository.dart';
import 'lesson_status.dart';

/// Jadvaldagi bitta kun.
final class ScheduleDay extends Equatable {
  const ScheduleDay({required this.date, required this.lessons});

  /// Kun boshi (00:00).
  final DateTime date;

  /// Vaqt bo'yicha tartiblangan.
  final List<Lesson> lessons;

  /// Bekor qilinganlar yuklamaga kirmaydi.
  List<Lesson> get counted =>
      lessons.where((l) => l.status != LessonStatus.cancelled).toList();

  @override
  List<Object?> get props => [date, lessons];
}

/// Ustozning bir haftalik jadvali. Hafta dushanbadan boshlanadi.
final class TeacherWeek extends Equatable {
  const TeacherWeek({required this.days, required this.today});

  /// Dushanbadan yakshanbagacha — doim 7 ta.
  final List<ScheduleDay> days;
  final DateTime today;

  DateTime get start => days.first.date;
  DateTime get end => days.last.date;

  bool get containsToday => indexOf(today) != null;

  /// Sana shu haftada bo'lsa — kun indeksi (0 = dushanba).
  int? indexOf(DateTime d) {
    final i = d.dateOnly.difference(start).inDays;
    return i >= 0 && i < 7 ? i : null;
  }

  int get lessonCount => days.fold(0, (n, d) => n + d.counted.length);

  /// Dars soatlari (akademik emas, haqiqiy soat).
  double get hours =>
      days
          .expand((d) => d.counted)
          .fold(Duration.zero, (sum, l) => sum + l.duration())
          .inMinutes /
      60;

  /// Hisoboti hali yuborilmagan darslar.
  int get pendingReports => days
      .expand((d) => d.lessons)
      .where((l) => l.status == LessonStatus.awaitingReport)
      .length;

  @override
  List<Object?> get props => [days, today];
}

/// [d] tushgan haftaning dushanbasi.
DateTime weekStart(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

/// Haftalik jadval. [offset] — joriy haftaga nisbatan (−1 o'tgan, +1 keyingi).
final class GetTeacherWeek {
  const GetTeacherWeek(this._repo, this._clock);
  final LessonRepository _repo;
  final Clock _clock;

  Future<Result<TeacherWeek>> call(String teacherId, {int offset = 0}) async {
    final now = _clock.now();
    final monday = weekStart(now);
    final from = DateTime(monday.year, monday.month, monday.day + 7 * offset);
    final to = DateTime(from.year, from.month, from.day + 7);
    return (await _repo.lessonsForTeacherBetween(teacherId, from, to)).map((
      lessons,
    ) {
      final sorted = [...lessons]
        ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
      return TeacherWeek(
        today: now.dateOnly,
        days: [
          for (var i = 0; i < 7; i++)
            () {
              final date = DateTime(from.year, from.month, from.day + i);
              return ScheduleDay(
                date: date,
                lessons: sorted
                    .where((l) => l.startsAt.dateOnly == date)
                    .toList(),
              );
            }(),
        ],
      );
    });
  }
}
