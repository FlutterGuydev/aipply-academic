import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import '../uz_format.dart';

/// Imtihon (har 2 oyda, 3 urinish), loyiha (Project), dars intizomi
/// (kirish-chiqish): enum yorliqlari, forma xatolari, qoida matnlari.

extension ExamFormatUi on ExamFormat {
  String get label => switch (this) {
    ExamFormat.written => 'Yozma test',
    ExamFormat.practical => 'Amaliy topshiriq',
    ExamFormat.oral => "Og'zaki suhbat",
    ExamFormat.mixed => 'Test + amaliy + ochiq dars',
  };
}

extension StageExamStatusUi on StageExamStatus {
  String get label => switch (this) {
    StageExamStatus.scheduled => 'Belgilangan',
    StageExamStatus.completed => "O'tkazilgan",
    StageExamStatus.cancelled => 'Bekor qilingan',
  };
}

extension ExamAttemptUi on ExamAttempt {
  String get verdict => passed ? "O'tdi" : 'Yiqildi';
  AmsTone get tone => passed ? AmsTone.success : AmsTone.danger;
  String get scoreLabel => '$score/$maxScore';
}

extension ExamStateUi on ExamState {
  String get label => switch (this) {
    ExamState.notApplicable => "Imtihon yo'q",
    ExamState.waiting => 'Kutilmoqda',
    ExamState.allowed => 'Topshirish mumkin',
    ExamState.locked => 'Qulflangan',
    ExamState.passed => "O'tgan",
  };

  AmsTone get tone => switch (this) {
    ExamState.notApplicable => AmsTone.neutral,
    ExamState.waiting => AmsTone.neutral,
    ExamState.allowed => AmsTone.brand,
    ExamState.locked => AmsTone.danger,
    ExamState.passed => AmsTone.success,
  };
}

extension ExamEligibilityUi on ExamEligibility {
  /// "2-urinish: 03.03.2026 dan" kabi bir qatorli izoh.
  String get summary {
    final d = nextAllowedAt == null ? '' : UzFormat.date(nextAllowedAt!);
    return switch (reason) {
      ExamReason.notApplicable => "Bu etapda imtihon yo'q",
      ExamReason.firstExam => 'Birinchi imtihon: $d dan',
      ExamReason.retryNextDay => '2-urinish: $d dan (ertasi kuni)',
      ExamReason.thirdAfterTwoMonths => '3-urinish: $d dan (2 oydan keyin)',
      ExamReason.lockedUntilWindowEnd =>
        "3 urinish ishlatilgan. Keyingi imtihon $d dan",
      ExamReason.newWindow => 'Yangi 6 oylik davr: $d dan, 3 urinish',
      ExamReason.passed => "Imtihondan o'tilgan",
    };
  }

  String get attemptsLabel =>
      '$attemptsLeft/${ExamPolicy.attemptsPerWindow} urinish qoldi';
}

extension ProjectStatusUi on ProjectStatus {
  String get label => switch (this) {
    ProjectStatus.proposed => 'Tasdiq kutmoqda',
    ProjectStatus.inProgress => 'Bajarilmoqda',
    ProjectStatus.submitted => 'Tekshiruvda',
    ProjectStatus.returned => 'Qaytarilgan',
    ProjectStatus.accepted => 'Qabul qilingan',
  };

  AmsTone get tone => switch (this) {
    ProjectStatus.proposed => AmsTone.warning,
    ProjectStatus.inProgress => AmsTone.brand,
    ProjectStatus.submitted => AmsTone.accent,
    ProjectStatus.returned => AmsTone.danger,
    ProjectStatus.accepted => AmsTone.success,
  };
}

extension ProjectEventKindUi on ProjectEventKind {
  String get label => switch (this) {
    ProjectEventKind.proposed => 'Mavzu taklif qilindi',
    ProjectEventKind.assigned => 'Loyiha berildi',
    ProjectEventKind.approved => 'Mavzu tasdiqlandi',
    ProjectEventKind.submitted => 'Natija yuborildi',
    ProjectEventKind.returned => 'Qayta ishlashga qaytarildi',
    ProjectEventKind.accepted => 'Qabul qilindi',
  };
}

extension CheckInStateUi on CheckInState {
  String get label => switch (this) {
    CheckInState.pending => 'Kutilmoqda',
    CheckInState.onTime => "O'z vaqtida",
    CheckInState.late => 'Kech keldi',
    CheckInState.missing => 'Kelmagan',
    CheckInState.excluded => 'Hisobga olinmaydi',
  };

  AmsTone get tone => switch (this) {
    CheckInState.pending => AmsTone.neutral,
    CheckInState.onTime => AmsTone.success,
    CheckInState.late => AmsTone.warning,
    CheckInState.missing => AmsTone.danger,
    CheckInState.excluded => AmsTone.neutral,
  };

