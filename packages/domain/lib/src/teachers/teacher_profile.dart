import 'package:equatable/equatable.dart';

import '../organization/teacher_level.dart';
import '../performance/performance.dart';
import 'teacher.dart';

enum GroupRisk { low, medium, high }

/// Ustozga biriktirilgan guruh: "SIP-24 · Sun'iy Intellekt Pro · Du, Cho, Ju 09:00 · 9/24".
final class TeacherGroup extends Equatable {
  const TeacherGroup({
    required this.code,
    required this.course,
    required this.weekdays,
    required this.startMinute,
    required this.lessonsDone,
    required this.lessonsTotal,
    required this.risk,
  });

  final String code;
  final String course;

  /// 1 — dushanba … 7 — yakshanba.
  final List<int> weekdays;

  /// Kun boshidan daqiqalar: 09:00 → 540.
  final int startMinute;
  final int lessonsDone;
  final int lessonsTotal;
  final GroupRisk risk;

  @override
  List<Object?> get props => [
    code,
    course,
    weekdays,
    startMinute,
    lessonsDone,
    lessonsTotal,
    risk,
  ];
}

/// "Fan bilimi 4/5".
final class Competency extends Equatable {
  const Competency({required this.name, required this.score, this.max = 5});

  final String name;
  final int score;
  final int max;

  double get ratio => max == 0 ? 0 : score / max;

  @override
  List<Object?> get props => [name, score, max];
}

/// Daraja oshirish arizasi (Jarayon 05).
final class LevelApplication extends Equatable {
  const LevelApplication({
    required this.id,
    required this.target,
    required this.status,
    required this.submittedAt,
    this.recommendations = 0,
    this.requirementsMet = 0,
    this.requirementsTotal = 0,
  });

  final String id;
  final TeacherLevel target;
  final LevelApplicationStatus status;
  final DateTime submittedAt;

  /// Baholovchilardan olingan tavsiyalar (kerak — 2 ta).
  final int recommendations;
  final int requirementsMet;
  final int requirementsTotal;

  static const requiredRecommendations = 2;

  /// Ikkala tavsiya olingan — rahbar qarori kutilmoqda.
  bool get awaitsDecision =>
      status == LevelApplicationStatus.underReview &&
      recommendations >= requiredRecommendations;

  @override
  List<Object?> get props => [
    id,
    target,
    status,
    submittedAt,
    recommendations,
    requirementsMet,
    requirementsTotal,
  ];
}

/// Profilning "Umumiy" bo'limi.
final class TeacherProfile extends Equatable {
  const TeacherProfile({
    required this.summary,
    required this.levelSince,
    this.mentorName,
    this.kpiDelta,
    this.qualityScore,
    this.reportRate,
    this.groups = const [],
    this.competencies = const [],
    this.upcoming = const [],
    this.application,
    this.pendingLimitHours,
  });

  final TeacherSummary summary;

  /// Shu darajada qachondan beri.
  final DateTime levelSince;
  final String? mentorName;

  /// O'tgan oyga nisbatan KPI o'zgarishi (+2,8).
  final double? kpiDelta;

  /// Oxirgi 3 ta baholash o'rtachasi.
  final double? qualityScore;

  /// Oxirgi 30 kunda o'z vaqtida topshirilgan hisobotlar, 0..1.
  final double? reportRate;
  final List<TeacherGroup> groups;
  final List<Competency> competencies;
  final List<UpcomingDeadline> upcoming;

  /// Ochiq ariza (ko'rib chiqilayotgan). null — yo'q.
  final LevelApplication? application;

  /// Haftalik chegara o'zgarishi akademik rahbar tasdig'ini kutmoqda.
  final double? pendingLimitHours;

  String get id => summary.id;

  @override
  List<Object?> get props => [
    summary,
    levelSince,
    mentorName,
    kpiDelta,
    qualityScore,
    reportRate,
    groups,
    competencies,
    upcoming,
    application,
    pendingLimitHours,
  ];
}
