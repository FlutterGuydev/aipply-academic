import '../auth/user_role.dart';

/// Vazifalar, sifat nazorati va KPI bo'yicha kim nima qila oladi.
/// UI tugmani yashiradi, use case esa baribir tekshiradi.
extension QualityAccess on UserRole {
  /// Vazifa berish va muddatini uzaytirish: menejer, metodist.
  bool get canAssignTasks =>
      this == UserRole.manager || this == UserRole.methodist;

  /// Topshirilgan vazifani tasdiqlash yoki qaytarish.
  bool get canReviewTasks => canAssignTasks || this == UserRole.academicLead;

  /// Dars kuzatuvini belgilash.
  bool get canScheduleObservations =>
      this == UserRole.manager ||
      this == UserRole.methodist ||
      this == UserRole.academicLead;

  /// Darsni mezonlar bo'yicha baholash (o'ziga biriktirilgan kuzatuv).
  bool get canEvaluateLessons =>
      this == UserRole.methodist || this == UserRole.academicLead;

  /// Baholashga e'tirozni ko'rib chiqish.
  bool get canResolveEvaluationAppeals =>
      this == UserRole.methodist || this == UserRole.academicLead;

  /// Keyingi oy uchun KPI vaznlarini taklif qilish.
  bool get canProposeKpiWeights =>
      this == UserRole.manager || this == UserRole.methodist;

  /// KPI vaznlarini tasdiqlash — faqat akademik rahbar.
  bool get canDecideKpiWeights => this == UserRole.academicLead;

  /// KPI bo'yicha e'tirozni hal qilish.
  bool get canResolveKpiAppeals =>
      this == UserRole.manager || this == UserRole.academicLead;
}

/// Sifat modullari qoidalari ([RuleFailure] bilan qaytadi).
enum QualityRule {
  /// Ustoz o'z darsini baholay olmaydi.
  selfEvaluation,

  /// Dars hali o'tmagan — baholab bo'lmaydi.
  lessonNotHeld,

  /// E'tirozni baholagan odamning o'zi ko'rib chiqmaydi.
  ownEvaluation,

  /// Ko'rib chiqilayotgan vazn taklifi bor — yangisi kiritilmaydi.
  proposalPending,

  /// Taklif amaldagi vaznlardan farq qilmaydi.
  weightsUnchanged,

  /// Qayta ko'rilgan ball avvalgisiga teng.
  scoreUnchanged,

  /// Natijaga e'tiroz muddati ([evaluationAppealDays] kun) o'tgan.
  appealWindowClosed,
}

/// Qaytarish, e'tiroz va rad etish izohi uchun eng kam uzunlik.
const qualityCommentMin = 20;

/// Ustoz yangi baholash natijasiga necha kun ichida e'tiroz bildira oladi
/// (natija e'lon qilingan paytdan).
const evaluationAppealDays = 5;
