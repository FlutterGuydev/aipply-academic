import 'package:equatable/equatable.dart';

import '../lessons/lesson.dart';
import '../lessons/lesson_status.dart';

/// Darsga kelish holati (dars intizomi, TZ 4-bo'lim 2-band).
enum CheckInState {
  /// Dars hali boshlanmagan, belgi yo'q.
  pending,

  /// Boshlanishdan oldin yoki [CheckInPolicy.grace] ichida kelgan.
  onTime,

  /// Kech kelgan.
  late,

  /// Dars boshlangan (grace o'tgan), belgi yo'q — "kelmagan".
  missing,

  /// Dars bekor qilingan yoki o'rinbosar kutilmoqda — hisobga olinmaydi.
  excluded,
}

final class LessonCheckIn extends Equatable {
  const LessonCheckIn({
    required this.lessonId,
    required this.teacherId,
    required this.at,
  });

  final String lessonId;
  final String teacherId;
  final DateTime at;

  @override
  List<Object?> get props => [lessonId, teacherId, at];
}

/// Kirish-chiqish qoidalari. Kamera/NVR orqali tekshirish — keyingi bosqich.
abstract final class CheckInPolicy {
  /// Belgini darsdan 30 daqiqa oldin qo'yish mumkin.
  static const openBefore = Duration(minutes: 30);

  /// Boshlanishdan keyin 5 daqiqa — hali "o'z vaqtida".
  static const grace = Duration(minutes: 5);

  static bool excluded(Lesson l) =>
      l.status == LessonStatus.cancelled ||
      l.status == LessonStatus.substituteNeeded;

  /// Belgi qo'yish oynasi: boshlanishdan 30 daqiqa oldin → dars oxiri.
  static bool windowOpen(Lesson l, DateTime now) =>
      !excluded(l) &&
      !now.isBefore(l.startsAt.subtract(openBefore)) &&
      !now.isAfter(l.endsAt);

  static CheckInState state(Lesson l, DateTime? at, DateTime now) {
    if (excluded(l)) return CheckInState.excluded;
    if (at != null) {
      return at.isAfter(l.startsAt.add(grace))
          ? CheckInState.late
          : CheckInState.onTime;
    }
    return now.isAfter(l.startsAt.add(grace))
        ? CheckInState.missing
        : CheckInState.pending;
  }

  /// Kechikish (daqiqa); o'z vaqtida bo'lsa — 0.
  static int lateMinutes(Lesson l, DateTime? at) {
    if (at == null || !at.isAfter(l.startsAt.add(grace))) return 0;
    return at.difference(l.startsAt).inMinutes;
  }
}

/// Kun ko'rinishidagi bitta dars qatori.
final class CheckInRow extends Equatable {
  const CheckInRow({
    required this.lesson,
    required this.branchId,
    required this.state,
    this.checkInAt,
    this.lateMinutes = 0,
  });

  final Lesson lesson;
  final String branchId;
  final CheckInState state;
  final DateTime? checkInAt;
  final int lateMinutes;

  @override
  List<Object?> get props => [lesson, branchId, state, checkInAt, lateMinutes];
}

final class CheckInDay extends Equatable {
  const CheckInDay({required this.date, required this.rows, required this.now});

  final DateTime date;
  final List<CheckInRow> rows;
  final DateTime now;

  int count(CheckInState s) => rows.where((r) => r.state == s).length;

  CheckInDay forBranch(String? branchId) => branchId == null
      ? this
      : CheckInDay(
          date: date,
          rows: [
            for (final r in rows)
              if (r.branchId == branchId) r,
          ],
          now: now,
        );

  @override
  List<Object?> get props => [date, rows, now];
}

/// Ustozning oylik intizom xulosasi.
final class TeacherPunctuality extends Equatable {
  const TeacherPunctuality({
    required this.teacherId,
    required this.teacherName,
    required this.branchId,
    required this.lessons,
    required this.onTime,
    required this.late,
    required this.missing,
    required this.lateMinutes,
  });

  final String teacherId;
  final String teacherName;
  final String branchId;

  /// Hisobga olingan (boshlangan) darslar.
  final int lessons;
  final int onTime;
  final int late;
  final int missing;
  final int lateMinutes;

  double get onTimeRate => lessons == 0 ? 1 : onTime / lessons;

  @override
  List<Object?> get props => [
    teacherId,
    teacherName,
    branchId,
    lessons,
    onTime,
    late,
    missing,
    lateMinutes,
  ];
}

/// Qatorlardan ustozlar bo'yicha oylik xulosa: muammoli ustozlar tepada.
List<TeacherPunctuality> punctualityOf(List<CheckInRow> rows) {
  final by = <String, List<CheckInRow>>{};
  for (final r in rows) {
    if (r.state == CheckInState.excluded || r.state == CheckInState.pending) {
      continue;
    }
    (by[r.lesson.teacherId] ??= []).add(r);
  }
  final list = [
    for (final e in by.entries)
      TeacherPunctuality(
        teacherId: e.key,
        teacherName: e.value.first.lesson.teacherName,
        branchId: e.value.first.branchId,
        lessons: e.value.length,
        onTime: e.value.where((r) => r.state == CheckInState.onTime).length,
        late: e.value.where((r) => r.state == CheckInState.late).length,
        missing: e.value.where((r) => r.state == CheckInState.missing).length,
        lateMinutes: e.value.fold(0, (s, r) => s + r.lateMinutes),
      ),
  ];
  return list..sort((a, b) {
    final bad = (b.late + b.missing * 2).compareTo(a.late + a.missing * 2);
    return bad != 0 ? bad : a.teacherName.compareTo(b.teacherName);
  });
}
