import '../auth/user_role.dart';

/// Gamifikatsiya, baholar va madaniyat bo'limida kim nimani qila oladi.
extension EngagementAccess on UserRole {
  /// Tanga qoidalari, "Oy ustozi"ni tasdiqlash, qadriyatlar va odob-axloq
  /// matnini chiqarish, networking kartalarini tahrirlash.
  bool get canManageEngagement =>
      this == UserRole.manager || this == UserRole.academicLead;

  /// O'quvchi baholarini kiritish (import). Metodist ham kirita oladi.
  bool get canEnterRatings =>
      this == UserRole.manager ||
      this == UserRole.academicLead ||
      this == UserRole.methodist;
}

/// Bo'lim qoidalari (RuleFailure orqali qaytadi).
enum EngagementRule {
  /// "Oy ustozi" faqat yakunlangan oy uchun tasdiqlanadi.
  monthNotFinished,

  /// Bu oy uchun "Oy ustozi" allaqachon tasdiqlangan.
  alreadyConfirmed,

  /// Oyda birorta ustoz tanga yig'magan.
  noCandidate,

  /// Ustoz matnning shu versiyasini allaqachon tasdiqlagan.
  alreadyAcknowledged,

  /// Qadriyatlar va odob-axloqni faqat ustoz tasdiqlaydi.
  teachersOnly,
}

/// Sana yordamchilari (boshqa modullar bilan nom to'qnashmasin).
abstract final class EngagementDates {
  /// "08:05" — ikki xonali soat va daqiqa.
  static String hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';

  /// Oyning birinchi kuni (00:00).
  static DateTime monthOf(DateTime t) => DateTime(t.year, t.month);

  /// Keyingi oyning birinchi kuni.
  static DateTime next(DateTime month) => DateTime(month.year, month.month + 1);

  /// Oldingi oyning birinchi kuni.
  static DateTime previous(DateTime month) =>
      DateTime(month.year, month.month - 1);
}
