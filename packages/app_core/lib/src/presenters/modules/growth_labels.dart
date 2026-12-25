import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// Rivojlanish, Daraja oshirish, Intizom: enum yorliqlari, forma xatolari,
/// qoida matnlari.

extension PlanHealthUi on PlanHealth {
  String get label => switch (this) {
    PlanHealth.noGoals => "Maqsad yo'q",
    PlanHealth.behind => 'Orqada',
    PlanHealth.onTrack => 'Rejada',
    PlanHealth.completed => 'Bajarildi',
  };

  AmsTone get tone => switch (this) {
    PlanHealth.noGoals => AmsTone.neutral,
    PlanHealth.behind => AmsTone.danger,
    PlanHealth.onTrack => AmsTone.info,
    PlanHealth.completed => AmsTone.success,
  };
}

extension PromotionStageUi on PromotionStage {
  String get label => switch (this) {
    PromotionStage.review => "Ko'rilmoqda",
    PromotionStage.awaitingDecision => 'Qaror kutmoqda',
    PromotionStage.approved => 'Tasdiqlangan',
    PromotionStage.rejected => 'Rad etilgan',
  };

  AmsTone get tone => switch (this) {
    PromotionStage.review => AmsTone.warning,
    PromotionStage.awaitingDecision => AmsTone.accent,
    PromotionStage.approved => AmsTone.success,
    PromotionStage.rejected => AmsTone.danger,
  };
}

extension RecommendationVerdictUi on RecommendationVerdict {
  String get label => switch (this) {
    RecommendationVerdict.pending => 'Kutilmoqda',
    RecommendationVerdict.recommend => 'Tavsiya',
    RecommendationVerdict.notRecommend => 'Tavsiya etilmaydi',
  };

  AmsTone get tone => switch (this) {
    RecommendationVerdict.pending => AmsTone.neutral,
    RecommendationVerdict.recommend => AmsTone.success,
    RecommendationVerdict.notRecommend => AmsTone.danger,
  };
}

extension DisciplineTypeUi on DisciplineType {
  String get label => switch (this) {
    DisciplineType.lateReport => 'Hisobot kechikdi',
    DisciplineType.lateForLesson => 'Darsga kechikdi',
    DisciplineType.missedLesson => 'Dars qoldirildi',
    DisciplineType.ethics => 'Odob-axloq',
  };

  IconData get icon => switch (this) {
    DisciplineType.lateReport => LucideIcons.fileClock,
    DisciplineType.lateForLesson => LucideIcons.clock,
    DisciplineType.missedLesson => LucideIcons.calendarX,
    DisciplineType.ethics => LucideIcons.messageSquareWarning,
  };
}

extension DisciplineStatusUi on DisciplineStatus {
  String get label => switch (this) {
    DisciplineStatus.opened => 'Ochilgan',
    DisciplineStatus.explanationRequested => "Tushuntirish so'ralgan",
    DisciplineStatus.explanationReceived => 'Tushuntirish olindi',
    DisciplineStatus.decided => 'Qaror qabul qilindi',
    DisciplineStatus.appealed => "E'tiroz",
    DisciplineStatus.closed => 'Yopilgan',
  };

  AmsTone get tone => switch (this) {
    DisciplineStatus.opened => AmsTone.info,
    DisciplineStatus.explanationRequested => AmsTone.warning,
    DisciplineStatus.explanationReceived => AmsTone.accent,
    DisciplineStatus.decided => AmsTone.brand,
    DisciplineStatus.appealed => AmsTone.danger,
    DisciplineStatus.closed => AmsTone.neutral,
  };
}

extension DisciplineMeasureUi on DisciplineMeasure {
  String get label => switch (this) {
    DisciplineMeasure.none => "Chora yo'q",
    DisciplineMeasure.verbalWarning => "Og'zaki ogohlantirish",
    DisciplineMeasure.writtenWarning => 'Yozma ogohlantirish',
  };

  AmsTone get tone => switch (this) {
    DisciplineMeasure.none => AmsTone.success,
    DisciplineMeasure.verbalWarning => AmsTone.warning,
    DisciplineMeasure.writtenWarning => AmsTone.danger,
  };
}

