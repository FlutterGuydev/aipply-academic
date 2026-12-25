import '../auth/user_role.dart';

/// Aloqa va nazorat modullarida kim nimani qila oladi.
extension CommsAccess on UserRole {
  /// Har qanday uchrashuvni ko'chirish, bekor qilish, natijasini yozish.
  /// Boshqa xodimlar — faqat o'zi tashkil qilganini.
  bool get canManageAllMeetings =>
      this == UserRole.manager || this == UserRole.academicLead;

  /// E'lon chiqarish, eslatma yuborish, arxivlash.
  bool get canPublishAnnouncements =>
      this == UserRole.manager || this == UserRole.academicLead;

  /// Sozlamalarni o'zgartirish. Metodist faqat ko'radi.
  bool get canEditSettings =>
      this == UserRole.manager || this == UserRole.academicLead;

  /// Audit jurnali — barcha xodimlarga, faqat o'qish uchun.
  bool get canViewAudit => isStaff;
}
