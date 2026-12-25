import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// Modul matnlari: enum yorliqlari, forma xatolari, qoida matnlari.

extension MeetingKindUi on MeetingKind {
  String get label => switch (this) {
    MeetingKind.council => 'Metodik kengash',
    MeetingKind.oneOnOne => 'Yakkama-yakka suhbat',
    MeetingKind.training => 'Trening',
    MeetingKind.branchMeeting => "Filial yig'ilishi",
  };

  IconData get icon => switch (this) {
    MeetingKind.council => LucideIcons.usersRound,
    MeetingKind.oneOnOne => LucideIcons.messagesSquare,
    MeetingKind.training => LucideIcons.graduationCap,
    MeetingKind.branchMeeting => LucideIcons.building2,
  };
}

extension RsvpUi on Rsvp {
  String get label => switch (this) {
    Rsvp.pending => 'Javob kutilmoqda',
    Rsvp.accepted => 'Qatnashadi',
    Rsvp.declined => 'Qatnasha olmaydi',
  };

  AmsTone get tone => switch (this) {
    Rsvp.pending => AmsTone.neutral,
    Rsvp.accepted => AmsTone.success,
    Rsvp.declined => AmsTone.danger,
  };
}

extension MeetingTabUi on MeetingTab {
  String get label => switch (this) {
    MeetingTab.upcoming => 'Kelgusi',
    MeetingTab.past => "O'tgan",
    MeetingTab.cancelled => 'Bekor qilingan',
  };
}

extension MeetingUi on Meeting {
  /// Holat yorlig'i: "Rejalashtirilgan", "Natija kutilmoqda", "O'tkazildi".
  (String, AmsTone) stateAt(DateTime now) => switch (status) {
    MeetingStatus.cancelled => ('Bekor qilingan', AmsTone.neutral),
    MeetingStatus.completed => ("O'tkazildi", AmsTone.success),
    MeetingStatus.scheduled when awaitsOutcome(now) => (
      'Natija kutilmoqda',
      AmsTone.warning,
    ),
    MeetingStatus.scheduled => ('Rejalashtirilgan', AmsTone.info),
  };

  bool get isOnline => place.startsWith('http');
}

extension AnnouncementStateUi on AnnouncementState {
  String get label => switch (this) {
    AnnouncementState.active => 'Faol',
    AnnouncementState.expired => "Muddati o'tgan",
    AnnouncementState.archived => 'Arxivda',
  };

  AmsTone get tone => switch (this) {
    AnnouncementState.active => AmsTone.success,
    AnnouncementState.expired => AmsTone.warning,
    AnnouncementState.archived => AmsTone.neutral,
  };
}

extension AudienceKindUi on AudienceKind {
  String get label => switch (this) {
    AudienceKind.all => 'Barcha ustozlar',
    AudienceKind.branch => 'Filial',
    AudienceKind.level => 'Daraja',
  };
}

extension ReportKindUi on ReportKind {
  String get label => switch (this) {
    ReportKind.lessonReports => 'Dars hisobotlari',
    ReportKind.workload => 'Yuklama taqsimoti',
    ReportKind.kpi => 'KPI xulosasi',
    ReportKind.tasks => 'Vazifalar bajarilishi',
    ReportKind.onboarding => 'Onbording',
  };

  String get description => switch (this) {
    ReportKind.lessonReports =>
      "Hisobotlar o'z vaqtida topshirilishi, ustozlar kesimida",
    ReportKind.workload => 'Haftalik soatlar va chegaradan oshganlar',
    ReportKind.kpi => "Oylik ball taqsimoti, eng yuqori va e'tibor kerak",
    ReportKind.tasks => "Berilgan, tasdiqlangan va muddati o'tgan vazifalar",
    ReportKind.onboarding => 'Nomzodlar, bosqichlar va davomiylik',
  };

  IconData get icon => switch (this) {
    ReportKind.lessonReports => LucideIcons.fileCheck,
    ReportKind.workload => LucideIcons.clock,
    ReportKind.kpi => LucideIcons.gauge,
    ReportKind.tasks => LucideIcons.listChecks,
    ReportKind.onboarding => LucideIcons.userPlus,
  };
}

extension ReportPeriodUi on ReportPeriod {
  String get label => switch (this) {
    ReportPeriod.thisWeek => 'Shu hafta',
    ReportPeriod.thisMonth => 'Shu oy',
    ReportPeriod.lastMonth => "O'tgan oy",
  };
}