  IconData get icon => switch (this) {
    CheckInState.pending => LucideIcons.clock,
    CheckInState.onTime => LucideIcons.circleCheck,
    CheckInState.late => LucideIcons.clockAlert,
    CheckInState.missing => LucideIcons.userX,
    CheckInState.excluded => LucideIcons.minus,
  };
}

String? examsFieldError(String field, ValidationReason reason) => switch ((
  field,
  reason,
)) {
  (ScheduleStageExam.teacherField, _) => 'Ustozni tanlang.',
  (ScheduleStageExam.dateField, ValidationReason.inPast) =>
    "O'tgan vaqtni tanlab bo'lmaydi.",
  (ScheduleStageExam.dateField, _) => 'Imtihon sanasini tanlang.',
  (ScheduleStageExam.examinerField, ValidationReason.tooShort) =>
    'Kamida ${ScheduleStageExam.examinerMin} belgi yozing.',
  (ScheduleStageExam.examinerField, _) => 'Imtihon oluvchini yozing.',
  (ScheduleStageExam.formatField, _) => 'Imtihon shaklini tanlang.',
  (RecordExamResult.scoreField, ValidationReason.invalidFormat) =>
    'Ball 0 dan ${RecordExamResult.maxScore} gacha bo\'lsin.',
  (RecordExamResult.scoreField, _) => 'Ballni kiriting.',
  (RecordExamResult.commentField, ValidationReason.tooShort) =>
    'Kamida ${RecordExamResult.commentMin} belgi yozing.',
  (RecordExamResult.commentField, _) =>
    'Yiqilganda izoh majburiy: ustoz nimaga tayyorlanishini bilsin.',
  (CreateStageProject.teacherField, _) => 'Ustozni tanlang.',
  (CreateStageProject.titleField, ValidationReason.tooShort) =>
    'Kamida ${CreateStageProject.titleMin} belgi yozing.',
  (CreateStageProject.titleField, _) => 'Loyiha mavzusini yozing.',
  (CreateStageProject.briefField, ValidationReason.tooShort) =>
    'Kamida ${CreateStageProject.briefMin} belgi yozing.',
  (CreateStageProject.briefField, _) => 'Loyiha tavsifini yozing.',
  (CreateStageProject.deadlineField, ValidationReason.inPast) =>
    "O'tgan sanani tanlab bo'lmaydi.",
  (CreateStageProject.deadlineField, ValidationReason.invalidFormat) =>
    'Muddat ${CreateStageProject.minDays} kundan '
        '${CreateStageProject.maxDays} kungacha bo\'lsin.',
  (CreateStageProject.deadlineField, _) => 'Muddatni tanlang.',
  (SubmitStageProject.linkField, ValidationReason.invalidFormat) =>
    'To\'liq havola kiriting: https://…',
  (SubmitStageProject.linkField, _) => 'Natija havolasini kiriting.',
  (SubmitStageProject.noteField, ValidationReason.tooShort) =>
    'Kamida ${SubmitStageProject.noteMin} belgi yozing.',
  (SubmitStageProject.noteField, _) => 'Nima qilinganini qisqacha yozing.',
  (ReviewStageProject.commentField, ValidationReason.tooShort) =>
    'Kamida ${ReviewStageProject.commentMin} belgi yozing.',
  (ReviewStageProject.commentField, _) => 'Nimani tuzatish kerakligini yozing.',
  _ => null,
};

String? examsRuleText(Enum rule) => switch (rule) {
  ExamRule.notApplicable => "Bu etapda imtihon yo'q.",
  ExamRule.alreadyPassed => "Ustoz imtihondan o'tgan.",
  ExamRule.lockedOut =>
    '3 urinish ishlatilgan. Yangi 6 oylik davr boshlanguncha kuting.',
  ExamRule.tooEarly => 'Keyingi urinish sanasi hali kelmagan.',
  ExamRule.alreadyScheduled =>
    'Ustozga imtihon allaqachon belgilangan. Avval uni bekor qiling.',
  ExamRule.examNotDue =>
    'Imtihon sanasi hali kelmagan — natijani keyin kiriting.',
  ExamRule.projectNotRequired => 'Bu etapda loyiha talab qilinmaydi.',
  ExamRule.projectAlreadyOpen => 'Ustozda ochiq loyiha bor.',
  ExamRule.checkInWindowClosed =>
    "Belgi darsdan 30 daqiqa oldin ochiladi va dars oxirigacha qo'yiladi.",
  ExamRule.alreadyCheckedIn => "Belgi allaqachon qo'yilgan.",
  _ => null,
};
