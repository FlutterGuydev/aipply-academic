import 'package:equatable/equatable.dart';

import '../organization/teacher_level.dart';

/// Loyiha (Project) holati: Taklif → Bajarilmoqda → Topshirildi →
/// Qabul qilindi / Qaytarildi → (qayta) Topshirildi.
enum ProjectStatus {
  proposed,
  inProgress,
  submitted,
  returned,
  accepted;

  bool get isOpen => this != accepted;

  /// Ustoz natija yuborishi mumkin.
  bool get canSubmit => this == inProgress || this == returned;

  bool canTransitionTo(ProjectStatus next) => switch (this) {
    proposed => next == inProgress,
    inProgress => next == submitted,
    submitted => next == accepted || next == returned,
    returned => next == submitted,
    accepted => false,
  };
}

final class ProjectMilestone extends Equatable {
  const ProjectMilestone({
    required this.title,
    required this.due,
    this.done = false,
  });

  final String title;
  final DateTime due;
  final bool done;

  ProjectMilestone toggle(bool value) =>
      ProjectMilestone(title: title, due: due, done: value);

  @override
  List<Object?> get props => [title, due, done];
}

enum ProjectEventKind {
  proposed,
  assigned,
  approved,
  submitted,
  returned,
  accepted,
}

final class ProjectEvent extends Equatable {
  const ProjectEvent({
    required this.kind,
    required this.at,
    required this.byName,
    this.comment,
  });

  final ProjectEventKind kind;
  final DateTime at;
  final String byName;
  final String? comment;

  @override
  List<Object?> get props => [kind, at, byName, comment];
}

/// Etap loyihasi: O'qituvchi → Master va Master → Diktator o'tishida
/// talab qilinadigan katta ish (taxminan 1 oy, TZ 3-bo'lim).
final class StageProject extends Equatable {
  const StageProject({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.initials,
    required this.branchId,
    required this.level,
    required this.title,
    required this.brief,
    required this.status,
    required this.history,
    this.deadline,
    this.milestones = const [],
    this.resultLink,
    this.resultNote,
    this.reviewComment,
  });

  /// Odatiy muddat — 1 oy.
  static const typicalDays = 30;

  final String id;
  final String teacherId;
  final String teacherName;
  final String initials;
  final String branchId;

  /// Ustozning hozirgi etapi (loyiha keyingisiga o'tish uchun).
  final TeacherLevel level;
  final String title;
  final String brief;
  final ProjectStatus status;

  /// Eskisidan yangisiga.
  final List<ProjectEvent> history;
  final DateTime? deadline;
  final List<ProjectMilestone> milestones;
  final String? resultLink;
  final String? resultNote;

  /// Oxirgi ko'rib chiqish izohi (qaytarilganda — nimani tuzatish kerak).
  final String? reviewComment;

  bool get proposedByTeacher =>
      history.isNotEmpty && history.first.kind == ProjectEventKind.proposed;

  int get milestonesDone => milestones.where((m) => m.done).length;

  bool overdue(DateTime now) =>
      status.canSubmit && deadline != null && now.isAfter(deadline!);

  StageProject copyWith({
    ProjectStatus? status,
    ProjectEvent? event,
    DateTime? deadline,
    List<ProjectMilestone>? milestones,
    String? resultLink,
    String? resultNote,
    String? reviewComment,
  }) => StageProject(
    id: id,
    teacherId: teacherId,
    teacherName: teacherName,
    initials: initials,
    branchId: branchId,
    level: level,
    title: title,
    brief: brief,
    status: status ?? this.status,
    history: [...history, ?event],
    deadline: deadline ?? this.deadline,
    milestones: milestones ?? this.milestones,
    resultLink: resultLink ?? this.resultLink,
    resultNote: resultNote ?? this.resultNote,
    reviewComment: reviewComment ?? this.reviewComment,
  );

  @override
  List<Object?> get props => [
    id,
    teacherId,
    teacherName,
    initials,
    branchId,
    level,
    title,
    brief,
    status,
    history,
    deadline,
    milestones,
    resultLink,
    resultNote,
    reviewComment,
  ];
}
