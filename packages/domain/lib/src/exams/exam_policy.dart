import 'package:equatable/equatable.dart';

import '../core/clock.dart';
import '../organization/teacher_level.dart';

/// Imtihon shakli.
enum ExamFormat { written, practical, oral, mixed }

/// Belgilangan imtihon holati.
enum StageExamStatus { scheduled, completed, cancelled }

/// Imtihon urinishi natijasi (docs/tz-etaplar.md, 3-bo'lim).
final class ExamAttempt extends Equatable {
  const ExamAttempt({
    required this.takenAt,
    required this.score,
    required this.passMark,
    this.maxScore = 100,
    this.examinerName = '',
    this.comment,
  });

  final DateTime takenAt;
  final int score;
  final int passMark;
  final int maxScore;
  final String examinerName;
  final String? comment;

  bool get passed => score >= passMark;

  @override
  List<Object?> get props => [
    takenAt,
    score,
    passMark,
    maxScore,
    examinerName,
    comment,
  ];
}

/// Etap imtihoni: belgilangan sana, imtihon oluvchi, shakl; o'tkazilgach —
/// natija ([attempt]).
final class StageExam extends Equatable {
  const StageExam({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.initials,
    required this.branchId,
    required this.level,
    required this.scheduledAt,
    required this.examinerName,
    required this.format,
    required this.status,
    this.attempt,
  });

  final String id;
  final String teacherId;
  final String teacherName;
  final String initials;
  final String branchId;

  /// Imtihon qaysi etapdan keyingisiga o'tish uchun.
  final TeacherLevel level;
  final DateTime scheduledAt;
  final String examinerName;
  final ExamFormat format;
  final StageExamStatus status;
  final ExamAttempt? attempt;

  StageExam complete(ExamAttempt a) => StageExam(
    id: id,
    teacherId: teacherId,
    teacherName: teacherName,
    initials: initials,
    branchId: branchId,
    level: level,
    scheduledAt: scheduledAt,
    examinerName: examinerName,
    format: format,
    status: StageExamStatus.completed,
    attempt: a,
  );

  StageExam cancel() => StageExam(
    id: id,
    teacherId: teacherId,
    teacherName: teacherName,
    initials: initials,
    branchId: branchId,
    level: level,
    scheduledAt: scheduledAt,
    examinerName: examinerName,
    format: format,
    status: StageExamStatus.cancelled,
  );

  @override
  List<Object?> get props => [
    id,
    teacherId,
    teacherName,
    initials,
    branchId,
    level,
    scheduledAt,
    examinerName,
    format,
    status,
    attempt,
  ];
}

/// Imtihonga ruxsat holati.
enum ExamState {
  /// Bu etapda imtihon yo'q (kandidat, assistent, oxirgi etap).
  notApplicable,

  /// Hali erta: birinchi imtihon yoki keyingi urinish sanasi kelmagan.
  waiting,

  /// Hozir topshirish mumkin.
  allowed,

  /// 3 urinish ishlatilgan — 6 oylik oyna tugaguncha kutadi.
  locked,

  /// Imtihondan o'tgan.
  passed,
}

/// Nima uchun keyingi sana shunday.
enum ExamReason {
  notApplicable,

  /// Birinchi imtihon — etap boshidan 2 oy o'tgach.
  firstExam,

  /// 1-urinishdan yiqildi — 2-urinish ertasi kuni.
  retryNextDay,

  /// 2-urinishdan ham yiqildi — 3-urinish 2 oydan keyin.
  thirdAfterTwoMonths,

  /// Uchala urinish ishlatildi — yangi oyna boshlanguncha.
  lockedUntilWindowEnd,

  /// Yangi 6 oylik oyna, urinishlar yangilangan.
  newWindow,
  passed,
}

/// Imtihonga ruxsat: holat, keyingi sana, sabab va urinishlar.
final class ExamEligibility extends Equatable {
  const ExamEligibility({
    required this.state,
    required this.reason,
    this.nextAllowedAt,
    this.attemptsUsed = 0,
    this.windowStart,
    this.windowEnd,
  });

  static const notApplicable = ExamEligibility(
    state: ExamState.notApplicable,
    reason: ExamReason.notApplicable,
  );

  final ExamState state;
  final ExamReason reason;
  final DateTime? nextAllowedAt;
  final int attemptsUsed;
  final DateTime? windowStart;
  final DateTime? windowEnd;

