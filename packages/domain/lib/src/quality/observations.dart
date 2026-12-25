import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../auth/user_role.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import 'quality_access.dart';

/// Dars kuzatuvi mezonlari va vaznlari (jami 100).
enum ObservationCriterion {
  explanation(25),
  structure(20),
  groupWork(20),
  practice(20),
  timeManagement(15);

  const ObservationCriterion(this.weight);
  final int weight;

  static const maxMark = 5;
}

/// Umumiy ball /100: Σ (baho / 5 × vazn). Biror mezon baholanmagan — null.
int? observationScore(Map<ObservationCriterion, int> marks) {
  if (!ObservationCriterion.values.every(marks.containsKey)) return null;
  final sum = ObservationCriterion.values.fold<double>(
    0,
    (s, c) => s + marks[c]! / ObservationCriterion.maxMark * c.weight,
  );
  return sum.round();
}

/// Kuzatuv oqimi: Belgilangan → Yangi natija → (E'tiroz) → Yakunlangan.
enum ObservationStatus { scheduled, newResult, appealed, finalized }

enum AppealDecision { upheld, revised }

/// Ustozning baholashga e'tirozi va uning yechimi.
final class EvaluationAppeal extends Equatable {
  const EvaluationAppeal({
    required this.reason,
    required this.filedAt,
    this.decision,
    this.resolvedByName,
    this.resolvedAt,
    this.comment,
    this.previousScore,
  });

  final String reason;
  final DateTime filedAt;
  final AppealDecision? decision;
  final String? resolvedByName;
  final DateTime? resolvedAt;
  final String? comment;

  /// Ball qayta ko'rilgan bo'lsa — avvalgi ball.
  final int? previousScore;

  bool get isOpen => decision == null;

  @override
  List<Object?> get props => [
    reason,
    filedAt,
    decision,
    resolvedByName,
    resolvedAt,
    comment,
    previousScore,
  ];
}

final class Observation extends Equatable {
  const Observation({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.branchId,
    required this.groupCode,
    required this.lessonNumber,
    required this.scheduledAt,
    required this.evaluatorId,
    required this.evaluatorName,
    required this.status,
    this.marks = const {},
    this.score,
    this.comment,
    this.publishedAt,
    this.appeal,
  });

  final String id;
  final String teacherId;
  final String teacherName;
  final String branchId;
  final String groupCode;
  final int lessonNumber;

  /// Kuzatiladigan dars vaqti.
  final DateTime scheduledAt;
  final String evaluatorId;
  final String evaluatorName;
  final ObservationStatus status;

  /// Mezonlar bo'yicha baholar. Eski tizimdan kelgan natijada bo'sh bo'lishi mumkin.
  final Map<ObservationCriterion, int> marks;
  final int? score;
  final String? comment;
  final DateTime? publishedAt;
  final EvaluationAppeal? appeal;

  /// Dars o'tgan, lekin hali baholanmagan: necha kundan beri kutmoqda.
  int waitingDays(DateTime now) =>
      status != ObservationStatus.scheduled || scheduledAt.isAfter(now)
      ? 0
      : now.dateOnly.difference(scheduledAt.dateOnly).inDays;

  bool isHeld(DateTime now) => !scheduledAt.isAfter(now);

  @override
  List<Object?> get props => [
    id,
    teacherId,
    teacherName,
    branchId,
    groupCode,
    lessonNumber,
    scheduledAt,
    evaluatorId,
    evaluatorName,
    status,
    marks,
    score,
    comment,
    publishedAt,
    appeal,
  ];
}

/// Sifat nazorati sahifasi: navbat, natijalar, e'tirozlar.
final class ObservationBoard extends Equatable {
  const ObservationBoard({required this.observations, required this.now});

  final List<Observation> observations;
  final DateTime now;

  List<Observation> _where(String? branchId, bool Function(Observation) f) =>
      observations
          .where((o) => (branchId == null || o.branchId == branchId) && f(o))
          .toList();

  /// Belgilangan kuzatuvlar: eng uzoq kutayotgani birinchi.
  List<Observation> queue([String? branchId]) =>
      _where(branchId, (o) => o.status == ObservationStatus.scheduled)
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  /// Dars o'tgan, baho kutilmoqda ("Baholash navbati").
  List<Observation> awaiting([String? branchId]) =>
      queue(branchId).where((o) => o.isHeld(now)).toList();

