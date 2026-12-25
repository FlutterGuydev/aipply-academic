import 'package:equatable/equatable.dart';

/// Dars hisoboti: davomat, o'tilgan mavzu, uy vazifasi, izoh.
/// Muddat — dars kuni 23:00 ([Lesson.reportDeadline]); kech topshirish
/// mumkin, lekin "Kechikkan" deb belgilanadi.
final class LessonReport extends Equatable {
  const LessonReport({
    required this.attended,
    required this.total,
    required this.coveredTopic,
    required this.submittedAt,
    this.note,
    this.homework,
    this.accepted = false,
  });

  final int attended;
  final int total;
  final String coveredTopic;
  final DateTime submittedAt;
  final String? note;
  final String? homework;

  /// Metodist yoki menejer qabul qilgan.
  final bool accepted;

  double get attendance => total == 0 ? 0 : attended / total;

  /// Muddatdan keyin topshirilgan.
  bool isLate(DateTime deadline) => submittedAt.isAfter(deadline);

  LessonReport accept() => LessonReport(
    attended: attended,
    total: total,
    coveredTopic: coveredTopic,
    submittedAt: submittedAt,
    note: note,
    homework: homework,
    accepted: true,
  );

  @override
  List<Object?> get props => [
    attended,
    total,
    coveredTopic,
    submittedAt,
    note,
    homework,
    accepted,
  ];
}
