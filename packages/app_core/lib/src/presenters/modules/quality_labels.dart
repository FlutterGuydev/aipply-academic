import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';

import '../uz_format.dart';

/// Vazifalar (admin), sifat nazorati va KPI matnlari: enum yorliqlari,
/// forma xatolari, qoida matnlari.

extension AdminTaskTabUi on AdminTaskTab {
  String get label => switch (this) {
    AdminTaskTab.all => 'Hammasi',
    AdminTaskTab.overdue => "Muddati o'tgan",
    AdminTaskTab.inReview => 'Tekshiruvda',
    AdminTaskTab.active => 'Faol',
    AdminTaskTab.approved => 'Tasdiqlangan',
  };
}

extension ObservationStatusUi on ObservationStatus {
  String get label => switch (this) {
    ObservationStatus.scheduled => 'Belgilangan',
    ObservationStatus.newResult => 'Yangi natija',
    ObservationStatus.appealed => "E'tiroz",
    ObservationStatus.finalized => 'Yakunlangan',
  };

  AmsTone get tone => switch (this) {
    ObservationStatus.scheduled => AmsTone.neutral,
    ObservationStatus.newResult => AmsTone.info,
    ObservationStatus.appealed => AmsTone.warning,
    ObservationStatus.finalized => AmsTone.success,
  };
}

extension ObservationCriterionUi on ObservationCriterion {
  String get label => switch (this) {
    ObservationCriterion.explanation => 'Mavzuni tushuntirish',
    ObservationCriterion.structure => 'Dars tuzilishi',
    ObservationCriterion.groupWork => 'Guruh bilan ishlash',
    ObservationCriterion.practice => "Amaliy mashg'ulot",
    ObservationCriterion.timeManagement => 'Vaqtni boshqarish',
  };
}

extension AppealDecisionUi on AppealDecision {
  String get label => switch (this) {
    AppealDecision.upheld => "Ball o'z kuchida qoladi",
    AppealDecision.revised => "Ballni qayta ko'rish",
  };
}

extension KpiBandUi on KpiBand {
  String get label => switch (this) {
    KpiBand.excellent => "A'lo",
    KpiBand.good => 'Yaxshi',
    KpiBand.risk => 'Xavf',
    KpiBand.insufficient => "Kam ma'lumot",
  };

  AmsTone get tone => switch (this) {
    KpiBand.excellent => AmsTone.success,
    KpiBand.good => AmsTone.info,
    KpiBand.risk => AmsTone.danger,
    KpiBand.insufficient => AmsTone.neutral,
  };
}

extension KpiProposalStatusUi on KpiProposalStatus {
  String get label => switch (this) {
    KpiProposalStatus.pending => "Ko'rib chiqilmoqda",
    KpiProposalStatus.approved => 'Tasdiqlangan',
    KpiProposalStatus.rejected => 'Rad etilgan',
  };

  AmsTone get tone => switch (this) {
    KpiProposalStatus.pending => AmsTone.warning,
    KpiProposalStatus.approved => AmsTone.success,
    KpiProposalStatus.rejected => AmsTone.danger,
  };
}

extension KpiAppealStatusUi on KpiAppealStatus {
  String get label => switch (this) {
    KpiAppealStatus.open => 'Ochiq',
    KpiAppealStatus.accepted => 'Qabul qilingan',
    KpiAppealStatus.rejected => 'Rad etilgan',
  };

  AmsTone get tone => switch (this) {
    KpiAppealStatus.open => AmsTone.warning,
    KpiAppealStatus.accepted => AmsTone.success,
    KpiAppealStatus.rejected => AmsTone.neutral,
  };
}

