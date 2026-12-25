import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// Dars materiallari va video darsliklar (mavzu taqsimoti, master
/// tekshiruvi), treninglar, kurs takliflari: enum yorliqlari, forma
/// xatolari, qoida matnlari.

extension ContentTopicUi on ContentTopic {
  String get label => switch (this) {
    ContentTopic.intro => 'Kirish darsi',
    ContentTopic.google => 'Google',
    ContentTopic.word => 'Word',
    ContentTopic.excel => 'Excel',
    ContentTopic.googleApps => 'Google ilovalari',
    ContentTopic.canva => 'Canva',
    ContentTopic.powerPoint => 'PowerPoint',
    ContentTopic.ai => "Sun'iy intellekt",
  };
}

extension ContentKindUi on ContentKind {
  String get label => switch (this) {
    ContentKind.material => 'Material',
    ContentKind.video => 'Video darslik',
  };

  /// "Materiallar 2/3".
  String get plural => switch (this) {
    ContentKind.material => 'Materiallar',
    ContentKind.video => 'Videolar',
  };

  IconData get icon => switch (this) {
    ContentKind.material => LucideIcons.fileText,
    ContentKind.video => LucideIcons.clapperboard,
  };
}

extension ContentStatusUi on ContentStatus {
  String get label => switch (this) {
    ContentStatus.draft => 'Qoralama',
    ContentStatus.submitted => 'Tekshiruvda',
    ContentStatus.approved => 'Qabul qilindi',
    ContentStatus.returned => 'Qaytarildi',
    ContentStatus.rewritten => 'Master tuzatdi',
  };

  AmsTone get tone => switch (this) {
    ContentStatus.draft => AmsTone.neutral,
    ContentStatus.submitted => AmsTone.info,
    ContentStatus.approved => AmsTone.success,
    ContentStatus.returned => AmsTone.danger,
    ContentStatus.rewritten => AmsTone.warning,
  };
}

extension AndragogyCriterionUi on AndragogyCriterion {
  String get label => switch (this) {
    AndragogyCriterion.clearGoal => 'Maqsad aniq: tinglovchi nimani uddalaydi',
    AndragogyCriterion.realLifeTask => 'Hayotiy, ish joyidagi vazifa bor',
    AndragogyCriterion.learnerExperience => 'Tinglovchi tajribasiga tayanadi',
    AndragogyCriterion.practiceOverTheory => "Amaliyot nazariyadan ko'p",
    AndragogyCriterion.shortBlocks => 'Qisqa bloklar (5–10 daqiqa)',
    AndragogyCriterion.selfCheck => "O'zini tekshirish savoli bor",
  };
}

extension ContentReviewOutcomeUi on ContentReviewOutcome {
  String get label => switch (this) {
    ContentReviewOutcome.approve => 'Qabul qilish',
    ContentReviewOutcome.returnForRework => 'Qayta ishlashga qaytarish',
    ContentReviewOutcome.rewrite => "O'zim tuzatib qabul qilaman",
  };
}

extension TrainingTrackUi on TrainingTrack {
  String get label => switch (this) {
    TrainingTrack.ks => 'KS (kompyuter savodxonligi)',
    TrainingTrack.ai => "AI (sun'iy intellekt)",
  };

  String get short => switch (this) {
    TrainingTrack.ks => 'KS',
    TrainingTrack.ai => 'AI',
  };
}

extension TrainingAudienceUi on TrainingAudience {
  String get label => switch (this) {
    TrainingAudience.teachersAndAssistants => "O'qituvchi va assistentlar",
    TrainingAudience.allTeachers => 'Ustozlararo (barcha ustozlar)',
  };
}

extension TrainingStateUi on TrainingState {
  String get label => switch (this) {
    TrainingState.upcoming => 'Kelgusi',
    TrainingState.awaitingAttendance => 'Davomat kutilmoqda',
    TrainingState.held => "O'tkazildi",
    TrainingState.cancelled => 'Bekor qilindi',
  };

  AmsTone get tone => switch (this) {
    TrainingState.upcoming => AmsTone.info,
    TrainingState.awaitingAttendance => AmsTone.warning,
    TrainingState.held => AmsTone.success,
    TrainingState.cancelled => AmsTone.neutral,
  };
}

extension ObligationStateUi on ObligationState {
  String get label => switch (this) {
    ObligationState.held => "O'tkazildi",
    ObligationState.scheduled => 'Belgilangan',
    ObligationState.missing => "Belgilanmagan",
  };

