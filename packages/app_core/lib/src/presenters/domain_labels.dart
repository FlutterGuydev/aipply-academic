import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import 'modules/academic_labels.dart';
import 'modules/comms_labels.dart';
import 'modules/career_labels.dart';
import 'modules/content_labels.dart';
import 'modules/engagement_labels.dart';
import 'modules/exams_labels.dart';
import 'modules/growth_labels.dart';
import 'modules/lesson_labels.dart';
import 'modules/quality_labels.dart';
import 'uz_format.dart';

/// Domain qiymatlari → o'zbekcha matn va dizayn toni.
/// Holat nomlari ikkala mahsulotda bir xil bo'lishi uchun yagona joyda.

extension LessonStatusUi on LessonStatus {
  String get label => switch (this) {
    LessonStatus.planned => 'Rejalashtirilgan',
    LessonStatus.preparing => 'Tayyorlanmoqda',
    LessonStatus.inProgress => 'Dars ketmoqda',
    LessonStatus.awaitingReport => 'Hisobot kutilmoqda',
    LessonStatus.finished => 'Tugadi',
    LessonStatus.substituteNeeded => "O'rinbosar kerak",
    LessonStatus.cancelled => 'Bekor qilingan',
  };

  AmsTone get tone => switch (this) {
    LessonStatus.planned => AmsTone.brand,
    LessonStatus.preparing => AmsTone.warning,
    LessonStatus.inProgress => AmsTone.accent,
    LessonStatus.awaitingReport => AmsTone.warning,
    LessonStatus.finished => AmsTone.success,
    LessonStatus.substituteNeeded => AmsTone.danger,
    LessonStatus.cancelled => AmsTone.neutral,
  };
}

extension TaskStatusUi on TaskStatus {
  String get label => switch (this) {
    TaskStatus.newTask => 'Yangi',
    TaskStatus.inProgress => 'Bajarilmoqda',
    TaskStatus.inReview => 'Tekshiruvda',
    TaskStatus.rework => 'Qayta ishlash',
    TaskStatus.approved => 'Tasdiqlangan',
    TaskStatus.overdue => "Muddati o'tgan",
  };

  AmsTone get tone => switch (this) {
    TaskStatus.newTask => AmsTone.info,
    TaskStatus.inProgress => AmsTone.brand,
    TaskStatus.inReview => AmsTone.accent,
    TaskStatus.rework => AmsTone.warning,
    TaskStatus.approved => AmsTone.success,
    TaskStatus.overdue => AmsTone.danger,
  };
}

extension TaskEventKindUi on TaskEventKind {
  String get label => switch (this) {
    TaskEventKind.assigned => 'Vazifa berildi',
    TaskEventKind.started => 'Bajarish boshlandi',
    TaskEventKind.submitted => 'Tekshiruvga yuborildi',
    TaskEventKind.returned => 'Qayta ishlashga qaytarildi',
    TaskEventKind.approved => 'Tasdiqlandi',
  };

  IconData get icon => switch (this) {
    TaskEventKind.assigned => LucideIcons.clipboardList,
    TaskEventKind.started => LucideIcons.play,
    TaskEventKind.submitted => LucideIcons.send,
    TaskEventKind.returned => LucideIcons.undo2,
    TaskEventKind.approved => LucideIcons.circleCheck,
  };

  AmsTone get tone => switch (this) {
    TaskEventKind.assigned => AmsTone.neutral,
    TaskEventKind.started => AmsTone.brand,
    TaskEventKind.submitted => AmsTone.accent,
    TaskEventKind.returned => AmsTone.warning,
    TaskEventKind.approved => AmsTone.success,
  };
}

extension TaskPriorityUi on TaskPriority {
  String get label => switch (this) {
    TaskPriority.high => 'Yuqori',
    TaskPriority.medium => "O'rta",
    TaskPriority.low => 'Past',
  };
}

extension TeacherLevelUi on TeacherLevel {
  String get label => title;
}

