import 'package:app_core/app_core.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 23, 11, 50); // Chorshanba

  group('UzFormat', () {
    test('sarlavha va vaqt', () {
      expect(UzFormat.dayHeader(now), 'Chorshanba, 23.12.2026');
      expect(UzFormat.greeting(now), 'Xayrli kun');
      expect(
        UzFormat.timeRange(
          DateTime(2026, 1, 1, 14),
          DateTime(2026, 1, 1, 15, 30),
        ),
        '14:00–15:30',
      );
    });

    test('nisbiy vaqt', () {
      expect(
        UzFormat.startsIn(const Duration(hours: 2, minutes: 10)),
        '2 soat 10 daqiqadan keyin',
      );
      expect(
        UzFormat.timeLeft(const Duration(hours: 3, minutes: 10)),
        '3 soat 10 daqiqa qoldi',
      );
      expect(
        UzFormat.dueBadge(now, now.add(const Duration(minutes: 10))),
        '10 daqiqa',
      );
      expect(UzFormat.dueBadge(now, DateTime(2026, 12, 23, 23)), 'Bugun');
      expect(UzFormat.dueBadge(now, DateTime(2026, 12, 28, 9)), '5 kun');
      expect(
        UzFormat.until(now, DateTime(2026, 12, 23, 20)),
        'Bugun 20:00 gacha',
      );
      expect(
        UzFormat.until(now, DateTime(2026, 12, 25, 18)),
        '25.12.2026, 18:00 gacha',
      );
      expect(UzFormat.hours(44.8), '44,8');
    });
  });

  test('holat nomlari dizayndagi bilan bir xil', () {
    expect(LessonStatus.values.map((s) => s.label), [
      'Rejalashtirilgan',
      'Tayyorlanmoqda',
      'Dars ketmoqda',
      'Hisobot kutilmoqda',
      'Tugadi',
      "O'rinbosar kerak",
      'Bekor qilingan',
    ]);
    expect(TaskStatus.values.map((s) => s.label), [
      'Yangi',
      'Bajarilmoqda',
      'Tekshiruvda',
      'Qayta ishlash',
      'Tasdiqlangan',
      "Muddati o'tgan",
    ]);
  });

  test('telefon maskasi', () {
    final f = UzPhoneInputFormatter();
    TextEditingValue type(String s) =>
        f.formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: s));
    expect(type('901234567').text, '90 123 45 67');
    expect(type('+998 90 123 45 67').text, '90 123 45 67');
    expect(type('9012345678999').text, '90 123 45 67');
  });
}
