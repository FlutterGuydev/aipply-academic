/// Ish kunlari: dushanba–juma. Shanba va yakshanba hisobga olinmaydi.
abstract final class WorkDays {
  static bool isWorkDay(DateTime d) =>
      d.weekday != DateTime.saturday && d.weekday != DateTime.sunday;

  /// [from] dan keyingi [days]-ish kunining shu vaqti. Dam olish kuni
  /// boshlansa ham hisob keyingi ish kunidan yuradi.
  /// Masalan: juma 10:00 + 2 ish kuni → seshanba 10:00.
  static DateTime add(DateTime from, int days) {
    var d = from;
    var left = days;
    while (left > 0) {
      d = DateTime(d.year, d.month, d.day + 1, d.hour, d.minute);
      if (isWorkDay(d)) left--;
    }
    return d;
  }

  /// Muddat kun oxirida tugaydi: [add] natijasining 23:59 i.
  static DateTime deadline(DateTime from, int days) {
    final d = add(from, days);
    return DateTime(d.year, d.month, d.day, 23, 59);
  }
}
