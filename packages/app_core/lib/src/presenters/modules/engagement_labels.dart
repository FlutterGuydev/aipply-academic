import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// Gamifikatsiya, o'quvchi bahosi, madaniyat, xonalar: enum yorliqlari,
/// forma xatolari, qoida matnlari.

extension CoinSourceUi on CoinSource {
  String get label => switch (this) {
    CoinSource.lessonReport => 'Dars hisoboti',
    CoinSource.task => 'Vazifa',
    CoinSource.preparation => 'Tayyorgarlik',
  };

  IconData get icon => switch (this) {
    CoinSource.lessonReport => LucideIcons.fileText,
    CoinSource.task => LucideIcons.listChecks,
    CoinSource.preparation => LucideIcons.clipboardCheck,
  };
}

extension CoinOutcomeUi on CoinOutcome {
  String get label => switch (this) {
    CoinOutcome.early => 'Erta',
    CoinOutcome.onTime => "O'z vaqtida",
    CoinOutcome.late => 'Kech',
  };

  AmsTone get tone => switch (this) {
    CoinOutcome.early => AmsTone.success,
    CoinOutcome.onTime => AmsTone.brand,
    CoinOutcome.late => AmsTone.danger,
  };
}

extension CultureKindUi on CultureKind {
  String get label => switch (this) {
    CultureKind.coreValues => 'Aipply qadriyatlari',
    CultureKind.ethics => 'Odob-axloq qoidalari',
  };

  IconData get icon => switch (this) {
    CultureKind.coreValues => LucideIcons.heart,
    CultureKind.ethics => LucideIcons.scale,
  };
}

/// Tanga qoidasi maydonining nomi.
String coinRuleLabel(String field) => switch (field) {
  CoinRules.reportFastField => 'Hisobot: dars tugagach 2 soat ichida',
  CoinRules.reportOnTimeField => 'Hisobot: shu kuni 23:00 gacha',
  CoinRules.taskEarlyField => 'Vazifa: dedlayndan 24 soat oldin',
  CoinRules.taskOnTimeField => 'Vazifa: dedlayngacha',
  CoinRules.preparationField => "Tayyorgarlik chek-listi to'liq",
  _ => field,
};

String? engagementFieldError(String field, ValidationReason reason) =>
    switch ((field, reason)) {
      (AddStudentRatings.teacherField, _) => 'Ustozni tanlang.',
      (AddStudentRatings.groupField, _) => 'Guruh kodini yozing.',
      (AddStudentRatings.scoresField, ValidationReason.empty) =>
        'Kamida bitta baho kiriting.',
      (AddStudentRatings.scoresField, _) =>
        'Baholar 1 dan 5 gacha, vergul bilan: 5, 4, 5.',
      (AddStudentRatings.commentField, _) =>
        'Izoh ${AddStudentRatings.commentMax} belgidan oshmasin.',
      (PublishCultureDoc.itemsField, ValidationReason.empty) =>
        "Kamida bitta band qo'shing.",
      (PublishCultureDoc.itemsField, _) =>
        'Har bir bandda sarlavha (${PublishCultureDoc.titleMin}+ belgi) va '
            'matn (${PublishCultureDoc.bodyMin}+ belgi) bo\'lsin.',
      (UpdateStaffProfile.positionField, _) => 'Lavozimni yozing.',
      (UpdateStaffProfile.dutiesField, ValidationReason.empty) =>
        'Ish vazifasini yozing.',
      (UpdateStaffProfile.dutiesField, _) =>
        'Kamida ${UpdateStaffProfile.dutiesMin} belgi yozing.',
      (UpdateStaffProfile.telegramField, _) =>
        "Telegram: @ bilan, lotin harflari, 5–32 belgi (masalan, @madina_k).",
      (
        CoinRules.reportFastField ||
            CoinRules.reportOnTimeField ||
            CoinRules.taskEarlyField ||
            CoinRules.taskOnTimeField ||
            CoinRules.preparationField,
        _,
      ) =>
        '0 dan ${CoinRules.max} gacha son kiriting.',
      _ => null,
    };

String? engagementRuleText(Enum rule) => switch (rule) {
  EngagementRule.monthNotFinished =>
    "Oy hali tugamagan — Oy ustozi oy yakunida tasdiqlanadi.",
  EngagementRule.alreadyConfirmed =>
    'Bu oy uchun Oy ustozi allaqachon tasdiqlangan.',
  EngagementRule.noCandidate => "Bu oyda hech kim tanga yig'magan.",
  EngagementRule.alreadyAcknowledged =>
    'Siz bu versiyani allaqachon tasdiqlagansiz.',
  EngagementRule.teachersOnly => 'Qoidalarni ustozlar tasdiqlaydi.',
  _ => null,
};