  AmsTone get tone => switch (this) {
    ObligationState.held => AmsTone.success,
    ObligationState.scheduled => AmsTone.info,
    ObligationState.missing => AmsTone.danger,
  };
}

extension CourseStatusUi on CourseStatus {
  String get label => switch (this) {
    CourseStatus.pending => 'Qaror kutilmoqda',
    CourseStatus.approved => 'Tasdiqlandi',
    CourseStatus.rejected => 'Rad etildi',
    CourseStatus.inProgress => "O'rganilmoqda",
    CourseStatus.completed => 'Yakunlandi',
  };

  AmsTone get tone => switch (this) {
    CourseStatus.pending => AmsTone.warning,
    CourseStatus.approved => AmsTone.info,
    CourseStatus.rejected => AmsTone.danger,
    CourseStatus.inProgress => AmsTone.brand,
    CourseStatus.completed => AmsTone.success,
  };
}

/// "320 000 so'm" yoki "Tekin".
String coursePriceLabel(CourseProposal c) {
  if (c.isFree) return 'Tekin';
  final digits = c.price!.toString();
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(' ');
    b.write(digits[i]);
  }
  return "$b so'm";
}

String? contentFieldError(String field, ValidationReason reason) => switch ((
  field,
  reason,
)) {
  (SaveContentItem.topicField, _) => 'Mavzuni tanlang.',
  (SaveContentItem.titleField, ValidationReason.tooShort) =>
    'Kamida ${SaveContentItem.titleMin} belgi yozing.',
  (SaveContentItem.titleField, _) => 'Nomini yozing.',
  (SaveContentItem.summaryField, ValidationReason.tooShort) =>
    'Kamida ${SaveContentItem.summaryMin} belgi: andragogikaga qanday '
        "bog'langanini yozing.",
  (SaveContentItem.summaryField, _) => 'Qisqa mazmunini yozing.',
  (SaveContentItem.linkField, ValidationReason.invalidFormat) =>
    "Havola https:// bilan boshlansin (Google Docs, YouTube…).",
  (SaveContentItem.linkField, _) => 'Hujjat yoki video havolasini qo\'shing.',
  (SaveContentItem.durationField, ValidationReason.invalidFormat) =>
    'Video ${SaveContentItem.videoMinMinutes}–'
        '${SaveContentItem.videoMaxMinutes} daqiqa bo\'lsin.',
  (SaveContentItem.durationField, _) => 'Video davomiyligini kiriting.',
  (ReviewContentItem.commentField, ValidationReason.tooShort) =>
    'Kamida ${ReviewContentItem.commentMin} belgi: nimani tuzatish kerak.',
  (ReviewContentItem.commentField, _) => 'Izoh yozing.',
  (ReviewContentItem.summaryField, ValidationReason.tooShort) =>
    'Kamida ${SaveContentItem.summaryMin} belgi yozing.',
  (ReviewContentItem.summaryField, _) => 'Tuzatilgan mazmunni yozing.',
  (ReviewContentItem.linkField, ValidationReason.invalidFormat) =>
    'Havola https:// bilan boshlansin.',
  (ReviewContentItem.linkField, _) => 'Tuzatilgan havolani qo\'shing.',
  (SetWeekTopics.topicsField, _) =>
    'Aynan ${TopicAllocator.perWeek} ta har xil mavzu tanlang.',
  (ScheduleTraining.hostField, _) => 'Trenerni tanlang.',
  (ScheduleTraining.trackField, _) => "Yo'nalishni tanlang (KS yoki AI).",
  (ScheduleTraining.topicField, ValidationReason.tooShort) =>
    'Kamida ${ScheduleTraining.topicMin} belgi yozing.',
  (ScheduleTraining.topicField, _) => 'Trening mavzusini yozing.',
  (ScheduleTraining.startsAtField, ValidationReason.inPast) =>
    "Vaqt kelajakda bo'lsin.",
  (ScheduleTraining.startsAtField, _) => 'Sana va vaqtni tanlang.',
  (ScheduleTraining.placeField, _) => 'Xona yoki "Onlayn" deb yozing.',
  (LeaveTrainingFeedback.ratingField, _) => '1 dan 5 gacha baho qo\'ying.',
  (CancelTraining.reasonField, ValidationReason.tooShort) =>
    'Kamida ${CancelTraining.reasonMin} belgi yozing.',
  (CancelTraining.reasonField, _) => 'Bekor qilish sababini yozing.',
  (ProposeCourse.titleField, ValidationReason.tooShort) =>
    'Kamida ${ProposeCourse.titleMin} belgi yozing.',
  (ProposeCourse.titleField, _) => 'Kurs nomini yozing.',
  (ProposeCourse.platformField, _) => 'Platformani yozing (Udemy, YouTube…).',
  (ProposeCourse.linkField, ValidationReason.invalidFormat) =>
    'Havola https:// bilan boshlansin.',
  (ProposeCourse.linkField, _) => 'Kurs havolasini qo\'shing.',
  (ProposeCourse.priceField, _) => "Narx manfiy bo'lmasin (tekin — bo'sh).",
  (ProposeCourse.topicField, _) => 'Mavzuni yozing (AI, KS…).',
  (ProposeCourse.reasonField, ValidationReason.tooShort) =>
    'Kamida ${ProposeCourse.reasonMin} belgi: produktga nima foyda beradi.',
  (ProposeCourse.reasonField, _) => 'Nima uchun foydali ekanini yozing.',
  (DecideCourseProposal.noteField, ValidationReason.tooShort) =>
    'Kamida ${DecideCourseProposal.noteMin} belgi yozing.',
  (DecideCourseProposal.noteField, _) => 'Rad etish sababini yozing.',
  (UpdateCourseProgress.progressField, _) => '0 dan 100 gacha kiriting.',
  (CompleteCourse.takeawayField, ValidationReason.tooShort) =>
    'Kamida ${CompleteCourse.takeawayMin} belgi: nimani o\'rgandingiz.',
  (CompleteCourse.takeawayField, _) => "Nimani o'rganganingizni yozing.",
  _ => null,
};

