import 'package:equatable/equatable.dart';

import '../auth/phone_number.dart';
import '../auth/user_role.dart';
import '../organization/teacher_level.dart';
import '../performance/performance.dart';

/// Oylik KPI natijasi. [score] null — "Kam ma'lumot": dalil yetarli emas,
/// shuning uchun ball ko'rsatilmaydi (Jarayon 09).
final class MonthlyKpi extends Equatable {
  const MonthlyKpi({required this.month, this.score});

  /// Oyning birinchi kuni.
  final DateTime month;
  final double? score;

  bool get hasEnoughData => score != null;

  @override
  List<Object?> get props => [month, score];
}

/// Ustozlar ro'yxatidagi bitta qator.
final class TeacherSummary extends Equatable {
  const TeacherSummary({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.level,
    required this.status,
    required this.branchId,
    this.directions = const [],
    this.groupCount,
    this.bookedHours,
    this.weeklyLimitHours = defaultWeeklyLimit,
    this.kpi,
    this.mentorId,
  });

  static const defaultWeeklyLimit = 40.0;

  final String id;
  final String firstName;
  final String lastName;
  final PhoneNumber phone;
  final TeacherLevel level;
  final TeacherStatus status;
  final String branchId;

  /// "Prompt Engineering", "AI asoslari".
  final List<String> directions;

  /// null — guruh biriktirilmagan (nomzod yoki faol emas).
  final int? groupCount;

  /// Shu haftadagi band soatlar; null — yuklama yo'q.
  final double? bookedHours;
  final double weeklyLimitHours;

  /// Oxirgi yakunlangan oy. null — hali birorta oy yakunlanmagan.
  final MonthlyKpi? kpi;
  final String? mentorId;

  String get fullName => '$firstName $lastName';

  String get initials =>
      '${firstName.isEmpty ? '' : firstName[0]}'
              '${lastName.isEmpty ? '' : lastName[0]}'
          .toUpperCase();

  Workload? get workload => bookedHours == null
      ? null
      : Workload(bookedHours: bookedHours!, limitHours: weeklyLimitHours);

  TeacherSummary copyWith({
    String? firstName,
    String? lastName,
    TeacherLevel? level,
    TeacherStatus? status,
    String? branchId,
    List<String>? directions,
    double? weeklyLimitHours,
    String? Function()? mentorId,
  }) => TeacherSummary(
    id: id,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    phone: phone,
    level: level ?? this.level,
    status: status ?? this.status,
    branchId: branchId ?? this.branchId,
    directions: directions ?? this.directions,
    groupCount: groupCount,
    bookedHours: bookedHours,
    weeklyLimitHours: weeklyLimitHours ?? this.weeklyLimitHours,
    kpi: kpi,
    mentorId: mentorId != null ? mentorId() : this.mentorId,
  );

  @override
  List<Object?> get props => [
    id,
    firstName,
    lastName,
    phone,
    level,
    status,
    branchId,
    directions,
    groupCount,
    bookedHours,
    weeklyLimitHours,
    kpi,
    mentorId,
  ];
}

/// Kim nimani qila oladi (Qator 2, "Mas'ul").
extension TeacherAccess on UserRole {
  /// Menejer, akademik rahbar, metodist — ko'radi.
  bool get canViewTeachers => isStaff;

  /// Nomzod qo'shish, profilni tahrirlash — faqat o'quv ishlari menejeri.
  bool get canManageTeachers => this == UserRole.manager;
}

enum WorkloadFilter { all, above90 }

/// Ro'yxat filtri. Qidiruv ism yoki telefon bo'yicha.
final class TeacherFilter extends Equatable {
  const TeacherFilter({
    this.query = '',
    this.statuses = const {},
    this.levels = const {},
    this.directions = const {},
    this.workload = WorkloadFilter.all,
    this.branchId,
  });

  final String query;
  final Set<TeacherStatus> statuses;
  final Set<TeacherLevel> levels;
  final Set<String> directions;
  final WorkloadFilter workload;

  /// Yuqori paneldagi filial (null — barcha filiallar). [isEmpty] ga kirmaydi.
  final String? branchId;

  /// Foydalanuvchi tanlagan filtrlar yo'q (filial hisobga olinmaydi).
  bool get isEmpty =>
      query.trim().isEmpty &&
      statuses.isEmpty &&
      levels.isEmpty &&
      directions.isEmpty &&
      workload == WorkloadFilter.all;

  /// Filtrlar tugmasidagi raqam.
  int get activeCount =>
      statuses.length +
      levels.length +
      directions.length +
      (workload == WorkloadFilter.all ? 0 : 1);

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp('[ʻʼ‘’`\']'), "'");

  bool matches(TeacherSummary t) {
    if (branchId != null && t.branchId != branchId) return false;
    if (statuses.isNotEmpty && !statuses.contains(t.status)) return false;
    if (levels.isNotEmpty && !levels.contains(t.level)) return false;
    if (directions.isNotEmpty && !t.directions.any(directions.contains)) {
      return false;
    }
    if (workload == WorkloadFilter.above90) {
      final w = t.workload;
      if (w == null || w.ratio < Workload.highThreshold) return false;
    }
    final q = query.trim();
    if (q.isEmpty) return true;
    final digits = q.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 3 && digits.length == q.replaceAll(' ', '').length) {
      return t.phone.digits.contains(digits);
    }
    final name = _norm(t.fullName);
    return _norm(q).split(RegExp(r'\s+')).every(name.contains);
  }

  List<TeacherSummary> apply(Iterable<TeacherSummary> all) =>
      all.where(matches).toList();

  /// Hamma filtrni tozalaydi, filial qoladi.
  TeacherFilter cleared() => TeacherFilter(branchId: branchId);

  TeacherFilter copyWith({
    String? query,
    Set<TeacherStatus>? statuses,
    Set<TeacherLevel>? levels,
    Set<String>? directions,
    WorkloadFilter? workload,
    String? Function()? branchId,
  }) => TeacherFilter(
    query: query ?? this.query,
    statuses: statuses ?? this.statuses,
    levels: levels ?? this.levels,
    directions: directions ?? this.directions,
    workload: workload ?? this.workload,
    branchId: branchId != null ? branchId() : this.branchId,
  );

  @override
  List<Object?> get props => [
    query,
    statuses,
    levels,
    directions,
    workload,
    branchId,
  ];
}

/// "16 faol, 2 moslashuvda, 1 vaqtincha faol emas".
Map<TeacherStatus, int> countByStatus(Iterable<TeacherSummary> teachers) {
  final result = <TeacherStatus, int>{};
  for (final t in teachers) {
    result[t.status] = (result[t.status] ?? 0) + 1;
  }
  return result;
}
