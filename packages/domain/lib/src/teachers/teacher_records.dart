import 'package:equatable/equatable.dart';

import '../auth/user_role.dart';
import '../organization/teacher_level.dart';
import '../performance/performance.dart';
import 'teacher.dart';
import 'teacher_profile.dart';

// ------------------------------------------------------------------ yuklama

enum WorkloadPart { teaching, preparation, reviewing, meetings }

final class WeeklyHours extends Equatable {
  const WeeklyHours({required this.weekStart, required this.hours});

  /// Haftaning dushanbasi.
  final DateTime weekStart;
  final double hours;

  @override
  List<Object?> get props => [weekStart, hours];
}

/// "Haftalik darslar" jadvalidagi qator.
final class WeeklyLesson extends Equatable {
  const WeeklyLesson({
    required this.weekday,
    required this.groupCode,
    required this.startMinute,
    required this.durationMinutes,
    required this.room,
    required this.topic,
  });

  final int weekday;
  final String groupCode;
  final int startMinute;
  final int durationMinutes;
  final String room;
  final String topic;

  @override
  List<Object?> get props => [
    weekday,
    groupCode,
    startMinute,
    durationMinutes,
    room,
    topic,
  ];
}

/// Profilning "Yuklama" bo'limi.
final class WorkloadBreakdown extends Equatable {
  const WorkloadBreakdown({
    required this.workload,
    required this.parts,
    required this.history,
    required this.lessons,
  });

  final Workload workload;

  /// Shu hafta: dars berish 24, tayyorgarlik 6, … soat.
  final Map<WorkloadPart, double> parts;

  /// Oxirgi haftalar, eskisidan yangisiga.
  final List<WeeklyHours> history;
  final List<WeeklyLesson> lessons;

  @override
  List<Object?> get props => [workload, parts, history, lessons];
}

// --------------------------------------------------------------------- KPI

/// Profilning "KPI" bo'limi.
final class KpiReport extends Equatable {
  const KpiReport({
    required this.months,
    required this.scores,
    this.openAppeals = 0,
  });

  /// Eskisidan yangisiga.
  final List<MonthlyKpi> months;

  /// Oxirgi oy, yo'nalishlar bo'yicha ball (0..100).
  final Map<KpiComponent, double> scores;
  final int openAppeals;

  MonthlyKpi? get latest => months.isEmpty ? null : months.last;

  /// Yakunlangan (ma'lumot yetarli) oylar.
  List<MonthlyKpi> get finalized =>
      months.where((m) => m.hasEnoughData).toList();

  /// KPI = Σ ball × vazn. Biror yo'nalish bo'yicha ball bo'lmasa — hisoblanmaydi.
  double? get total {
    if (scores.length != KpiComponent.values.length) return null;
    final sum = KpiComponent.values.fold<double>(
      0,
      (s, c) => s + c.contribution(scores[c]!),
    );
    return (sum * 10).roundToDouble() / 10;
  }

  @override
  List<Object?> get props => [months, scores, openAppeals];
}

// --------------------------------------------------------------- baholash

/// Jarayon 04: natija e'lon qilinadi → ustoz qabul qiladi yoki e'tiroz bildiradi.
enum EvaluationStatus { newResult, appealed, finalized }

final class LessonEvaluation extends Equatable {
  const LessonEvaluation({
    required this.id,
    required this.date,
    required this.groupCode,
    required this.lessonNumber,
    required this.evaluatorName,
    required this.evaluatorRole,
    required this.score,
    required this.status,
  });

  final String id;
  final DateTime date;
  final String groupCode;
  final int lessonNumber;
  final String evaluatorName;
  final UserRole evaluatorRole;
  final int score;
  final EvaluationStatus status;

  @override
  List<Object?> get props => [
    id,
    date,
    groupCode,
    lessonNumber,
    evaluatorName,
    evaluatorRole,
    score,
    status,
  ];
}

// ------------------------------------------------------------ rivojlanish

enum GoalStatus { notStarted, inProgress, approved }

