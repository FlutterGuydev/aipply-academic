import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../auth/user_role.dart';
import '../core/clock.dart';
import '../organization/teacher_level.dart';

/// Dars materiallari va video darsliklar mavzulari (TZ 2.3, 3-band).
enum ContentTopic {
  intro,
  google,
  word,
  excel,
  googleApps,
  canva,
  powerPoint,
  ai,
}

/// Material, video, trening yoki kurs bilan bog'liq ustoz (qisqa ma'lumot).
final class ContentPerson extends Equatable {
  const ContentPerson({
    required this.id,
    required this.name,
    required this.level,
    this.branchId,
  });

  final String id;
  final String name;
  final TeacherLevel level;
  final String? branchId;

  @override
  List<Object?> get props => [id, name, level, branchId];
}

/// Hafta boshi — dushanba 00:00.
DateTime contentWeekOf(DateTime d) =>
    d.dateOnly.subtract(Duration(days: d.weekday - 1));

/// Haftalik material/video muddati — shanba 18:00.
DateTime contentWeekDeadline(DateTime weekStart) =>
    contentWeekOf(weekStart).add(const Duration(days: 5, hours: 18));

/// Kim nima qila oladi (TZ 2.2–2.5). Rol va etap bo'yicha.
abstract final class ContentAccess {
  static bool _isTeacherRole(AppUser u) =>
      u.role == UserRole.teacher || u.role == UserRole.mentor;

  /// Material va video tayyorlaydi — "O'qituvchi" etapi (haftasiga 3 + 3).
  static bool producesContent(AppUser u) =>
      _isTeacherRole(u) && u.level == TeacherLevel.teacher;

  /// Andragogika qoidalari bo'yicha tekshiradi: master (va undan yuqori)
  /// yoki metodist / akademik rahbar.
  static bool reviewsContent(AppUser u) =>
      (_isTeacherRole(u) && (u.level?.rank ?? 0) >= TeacherLevel.master.rank) ||
      u.role == UserRole.methodist ||
      u.role == UserRole.academicLead;

  /// Mavzu taqsimotini o'zgartiradi.
  static bool managesTopics(AppUser u) =>
      u.role == UserRole.methodist ||
      u.role == UserRole.academicLead ||
      u.role == UserRole.manager;

  /// Trening o'tadi: master (KS yoki AI) va diktator (AI).
  static bool hostsTrainings(TeacherLevel? l) =>
      l == TeacherLevel.master ||
      l == TeacherLevel.dictator ||
      l == TeacherLevel.dictatorPro;

  /// Boshqa ustoz nomidan trening belgilaydi, davomatni belgilaydi.
  static bool managesTrainings(AppUser u) => u.role.isStaff;

  /// Kurs taklif qiladi: assistent va undan yuqori etapdagi ustoz.
  static bool proposesCourses(AppUser u) =>
      _isTeacherRole(u) && u.level != null && u.level != TeacherLevel.candidate;

  /// Kurs xaridini tasdiqlaydi.
  static bool decidesCourses(AppUser u) =>
      u.role == UserRole.academicLead || u.role == UserRole.manager;
}

/// Haftalik mavzu taqsimoti (TZ 2.3: "hamma bir xil mavzuda qilmasin,
/// hech bir mavzu chetda qolmasin").
///
/// Qoidalar:
/// - har bir ustozga haftasiga [perWeek] ta **har xil** mavzu;
/// - bir haftada mavzular ustozlar orasida teng taqsimlanadi (farq ≤ 1);
/// - har hafta ustozning mavzulari 3 qadam suriladi: 8 haftada har bir
///   ustoz barcha 8 mavzuni oladi (gcd(3, 8) = 1);
/// - admin istalgan ustozning haftalik mavzularini almashtira oladi.
abstract final class TopicAllocator {
  static const perWeek = 3;

  /// Hisob boshi — dushanba.
  static final _epoch = DateTime(2026, 1, 5);

  static int weekIndex(DateTime weekStart) =>
      (contentWeekOf(weekStart).difference(_epoch).inHours / (24 * 7)).round();

  static Map<String, List<ContentTopic>> allocate(
    Iterable<String> teacherIds,
    DateTime weekStart, {
    Map<String, List<ContentTopic>> overrides = const {},
  }) {
    final ids = teacherIds.toSet().toList()..sort();
    final w = weekIndex(weekStart);
    final n = ContentTopic.values.length;
    return {
      for (var i = 0; i < ids.length; i++)
        ids[i]:
            overrides[ids[i]] ??
            [
              for (var k = 0; k < perWeek; k++)
                ContentTopic.values[((w + i) * perWeek + k) % n],
            ],
    };
  }

  /// Har bir mavzu shu haftada nechta ustozga tushgan.
  static Map<ContentTopic, int> coverage(Map<String, List<ContentTopic>> a) => {
    for (final t in ContentTopic.values)
      t: a.values.where((list) => list.contains(t)).length,
  };

  /// Qo'lda berilgan mavzular: aynan [perWeek] ta, takrorsiz.
  static bool isValidOverride(List<ContentTopic> topics) =>
      topics.length == perWeek && topics.toSet().length == perWeek;
}