  /// E'lon qilingan natijalar, yangisi birinchi.
  List<Observation> results([String? branchId]) =>
      _where(branchId, (o) => o.status != ObservationStatus.scheduled)
        ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

  /// E'tirozlar: ochiqlari birinchi.
  List<Observation> appeals([String? branchId]) =>
      _where(branchId, (o) => o.appeal != null)..sort((a, b) {
        final ao = a.appeal!.isOpen, bo = b.appeal!.isOpen;
        if (ao != bo) return ao ? -1 : 1;
        return b.appeal!.filedAt.compareTo(a.appeal!.filedAt);
      });

  int openAppeals([String? branchId]) =>
      appeals(branchId).where((o) => o.appeal!.isOpen).length;

  int oldestWaitingDays([String? branchId]) =>
      awaiting(branchId)
          .fold(0, (m, o) => o.waitingDays(now) > m ? o.waitingDays(now) : m);

  /// Oxirgi 30 kundagi natijalar o'rtachasi.
  double? averageScore([String? branchId]) {
    final from = now.subtract(const Duration(days: 30));
    final scores = [
      for (final o in results(branchId))
        if (o.score != null && o.scheduledAt.isAfter(from)) o.score!,
    ];
    if (scores.isEmpty) return null;
    return scores.reduce((a, b) => a + b) / scores.length;
  }

  @override
  List<Object?> get props => [observations, now];
}

/// Kuzatuv belgilash formasidagi ustoz: faqat guruhi borlar.
final class ObservableTeacher extends Equatable {
  const ObservableTeacher({
    required this.id,
    required this.name,
    required this.branchId,
    required this.groups,
  });

  final String id;
  final String name;
  final String branchId;

  /// Guruh kodi → keyingi dars raqami.
  final Map<String, int> groups;

  @override
  List<Object?> get props => [id, name, branchId, groups];
}

/// Baholovchi: metodist yoki akademik rahbar (katta ustoz ham bo'lishi mumkin).
final class Evaluator extends Equatable {
  const Evaluator({required this.id, required this.name, required this.role});

  final String id;
  final String name;
  final UserRole role;

  @override
  List<Object?> get props => [id, name, role];
}

final class ObservationOptions extends Equatable {
  const ObservationOptions({required this.teachers, required this.evaluators});

  final List<ObservableTeacher> teachers;
  final List<Evaluator> evaluators;

  @override
  List<Object?> get props => [teachers, evaluators];
}

final class NewObservation extends Equatable {
  const NewObservation({
    required this.teacher,
    required this.groupCode,
    required this.evaluator,
    required this.scheduledAt,
  });

  final ObservableTeacher? teacher;
  final String? groupCode;
  final Evaluator? evaluator;
  final DateTime? scheduledAt;

  @override
  List<Object?> get props => [teacher, groupCode, evaluator, scheduledAt];
}

abstract interface class ObservationRepository {
  Future<Result<List<Observation>>> observations();
  Future<Result<ObservationOptions>> options();

  Future<Result<Observation>> schedule(
    NewObservation observation, {
    required AppUser by,
  });

  /// Natija e'lon qilinadi ("Yangi natija") va ustoz profiliga tushadi.
  Future<Result<Observation>> evaluate(
    String id, {
    required Map<ObservationCriterion, int> marks,
    required String comment,
    required AppUser by,
  });

  Future<Result<Observation>> resolveAppeal(
    String id, {
    required AppealDecision decision,
    int? newScore,
    required String comment,
    required AppUser by,
  });
}

final class GetObservationBoard {
  const GetObservationBoard(this._repo, this._clock);
  final ObservationRepository _repo;
  final Clock _clock;

  Future<Result<ObservationBoard>> call() async => (await _repo.observations())
      .map((list) => ObservationBoard(observations: list, now: _clock.now()));
}

final class GetObservationOptions {
  const GetObservationOptions(this._repo);
  final ObservationRepository _repo;

  Future<Result<ObservationOptions>> call() => _repo.options();
}

final class ScheduleObservation {
  const ScheduleObservation(this._repo, this._clock);
  final ObservationRepository _repo;
  final Clock _clock;

