import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';

import '../uz_format.dart';

/// O'quv jarayoni modullari matnlari: guruhlar, dasturlar, darslar, jadval.

extension VersionStatusUi on VersionStatus {
  String get label => switch (this) {
    VersionStatus.draft => 'Qoralama',
    VersionStatus.inReview => 'Tekshiruvda',
    VersionStatus.published => 'Chiqarilgan',
    VersionStatus.archived => 'Arxivda',
  };

  AmsTone get tone => switch (this) {
    VersionStatus.draft => AmsTone.neutral,
    VersionStatus.inReview => AmsTone.accent,
    VersionStatus.published => AmsTone.success,
    VersionStatus.archived => AmsTone.neutral,
  };
}

extension ConflictKindUi on ConflictKind {
  String get label => switch (this) {
    ConflictKind.room => 'Xona band',
    ConflictKind.teacher => 'Ustoz band',
  };
}

extension WeeklySlotUi on WeeklySlot {
  /// "Du, Cho, Ju 09:00".
  String get label => UzFormat.weeklySlot(weekdays, startMinute);

  /// "09:00–10:30".
  String get timeRange =>
      '${UzFormat.minuteOfDay(startMinute)}–${UzFormat.minuteOfDay(endMinute)}';
}

/// "Davomat 64% — 70% dan past" yoki "Dasturdan 3 dars orqada".
String riskReasonText(RiskReason r) => switch (r.kind) {
  RiskReasonKind.lowAttendance =>
    'Davomat ${((r.attendance ?? 0) * 100).round()}% — '
        '${((r.risk == GroupRisk.high ? GroupAssessment.highAttendance : GroupAssessment.mediumAttendance) * 100).round()}% dan past',
  RiskReasonKind.behindPlan => 'Dasturdan ${r.lag} dars orqada',
};

/// "PE-11 · Kontekst bilan ishlash" kabi to'qnashuv izohi.
String conflictText(ScheduleConflict c) {
  final a = c.first.lesson, b = c.second.lesson;
  final where = c.kind == ConflictKind.room ? a.room : a.teacherName;
  return '$where ikki marta band — ${UzFormat.date(a.startsAt)}, '
      '${UzFormat.time(a.startsAt.isBefore(b.startsAt) ? b.startsAt : a.startsAt)}, '
      '${a.groupCode} va ${b.groupCode}';
}

/// Forma maydoni xatosi. Bu modulga tegishli bo'lmasa — null.
String? academicFieldError(String field, ValidationReason reason) => switch ((
  field,
  reason,
)) {
  (CreateGroup.codeField, ValidationReason.empty) => 'Guruh kodini kiriting.',
  (CreateGroup.codeField, _) =>
    "Kod PE-11 ko'rinishida bo'lsin: 2–4 harf, chiziqcha, raqam.",
  (CreateGroup.courseField, _) => 'Kursni tanlang.',
  (CreateGroup.teacherField, _) => 'Ustozni tanlang.',
  (CreateGroup.branchField, _) => 'Filialni tanlang.',
  (CreateGroup.roomField, _) => 'Xonani tanlang.',
  (CreateGroup.daysField, _) => 'Kamida bitta dars kunini tanlang.',
  (CreateGroup.timeField, ValidationReason.empty) => 'Vaqtni tanlang.',
  (CreateGroup.timeField, _) => 'Darslar 08:00 dan 21:30 gacha bo\'ladi.',
  (CreateGroup.startField, ValidationReason.inPast) =>
    "Sana o'tib ketgan. Bugun yoki keyingi kunni tanlang.",
  (CreateGroup.startField, _) => 'Boshlanish sanasini tanlang.',
  (CreateGroup.studentsField, _) =>
    "${CreateGroup.studentsRange.min} dan ${CreateGroup.studentsRange.max} "
        "nafargacha o'quvchi kiriting.",
  (EditCurriculumDraft.titleField, ValidationReason.empty) =>
    'Dars mavzusini yozing.',
  (EditCurriculumDraft.titleField, _) =>
    'Kamida ${EditCurriculumDraft.titleMin} belgi yozing.',
  (EditCurriculumDraft.minutesField, _) =>
    '${EditCurriculumDraft.minutesRange.min} dan '
        '${EditCurriculumDraft.minutesRange.max} daqiqagacha kiriting.',
  (SubmitCurriculumForReview.noteField, ValidationReason.empty) =>
    "Nima o'zgarganini yozing.",
  (SubmitCurriculumForReview.noteField, _) =>
    'Kamida ${SubmitCurriculumForReview.noteMin} belgi yozing.',
  (ReviewCurriculumVersion.commentField, ValidationReason.empty) =>
    'Nimani tuzatish kerakligini yozing.',
  (ReviewCurriculumVersion.commentField, _) =>
    'Kamida ${ReviewCurriculumVersion.commentMin} belgi yozing.',
  (CancelLesson.reasonField, ValidationReason.empty) => 'Sababni yozing.',
  (CancelLesson.reasonField, _) =>
    'Kamida ${CancelLesson.reasonMin} belgi yozing.',
  (MoveLesson.dateField, ValidationReason.inPast) =>
    "Vaqt o'tib ketgan. Kelajakdagi vaqtni tanlang.",
  (MoveLesson.dateField, _) => 'Sanani tanlang.',
  (MoveLesson.timeField, _) => 'Darslar 08:00 dan 21:30 gacha bo\'ladi.',
  (MoveLesson.roomField, _) => 'Xonani tanlang.',
  _ => null,
};

/// [RuleFailure] matni. Bu modulga tegishli bo'lmasa — null.
String? academicRuleText(Enum rule) => switch (rule) {
  AcademicRule.groupCodeTaken => 'Bunday kodli guruh allaqachon bor.',
  AcademicRule.teacherInactive =>
    "Ustoz faol emas — unga guruh biriktirib bo'lmaydi.",
  AcademicRule.teacherAtGroupLimit =>
    "Ustoz darajasi ruxsat bergan guruhlar soni to'lgan.",
  AcademicRule.teacherOverloaded =>
    'Bu guruh bilan ustoz yuklamasi haftalik chegaradan oshadi.',
  AcademicRule.teacherBusy => 'Ustozning shu vaqtda boshqa darsi bor.',
  AcademicRule.roomBusy => 'Xona shu vaqtda band.',
  AcademicRule.sameTeacher => 'Guruh allaqachon shu ustozda.',
  AcademicRule.draftExists =>
    'Bu kursda qoralama yoki tekshiruvdagi versiya bor. Avval uni yakunlang.',
  AcademicRule.versionNotEditable => 'Faqat qoralamani tahrirlash mumkin.',
  AcademicRule.curriculumEmpty => 'Dasturda kamida bitta dars qolishi kerak.',
  AcademicRule.reviewRequired => "Versiya avval tekshiruvga yuborilishi kerak.",
  AcademicRule.reportNotAwaited => 'Bu dars hisobot kutmayapti.',
  AcademicRule.reminderTooSoon =>
    'Eslatma yaqinda yuborilgan. Bir soatdan keyin qayta yuborish mumkin.',
  AcademicRule.reportNotPending =>
    "Qabul qilinadigan hisobot yo'q yoki u allaqachon qabul qilingan.",
  _ => null,
};
