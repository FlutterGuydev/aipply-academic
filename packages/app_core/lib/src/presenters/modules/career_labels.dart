import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// Etap dasturlari: kunlik/haftalik reja, kandidat 14 kun, assistent,
/// o'qituvchi, master, diktator — enum yorliqlari, forma xatolari, qoida
/// matnlari.

/// "4 000 000 so'm", "1000 $", "—".
String salaryText(TeacherLevel l) {
  if (l.salaryUsd case final usd?) return '$usd \$';
  final s = l.salary;
  if (s == null || s == 0) return '—';
  final digits = s.toString();
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(' ');
    b.write(digits[i]);
  }
  return "$b so'm";
}

extension StageDurationUi on TeacherLevel {
  /// "2 hafta", "2 oy", "6 oy", "muddatsiz".
  String get durationLabel => switch (durationDays) {
    null => 'muddatsiz',
    final d when d < 30 => '${d ~/ 7} hafta',
    final d => '${d ~/ 30} oy',
  };

  String get testCadenceLabel => switch (testCadence) {
    TestCadence.daily => 'Test har kuni',
    TestCadence.weekly => 'Test har hafta',
  };
}

extension AgendaKindUi on AgendaKind {
  IconData get icon => switch (this) {
    AgendaKind.video => LucideIcons.circlePlay,
    AgendaKind.attendLesson => LucideIcons.doorOpen,
    AgendaKind.methodology => LucideIcons.bookOpen,
    AgendaKind.test => LucideIcons.listChecks,
    AgendaKind.extraLesson => LucideIcons.userPlus,
    AgendaKind.assistLesson => LucideIcons.handshake,
    AgendaKind.aiCourseVideo => LucideIcons.monitorPlay,
    AgendaKind.aiCourseLesson => LucideIcons.sparkles,
    AgendaKind.selfLearning => LucideIcons.graduationCap,
    AgendaKind.material => LucideIcons.fileText,
    AgendaKind.videoLesson => LucideIcons.clapperboard,
    AgendaKind.training => LucideIcons.presentation,
    AgendaKind.review => LucideIcons.fileCheck,
    AgendaKind.aiInnovation => LucideIcons.lightbulb,
    AgendaKind.teachGroups => LucideIcons.users,
  };
}

extension ExtraLessonTypeUi on ExtraLessonType {
  String get label => switch (this) {
    ExtraLessonType.catchUp => 'Qolib ketganlarga',
    ExtraLessonType.masterClass => 'Master-klass',
    ExtraLessonType.lateJoiner => 'Keyin kelganlarga',
    ExtraLessonType.substitute => 'Zamena',
    ExtraLessonType.coworking => 'Kovorking',
  };
}

extension AgendaItemUi on AgendaItem {
  /// "2/3" yoki "Bajarildi"/"Kutilmoqda".
  String get statusLabel => switch (quota) {
    final q? when q > 1 => '$done/$q',
    _ => isDone ? 'Bajarildi' : (agreed ? 'Kutilmoqda' : 'Kelishilmoqda'),
  };

  AmsTone get tone => isDone
      ? AmsTone.success
      : !agreed
      ? AmsTone.neutral
      : done > 0
      ? AmsTone.warning
      : AmsTone.neutral;
}

extension CareerWarningUi on CareerWarning {
  String get text => switch (kind) {
    CareerWarningKind.ksBehind => 'KS videolarida rejadan $count qism orqada',
    CareerWarningKind.ksIncomplete =>
      "KS videolari 100% emas: yana $count qism qoldi",
    CareerWarningKind.overdue => '$count ta band kechikkan',
    CareerWarningKind.stageOver =>
      "Etap muddati tugadi: imtihon yoki keyingi etap",
    CareerWarningKind.groupsOverLimit =>
      "Guruhlar etap chegarasidan $count ta ko'p",
  };

  AmsTone get tone => switch (kind) {
    CareerWarningKind.ksIncomplete ||
    CareerWarningKind.groupsOverLimit => AmsTone.danger,
    _ => AmsTone.warning,
  };
}

extension StageAgendaUi on StageAgenda {
  /// "6-kun, jami 14" yoki "3-hafta, jami 9".
  String get positionLabel {
    if (isDaily) return '$dayIndex-kun, jami ${totalDays ?? dayIndex}';
    final total = totalWeeks;
    return total == 0
        ? '$weekIndex-hafta'
        : '${weekIndex.clamp(1, total)}-hafta, jami $total';
  }

