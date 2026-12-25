import 'package:equatable/equatable.dart';

import '../core/clock.dart';
import '../organization/teacher_level.dart';
import '../teachers/teacher.dart';
import '../tasks/task_file.dart';
import 'onboarding_program.dart';

/// Bosqich holati (Jarayon izohi: "Bosqich holatlari").
enum StageStatus {
  locked,
  open,
  inReview,
  rework,
  approved,
  rejected;

  bool canTransitionTo(StageStatus next) => switch (this) {
    locked => next == open,
    open => next == inReview || next == approved,
    inReview =>
      next == approved || next == rework || next == rejected || next == open,
    rework => next == inReview,
    // Rahbar "Bosqichga qaytarish" qarori bilan.
    approved || rejected => next == rework,
  };
}

/// Nomzodning umumiy holati — saqlanmaydi, bosqichlardan va joriy vaqtdan
/// hisoblanadi ("Muddati o'tgan" ham shunday).
enum CandidateStatus {
  inProgress,
  inReview,
  rework,
  overdue,
  awaitingDecision,
  approved,
  rejected,
}

final class StageProgress extends Equatable {
  const StageProgress({
    required this.stage,
    required this.status,
    required this.dueDate,
    this.completedAt,
  });

  final ProgramStage stage;
  final StageStatus status;
  final DateTime dueDate;
  final DateTime? completedAt;

  StageProgress withStatus(StageStatus s, {DateTime? at, DateTime? due}) =>
      StageProgress(
        stage: stage,
        status: s,
        dueDate: due ?? dueDate,
        completedAt: s == StageStatus.approved ? at : null,
      );

  @override
  List<Object?> get props => [stage, status, dueDate, completedAt];
}

enum OnboardingDecisionKind { approve, returnToStage, reject }

/// Birinchi lavozim. Ikkalasida ham daraja "Assistent" bo'ladi.
enum FirstPosition { juniorMentorAssistant, juniorMentor }

/// Rahbarning yakuniy qarori (Qator 3, 10–13-ekran).
final class OnboardingDecision extends Equatable {
  const OnboardingDecision({
    required this.kind,
    required this.byName,
    required this.at,
    required this.comment,
    this.position,
    this.mentorId,
    this.mentorName,
    this.stageOrder,
    this.retryAllowed = false,
  });

  final OnboardingDecisionKind kind;
  final String byName;
  final DateTime at;

  /// Tasdiqda — qaror izohi; rad etishda — nomzodga ko'rinadigan sabab.
  final String comment;
  final FirstPosition? position;
  final String? mentorId;
  final String? mentorName;

  /// "Bosqichga qaytarish" — qaysi bosqichga (1 dan).
  final int? stageOrder;

  /// Rad etilgan nomzod 60 kundan keyin qayta topshirishi mumkin.
  final bool retryAllowed;

  static const retryAfterDays = 60;
  static const appealWorkingDays = 5;

  @override
  List<Object?> get props => [
    kind,
    byName,
    at,
    comment,
    position,
    mentorId,
    mentorName,
    stageOrder,
    retryAllowed,
  ];
}

/// Bitta nomzodning onbording jarayoni.
final class CandidateOnboarding extends Equatable {
  const CandidateOnboarding({
    required this.candidate,
    required this.programVersion,
    required this.startDate,
    required this.durationDays,
    required this.stages,
    this.mentorName,
    this.mentorLevel,
    this.lastActivity,
    this.decisions = const [],
  });

  final TeacherSummary candidate;
  final ProgramVersion programVersion;
  final DateTime startDate;
  final int durationDays;
  final List<StageProgress> stages;
  final String? mentorName;

  /// Mentor kartasi uchun: "Master".
  final TeacherLevel? mentorLevel;
  final DateTime? lastActivity;

  /// Qarorlar tarixi, eskisidan yangisiga.
  final List<OnboardingDecision> decisions;

  String get id => candidate.id;

  DateTime get deadline => startDate.add(Duration(days: durationDays - 1));

  int get approvedCount =>
      stages.where((s) => s.status == StageStatus.approved).length;

  double get progress => stages.isEmpty ? 0 : approvedCount / stages.length;

  /// Hozirgi bosqich: birinchi tasdiqlanmagani. Hammasi tasdiqlangan bo'lsa —
  /// null.
  StageProgress? get current =>
      stages.where((s) => s.status != StageStatus.approved).firstOrNull;

  /// Hozirgi bosqichning tartib raqami (1 dan).
  int? get currentOrder {
    final c = current;
    return c == null ? null : stages.indexOf(c) + 1;
  }

  OnboardingDecision? get finalDecision => decisions
      .where((d) => d.kind != OnboardingDecisionKind.returnToStage)
      .lastOrNull;

  /// "6-kun, jami 14". Boshlanmagan bo'lsa — 0.
  int dayOf(DateTime now) {
    final d = now.dateOnly.difference(startDate.dateOnly).inDays + 1;
    return d.clamp(0, durationDays);
  }

