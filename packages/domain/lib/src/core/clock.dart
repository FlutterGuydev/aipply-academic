/// Joriy vaqt manbai. Testlarda qat'iy vaqt berish uchun abstraksiya (DIP).
abstract interface class Clock {
  DateTime now();
}

final class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

final class FixedClock implements Clock {
  const FixedClock(this._now);
  final DateTime _now;

  @override
  DateTime now() => _now;
}

extension DateOnly on DateTime {
  DateTime get dateOnly => DateTime(year, month, day);

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;
}