/// Forma maydoni xatosi. Bu modulga tegishli bo'lmasa — null.
String? qualityFieldError(String field, ValidationReason reason) =>
    switch ((field, reason)) {
      (CreateTasks.titleField, ValidationReason.tooShort) =>
        'Kamida ${CreateTasks.titleMin} belgi yozing.',
      (CreateTasks.titleField, _) => 'Vazifa nomini yozing.',
      (CreateTasks.assigneesField, _) => 'Kamida bitta ustozni tanlang.',
      (CreateTasks.deadlineField, ValidationReason.inPast) =>
        "Muddat kelajakda bo'lishi kerak.",
      (CreateTasks.deadlineField, _) => 'Muddatni tanlang.',
      (CreateTasks.descriptionField, _) =>
        'Tavsif ${CreateTasks.descriptionMax} belgidan oshmasin.',
      (ReviewTask.commentField, ValidationReason.empty) ||
      (EvaluateLesson.commentField, ValidationReason.empty) ||
      (ResolveEvaluationAppeal.commentField, ValidationReason.empty) ||
      (DecideKpiWeights.commentField, ValidationReason.empty) ||
      (ResolveKpiAppeal.commentField, ValidationReason.empty) => 'Izoh yozing.',
      (ReviewTask.commentField, _) ||
      (EvaluateLesson.commentField, _) ||
      (ResolveEvaluationAppeal.commentField, _) ||
      (DecideKpiWeights.commentField, _) ||
      (
        ResolveKpiAppeal.commentField,
        _,
      ) => 'Kamida $qualityCommentMin belgi yozing.',
      (AppealEvaluation.reasonField, ValidationReason.empty) =>
        "E'tiroz sababini yozing.",
      (AppealEvaluation.reasonField, _) =>
        'Kamida $qualityCommentMin belgi yozing.',
      (ExtendTaskDeadline.deadlineField, ValidationReason.inPast) =>
        "Yangi muddat kelajakda bo'lishi kerak.",
      (ExtendTaskDeadline.deadlineField, ValidationReason.invalidFormat) =>
        "Yangi muddat avvalgisidan keyin bo'lsin.",
      (ExtendTaskDeadline.deadlineField, _) => 'Yangi muddatni tanlang.',
      (ExtendTaskDeadline.reasonField, ValidationReason.tooShort) =>
        'Kamida ${ExtendTaskDeadline.reasonMin} belgi yozing.',
      (ExtendTaskDeadline.reasonField, _) => 'Sababni yozing.',
      (ScheduleObservation.teacherField, _) => 'Ustozni tanlang.',
      (ScheduleObservation.groupField, _) => 'Guruhni tanlang.',
      (ScheduleObservation.evaluatorField, _) => 'Baholovchini tanlang.',
      (ScheduleObservation.dateField, ValidationReason.inPast) =>
        "Vaqt kelajakda bo'lishi kerak.",
      (ScheduleObservation.dateField, _) => 'Sana va vaqtni tanlang.',
      (EvaluateLesson.marksField, _) => 'Barcha mezonlarni baholang.',
      (ResolveEvaluationAppeal.scoreField, ValidationReason.empty) ||
      (
        ResolveKpiAppeal.scoreField,
        ValidationReason.empty,
      ) => 'Yangi ballni kiriting.',
      (ResolveEvaluationAppeal.scoreField, _) ||
      (ResolveKpiAppeal.scoreField, _) => '0 dan 100 gacha kiriting.',
      (KpiWeights.sumField, _) => "Vaznlar yig'indisi 100 bo'lishi kerak.",
      (final f, _) when f.startsWith('kpiWeight.') =>
        '${KpiWeights.minWeight}–${KpiWeights.maxWeight} oralig\'ida.',
      _ => null,
    };

/// [RuleFailure] matni. Bu modulga tegishli bo'lmasa — null.
String? qualityRuleText(Enum rule) => switch (rule) {
  QualityRule.selfEvaluation => "Ustoz o'z darsini baholay olmaydi.",
  QualityRule.lessonNotHeld => "Dars hali o'tmagan. Darsdan keyin baholang.",
  QualityRule.ownEvaluation =>
    "E'tirozni baholagan odamning o'zi ko'rib chiqmaydi.",
  QualityRule.proposalPending =>
    "Ko'rib chiqilayotgan taklif bor. Avval unga qaror qabul qilinsin.",
  QualityRule.weightsUnchanged => 'Taklif amaldagi vaznlardan farq qilmaydi.',
  QualityRule.scoreUnchanged => 'Yangi ball avvalgisidan farq qilishi kerak.',
  QualityRule.appealWindowClosed =>
    "E'tiroz muddati ($evaluationAppealDays kun) o'tgan.",
  _ => null,
};

/// "Noyabr 2026".
String kpiMonthLabel(DateTime m) => '${UzFormat.monthTitle(m)} ${m.year}';

/// KPI balli: "85,9" yoki "Kam ma'lumot".
String kpiScoreLabel(double? v) =>
    v == null ? "Kam ma'lumot" : UzFormat.fixed1(v);
