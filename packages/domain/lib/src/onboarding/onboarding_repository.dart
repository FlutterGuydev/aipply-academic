import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../auth/user_role.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import 'candidate_onboarding.dart';
import 'onboarding_program.dart';

/// Kim nima qila oladi (Jarayon izohi: mas'ul — akademik rahbar, tekshiradi —
/// metodist).
extension OnboardingAccess on UserRole {
  bool get canViewOnboarding => isStaff;

  /// Dasturni tuzish va yangi versiyani chiqarish.
  bool get canEditProgram =>
      this == UserRole.academicLead || this == UserRole.manager;

  /// Amaliy topshiriq va demo darsni baholash.
  bool get canReviewOnboarding =>
      this == UserRole.methodist || this == UserRole.academicLead;

  /// Yakuniy qaror: tasdiq, qaytarish yoki rad etish.
  bool get canDecideOnboarding => this == UserRole.academicLead;

  bool get canChangeCandidateMentor =>
      this == UserRole.manager || this == UserRole.academicLead;
}

/// Demo dars bahosi va metodist xulosasi.
final class DemoEvaluation extends Equatable {
  const DemoEvaluation({
    required this.scores,
    required this.conclusion,
    required this.recommendation,
  });

  final Map<String, int> scores;
  final String conclusion;
  final DemoRecommendation? recommendation;

  @override
  List<Object?> get props => [scores, conclusion, recommendation];
}

abstract interface class OnboardingRepository {
  Future<Result<ProgramSet>> program();
  Future<Result<ProgramSet>> saveDraft(
    OnboardingProgram draft, {
    required AppUser by,
  });

  /// Qoralama chiqariladi; boshlagan nomzodlar eski versiyada qoladi.
  Future<Result<ProgramSet>> publishDraft({required AppUser by});

  /// Onbordingdagi nomzodlar (yakuniy qaror chiqmaganlar).
  Future<Result<List<CandidateOnboarding>>> candidates();
  Future<Result<CandidateOnboarding>> candidate(String id);

  /// Oxirgi yakunlangan onbordinglar davomiyligi, kunda; yangisi birinchi.
  Future<Result<List<int>>> recentDurations();

  Future<Result<CandidateOnboarding>> changeMentor(
    String id,
    String mentorId, {
    required AppUser by,
  });

  /// Qaror qo'llanadi: tasdiqda ustoz Faol + Assistent bo'ladi, rad
  /// etishda arxivga o'tadi. Audit va faoliyat tarixiga yoziladi.
  Future<Result<CandidateOnboarding>> decide(
    String id,
    OnboardingDecision decision, {
    required AppUser by,
  });
}

/// Bosqich natijalari va ularni tekshirish (ISP: ro'yxatdan alohida).
abstract interface class OnboardingReviewRepository {
  Future<Result<List<VideoProgress>>> videos(String id);
  Future<Result<TestReport>> test(String id);

  /// Topshiriq hali yuborilmagan bo'lsa — [NotFoundFailure].
  Future<Result<PracticalTask>> practical(String id);

  /// Demo dars hali o'tmagan bo'lsa — [NotFoundFailure].
  Future<Result<DemoLesson>> demoLesson(String id);

  /// Oxirgi versiyaga baho qo'yiladi va bosqich holati o'zgaradi.
  Future<Result<PracticalTask>> reviewPractical(
    String id,
    PracticalReview review, {
    required AppUser by,
  });

  /// Demo va "Metodist xulosasi" bosqichlari tasdiqlanadi, yakuniy qaror
  /// rahbarga o'tadi.
  Future<Result<DemoLesson>> submitDemoEvaluation(
    String id,
    DemoEvaluation evaluation, {
    required AppUser by,
  });

  Future<Result<DemoLesson>> rescheduleDemo(
    String id,
    DateTime at, {
    required AppUser by,
  });
}

// ---------------------------------------------------------------- use case

/// Nomzodlar ro'yxati sahifasi (Qator 3, 1-ekran).
final class OnboardingOverview extends Equatable {
  const OnboardingOverview({
    required this.program,
    required this.candidates,
    required this.recentDurations,
  });

  final OnboardingProgram program;
  final List<CandidateOnboarding> candidates;

  /// Oxirgi yakunlangan nomzodlar davomiyligi (kunda).
  final List<int> recentDurations;

  int get inFinalStages => candidates.where((c) => c.inFinalStages).length;

  /// Metodist tekshiruvini kutayotganlar.
  List<CandidateOnboarding> get awaitingReview => [
    for (final c in candidates)
      if (c.current
          case StageProgress(
            status: StageStatus.inReview,
            stage: ProgramStage(type: final t),
          )
          when t.reviewedByMethodist)
        c,
  ];