  /// Hozirgi bosqich muddatidan necha kun o'tdi (0 — kechikish yo'q).
  int delayDays(DateTime now) {
    final c = current;
    if (c == null || finalDecision != null) return 0;
    final late = now.dateOnly.difference(c.dueDate.dateOnly).inDays;
    return late > 0 ? late : 0;
  }

  CandidateStatus statusAt(DateTime now) {
    switch (finalDecision?.kind) {
      case OnboardingDecisionKind.approve:
        return CandidateStatus.approved;
      case OnboardingDecisionKind.reject:
        return CandidateStatus.rejected;
      case _:
    }
    if (stages.any((s) => s.status == StageStatus.rejected)) {
      return CandidateStatus.awaitingDecision;
    }
    final c = current;
    if (c == null) return CandidateStatus.awaitingDecision;
    // Nomzod javobni topshirgan — navbat bizda, u kechikkan hisoblanmaydi.
    if (c.status == StageStatus.inReview) {
      return c.stage.type == StageType.decision
          ? CandidateStatus.awaitingDecision
          : CandidateStatus.inReview;
    }
    if (delayDays(now) > 0) return CandidateStatus.overdue;
    if (c.status == StageStatus.rework) return CandidateStatus.rework;
    return CandidateStatus.inProgress;
  }

  /// Oxirgi uch bosqich (demo, xulosa, qaror) — "yakuniy bosqichlarda".
  bool get inFinalStages {
    final o = currentOrder;
    return o != null && o > stages.length - 3;
  }

  CandidateOnboarding copyWith({
    TeacherSummary? candidate,
    List<StageProgress>? stages,
    String? mentorName,
    TeacherLevel? mentorLevel,
    DateTime? lastActivity,
    List<OnboardingDecision>? decisions,
  }) => CandidateOnboarding(
    candidate: candidate ?? this.candidate,
    programVersion: programVersion,
    startDate: startDate,
    durationDays: durationDays,
    stages: stages ?? this.stages,
    mentorName: mentorName ?? this.mentorName,
    mentorLevel: mentorLevel ?? this.mentorLevel,
    lastActivity: lastActivity ?? this.lastActivity,
    decisions: decisions ?? this.decisions,
  );

  @override
  List<Object?> get props => [
    candidate,
    programVersion,
    startDate,
    durationDays,
    stages,
    mentorName,
    mentorLevel,
    lastActivity,
    decisions,
  ];
}

// ------------------------------------------------------------ baholash

/// Baholash mezoni: "Dars tuzilishi — vazni 40%".
final class Criterion extends Equatable {
  const Criterion({required this.id, required this.name, required this.weight});

  final String id;
  final String name;

  /// Foizda; mezonlar yig'indisi 100.
  final int weight;

  static const maxScore = 5;

  @override
  List<Object?> get props => [id, name, weight];
}

/// Umumiy ball /100: Σ (baho / 5 × vazn), butun songa yaxlitlangan.
/// Barcha mezon baholanmagan bo'lsa — null.
int? weightedScore(List<Criterion> criteria, Map<String, int> scores) {
  if (criteria.any((c) => scores[c.id] == null)) return null;
  final sum = criteria.fold<double>(
    0,
    (acc, c) => acc + scores[c.id]! / Criterion.maxScore * c.weight,
  );
  return sum.round();
}

// ------------------------------------------------------------- videolar

final class VideoProgress extends Equatable {
  const VideoProgress({
    required this.title,
    required this.minutes,
    required this.watched,
    this.quizAttempt,
    this.watchedAt,
  });

  final String title;
  final int minutes;

  /// 0..1.
  final double watched;

  /// Nazorat savoliga nechanchi urinishda to'g'ri javob berdi; null — hali yo'q.
  final int? quizAttempt;
  final DateTime? watchedAt;

  bool get done => watched >= 0.9 && quizAttempt != null;

  @override
  List<Object?> get props => [title, minutes, watched, quizAttempt, watchedAt];
}

// ----------------------------------------------------------------- test

final class TestAttempt extends Equatable {
  const TestAttempt({
    required this.number,
    required this.at,
    required this.correct,
    required this.total,
    required this.minutes,
  });

  final int number;
  final DateTime at;
  final int correct;
  final int total;
  final int minutes;

  int get percent => (correct * 100 / total).round();

  @override
  List<Object?> get props => [number, at, correct, total, minutes];
}

final class TopicScore extends Equatable {
  const TopicScore({
    required this.name,
    required this.correct,
    required this.total,
  });

  final String name;
  final int correct;
  final int total;

  double get ratio => total == 0 ? 0 : correct / total;

  @override
  List<Object?> get props => [name, correct, total];
}

final class TestReport extends Equatable {
  const TestReport({
    required this.attempts,
    required this.topics,
    required this.passPercent,
    required this.maxAttempts,
    required this.gapHours,
  });

  /// Eskisidan yangisiga.
  final List<TestAttempt> attempts;