extension UserRoleUi on UserRole {
  String get label => switch (this) {
    UserRole.teacher => 'Ustoz',
    UserRole.mentor => 'Mentor',
    UserRole.manager => "O'quv ishlari menejeri",
    UserRole.academicLead => 'Akademik rahbar',
    UserRole.methodist => 'Metodist',
    UserRole.administrator => 'Administrator',
  };
}

extension AppUserUi on AppUser {
  /// "O'qituvchi" yoki "O'quv ishlari menejeri".
  String get positionLabel => level?.label ?? role.label;
}

extension LevelProgressUi on LevelProgress {
  /// "Master arizasi ko'rilmoqda".
  String get statusLine => switch (application) {
    LevelApplicationStatus.underReview when next != null =>
      "${next!.label} arizasi ko'rilmoqda",
    LevelApplicationStatus.rejected => "Ariza rad etildi, sababini ko'ring",
    LevelApplicationStatus.approved => 'Yangi daraja tasdiqlandi',
    _ when next != null => 'Keyingi daraja: ${next!.label}',
    _ => 'Eng yuqori daraja',
  };
}

extension WorkloadUi on Workload {
  AmsTone get tone => switch (level) {
    WorkloadLevel.normal => AmsTone.brand,
    WorkloadLevel.high => AmsTone.warning,
    WorkloadLevel.over => AmsTone.danger,
  };

  String get levelLabel => switch (level) {
    WorkloadLevel.normal => "Me'yorda",
    WorkloadLevel.high => 'Yuqori',
    WorkloadLevel.over => 'Ortiqcha',
  };
}

extension NotificationKindUi on NotificationKind {
  IconData get icon => switch (this) {
    NotificationKind.preparation => LucideIcons.presentation,
    NotificationKind.evaluation => LucideIcons.badgeCheck,
    NotificationKind.task => LucideIcons.listChecks,
    NotificationKind.application => LucideIcons.award,
    NotificationKind.schedule => LucideIcons.calendarDays,
    NotificationKind.announcement => LucideIcons.megaphone,
  };
}

extension DeadlineKindUi on DeadlineKind {
  IconData get icon => switch (this) {
    DeadlineKind.preparation => LucideIcons.presentation,
    DeadlineKind.report => LucideIcons.fileText,
    DeadlineKind.development => LucideIcons.trendingUp,
    DeadlineKind.task => LucideIcons.listChecks,
  };
}

extension TeacherStatusUi on TeacherStatus {
  String get label => switch (this) {
    TeacherStatus.onboarding => 'Moslashuvda',
    TeacherStatus.active => 'Faol',
    TeacherStatus.inactive => 'Vaqtincha faol emas',
    TeacherStatus.archived => 'Arxivda',
  };

  AmsTone get tone => switch (this) {
    TeacherStatus.onboarding => AmsTone.info,
    TeacherStatus.active => AmsTone.success,
    TeacherStatus.inactive => AmsTone.neutral,
    TeacherStatus.archived => AmsTone.neutral,
  };
}

extension GroupRiskUi on GroupRisk {
  String get label => switch (this) {
    GroupRisk.low => 'Past',
    GroupRisk.medium => "O'rta",
    GroupRisk.high => 'Yuqori',
  };

  AmsTone get tone => switch (this) {
    GroupRisk.low => AmsTone.success,
    GroupRisk.medium => AmsTone.warning,
    GroupRisk.high => AmsTone.danger,
  };
}

extension WorkloadPartUi on WorkloadPart {
  String get label => switch (this) {
    WorkloadPart.teaching => 'Dars berish',
    WorkloadPart.preparation => 'Tayyorgarlik',
    WorkloadPart.reviewing => 'Hisobot va tekshirish',
    WorkloadPart.meetings => 'Uchrashuv va trening',
  };
}