  /// Rahbar qarorini kutayotganlar.
  List<CandidateOnboarding> awaitingDecisionAt(DateTime now) => [
    for (final c in candidates)
      if (c.statusAt(now) == CandidateStatus.awaitingDecision) c,
  ];

  int? get averageDays => recentDurations.isEmpty
      ? null
      : (recentDurations.reduce((a, b) => a + b) / recentDurations.length)
            .round();

  @override
  List<Object?> get props => [program, candidates, recentDurations];
}

final class GetOnboardingOverview {
  const GetOnboardingOverview(this._repo);
  final OnboardingRepository _repo;

  static const recentCount = 5;

  Future<Result<OnboardingOverview>> call() async {
    final (p, c, d) = await (
      _repo.program(),
      _repo.candidates(),
      _repo.recentDurations(),
    ).wait;
    final failure = p.failureOrNull ?? c.failureOrNull ?? d.failureOrNull;
    if (failure != null) return Result.err(failure);
    return Result.ok(
      OnboardingOverview(
        program: p.valueOrNull!.published,
        candidates: c.valueOrNull!,
        recentDurations: d.valueOrNull!.take(recentCount).toList(),
      ),
    );
  }
}

final class GetOnboardingProgram {
  const GetOnboardingProgram(this._repo);
  final OnboardingRepository _repo;

  Future<Result<ProgramSet>> call() => _repo.program();
}

/// Dastur qoralamasini saqlash (Qator 3, 2-ekran).
final class SaveProgramDraft {
  const SaveProgramDraft(this._repo);
  final OnboardingRepository _repo;

  static const durationField = 'programDuration';
  static const extensionField = 'programExtension';
  static const passField = 'programTestPass';
  static const attemptsField = 'programAttempts';

  /// Bosqich kunlari tartibsiz yoki davomiylikdan oshgan.
  static const stagesField = 'programStages';

  Map<String, ValidationReason> validate(OnboardingProgram p) {
    final s = p.settings;
    bool out(int v, ({int min, int max}) r) => v < r.min || v > r.max;
    final errors = <String, ValidationReason>{
      if (out(s.durationDays, ProgramSettings.durationRange))
        durationField: ValidationReason.invalidFormat,
      if (out(s.extensionDays, ProgramSettings.extensionRange))
        extensionField: ValidationReason.invalidFormat,
      if (out(s.testPassPercent, ProgramSettings.passPercentRange))
        passField: ValidationReason.invalidFormat,
      if (out(s.testAttempts, ProgramSettings.attemptsRange))
        attemptsField: ValidationReason.invalidFormat,
    };
    if (p.stages.isEmpty) {
      errors[stagesField] = ValidationReason.empty;
      return errors;
    }
    var prev = 0;
    for (final st in p.stages) {
      if (st.title.trim().isEmpty ||
          st.day < prev ||
          st.day < 1 ||
          st.day > s.durationDays) {
        errors[stagesField] = ValidationReason.invalidFormat;
        break;
      }
      prev = st.day;
    }
    // Yakuniy qaror doim oxirgi bosqich.
    if (p.stages.last.type != StageType.decision) {
      errors[stagesField] = ValidationReason.invalidFormat;
    }
    return errors;
  }

  Future<Result<ProgramSet>> call(
    ProgramSet current,
    OnboardingProgram draft, {
    required AppUser by,
  }) async {
    if (!by.role.canEditProgram) {
      return const Result.err(PermissionDeniedFailure());
    }
    // Istisnosiz bosqichlarni olib tashlab bo'lmaydi.
    final ids = {for (final s in draft.stages) s.id};
    final strictRemoved = current.published.stages.any(
      (s) => s.kind == StageKind.strict && !ids.contains(s.id),
    );
    if (strictRemoved) {
      return const Result.err(BusinessRuleFailure(BusinessRule.strictStage));
    }
    final errors = validate(draft);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.saveDraft(
      draft.copyWith(
        version: current.published.version.next,
        published: false,
        stages: [
          for (final s in draft.stages) s.copyWith(title: s.title.trim()),
        ],
      ),
      by: by,
    );
  }
}

final class PublishProgram {
  const PublishProgram(this._repo);
  final OnboardingRepository _repo;