  int get attemptsLeft =>
      (ExamPolicy.attemptsPerWindow - attemptsUsed).clamp(0, 3);

  bool get canTakeNow => state == ExamState.allowed;

  /// Yangi imtihon belgilash mumkin (hozir yoki keyinroq sanaga).
  bool get canSchedule =>
      state == ExamState.allowed || state == ExamState.waiting;

  @override
  List<Object?> get props => [
    state,
    reason,
    nextAllowedAt,
    attemptsUsed,
    windowStart,
    windowEnd,
  ];
}

/// Imtihon qoidalari (TZ, 3-bo'lim) — sof funksiya, holatsiz.
///
/// - Imtihon har 2 oyda: birinchisi etap boshidan [TeacherLevel.examEveryDays]
///   kun o'tgach.
/// - 6 oylik oynada 3 ta urinish: 1-sidan yiqilsa 2-si ertasi kuni,
///   2-sidan yiqilsa 3-si 2 oydan keyin; uchalasi ishlatilsa — oyna
///   tugaguncha (6 oy) kutadi.
abstract final class ExamPolicy {
  static const attemptsPerWindow = 3;
  static const windowDays = 180;
  static const retryAfterDays = 1;
  static const thirdAttemptAfterDays = 60;

  static DateTime _plus(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days);

  /// [now] ni o'z ichiga olgan 6 oylik oyna boshi (etap boshidan).
  static DateTime windowStartFor(DateTime stageStart, DateTime now) {
    final start = stageStart.dateOnly;
    final days = now.dateOnly.difference(start).inDays;
    final k = days < 0 ? 0 : days ~/ windowDays;
    return _plus(start, k * windowDays);
  }

  static ExamEligibility evaluate({
    required TeacherLevel level,
    required DateTime stageStart,
    required List<ExamAttempt> attempts,
    required DateTime now,
  }) {
    final every = level.examEveryDays;
    if (every == null || level.next == null) {
      return ExamEligibility.notApplicable;
    }
    final start = stageStart.dateOnly;
    final sorted = [
      for (final a in attempts)
        if (!a.takenAt.isBefore(start)) a,
    ]..sort((a, b) => a.takenAt.compareTo(b.takenAt));
    final windowStart = windowStartFor(start, now);
    final windowEnd = _plus(windowStart, windowDays);
    final inWindow = [
      for (final a in sorted)
        if (!a.takenAt.isBefore(windowStart)) a,
    ];

    ExamEligibility result(
      ExamState state,
      ExamReason reason, [
      DateTime? next,
    ]) => ExamEligibility(
      state: state,
      reason: reason,
      nextAllowedAt: next,
      attemptsUsed: inWindow.length,
      windowStart: windowStart,
      windowEnd: windowEnd,
    );

    if (sorted.any((a) => a.passed)) {
      return result(ExamState.passed, ExamReason.passed);
    }

    ExamEligibility at(DateTime next, ExamReason reason) {
      // Keyingi urinish oynadan tashqariga chiqsa — yangi oynada, 3 urinish.
      if (!next.isBefore(windowEnd)) {
        return ExamEligibility(
          state: now.isBefore(windowEnd)
              ? ExamState.waiting
              : ExamState.allowed,
          reason: ExamReason.newWindow,
          nextAllowedAt: windowEnd,
          windowStart: windowStart,
          windowEnd: windowEnd,
          attemptsUsed: inWindow.length,
        );
      }
      return result(
        now.isBefore(next) ? ExamState.waiting : ExamState.allowed,
        reason,
        next,
      );
    }

    switch (inWindow.length) {
      case 0:
        final first = _plus(start, every);
        final next = first.isAfter(windowStart) ? first : windowStart;
        return at(
          next,
          windowStart == start ? ExamReason.firstExam : ExamReason.newWindow,
        );
      case 1:
        return at(
          _plus(inWindow.last.takenAt, retryAfterDays),
          ExamReason.retryNextDay,
        );
      case 2:
        return at(
          _plus(inWindow.last.takenAt, thirdAttemptAfterDays),
          ExamReason.thirdAfterTwoMonths,
        );
      default:
        return result(
          ExamState.locked,
          ExamReason.lockedUntilWindowEnd,
          windowEnd,
        );
    }
  }
}