extension KpiComponentUi on KpiComponent {
  /// Jadval sarlavhasi uchun qisqa nom.
  String get shortLabel => switch (this) {
    KpiComponent.lessonQuality => 'Sifat',
    KpiComponent.studentResults => 'Natija',
    KpiComponent.reportsAndDiscipline => 'Intizom',
    KpiComponent.tasks => 'Vazifa',
    KpiComponent.development => "O'sish",
  };

  String get label => switch (this) {
    KpiComponent.lessonQuality => 'Dars sifati',
    KpiComponent.studentResults => "O'quvchi natijasi",
    KpiComponent.reportsAndDiscipline => 'Hisobot va intizom',
    KpiComponent.tasks => 'Vazifalar',
    KpiComponent.development => 'Rivojlanish',
  };
}

extension EvaluationStatusUi on EvaluationStatus {
  String get label => switch (this) {
    EvaluationStatus.newResult => 'Yangi natija',
    EvaluationStatus.appealed => "E'tiroz bildirilgan",
    EvaluationStatus.finalized => 'Yakunlangan',
  };

  AmsTone get tone => switch (this) {
    EvaluationStatus.newResult => AmsTone.info,
    EvaluationStatus.appealed => AmsTone.warning,
    EvaluationStatus.finalized => AmsTone.success,
  };
}

extension GoalStatusUi on GoalStatus {
  String get label => switch (this) {
    GoalStatus.notStarted => 'Boshlanmagan',
    GoalStatus.inProgress => 'Bajarilmoqda',
    GoalStatus.approved => 'Tasdiqlangan',
  };

  AmsTone get tone => switch (this) {
    GoalStatus.notStarted => AmsTone.neutral,
    GoalStatus.inProgress => AmsTone.info,
    GoalStatus.approved => AmsTone.success,
  };
}

extension LevelStepStateUi on LevelStepState {
  String get label => switch (this) {
    LevelStepState.completed => 'Tugallangan',
    LevelStepState.current => 'Hozirgi daraja',
    LevelStepState.next => 'Keyingi daraja',
    LevelStepState.locked => 'Qulflangan',
  };

  AmsTone get tone => switch (this) {
    LevelStepState.completed => AmsTone.success,
    LevelStepState.current => AmsTone.brand,
    LevelStepState.next => AmsTone.warning,
    LevelStepState.locked => AmsTone.neutral,
  };

  IconData get icon => switch (this) {
    LevelStepState.completed => LucideIcons.circleCheck,
    LevelStepState.current => LucideIcons.award,
    LevelStepState.next => LucideIcons.trendingUp,
    LevelStepState.locked => LucideIcons.lock,
  };
}

extension LevelApplicationStatusUi on LevelApplicationStatus {
  String get label => switch (this) {
    LevelApplicationStatus.none => "Ariza yo'q",
    LevelApplicationStatus.underReview => "Ko'rilmoqda",
    LevelApplicationStatus.approved => 'Tasdiqlangan',
    LevelApplicationStatus.rejected => 'Rad etilgan',
  };

  AmsTone get tone => switch (this) {
    LevelApplicationStatus.none => AmsTone.neutral,
    LevelApplicationStatus.underReview => AmsTone.warning,
    LevelApplicationStatus.approved => AmsTone.success,
    LevelApplicationStatus.rejected => AmsTone.danger,
  };
}

extension StageStatusUi on StageStatus {
  String get label => switch (this) {
    StageStatus.locked => 'Yopiq',
    StageStatus.open => 'Ochiq',
    StageStatus.inReview => 'Tekshiruvda',
    StageStatus.rework => 'Qayta ishlash',
    StageStatus.approved => 'Tasdiqlangan',
    StageStatus.rejected => 'Rad etilgan',
  };

  AmsTone get tone => switch (this) {
    StageStatus.locked => AmsTone.neutral,
    StageStatus.open => AmsTone.brand,
    StageStatus.inReview => AmsTone.accent,
    StageStatus.rework => AmsTone.warning,
    StageStatus.approved => AmsTone.success,
    StageStatus.rejected => AmsTone.danger,
  };