  Future<Result<ProgramSet>> call(ProgramSet current, {required AppUser by}) {
    if (!by.role.canEditProgram) {
      return Future.value(const Result.err(PermissionDeniedFailure()));
    }
    if (current.draft == null) {
      return Future.value(
        const Result.err(BusinessRuleFailure(BusinessRule.nothingToPublish)),
      );
    }
    return _repo.publishDraft(by: by);
  }
}

final class GetCandidateOnboarding {
  const GetCandidateOnboarding(this._repo);
  final OnboardingRepository _repo;

  Future<Result<CandidateOnboarding>> call(String id) => _repo.candidate(id);
}

final class GetOnboardingVideos {
  const GetOnboardingVideos(this._repo);
  final OnboardingReviewRepository _repo;

  Future<Result<List<VideoProgress>>> call(String id) => _repo.videos(id);
}

final class GetOnboardingTest {
  const GetOnboardingTest(this._repo);
  final OnboardingReviewRepository _repo;

  /// Urinishlar tartib bo'yicha.
  Future<Result<TestReport>> call(String id) async =>
      (await _repo.test(id)).map(
        (t) => TestReport(
          attempts: [...t.attempts]
            ..sort((a, b) => a.number.compareTo(b.number)),
          topics: t.topics,
          passPercent: t.passPercent,
          maxAttempts: t.maxAttempts,
          gapHours: t.gapHours,
        ),
      );
}

final class GetPracticalTask {
  const GetPracticalTask(this._repo);
  final OnboardingReviewRepository _repo;

  Future<Result<PracticalTask>> call(String id) => _repo.practical(id);
}

final class GetDemoLesson {
  const GetDemoLesson(this._repo);
  final OnboardingReviewRepository _repo;

  Future<Result<DemoLesson>> call(String id) => _repo.demoLesson(id);
}

/// Izoh qoidasi: "Izohsiz qaytarish mumkin emas", kamida 20 belgi.
const reviewCommentMinLength = 20;

ValidationReason? _commentError(String? text, {int min = 1}) {
  final t = text?.trim() ?? '';
  if (t.isEmpty) return ValidationReason.empty;
  if (t.length < min) return ValidationReason.tooShort;
  return null;
}

/// Bosqich hozir tekshiruvda ekanini tekshiradi.
Failure? _expectInReview(CandidateOnboarding c, StageType type) {
  final s = c.stages.where((s) => s.stage.type == type).firstOrNull;
  if (s == null) return const NotFoundFailure();
  if (s.status != StageStatus.inReview) {
    return InvalidTransitionFailure(s.status, StageStatus.approved);
  }
  return null;
}

/// Amaliy topshiriqni tekshirish (Qator 3, 6–8-ekran).
final class ReviewPracticalTask {
  const ReviewPracticalTask(this._onboarding, this._review, this._clock);

  final OnboardingRepository _onboarding;
  final OnboardingReviewRepository _review;
  final Clock _clock;

  static const scoresField = 'scores';
  static const commentField = 'comment';
  static const deadlineField = 'deadline';

  Map<String, ValidationReason> validate(
    PracticalTask task, {
    required Map<String, int> scores,
    required ReviewOutcome outcome,
    String? comment,
    DateTime? newDeadline,
  }) => {
    if (weightedScore(task.criteria, scores) == null)
      scoresField: ValidationReason.empty,
    if (outcome != ReviewOutcome.approved)
      commentField: ?_commentError(comment, min: reviewCommentMinLength),
    if (outcome == ReviewOutcome.rework && newDeadline == null)
      deadlineField: ValidationReason.empty
    else if (outcome == ReviewOutcome.rework &&
        !newDeadline!.isAfter(_clock.now()))
      deadlineField: ValidationReason.inPast,
  };

  Future<Result<PracticalTask>> call(
    String candidateId, {
    required Map<String, int> scores,
    required ReviewOutcome outcome,
    String? comment,
    DateTime? newDeadline,
    required AppUser by,
  }) async {
    if (!by.role.canReviewOnboarding) {
      return const Result.err(PermissionDeniedFailure());
    }
    final c = await _onboarding.candidate(candidateId);
    if (c.failureOrNull case final f?) return Result.err(f);
    if (_expectInReview(c.valueOrNull!, StageType.practical) case final f?) {
      return Result.err(f);
    }
    final t = await _review.practical(candidateId);
    if (t.failureOrNull case final f?) return Result.err(f);
    final task = t.valueOrNull!;
    final errors = validate(
      task,
      scores: scores,
      outcome: outcome,
      comment: comment,
      newDeadline: newDeadline,
    );
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _review.reviewPractical(
      candidateId,
      PracticalReview(
        scores: Map.unmodifiable(scores),
        score: weightedScore(task.criteria, scores)!,
        outcome: outcome,
        byName: by.fullName,
        at: _clock.now(),
        comment: outcome == ReviewOutcome.approved ? null : comment!.trim(),
        newDeadline: outcome == ReviewOutcome.rework ? newDeadline : null,
      ),
      by: by,
    );
  }
}