  /// Oxirgi urinish bo'yicha.
  final List<TopicScore> topics;
  final int passPercent;
  final int maxAttempts;
  final int gapHours;

  TestAttempt? get latest => attempts.lastOrNull;

  bool passedBy(TestAttempt a) => a.percent >= passPercent;

  bool get passed => attempts.any(passedBy);

  int get attemptsLeft => passed ? 0 : maxAttempts - attempts.length;

  /// Uch marta o'ta olmasa, metodist suhbat o'tkazadi.
  bool get needsInterview => !passed && attempts.length >= maxAttempts;

  /// Keyingi urinish qachondan mumkin (o'tgan yoki urinish tugagan bo'lsa — null).
  DateTime? get nextAttemptAt {
    final l = latest;
    if (l == null || passed || needsInterview) return null;
    return l.at.add(Duration(hours: gapHours));
  }

  @override
  List<Object?> get props => [
    attempts,
    topics,
    passPercent,
    maxAttempts,
    gapHours,
  ];
}

// ------------------------------------------------------- amaliy topshiriq

/// Dars rejasi bandi: "Amaliy mashg'ulot: 30 daqiqa".
final class PlanItem extends Equatable {
  const PlanItem(this.title, this.minutes, {this.practice = false});

  final String title;
  final int minutes;

  /// Amaliy qism — dasturdagi eng kam vaqt talabiga tekshiriladi.
  final bool practice;

  @override
  List<Object?> get props => [title, minutes, practice];
}

enum ReviewOutcome { approved, rework, rejected }

final class PracticalReview extends Equatable {
  const PracticalReview({
    required this.scores,
    required this.score,
    required this.outcome,
    required this.byName,
    required this.at,
    this.comment,
    this.newDeadline,
  });

  final Map<String, int> scores;
  final int score;
  final ReviewOutcome outcome;
  final String byName;
  final DateTime at;
  final String? comment;
  final DateTime? newDeadline;

  @override
  List<Object?> get props => [
    scores,
    score,
    outcome,
    byName,
    at,
    comment,
    newDeadline,
  ];
}

/// Topshiriq versiyasi: nomzod har qayta ishlashda yangisini yuboradi.
final class TaskVersion extends Equatable {
  const TaskVersion({
    required this.number,
    required this.submittedAt,
    required this.plan,
    required this.files,
    this.review,
  });

  final int number;
  final DateTime submittedAt;
  final List<PlanItem> plan;
  final List<TaskFile> files;
  final PracticalReview? review;

  int get practiceMinutes =>
      plan.where((p) => p.practice).fold(0, (a, p) => a + p.minutes);

  TaskVersion withReview(PracticalReview r) => TaskVersion(
    number: number,
    submittedAt: submittedAt,
    plan: plan,
    files: files,
    review: r,
  );

  @override
  List<Object?> get props => [number, submittedAt, plan, files, review];
}

final class PracticalTask extends Equatable {
  const PracticalTask({
    required this.title,
    required this.description,
    required this.criteria,
    required this.versions,
    this.minPracticeMinutes = 50,
  });

  final String title;
  final String description;
  final List<Criterion> criteria;

  /// Eskisidan yangisiga.
  final List<TaskVersion> versions;

  /// "Dasturda kamida 50 daqiqa talab qilinadi."
  final int minPracticeMinutes;

  TaskVersion? get latest => versions.lastOrNull;

  bool meetsPracticeRule(TaskVersion v) =>
      v.practiceMinutes >= minPracticeMinutes;

  /// Tekshiruv kutayotgan versiya (oxirgisi, hali baholanmagan).
  TaskVersion? get awaitingReview {
    final l = latest;
    return l != null && l.review == null ? l : null;
  }

  @override
  List<Object?> get props => [
    title,
    description,
    criteria,
    versions,
    minPracticeMinutes,
  ];
}

// ------------------------------------------------------------- demo dars

enum DemoRecommendation { approve, returnToStage, reject }

final class DemoLesson extends Equatable {
  const DemoLesson({
    required this.groupLabel,
    required this.heldAt,
    required this.minutes,
    required this.criteria,
    required this.passScore,
    this.scores = const {},
    this.conclusion,
    this.recommendation,
    this.evaluatedBy,
  });

  /// "PE-11, mehmon dars".
  final String groupLabel;
  final DateTime heldAt;
  final int minutes;
  final List<Criterion> criteria;
  final int passScore;
  final Map<String, int> scores;
  final String? conclusion;
  final DemoRecommendation? recommendation;

  /// Xulosa yuborilgan bo'lsa — metodist ismi.
  final String? evaluatedBy;

  int? get score => weightedScore(criteria, scores);

  bool get evaluated => evaluatedBy != null;

  @override
  List<Object?> get props => [
    groupLabel,
    heldAt,
    minutes,
    criteria,
    passScore,
    scores,
    conclusion,
    recommendation,
    evaluatedBy,
  ];
}