  IconData get icon => switch (this) {
    StageStatus.locked => LucideIcons.lock,
    StageStatus.open => LucideIcons.clock,
    StageStatus.inReview => LucideIcons.hourglass,
    StageStatus.rework => LucideIcons.rotateCcw,
    StageStatus.approved => LucideIcons.circleCheck,
    StageStatus.rejected => LucideIcons.circleX,
  };
}

extension CandidateStatusUi on CandidateStatus {
  String get label => switch (this) {
    CandidateStatus.inProgress => 'Jarayonda',
    CandidateStatus.inReview => 'Tekshiruvda',
    CandidateStatus.rework => 'Qayta ishlashda',
    CandidateStatus.overdue => "Muddati o'tgan",
    CandidateStatus.awaitingDecision => 'Qaror kutilmoqda',
    CandidateStatus.approved => 'Tasdiqlangan',
    CandidateStatus.rejected => 'Rad etilgan',
  };

  AmsTone get tone => switch (this) {
    CandidateStatus.inProgress => AmsTone.info,
    CandidateStatus.inReview => AmsTone.accent,
    CandidateStatus.rework => AmsTone.warning,
    CandidateStatus.overdue => AmsTone.danger,
    CandidateStatus.awaitingDecision => AmsTone.warning,
    CandidateStatus.approved => AmsTone.success,
    CandidateStatus.rejected => AmsTone.neutral,
  };
}

extension StageKindUi on StageKind {
  String get label => switch (this) {
    StageKind.mandatory => 'Majburiy',
    StageKind.strict => 'Istisnosiz',
  };

  AmsTone get tone => switch (this) {
    StageKind.mandatory => AmsTone.neutral,
    StageKind.strict => AmsTone.danger,
  };
}

extension FirstPositionUi on FirstPosition {
  String get label => switch (this) {
    FirstPosition.juniorMentorAssistant => 'Assistent, guruhsiz (yordamchi)',
    FirstPosition.juniorMentor => 'Assistent, guruh bilan (3 tagacha)',
  };
}

extension DemoRecommendationUi on DemoRecommendation {
  String get label => switch (this) {
    DemoRecommendation.approve => 'Tasdiqlash',
    DemoRecommendation.returnToStage => 'Bosqichga qaytarish',
    DemoRecommendation.reject => 'Rad etish',
  };
}

extension ReviewOutcomeUi on ReviewOutcome {
  String get label => switch (this) {
    ReviewOutcome.approved => 'Tasdiqlangan',
    ReviewOutcome.rework => 'Qayta ishlashga yuborilgan',
    ReviewOutcome.rejected => 'Rad etilgan',
  };

  AmsTone get tone => switch (this) {
    ReviewOutcome.approved => AmsTone.success,
    ReviewOutcome.rework => AmsTone.warning,
    ReviewOutcome.rejected => AmsTone.danger,
  };
}