  static const teacherField = 'obsTeacher';
  static const groupField = 'obsGroup';
  static const evaluatorField = 'obsEvaluator';
  static const dateField = 'obsDate';

  Future<Result<Observation>> call(
    NewObservation o, {
    required AppUser by,
  }) async {
    if (!by.role.canScheduleObservations) {
      return const Result.err(PermissionDeniedFailure());
    }
    final at = o.scheduledAt;
    final errors = {
      if (o.teacher == null) teacherField: ValidationReason.empty,
      if (o.groupCode == null) groupField: ValidationReason.empty,
      if (o.evaluator == null) evaluatorField: ValidationReason.empty,
      if (at == null)
        dateField: ValidationReason.empty
      else if (at.isBefore(_clock.now()))
        dateField: ValidationReason.inPast,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final t = o.teacher!, e = o.evaluator!;
    if (t.id == e.id || t.name == e.name) {
      return const Result.err(RuleFailure(QualityRule.selfEvaluation));
    }
    return _repo.schedule(o, by: by);
  }
}

/// Mezonlar bo'yicha baholash. Baholaydi — biriktirilgan baholovchi yoki
/// akademik rahbar; dars o'tgan bo'lishi kerak; izoh majburiy.
final class EvaluateLesson {
  const EvaluateLesson(this._repo, this._clock);
  final ObservationRepository _repo;
  final Clock _clock;

  static const marksField = 'obsMarks';
  static const commentField = 'obsComment';

  static bool canEvaluate(Observation o, AppUser by) =>
      by.role.canEvaluateLessons &&
      (o.evaluatorId == by.id || by.role == UserRole.academicLead);

  Future<Result<Observation>> call(
    Observation o, {
    required Map<ObservationCriterion, int> marks,
    required String comment,
    required AppUser by,
  }) async {
    if (!canEvaluate(o, by)) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (o.status != ObservationStatus.scheduled) {
      return Result.err(
        InvalidTransitionFailure(o.status, ObservationStatus.newResult),
      );
    }
    if (!o.isHeld(_clock.now())) {
      return const Result.err(RuleFailure(QualityRule.lessonNotHeld));
    }
    final text = comment.trim();
    final errors = {
      if (observationScore(marks) == null) marksField: ValidationReason.empty,
      if (text.isEmpty)
        commentField: ValidationReason.empty
      else if (text.length < qualityCommentMin)
        commentField: ValidationReason.tooShort,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.evaluate(o.id, marks: Map.of(marks), comment: text, by: by);
  }
}

/// E'tirozni ko'rib chiqish: ball o'z kuchida qoladi yoki qayta ko'riladi.
/// Baholagan odamning o'zi ko'rib chiqmaydi.
final class ResolveEvaluationAppeal {
  const ResolveEvaluationAppeal(this._repo);
  final ObservationRepository _repo;

  static const scoreField = 'appealScore';
  static const commentField = 'appealComment';

  static bool canResolve(Observation o, AppUser by) =>
      by.role.canResolveEvaluationAppeals && o.evaluatorId != by.id;

  Future<Result<Observation>> call(
    Observation o, {
    required AppealDecision decision,
    int? newScore,
    required String comment,
    required AppUser by,
  }) async {
    if (!by.role.canResolveEvaluationAppeals) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (o.status != ObservationStatus.appealed) {
      return Result.err(
        InvalidTransitionFailure(o.status, ObservationStatus.finalized),
      );
    }
    if (o.evaluatorId == by.id) {
      return const Result.err(RuleFailure(QualityRule.ownEvaluation));
    }
    final text = comment.trim();
    final revised = decision == AppealDecision.revised;
    final errors = {
      if (revised && newScore == null)
        scoreField: ValidationReason.empty
      else if (revised && (newScore! < 0 || newScore > 100))
        scoreField: ValidationReason.invalidFormat,
      if (text.isEmpty)
        commentField: ValidationReason.empty
      else if (text.length < qualityCommentMin)
        commentField: ValidationReason.tooShort,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    if (revised && newScore == o.score) {
      return const Result.err(RuleFailure(QualityRule.scoreUnchanged));
    }
    return _repo.resolveAppeal(
      o.id,
      decision: decision,
      newScore: revised ? newScore : null,
      comment: text,
      by: by,
    );
  }
}