/// Demo darsni baholash va metodist xulosasi (Qator 3, 9-ekran).
final class SubmitDemoEvaluation {
  const SubmitDemoEvaluation(this._onboarding, this._review);

  final OnboardingRepository _onboarding;
  final OnboardingReviewRepository _review;

  static const scoresField = ReviewPracticalTask.scoresField;
  static const conclusionField = 'conclusion';
  static const recommendationField = 'recommendation';

  Map<String, ValidationReason> validate(DemoLesson demo, DemoEvaluation e) => {
    if (weightedScore(demo.criteria, e.scores) == null)
      scoresField: ValidationReason.empty,
    conclusionField: ?_commentError(e.conclusion, min: reviewCommentMinLength),
    if (e.recommendation == null) recommendationField: ValidationReason.empty,
  };

  Future<Result<DemoLesson>> call(
    String candidateId,
    DemoEvaluation e, {
    required AppUser by,
  }) async {
    if (!by.role.canReviewOnboarding) {
      return const Result.err(PermissionDeniedFailure());
    }
    final c = await _onboarding.candidate(candidateId);
    if (c.failureOrNull case final f?) return Result.err(f);
    if (_expectInReview(c.valueOrNull!, StageType.demoLesson) case final f?) {
      return Result.err(f);
    }
    final d = await _review.demoLesson(candidateId);
    if (d.failureOrNull case final f?) return Result.err(f);
    final demo = d.valueOrNull!;
    final errors = validate(demo, e);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    // Chegaradan past ball bilan tasdiqlashni tavsiya qilib bo'lmaydi.
    if (e.recommendation == DemoRecommendation.approve &&
        weightedScore(demo.criteria, e.scores)! < demo.passScore) {
      return const Result.err(BusinessRuleFailure(BusinessRule.belowPassScore));
    }
    return _review.submitDemoEvaluation(
      candidateId,
      DemoEvaluation(
        scores: Map.unmodifiable(e.scores),
        conclusion: e.conclusion.trim(),
        recommendation: e.recommendation,
      ),
      by: by,
    );
  }
}

/// "Qayta demo belgilash": yangi sana kelajakda bo'lishi kerak.
final class RescheduleDemo {
  const RescheduleDemo(this._onboarding, this._review, this._clock);

  final OnboardingRepository _onboarding;
  final OnboardingReviewRepository _review;
  final Clock _clock;

  static const dateField = 'demoDate';

  Future<Result<DemoLesson>> call(
    String candidateId,
    DateTime? at, {
    required AppUser by,
  }) async {
    if (!by.role.canReviewOnboarding) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (at == null) {
      return const Result.err(
        ValidationFailure(dateField, ValidationReason.empty),
      );
    }
    if (!at.isAfter(_clock.now())) {
      return const Result.err(
        ValidationFailure(dateField, ValidationReason.inPast),
      );
    }
    final c = await _onboarding.candidate(candidateId);
    if (c.failureOrNull case final f?) return Result.err(f);
    if (_expectInReview(c.valueOrNull!, StageType.demoLesson) case final f?) {
      return Result.err(f);
    }
    return _review.rescheduleDemo(candidateId, at, by: by);
  }
}

/// Yakuniy qaror uchun dalillar (Qator 3, 10-ekran).
final class DecisionEvidence extends Equatable {
  const DecisionEvidence({
    required this.approvedStages,
    required this.totalStages,
    this.test,
    this.practical,
    this.demo,
  });

  /// Yakuniy qarordan oldingi bosqichlar ichida tasdiqlanganlari.
  final int approvedStages;
  final int totalStages;
  final TestReport? test;
  final PracticalTask? practical;
  final DemoLesson? demo;

  bool get readyForApproval => approvedStages == totalStages;

  /// Tasdiqlangan oxirgi topshiriq versiyasi.
  TaskVersion? get approvedTask => practical?.versions
      .where((v) => v.review?.outcome == ReviewOutcome.approved)
      .lastOrNull;

  @override
  List<Object?> get props => [
    approvedStages,
    totalStages,
    test,
    practical,
    demo,
  ];
}

final class GetDecisionEvidence {
  const GetDecisionEvidence(this._review);
  final OnboardingReviewRepository _review;