/// Forma maydoni xatosi: "Raqam to'liq emas. 9 ta raqam kiriting".
String fieldErrorText(String field, ValidationReason reason) => switch ((
  field,
  reason,
)) {
  (PhoneNumber.fieldName, ValidationReason.empty) =>
    'Telefon raqamini kiriting.',
  (PhoneNumber.fieldName, ValidationReason.tooShort) =>
    "Raqam to'liq emas. 9 ta raqam kiriting.",
  (PhoneNumber.fieldName, _) => "Raqam +998 XX XXX XX XX ko'rinishida bo'lsin.",
  (VerifyLoginCode.codeField, ValidationReason.empty) =>
    'Telegram\'dan kelgan kodni kiriting.',
  (VerifyLoginCode.codeField, _) => "Kod 6 ta raqamdan iborat.",
  (AddCandidate.firstNameField, _) => 'Ismni kiriting.',
  (AddCandidate.lastNameField, _) => 'Familiyani kiriting.',
  (AddCandidate.branchField, _) => 'Filialni tanlang.',
  (AddCandidate.directionField, _) ||
  (UpdateTeacherProfile.directionsField, _) => "Yo'nalishni tanlang.",
  (AddCandidate.startDateField, ValidationReason.inPast) =>
    "Sana o'tib ketgan. Bugun yoki keyingi kunni tanlang.",
  (AddCandidate.startDateField, _) => 'Boshlanish sanasini tanlang.',
  (ReviewPracticalTask.scoresField, _) => 'Barcha mezonlarni baholang.',
  (ReviewPracticalTask.commentField, ValidationReason.empty) ||
  (DecideOnboarding.commentField, ValidationReason.empty) => 'Izoh yozing.',
  (ReviewPracticalTask.commentField, _) ||
  (DecideOnboarding.commentField, _) ||
  (SubmitDemoEvaluation.conclusionField, ValidationReason.tooShort) ||
  (
    DecideOnboarding.reasonField,
    ValidationReason.tooShort,
  ) => 'Kamida $reviewCommentMinLength belgi yozing.',
  (SubmitDemoEvaluation.conclusionField, _) => 'Xulosa yozing.',
  (DecideOnboarding.reasonField, _) => 'Sababni yozing.',
  (SubmitDemoEvaluation.recommendationField, _) => 'Tavsiyani tanlang.',
  (ReviewPracticalTask.deadlineField, ValidationReason.inPast) ||
  (
    RescheduleDemo.dateField,
    ValidationReason.inPast,
  ) => 'Vaqt kelajakda bo\'lishi kerak.',
  (ReviewPracticalTask.deadlineField, _) => 'Yangi muddatni tanlang.',
  (RescheduleDemo.dateField, _) => 'Sanani tanlang.',
  (DecideOnboarding.positionField, _) => 'Lavozimni tanlang.',
  (DecideOnboarding.mentorField, _) => 'Mentorni tanlang.',
  (DecideOnboarding.stageField, _) => 'Bosqichni tanlang.',
  (SaveProgramDraft.durationField, _) => _range(
    ProgramSettings.durationRange,
    'kun',
  ),
  (SaveProgramDraft.extensionField, _) => _range(
    ProgramSettings.extensionRange,
    'kun',
  ),
  (SaveProgramDraft.passField, _) => _range(
    ProgramSettings.passPercentRange,
    '%',
  ),
  (SaveProgramDraft.attemptsField, _) => _range(
    ProgramSettings.attemptsRange,
    'ta',
  ),
  (SaveProgramDraft.stagesField, ValidationReason.empty) =>
    "Kamida bitta bosqich qo'shing.",
  (SaveProgramDraft.stagesField, _) =>
    "Bosqich kunlari tartib bilan va dastur davomiyligi ichida bo'lsin, "
        'oxirgisi — yakuniy tasdiq.',
  (SubmitTask.filesField, ValidationReason.invalidFormat) =>
    "Fayl ${TaskFile.maxSizeKb ~/ 1024} MB dan oshmasin.",
  (SubmitTask.filesField, _) => 'Kamida bitta fayl biriktiring.',
  (SubmitTask.commentField, ValidationReason.empty) =>
    'Nimani tuzatganingizni yozing.',
  (SubmitTask.commentField, ValidationReason.tooShort) =>
    'Kamida ${SubmitTask.reworkCommentMin} belgi yozing.',
  (SubmitTask.commentField, _) =>
    'Izoh ${SubmitTask.commentMax} belgidan oshmasin.',
  (UpdateTeacherProfile.weeklyLimitField, _) =>
    '${UpdateTeacherProfile.minLimit.round()} dan '
        '${UpdateTeacherProfile.maxLimit.round()} soatgacha kiriting.',
  _ =>
    lessonFieldError(field, reason) ??
        academicFieldError(field, reason) ??
        qualityFieldError(field, reason) ??
        growthFieldError(field, reason) ??
        commsFieldError(field, reason) ??
        careerFieldError(field, reason) ??
        examsFieldError(field, reason) ??
        contentFieldError(field, reason) ??
        engagementFieldError(field, reason) ??
        "Maydon noto'g'ri to'ldirilgan.",
};