extension DisciplineEventKindUi on DisciplineEventKind {
  String get label => switch (this) {
    DisciplineEventKind.opened => 'Ish ochildi',
    DisciplineEventKind.explanationRequested => "Tushuntirish so'raldi",
    DisciplineEventKind.explanationReceived => 'Tushuntirish olindi',
    DisciplineEventKind.decided => 'Qaror qabul qilindi',
    DisciplineEventKind.appealed => "E'tiroz bildirildi",
    DisciplineEventKind.appealKept => "E'tiroz rad etildi, chora kuchda",
    DisciplineEventKind.appealCancelled => 'Chora bekor qilindi',
    DisciplineEventKind.closed => 'Ish yopildi',
  };

  IconData get icon => switch (this) {
    DisciplineEventKind.opened => LucideIcons.folderOpen,
    DisciplineEventKind.explanationRequested =>
      LucideIcons.messageCircleQuestion,
    DisciplineEventKind.explanationReceived => LucideIcons.messageSquareText,
    DisciplineEventKind.decided => LucideIcons.gavel,
    DisciplineEventKind.appealed => LucideIcons.undo2,
    DisciplineEventKind.appealKept => LucideIcons.shieldCheck,
    DisciplineEventKind.appealCancelled => LucideIcons.circleX,
    DisciplineEventKind.closed => LucideIcons.circleCheck,
  };

  AmsTone get tone => switch (this) {
    DisciplineEventKind.opened => AmsTone.neutral,
    DisciplineEventKind.explanationRequested => AmsTone.warning,
    DisciplineEventKind.explanationReceived => AmsTone.accent,
    DisciplineEventKind.decided => AmsTone.brand,
    DisciplineEventKind.appealed => AmsTone.danger,
    DisciplineEventKind.appealKept => AmsTone.brand,
    DisciplineEventKind.appealCancelled => AmsTone.success,
    DisciplineEventKind.closed => AmsTone.success,
  };
}

/// Forma maydoni xatosi. Bu modulga tegishli bo'lmasa — null.
String? growthFieldError(String field, ValidationReason reason) => switch ((
  field,
  reason,
)) {
  (AddDevelopmentGoal.titleField, ValidationReason.tooShort) =>
    'Kamida ${AddDevelopmentGoal.titleMin} belgi yozing.',
  (AddDevelopmentGoal.titleField, _) => 'Maqsadni yozing.',
  (AddDevelopmentGoal.evidenceField, _) =>
    'Qanday dalil bilan tasdiqlanishini yozing.',
  (AddDevelopmentGoal.dueField, _) => "Muddat bugun yoki keyingi kun bo'lsin.",
  (ChangeGoalStatus.noteField, ValidationReason.tooShort) =>
    'Kamida ${ChangeGoalStatus.noteMin} belgi yozing.',
  (ChangeGoalStatus.noteField, _) =>
    'Dalilni yozing: hujjat, ball yoki havola.',
  (UpdateMentorNote.noteField, ValidationReason.tooShort) =>
    'Kamida ${UpdateMentorNote.noteMin} belgi yozing.',
  (UpdateMentorNote.noteField, ValidationReason.invalidFormat) =>
    'Izoh ${UpdateMentorNote.noteMax} belgidan oshmasin.',
  (UpdateMentorNote.noteField, _) => 'Izoh yozing.',
  (UpdateMentorNote.meetingField, _) =>
    "Suhbat sanasi bugun yoki keyin bo'lsin.",
  (RecordRecommendation.verdictField, _) => 'Tavsiyani tanlang.',
  (RecordRecommendation.commentField, ValidationReason.tooShort) =>
    'Kamida ${RecordRecommendation.commentMin} belgi yozing.',
  (RecordRecommendation.commentField, _) => 'Asosni yozing.',
  (DecidePromotion.noteField, ValidationReason.tooShort) =>
    'Kamida ${DecidePromotion.rejectNoteMin} belgi yozing.',
  (DecidePromotion.noteField, _) => 'Rad etish sababini yozing.',
  (OpenDisciplineCase.teacherField, _) => 'Ustozni tanlang.',
  (OpenDisciplineCase.typeField, _) => 'Turini tanlang.',
  (OpenDisciplineCase.dateField, ValidationReason.invalidFormat) =>
    "Sana kelajakda bo'lmasin.",
  (OpenDisciplineCase.dateField, _) => 'Sanani tanlang.',
  (OpenDisciplineCase.descriptionField, ValidationReason.tooShort) =>
    'Kamida ${OpenDisciplineCase.descriptionMin} belgi yozing.',
  (OpenDisciplineCase.descriptionField, _) => 'Nima bo\'lganini yozing.',
  (RecordExplanation.field, ValidationReason.tooShort) =>
    'Kamida ${RecordExplanation.min} belgi yozing.',
  (RecordExplanation.field, _) => 'Ustoz tushuntirishini yozing.',
  (DecideDisciplineCase.measureField, _) => 'Chorani tanlang.',
  (DecideDisciplineCase.noteField, ValidationReason.tooShort) =>
    'Kamida ${DecideDisciplineCase.noteMin} belgi yozing.',
  (DecideDisciplineCase.noteField, _) => 'Qaror asosini yozing.',
  (RegisterDisciplineAppeal.field, ValidationReason.tooShort) =>
    'Kamida ${RegisterDisciplineAppeal.min} belgi yozing.',
  (RegisterDisciplineAppeal.field, _) => "E'tiroz mazmunini yozing.",
  (ResolveDisciplineAppeal.field, ValidationReason.tooShort) =>
    'Kamida ${ResolveDisciplineAppeal.min} belgi yozing.',
  (ResolveDisciplineAppeal.field, _) => 'Qaror asosini yozing.',
  (SubmitGoalEvidence.noteField, ValidationReason.tooShort) =>
    'Kamida ${SubmitGoalEvidence.noteMin} belgi yozing.',
  (SubmitGoalEvidence.noteField, _) =>
    'Dalilni yozing: hujjat raqami, ball yoki havola.',
  (SubmitOwnExplanation.field, ValidationReason.tooShort) =>
    'Kamida ${SubmitOwnExplanation.min} belgi yozing.',
  (SubmitOwnExplanation.field, _) => 'Nima bo\'lganini tushuntiring.',
  (AppealOwnDecision.field, ValidationReason.tooShort) =>
    'Kamida ${AppealOwnDecision.min} belgi yozing.',
  (AppealOwnDecision.field, _) => "E'tiroz sababini yozing.",
  _ => null,
};

