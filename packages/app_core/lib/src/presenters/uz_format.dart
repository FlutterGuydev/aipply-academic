/// O'zbekcha sana va vaqt matnlari (intl locale yuklamasdan).
abstract final class UzFormat {
  static const weekdays = [
    'Dushanba',
    'Seshanba',
    'Chorshanba',
    'Payshanba',
    'Juma',
    'Shanba',
    'Yakshanba',
  ];

  static String _pad(int n) => n.toString().padLeft(2, '0');

  /// 14:00
  static String time(DateTime d) => '${_pad(d.hour)}:${_pad(d.minute)}';

  /// 23.12.2026
  static String date(DateTime d) => '${_pad(d.day)}.${_pad(d.month)}.${d.year}';

  /// Chorshanba, 23.12.2026
  static String dayHeader(DateTime d) =>
      '${weekdays[d.weekday - 1]}, ${date(d)}';

  /// Chorshanba, 23.12.2026, 11:50
  static String dayHeaderWithTime(DateTime d) => '${dayHeader(d)}, ${time(d)}';

  /// 14:00–15:30
  static String timeRange(DateTime a, DateTime b) => '${time(a)}–${time(b)}';

  static String greeting(DateTime now) => switch (now.hour) {
    >= 5 && < 11 => 'Xayrli tong',
    >= 11 && < 18 => 'Xayrli kun',
    _ => 'Xayrli kech',
  };

  /// "2 soat 10 daqiqadan keyin", "15 daqiqadan keyin", "hozir".
  static String startsIn(Duration d) {
    if (d.inMinutes <= 0) return 'hozir';
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h == 0) return '$m daqiqadan keyin';
    if (m == 0) return '$h soatdan keyin';
    return '$h soat $m daqiqadan keyin';
  }

  /// "3 soat 10 daqiqa qoldi".
  static String timeLeft(Duration d) {
    if (d.inMinutes <= 0) return 'vaqt tugadi';
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return '${[if (h > 0) '$h soat', if (m > 0) '$m daqiqa'].join(' ')} qoldi';
  }

  /// Muddat belgisi: "10 daqiqa", "2 soat", "Bugun", "Ertaga", "5 kun".
  static String dueBadge(DateTime now, DateTime due) {
    final diff = due.difference(now);
    if (diff.isNegative) return "O'tgan";
    if (diff.inMinutes < 60) return '${diff.inMinutes} daqiqa';
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    final days = dueDay.difference(today).inDays;
    if (days == 0) return diff.inHours < 3 ? '${diff.inHours} soat' : 'Bugun';
    if (days == 1) return 'Ertaga';
    return '$days kun';
  }

  /// "Bugun 20:00 gacha" yoki "25.12.2026, 18:00 gacha".
  static String until(DateTime now, DateTime due) {
    final sameDay =
        now.year == due.year && now.month == due.month && now.day == due.day;
    return sameDay
        ? 'Bugun ${time(due)} gacha'
        : '${date(due)}, ${time(due)} gacha';
  }

  /// Bildirishnoma vaqti: bugun bo'lsa soat, aks holda sana.
  static String stamp(DateTime now, DateTime at) {
    final sameDay =
        now.year == at.year && now.month == at.month && now.day == at.day;
    return sameDay ? time(at) : date(at);
  }

  /// "38", "44,8".
  static String hours(double v) {
    final s = v == v.roundToDouble()
        ? v.toStringAsFixed(0)
        : v.toStringAsFixed(1);
    return s.replaceAll('.', ',');
  }

  static const months = [
    'yanvar',
    'fevral',
    'mart',
    'aprel',
    'may',
    'iyun',
    'iyul',
    'avgust',
    'sentabr',
    'oktabr',
    'noyabr',
    'dekabr',
  ];

  /// Du, Se, Cho, Pa, Ju, Sha, Ya.
  static const weekdaysShort = ['Du', 'Se', 'Cho', 'Pa', 'Ju', 'Sha', 'Ya'];

  /// "noyabr".
  static String monthName(DateTime d) => months[d.month - 1];

  /// "Noyabr".
  static String monthTitle(DateTime d) {
    final m = monthName(d);
    return m[0].toUpperCase() + m.substring(1);
  }

  /// "2026-yil fevral".
  static String monthYear(DateTime d) => '${d.year}-yil ${monthName(d)}';

  /// "16.11".
  static String dayMonth(DateTime d) => '${_pad(d.day)}.${_pad(d.month)}';

  /// 540 → "09:00".
  static String minuteOfDay(int m) => '${_pad(m ~/ 60)}:${_pad(m % 60)}';

  /// "Du, Cho, Ju 09:00".
  static String weeklySlot(List<int> weekdays, int startMinute) =>
      '${weekdays.map((d) => weekdaysShort[d - 1]).join(', ')} '
      '${minuteOfDay(startMinute)}';

  /// 85.9 → "85,9"; 84 → "84".
  static String decimal(double v) => hours(v);

  /// Doim bitta kasr: 7 → "7,0", 85.94 → "85,9" (KPI jadvali).
  static String fixed1(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  /// 2.8 → "+2,8"; -1.5 → "−1,5".
  static String signed(double v) =>
      v >= 0 ? '+${decimal(v)}' : '−${decimal(-v)}';

  /// 23.12.2026, 10:32
  static String dateTime(DateTime d) => '${date(d)}, ${time(d)}';

  /// "21–27 dekabr" yoki oylar orasida "29 dekabr – 4 yanvar".
  static String weekRange(DateTime a, DateTime b) => a.month == b.month
      ? '${a.day}–${b.day} ${monthName(b)}'
      : '${a.day} ${monthName(a)} – ${b.day} ${monthName(b)}';

  /// 64 → "64 KB"; 1536 → "1,5 MB".
  static String fileSize(int kb) =>
      kb < 1024 ? '$kb KB' : '${fixed1(kb / 1024)} MB';
}