String _range(({int min, int max}) r, String unit) =>
    "${r.min} dan ${r.max}${unit == '%' ? '' : ' '}$unit gacha kiriting.";

/// Failure → foydalanuvchiga tushunarli matn.
extension FailureUi on Failure {
  String get message => switch (this) {
    NetworkFailure() =>
      "Internet yo'q. Ulanishni tekshirib, qayta urinib ko'ring.",
    ServerFailure(details: 'deliveryFailed') =>
      "Telegram'ga yuborib bo'lmadi. Bir ozdan keyin qayta urining.",
    ServerFailure() => 'Server javob bermadi. Bir ozdan keyin qayta urining.',
    LoginCodeFailure(:final problem, :final retryAt, :final attemptsLeft) =>
      switch (problem) {
        LoginCodeProblem.accountNotFound =>
          "Bu raqam tizimda yo'q. Menejeringizga murojaat qiling.",
        LoginCodeProblem.channelNotLinked =>
          "Kod Telegram orqali keladi. Avval botni ochib, raqamingizni "
              "ulashing — so'ng qayta urining.",
        LoginCodeProblem.invalidCode =>
          attemptsLeft == null
              ? "Kod noto'g'ri."
              : "Kod noto'g'ri. Yana $attemptsLeft ta urinish qoldi.",
        LoginCodeProblem.expired => "Kod eskirgan. Yangi kod so'rang.",
        LoginCodeProblem.tooManyAttempts =>
          "Urinishlar tugadi. Yangi kod so'rang.",
        LoginCodeProblem.tooManyRequests =>
          retryAt == null
              ? "Kod juda tez-tez so'ralyapti. Birozdan keyin urining."
              : "Kod juda tez-tez so'ralyapti. "
                    "${UzFormat.time(retryAt.toLocal())} dan keyin urining.",
      },
    PermissionDeniedFailure() => "Bu bo'lim sizning rolingizga ochiq emas.",
    NotFoundFailure() => "Ma'lumot topilmadi.",
    ValidationFailure(:final field, :final reason) => fieldErrorText(
      field,
      reason,
    ),
    InvalidFormFailure(:final fields) =>
      '${fields.length} ta maydonni to\'g\'rilang.',
    AlreadyExistsFailure(field: PhoneNumber.fieldName) =>
      'Bu telefon raqami bilan ustoz allaqachon bor.',
    AlreadyExistsFailure() => 'Bunday yozuv allaqachon bor.',
    InvalidTransitionFailure() =>
      "Bu amalni hozirgi holatda bajarib bo'lmaydi.",
    BusinessRuleFailure(:final rule) => switch (rule) {
      BusinessRule.substituteOverloaded =>
        'Yuklama chegarasidan oshgan ustozga taklif yuborilmaydi.',
      BusinessRule.substituteBusy => 'Ustozning shu vaqtda boshqa darsi bor.',
      BusinessRule.lessonNotAwaitingSubstitute =>
        "Bu dars o'rinbosar kutmayapti.",
      BusinessRule.strictStage =>
        "Istisnosiz bosqichni dasturdan olib tashlab bo'lmaydi.",
      BusinessRule.nothingToPublish => "Chiqariladigan qoralama yo'q.",
      BusinessRule.belowPassScore =>
        "Ball o'tish chegarasidan past — tasdiqlashni tavsiya qilib bo'lmaydi.",
      BusinessRule.stagesIncomplete =>
        'Avval barcha bosqichlar tasdiqlanishi kerak.',
    },
    RuleFailure(:final rule) =>
      academicRuleText(rule) ??
          qualityRuleText(rule) ??
          growthRuleText(rule) ??
          commsRuleText(rule) ??
          careerRuleText(rule) ??
          examsRuleText(rule) ??
          contentRuleText(rule) ??
          engagementRuleText(rule) ??
          "Bu amalni bajarib bo'lmaydi: qoida ruxsat bermaydi.",
  };
}