extension ReportSignalUi on ReportSignal {
  AmsTone get tone => switch (this) {
    ReportSignal.neutral => AmsTone.brand,
    ReportSignal.good => AmsTone.success,
    ReportSignal.warning => AmsTone.warning,
    ReportSignal.bad => AmsTone.danger,
  };
}

extension AuditAreaUi on AuditArea {
  String get label => switch (this) {
    AuditArea.teachers => 'Ustozlar',
    AuditArea.onboarding => 'Onbording',
    AuditArea.groups => 'Guruhlar',
    AuditArea.curricula => "O'quv dasturlari",
    AuditArea.lessons => 'Darslar',
    AuditArea.schedule => 'Dars jadvali',
    AuditArea.tasks => 'Vazifalar',
    AuditArea.quality => 'Sifat nazorati',
    AuditArea.kpi => 'KPI',
    AuditArea.growth => 'Rivojlanish',
    AuditArea.promotion => 'Daraja oshirish',
    AuditArea.discipline => 'Intizom',
    AuditArea.meetings => 'Uchrashuvlar',
    AuditArea.announcements => "E'lonlar",
    AuditArea.settings => 'Sozlamalar',
  };

  IconData get icon => switch (this) {
    AuditArea.teachers => LucideIcons.users,
    AuditArea.onboarding => LucideIcons.userPlus,
    AuditArea.groups => LucideIcons.boxes,
    AuditArea.curricula => LucideIcons.bookOpen,
    AuditArea.lessons => LucideIcons.presentation,
    AuditArea.schedule => LucideIcons.calendarDays,
    AuditArea.tasks => LucideIcons.listChecks,
    AuditArea.quality => LucideIcons.circleCheck,
    AuditArea.kpi => LucideIcons.gauge,
    AuditArea.growth => LucideIcons.trendingUp,
    AuditArea.promotion => LucideIcons.award,
    AuditArea.discipline => LucideIcons.scale,
    AuditArea.meetings => LucideIcons.handshake,
    AuditArea.announcements => LucideIcons.megaphone,
    AuditArea.settings => LucideIcons.settings,
  };
}

extension AuditPeriodUi on AuditPeriod {
  String get label => switch (this) {
    AuditPeriod.today => 'Bugun',
    AuditPeriod.week => 'Oxirgi 7 kun',
    AuditPeriod.month => 'Oxirgi 30 kun',
    AuditPeriod.all => 'Hammasi',
  };
}

extension NotifyEventUi on NotifyEvent {
  String get label => switch (this) {
    NotifyEvent.substituteMissing => "O'rinbosar topilmadi",
    NotifyEvent.lessonReportMissing => 'Dars hisoboti topshirilmadi',
    NotifyEvent.taskOverdue => "Vazifa muddati o'tdi",
    NotifyEvent.evaluationPublished => 'Baholash natijasi chiqdi',
    NotifyEvent.appealSubmitted => "E'tiroz bildirildi",
    NotifyEvent.levelApplication => 'Daraja arizasi keldi',
    NotifyEvent.announcement => "Yangi e'lon",
  };

  String get recipient => switch (this) {
    NotifyEvent.substituteMissing => 'Menejerga, darsdan oldin',
    NotifyEvent.lessonReportMissing => 'Ustozga va menejerga',
    NotifyEvent.taskOverdue => 'Ustozga va vazifa beruvchiga',
    NotifyEvent.evaluationPublished => 'Ustozga',
    NotifyEvent.appealSubmitted => 'Metodistga va akademik rahbarga',
    NotifyEvent.levelApplication => 'Akademik rahbarga',
    NotifyEvent.announcement => 'Auditoriyadagi ustozlarga',
  };
}

