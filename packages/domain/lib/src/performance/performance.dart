import 'package:equatable/equatable.dart';

import '../core/result.dart';
import '../organization/teacher_level.dart';

/// "Haftalik natija": darslar 4/6, hisobotlar 3/4, vazifalar 4/5.
final class WeeklySummary extends Equatable {
  const WeeklySummary({
    required this.lessonsDone,
    required this.lessonsTotal,
    required this.reportsDone,
    required this.reportsTotal,
    required this.tasksDone,
    required this.tasksTotal,
  });

  final int lessonsDone;
  final int lessonsTotal;
  final int reportsDone;
  final int reportsTotal;
  final int tasksDone;
  final int tasksTotal;

  /// Umumiy bajarilish, 0..1.
  double get completion {
    final total = lessonsTotal + reportsTotal + tasksTotal;
    if (total == 0) return 0;
    return (lessonsDone + reportsDone + tasksDone) / total;
  }

  @override
  List<Object?> get props => [
    lessonsDone,
    lessonsTotal,
    reportsDone,
    reportsTotal,
    tasksDone,
    tasksTotal,
  ];
}

enum WorkloadLevel { normal, high, over }

/// Haftalik yuklama: "40 soatdan 38 soat band".
final class Workload extends Equatable {
  const Workload({required this.bookedHours, required this.limitHours});

  final double bookedHours;
  final double limitHours;

  static const highThreshold = 0.9;

  double get ratio => limitHours == 0 ? 0 : bookedHours / limitHours;

  WorkloadLevel get level => ratio > 1
      ? WorkloadLevel.over
      : ratio >= highThreshold
      ? WorkloadLevel.high
      : WorkloadLevel.normal;

  /// Limitdan oshgan ustozga o'rinbosarlik taklif qilinmaydi, yangi dars
  /// qo'shish esa menejer tasdig'ini talab qiladi.
  bool get needsApprovalForNewLesson => level != WorkloadLevel.normal;

  @override
  List<Object?> get props => [bookedHours, limitHours];
}

enum LevelApplicationStatus { none, underReview, approved, rejected }

final class LevelProgress extends Equatable {
  const LevelProgress({required this.current, required this.application});

  final TeacherLevel current;
  final LevelApplicationStatus application;

  TeacherLevel? get next => current.next;

  @override
  List<Object?> get props => [current, application];
}

enum DeadlineKind { preparation, report, development, task }

/// "Yaqin muddatlar" ro'yxatidagi element.
final class UpcomingDeadline extends Equatable {
  const UpcomingDeadline({
    required this.id,
    required this.kind,
    required this.title,
    required this.dueAt,
    this.targetId,
  });

  final String id;
  final DeadlineKind kind;
  final String title;
  final DateTime dueAt;

  /// Bosilganda ochiladigan obyekt: dars (tayyorgarlik/hisobot) yoki vazifa.
  final String? targetId;

  @override
  List<Object?> get props => [id, kind, title, dueAt, targetId];
}

abstract interface class PerformanceRepository {
  Future<Result<WeeklySummary>> weeklySummary(String teacherId);
  Future<Result<Workload>> workload(String teacherId);
  Future<Result<LevelProgress>> levelProgress(String teacherId);
  Future<Result<List<UpcomingDeadline>>> upcomingDeadlines(String teacherId);
}

/// Oylik KPI qismlari va vaznlari (jami 100). KPI faqat qaror uchun asos —
/// jazo yoki daraja bermaydi.
enum KpiComponent {
  lessonQuality(35),
  studentResults(25),
  reportsAndDiscipline(20),
  tasks(10),
  development(10);

  const KpiComponent(this.weight);
  final int weight;

  /// [score] 0..100 → umumiy ballga qo'shiladigan ulush.
  double contribution(double score) => score * weight / 100;
}
