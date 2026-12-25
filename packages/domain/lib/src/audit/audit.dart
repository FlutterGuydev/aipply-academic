import 'package:equatable/equatable.dart';

import '../auth/user_role.dart';

/// Audit jurnalidagi bo'lim: yozuv qaysi modulda qilingan.
enum AuditArea {
  teachers,
  onboarding,
  groups,
  curricula,
  lessons,
  schedule,
  tasks,
  quality,
  kpi,
  growth,
  promotion,
  discipline,
  meetings,
  announcements,
  settings,
}

/// "Kim, nima, qachon": har bir o'zgarishning muallifi va sanasi bor.
final class AuditEntry extends Equatable {
  const AuditEntry({
    required this.id,
    required this.at,
    required this.actorName,
    required this.area,
    required this.action,
    required this.target,
    this.actorRole,
    this.details,
  });

  final String id;
  final DateTime at;
  final String actorName;
  final UserRole? actorRole;
  final AuditArea area;

  /// "Vazifa berdi", "Darajani tasdiqladi".
  final String action;

  /// Obyekt: "Haftalik bilim testi", "PE-11, 12-dars".
  final String target;
  final String? details;

  @override
  List<Object?> get props => [
    id,
    at,
    actorName,
    actorRole,
    area,
    action,
    target,
    details,
  ];
}