/// Forma maydoni xatosi. Bu modulga tegishli bo'lmasa — null.
String? commsFieldError(String field, ValidationReason reason) => switch ((
  field,
  reason,
)) {
  (CreateMeeting.titleField, ValidationReason.tooShort) =>
    'Kamida ${CreateMeeting.titleMin} belgi yozing.',
  (CreateMeeting.titleField, _) => 'Mavzuni yozing.',
  (CreateMeeting.kindField, _) => 'Uchrashuv turini tanlang.',
  (CreateMeeting.startField, ValidationReason.inPast) =>
    "Vaqt kelajakda bo'lishi kerak.",
  (CreateMeeting.startField, _) => 'Sana va vaqtni tanlang.',
  (CreateMeeting.durationField, _) =>
    '${CreateMeeting.durationRange.min} dan '
        '${CreateMeeting.durationRange.max} daqiqagacha kiriting.',
  (CreateMeeting.placeField, _) => 'Xona yoki onlayn havolani yozing.',
  (CreateMeeting.participantsField, ValidationReason.invalidFormat) =>
    'Yakkama-yakka suhbatda bitta ishtirokchi bo\'ladi.',
  (CreateMeeting.participantsField, _) => 'Kamida bitta ishtirokchi tanlang.',
  (CreateMeeting.agendaField, _) => "Kun tartibiga kamida bitta band yozing.",
  (CancelMeeting.reasonField, ValidationReason.tooShort) =>
    'Kamida ${CancelMeeting.reasonMin} belgi yozing.',
  (CancelMeeting.reasonField, _) => 'Bekor qilish sababini yozing.',
  (RecordMeetingOutcome.decisionsField, ValidationReason.tooShort) =>
    'Kamida ${RecordMeetingOutcome.decisionsMin} belgi yozing.',
  (RecordMeetingOutcome.decisionsField, _) =>
    'Qabul qilingan qarorlarni yozing.',
  (RecordMeetingOutcome.actionItemsField, ValidationReason.inPast) =>
    "Topshiriq muddati o'tib ketgan.",
  (RecordMeetingOutcome.actionItemsField, _) =>
    "Har bir topshiriqqa nom va mas'ul tanlang.",
  (CreateAnnouncement.titleField, ValidationReason.tooShort) =>
    'Kamida ${CreateAnnouncement.titleMin} belgi yozing.',
  (CreateAnnouncement.titleField, _) => "E'lon sarlavhasini yozing.",
  (CreateAnnouncement.bodyField, ValidationReason.tooShort) =>
    'Kamida ${CreateAnnouncement.bodyMin} belgi yozing.',
  (CreateAnnouncement.bodyField, _) => "E'lon matnini yozing.",
  (CreateAnnouncement.audienceField, _) => 'Filial yoki darajani tanlang.',
  (CreateAnnouncement.confirmByField, ValidationReason.inPast) =>
    "Sana o'tib ketgan. Bugun yoki keyingi kunni tanlang.",
  (CreateAnnouncement.confirmByField, _) => 'Tasdiqlash muddatini tanlang.',
  (AddBranch.nameField, ValidationReason.invalidFormat) =>
    'Bunday nomli filial bor.',
  (AddBranch.nameField, _) => 'Filial nomini yozing.',
  (SaveRoom.nameField, ValidationReason.invalidFormat) =>
    'Bu filialda shunday nomli xona bor.',
  (SaveRoom.nameField, _) => 'Xona nomini yozing.',
  (SaveRoom.capacityField, _) =>
    "${SaveRoom.capacityRange.min} dan ${SaveRoom.capacityRange.max} "
        "o'ringacha kiriting.",
  (SaveLessonRules.reportHourField, _) => _range(LessonRules.reportHourRange),
  (SaveLessonRules.preparationField, _) => _range(LessonRules.preparationRange),
  (SaveLessonRules.firstAlertField, _) ||
  (SaveLessonRules.secondAlertField, _) => _range(LessonRules.alertRange),
  (SaveLessonRules.lessonField, _) =>
    '${LessonRules.lessonRange.min} dan ${LessonRules.lessonRange.max} '
        'daqiqagacha kiriting.',
  _ => null,
};

String _range(({int min, int max}) r) =>
    '${r.min} dan ${r.max} soatgacha kiriting.';

/// [RuleFailure] matni. Bu modulga tegishli bo'lmasa — null.
String? commsRuleText(Enum rule) => switch (rule) {
  MeetingRule.notStartedYet =>
    'Uchrashuv hali boshlanmagan — natijani keyin yozing.',
  AnnouncementRule.noRecipients =>
    "Tanlangan auditoriyada ustoz yo'q. Boshqa filial yoki darajani tanlang.",
  AnnouncementRule.nothingToRemind => 'Eslatma kerak emas: hamma tasdiqlagan.',
  SettingsRule.criticalEventMuted =>
    "O'rinbosar topilmagani haqidagi xabarni butunlay o'chirib bo'lmaydi.",
  SettingsRule.alertOrder =>
    'Ikkinchi xabar birinchisidan keyin — darsga yaqinroq bo\'lishi kerak.',
  SettingsRule.onlineBranchRooms => "Onlayn filialga xona qo'shilmaydi.",
  _ => null,
};