  String get periodTitle => isDaily ? 'Bugungi reja' : 'Bu haftalik reja';
}

String? careerFieldError(String field, ValidationReason reason) =>
    switch ((field, reason)) {
      (SubmitStageTest.answersField, _) => 'Barcha savollarga javob bering.',
      (SubmitLessonObservation.checkInField, _) =>
        '"Darsga keldim" belgisini qo\'ying.',
      _ => null,
    };

String? careerRuleText(Enum rule) => switch (rule) {
  CareerRule.futureItem =>
    "Bu band keyingi kun (hafta) uchun — o'z vaqtida bajaring.",
  CareerRule.alreadyDone => 'Bu band allaqachon bajarilgan.',
  CareerRule.testOnlyByPassing => 'Test bandi testdan o\'tganda yopiladi.',
  CareerRule.completedElsewhere =>
    "Bu ish o'z bo'limida topshiriladi — havolani oching.",
  CareerRule.notAgreed => 'Bu vazifa hali kelishilmoqda.',
  CareerRule.testAlreadyPassed => 'Bu testdan allaqachon o\'tgansiz.',
  CareerRule.observationRequired =>
    'Darsga kirish kuzatish chek-listi bilan yopiladi.',
  CareerRule.noAttemptsLeft =>
    'Urinishlar tugadi (${StageCatalog.testAttempts} ta). Mentoringizga '
        'murojaat qiling.',
  _ => null,
};

/// Kandidatlikdan o'tish mezonlari matni.
extension CandidateCriterionUi on CandidateCriterion {
  String get label => switch (kind) {
    CandidateCriterionKind.ksVideos => 'KS videolari',
    CandidateCriterionKind.testAverage => "Testlar o'rtachasi",
    CandidateCriterionKind.lessonHours => 'Darslarda',
    CandidateCriterionKind.miniLesson => 'Mini-dars bahosi',
    CandidateCriterionKind.leadDecision => 'Akademik rahbar qarori',
  };

  String get targetLabel => switch (kind) {
    CandidateCriterionKind.ksVideos => '100%',
    CandidateCriterionKind.testAverage => '≥$target%',
    CandidateCriterionKind.lessonHours => '$target soat',
    CandidateCriterionKind.miniLesson => '≥$target ball',
    CandidateCriterionKind.leadDecision => 'Tasdiq',
  };

  String get valueLabel => switch ((kind, value)) {
    (CandidateCriterionKind.leadDecision, 1) => 'Tasdiqlandi',
    (CandidateCriterionKind.leadDecision, 0) => 'Rad etildi',
    (CandidateCriterionKind.leadDecision, null) => 'Kutilmoqda',
    (CandidateCriterionKind.miniLesson, null) => 'Baholanmagan',
    (_, null) => '—',
    (CandidateCriterionKind.lessonHours, final v?) => '$v soat',
    (CandidateCriterionKind.miniLesson, final v?) => '$v ball',
    (_, final v?) => '$v%',
  };

  /// Progress chizig'i uchun 0..1.
  double get ratio => switch (value) {
    final v? => (v / target).clamp(0, 1).toDouble(),
    null => 0,
  };

  AmsTone get tone => met
      ? AmsTone.success
      : value == null
      ? AmsTone.neutral
      : AmsTone.warning;
}

extension PlanDayStateUi on PlanDayState {
  String get label => switch (this) {
    PlanDayState.done => 'Bajarildi',
    PlanDayState.past => 'Qolgan bandlar bor',
    PlanDayState.today => 'Bugun',
    PlanDayState.upcoming => 'Oldinda',
  };

  AmsTone get tone => switch (this) {
    PlanDayState.done => AmsTone.success,
    PlanDayState.past => AmsTone.danger,
    PlanDayState.today => AmsTone.brand,
    PlanDayState.upcoming => AmsTone.neutral,
  };
}

/// "Madina Karimova (O'qituvchi) · PE-11 · 204-xona · 14:00–16:00".
extension LessonHintUi on LessonHint {
  String get hostLabel => switch (teacherLevel) {
    final l? => '$teacherName (${l.title})',
    null => teacherName,
  };

  String get timeLabel {
    String hm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
    return switch (endsAt) {
      final e? => '${hm(startsAt)}–${hm(e)}',
      null => hm(startsAt),
    };
  }

  String get summary => miniLesson
      ? 'Mini-dars: $groupCode · $room · $timeLabel · baholaydi: $hostLabel'
      : '$hostLabel · $groupCode · $room · $timeLabel';
}