/// [RuleFailure] matni. Bu modulga tegishli bo'lmasa — null.
String? growthRuleText(Enum rule) => switch (rule) {
  GrowthRule.goalLimit =>
    'Bir chorakda ${AddDevelopmentGoal.maxGoals} tadan ortiq maqsad '
        "qo'yilmaydi.",
  PromotionRule.notEnoughRecommendations =>
    'Tasdiqlash uchun kamida '
        '${PromotionApplication.requiredRecommendations} ta ijobiy tavsiya kerak.',
  PromotionRule.requirementsNotMet =>
    'Barcha talablar bajarilmagan — darajani tasdiqlab bo\'lmaydi.',
  PromotionRule.evaluatorAlreadyAssigned => 'Bu odam allaqachon baholovchi.',
  PromotionRule.notAnEvaluator =>
    'Tavsiyani faqat biriktirilgan baholovchi yozadi.',
  PromotionRule.tooManyEvaluators =>
    "Ko'pi bilan ${PromotionApplication.maxEvaluators} ta baholovchi "
        'biriktiriladi.',
  DisciplineRule.explanationPending =>
    "Avval ustoz tushuntirishi olinsin yoki uning muddati o'tsin.",
  DisciplineRule.writtenWarningLeadOnly =>
    'Yozma ogohlantirishni faqat akademik rahbar beradi.',
  DisciplineRule.appealWindowClosed =>
    "E'tiroz muddati (${DisciplineCase.appealWorkDays} ish kuni) o'tgan.",
  DisciplineRule.nothingToAppeal =>
    "\"Chora yo'q\" qaroriga e'tiroz bildirilmaydi.",
  DisciplineRule.explanationDeadlinePassed =>
    "Tushuntirish muddati o'tgan. Qaror menejer tomonidan qabul qilinadi.",
  GrowthRule.evidenceAlreadySent =>
    "Dalil allaqachon yuborilgan — mentor tasdig'ini kuting.",
  _ => null,
};
