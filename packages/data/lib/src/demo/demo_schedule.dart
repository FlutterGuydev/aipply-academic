import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Haftalik jadval uchun demo darslar.
///
/// Tayanch darslar [DemoStore.lessons] dan olinadi. Boshqa kunlar shu
/// guruhlarning muntazam jadvalidan quriladi: guruh o'sha vaqtda,
/// o'z kunlarida dars o'tadi; yakshanba — dam olish kuni.
/// O'tgan darslar "Tugadi", keyingilari "Rejalashtirilgan".
final class DemoSchedule {
  DemoSchedule(this._store);

  final DemoStore _store;

  static const _topics = {
    'SIP-24': [
      'Prompt tuzilishi',
      'Misollar bilan o\'qitish',
      'Natijani baholash',
      'Xatolarni tuzatish',
      "Promptni bosqichlarga bo'lish",
      'Takrorlash va mini test',
    ],
    'PE-11': [
      'Rol va vazifa berish',
      'Format talablari',
      'Zanjirli fikrlash',
      'Kontekst bilan ishlash',
      'Amaliy loyiha',
      'Oraliq nazorat',
    ],
    'AIF-07': [
      'AI nima?',
      "Ma'lumot va model",
      'AI modellarining cheklovlari',
      'Xavfsiz foydalanish',
      'AI va etika',
    ],
  };

  /// Guruh shu kuni dars o'tadimi. [diff] — tayanch darsdan necha kun farq.
  static bool _meets(String group, DateTime date, int diff) {
    if (date.weekday == DateTime.sunday) return false;
    return group == 'AIF-07' ? diff % 3 == 0 : diff.isEven;
  }

  static int _daysBetween(DateTime a, DateTime b) =>
      (b.difference(a).inHours / 24).round();

  /// Har bir tayanch dars (DemoStore.lessons) o'z sanasida turadi; boshqa
  /// kunlar shu darsdan hisoblanadi. Tayanch dars kechaga tushsa ham
  /// (masalan, tunda "5 soat oldingi" dars) jadvaldan yo'qolmaydi.
  List<Lesson> lessonsBetween(String teacherId, DateTime from, DateTime to) {
    final result = <Lesson>[];
    for (final l in _store.lessons.where((l) => l.teacherId == teacherId)) {
      final baseDay = l.startsAt.dateOnly;
      for (
        var date = from;
        date.isBefore(to);
        date = DateTime(date.year, date.month, date.day + 1)
      ) {
        final diff = _daysBetween(baseDay, date);
        if (diff == 0) {
          result.add(l);
          continue;
        }
        if (!_meets(l.groupCode, date, diff)) continue;
        final number =
            l.lessonNumber + _sessionsBetween(l.groupCode, baseDay, diff);
        if (number < 1) continue;
        result.add(_store.lessonWork.apply(_copy(l, date, diff, number)));
      }
    }
    return result;
  }

  /// Tayanch kundan [diff] kungacha guruhning nechta darsi bor (ishorasi bilan).
  int _sessionsBetween(String group, DateTime baseDay, int diff) {
    var count = 0;
    final step = diff.sign;
    for (var d = step; d.abs() <= diff.abs(); d += step) {
      final date = DateTime(baseDay.year, baseDay.month, baseDay.day + d);
      if (_meets(group, date, d)) count += step;
    }
    return count;
  }

  Lesson _copy(Lesson l, DateTime date, int diff, int number) {
    final start = DateTime(
      date.year,
      date.month,
      date.day,
      l.startsAt.hour,
      l.startsAt.minute,
    );
    final topics = _topics[l.groupCode];
    // Onlayn guruhning oldingi darsi bekor qilingan — holatlar xilma-xilligi
    // uchun.
    final cancelled = l.groupCode == 'AIF-07' && number == l.lessonNumber - 1;
    return Lesson(
      id: '${l.id}_d$diff',
      groupCode: l.groupCode,
      lessonNumber: number,
      topic: topics == null ? l.topic : topics[number % topics.length],
      room: l.room,
      startsAt: start,
      endsAt: start.add(l.duration()),
      status: cancelled
          ? LessonStatus.cancelled
          : start.isBefore(_store.now)
          ? LessonStatus.finished
          : LessonStatus.planned,
      teacherId: l.teacherId,
      teacherName: l.teacherName,
      studentCount: l.studentCount,
    );
  }
}