final class DevelopmentGoal extends Equatable {
  const DevelopmentGoal({
    required this.id,
    required this.title,
    required this.evidence,
    required this.dueDate,
    required this.status,
    this.evidenceNote,
  });

  final String id;
  final String title;

  /// Qanday dalil bilan tasdiqlanadi: "Sertifikat".
  final String evidence;
  final DateTime dueDate;
  final GoalStatus status;

  /// Tasdiqlashda yozilgan dalil izohi: "Sertifikat №112, 20.12.2026".
  final String? evidenceNote;

  DevelopmentGoal copyWith({GoalStatus? status, String? evidenceNote}) =>
      DevelopmentGoal(
        id: id,
        title: title,
        evidence: evidence,
        dueDate: dueDate,
        status: status ?? this.status,
        evidenceNote: evidenceNote ?? this.evidenceNote,
      );

  @override
  List<Object?> get props => [
    id,
    title,
    evidence,
    dueDate,
    status,
    evidenceNote,
  ];
}

/// "Rivojlanish rejasi, 2026-yil 4-chorak".
final class DevelopmentPlan extends Equatable {
  const DevelopmentPlan({
    required this.year,
    required this.quarter,
    required this.goals,
    this.mentorName,
    this.mentorNote,
    this.nextMeeting,
  });

  final int year;
  final int quarter;
  final List<DevelopmentGoal> goals;
  final String? mentorName;
  final String? mentorNote;
  final DateTime? nextMeeting;

  int get approvedCount =>
      goals.where((g) => g.status == GoalStatus.approved).length;

  @override
  List<Object?> get props => [
    year,
    quarter,
    goals,
    mentorName,
    mentorNote,
    nextMeeting,
  ];
}

// ----------------------------------------------------------- daraja yo'li

/// O'tilgan daraja: qachon boshlangan, qachon tugagan, izoh.
final class LevelMilestone extends Equatable {
  const LevelMilestone({
    required this.level,
    required this.from,
    this.to,
    this.note,
  });

  final TeacherLevel level;
  final DateTime from;
  final DateTime? to;

  /// Masalan: "Onbording 13 kunda yakunlangan".
  final String? note;

  @override
  List<Object?> get props => [level, from, to, note];
}

enum LevelStepState { completed, current, next, locked }

final class LevelStep extends Equatable {
  const LevelStep({
    required this.level,
    required this.state,
    this.milestone,
    this.application,
  });

  final TeacherLevel level;
  final LevelStepState state;
  final LevelMilestone? milestone;

  /// Faqat [LevelStepState.next] da: shu darajaga ochiq ariza.
  final LevelApplication? application;

  @override
  List<Object?> get props => [level, state, milestone, application];
}

/// "Daraja yo'li": barcha 6 daraja, har biri o'z holati bilan.
/// Holat joriy darajadan hisoblanadi — tizim o'zi daraja bermaydi.
abstract final class LevelPath {
  static List<LevelStep> build({
    required TeacherLevel current,
    required List<LevelMilestone> milestones,
    LevelApplication? application,
  }) => [
    for (final level in TeacherLevel.values)
      LevelStep(
        level: level,
        state: level.rank < current.rank
            ? LevelStepState.completed
            : level == current
            ? LevelStepState.current
            : level.rank == current.rank + 1
            ? LevelStepState.next
            : LevelStepState.locked,
        milestone: milestones.where((m) => m.level == level).firstOrNull,
        application:
            level.rank == current.rank + 1 && application?.target == level
            ? application
            : null,
      ),
  ];
}

// ------------------------------------------------------------- faoliyat

final class ActivityRecord extends Equatable {
  const ActivityRecord({
    required this.id,
    required this.at,
    required this.title,
    this.details,
  });

  final String id;
  final DateTime at;
  final String title;
  final String? details;

  @override
  List<Object?> get props => [id, at, title, details];
}

enum ActivityPeriod {
  week(7),
  month(30),
  quarter(90);

  const ActivityPeriod(this.days);
  final int days;
}