  Future<Result<DecisionEvidence>> call(CandidateOnboarding c) async {
    final (t, p, d) = await (
      _review.test(c.id),
      _review.practical(c.id),
      _review.demoLesson(c.id),
    ).wait;
    // Hali yetib kelinmagan bosqich — xato emas, shunchaki dalil yo'q.
    for (final r in [t, p, d]) {
      final f = r.failureOrNull;
      if (f != null && f is! NotFoundFailure) return Result.err(f);
    }
    final before = c.stages.where((s) => s.stage.type != StageType.decision);
    return Result.ok(
      DecisionEvidence(
        approvedStages: before
            .where((s) => s.status == StageStatus.approved)
            .length,
        totalStages: before.length,
        test: t.valueOrNull,
        practical: p.valueOrNull,
        demo: d.valueOrNull,
      ),
    );
  }
}

/// Rahbarning yakuniy qarori (Qator 3, 10–13-ekran).
final class DecideOnboarding {
  const DecideOnboarding(this._repo, this._clock);

  final OnboardingRepository _repo;
  final Clock _clock;

  static const positionField = 'position';
  static const mentorField = 'mentor';
  static const commentField = 'decisionComment';
  static const reasonField = 'rejectReason';
  static const stageField = 'returnStage';

  Map<String, ValidationReason> validate(
    OnboardingDecisionKind kind, {
    FirstPosition? position,
    String? mentorId,
    String? comment,
    int? stageOrder,
  }) => switch (kind) {
    OnboardingDecisionKind.approve => {
      if (position == null) positionField: ValidationReason.empty,
      if (mentorId == null) mentorField: ValidationReason.empty,
      commentField: ?_commentError(comment),
    },
    OnboardingDecisionKind.returnToStage => {
      if (stageOrder == null) stageField: ValidationReason.empty,
      commentField: ?_commentError(comment, min: reviewCommentMinLength),
    },
    OnboardingDecisionKind.reject => {
      reasonField: ?_commentError(comment, min: reviewCommentMinLength),
    },
  };

  Future<Result<CandidateOnboarding>> call(
    CandidateOnboarding c,
    OnboardingDecisionKind kind, {
    FirstPosition? position,
    String? mentorId,
    String? mentorName,
    String? comment,
    int? stageOrder,
    bool retryAllowed = false,
    required AppUser by,
  }) async {
    if (!by.role.canDecideOnboarding) {
      return const Result.err(PermissionDeniedFailure());
    }
    final now = _clock.now();
    if (c.statusAt(now) != CandidateStatus.awaitingDecision) {
      return Result.err(
        InvalidTransitionFailure(c.statusAt(now), CandidateStatus.approved),
      );
    }
    final errors = validate(
      kind,
      position: position,
      mentorId: mentorId,
      comment: comment,
      stageOrder: stageOrder,
    );
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));

    final before = c.stages.where((s) => s.stage.type != StageType.decision);
    if (kind == OnboardingDecisionKind.approve &&
        before.any((s) => s.status != StageStatus.approved)) {
      return const Result.err(
        BusinessRuleFailure(BusinessRule.stagesIncomplete),
      );
    }
    if (kind == OnboardingDecisionKind.returnToStage &&
        (stageOrder! < 1 || stageOrder > before.length)) {
      return const Result.err(
        ValidationFailure(stageField, ValidationReason.invalidFormat),
      );
    }
    return _repo.decide(
      c.id,
      OnboardingDecision(
        kind: kind,
        byName: by.fullName,
        at: now,
        comment: comment!.trim(),
        position: kind == OnboardingDecisionKind.approve ? position : null,
        mentorId: kind == OnboardingDecisionKind.approve ? mentorId : null,
        mentorName: kind == OnboardingDecisionKind.approve ? mentorName : null,
        stageOrder: kind == OnboardingDecisionKind.returnToStage
            ? stageOrder
            : null,
        retryAllowed: kind == OnboardingDecisionKind.reject && retryAllowed,
      ),
      by: by,
    );
  }
}

final class ChangeCandidateMentor {
  const ChangeCandidateMentor(this._repo);
  final OnboardingRepository _repo;

  Future<Result<CandidateOnboarding>> call(
    CandidateOnboarding c,
    String mentorId, {
    required AppUser by,
  }) async {
    if (!by.role.canChangeCandidateMentor) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (c.finalDecision != null) {
      return Result.err(
        InvalidTransitionFailure(CandidateStatus.approved, mentorId),
      );
    }
    if (mentorId == c.candidate.mentorId) return Result.ok(c);
    return _repo.changeMentor(c.id, mentorId, by: by);
  }
}