String? contentRuleText(Enum rule) => switch (rule) {
  ContentRule.notProducer =>
    "Material va videoni \"O'qituvchi\" etapidagi ustoz tayyorlaydi.",
  ContentRule.topicNotAssigned =>
    'Bu mavzu sizga shu hafta berilmagan. Berilgan mavzulardan tanlang.',
  ContentRule.duplicateTopic =>
    'Bu mavzuda shu hafta shu turdagi ish allaqachon bor.',
  ContentRule.notEditable =>
    'Yuborilgan yoki qabul qilingan ishni tahrirlab bo\'lmaydi.',
  ContentRule.notSubmitted => 'Ish tekshiruvda emas — allaqachon ko\'rilgan.',
  ContentRule.notReviewer =>
    'Tekshirish — master, metodist yoki akademik rahbar uchun.',
  ContentRule.ownItem => "O'z ishingizni o'zingiz tekshira olmaysiz.",
  ContentRule.criteriaIncomplete =>
    'Qabul qilish uchun barcha andragogika mezonlari bajarilgan bo\'lsin. '
        'Aks holda qaytaring yoki o\'zingiz tuzating.',
  ContentRule.notOwner => 'Bu ish sizga tegishli emas.',
  ContentRule.notTopicManager =>
    "Mavzu taqsimotini metodist, menejer yoki akademik rahbar o'zgartiradi.",
  TrainingRule.notHost => 'Trening master yoki diktator tomonidan o\'tiladi.',
  TrainingRule.dictatorAiOnly => 'Diktator faqat AI bo\'yicha trening o\'tadi.',
  TrainingRule.notManager =>
    'Bu treningni trenerning o\'zi yoki xodim boshqaradi.',
  TrainingRule.notStartedYet =>
    'Trening hali boshlanmagan — davomat keyin belgilanadi.',
  TrainingRule.cancelled => 'Trening bekor qilingan.',
  TrainingRule.alreadyStarted => "Boshlangan treningni bekor qilib bo'lmaydi.",
  TrainingRule.notAttended => 'Fikrni treningda qatnashgan ustoz qoldiradi.',
  TrainingRule.feedbackTwice => 'Siz fikr qoldirgansiz.',
  CourseRule.notLearner =>
    'Kurs taklifi assistent va undan yuqori etapdagi ustozlar uchun.',
  CourseRule.notDecider =>
    'Kurs xaridini akademik rahbar yoki menejer tasdiqlaydi.',
  CourseRule.notPending => "Bu taklif bo'yicha qaror allaqachon qilingan.",
  CourseRule.notOwner => 'Bu kurs sizga tegishli emas.',
  CourseRule.notLearnable => 'Kurs tasdiqlanmagan yoki yakunlangan.',
  _ => null,
};
