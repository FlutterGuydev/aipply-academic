import '../auth/user_role.dart';

/// O'quv jarayoni modullari (guruhlar, dasturlar, darslar, jadval) qoidalari.
/// `RuleFailure(AcademicRule.x)` bilan qaytadi; matn taqdimot qatlamida.
enum AcademicRule {
  /// Bunday guruh kodi allaqachon bor.
  groupCodeTaken,

  /// Ustoz faol emas (moslashuvda, ta'tilda yoki arxivda).
  teacherInactive,

  /// Darajasi ruxsat bergan guruhlar soni to'lgan.
  teacherAtGroupLimit,

  /// Yangi guruh bilan haftalik yuklama chegaradan oshadi.
  teacherOverloaded,

  /// Ustozning shu vaqtda boshqa darsi bor.
  teacherBusy,

  /// Xona shu vaqtda band.
  roomBusy,

  /// Guruh allaqachon shu ustozda.
  sameTeacher,

  /// Kursda qoralama yoki tekshiruvdagi versiya bor — ikkinchisi ochilmaydi.
  draftExists,

  /// Faqat qoralamani tahrirlash mumkin.
  versionNotEditable,

  /// Dasturda kamida bitta dars qolishi kerak.
  curriculumEmpty,

  /// Tekshiruvdan o'tmagan versiya chiqarilmaydi.
  reviewRequired,

  /// Dars hisobot kutmayapti.
  reportNotAwaited,

  /// Eslatma yaqinda yuborilgan.
  reminderTooSoon,

  /// Hisobot yo'q yoki allaqachon qabul qilingan.
  reportNotPending,
}

/// Kim nimani qila oladi (O'quv jarayoni bo'limlari).
extension AcademicAccess on UserRole {
  /// Guruh yaratish, ustoz/jadvalni o'zgartirish, darsni ko'chirish —
  /// o'quv ishlari menejeri.
  bool get canManageGroups => this == UserRole.manager;

  /// Darsni bekor qilish — menejer yoki akademik rahbar.
  bool get canCancelLessons =>
      this == UserRole.manager || this == UserRole.academicLead;

  /// Hisobot eslatmasi va hisobotni qabul qilish — menejer, metodist, rahbar.
  bool get canReviewReports => isStaff && this != UserRole.administrator;
}
