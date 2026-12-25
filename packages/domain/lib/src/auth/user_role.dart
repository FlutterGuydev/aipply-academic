/// Qaysi ilova uchun kirilayapti.
enum AppAudience { teacherApp, adminPanel }

/// Foydalanuvchi roli (lavozim). Ustoz darajasi alohida — [TeacherLevel].
enum UserRole {
  teacher,
  mentor,
  manager,
  academicLead,
  methodist,
  administrator;

  bool get isStaff => switch (this) {
    teacher => false,
    mentor => false,
    manager || academicLead || methodist || administrator => true,
  };

  /// Ustoz admin panelga kira olmaydi; admin xodim ustoz ilovasidan foydalanmaydi.
  bool canAccess(AppAudience audience) => switch (audience) {
    AppAudience.teacherApp => !isStaff,
    AppAudience.adminPanel => isStaff,
  };
}
