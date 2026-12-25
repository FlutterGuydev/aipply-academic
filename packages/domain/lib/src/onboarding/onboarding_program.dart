import 'package:equatable/equatable.dart';

/// Bosqich turi: "Majburiy" yoki "Istisnosiz" (dasturdan olib tashlanmaydi,
/// muddatini uzaytirib bo'lmaydi).
enum StageKind { mandatory, strict }

/// Bosqich nima bilan tasdiqlanadi. Tekshiruvchi ham shundan kelib chiqadi.
enum StageType {
  info,
  videos,
  test,
  observation,
  report,
  practical,
  demoLesson,
  conclusion,
  decision;

  /// Metodist tekshiradigan bosqichlar.
  bool get reviewedByMethodist =>
      this == practical || this == demoLesson || this == conclusion;
}

/// Dastur bosqichi: "6. Bilim testi — 6-kun, o'tish bali 80%".
final class ProgramStage extends Equatable {
  const ProgramStage({
    required this.id,
    required this.title,
    required this.day,
    required this.type,
    this.kind = StageKind.mandatory,
    this.note,
  });

  final String id;
  final String title;

  /// Dastur boshidan nechanchi kunda tugashi kerak (1 dan).
  final int day;
  final StageType type;
  final StageKind kind;

  /// Qo'shimcha shart: "5 ta video", "metodist tekshiradi".
  final String? note;

  ProgramStage copyWith({String? title, int? day, StageKind? kind}) =>
      ProgramStage(
        id: id,
        title: title ?? this.title,
        day: day ?? this.day,
        type: type,
        kind: kind ?? this.kind,
        note: note,
      );

  @override
  List<Object?> get props => [id, title, day, type, kind, note];
}

/// Dastur sozlamalari (Qator 3, 2-ekran).
final class ProgramSettings extends Equatable {
  const ProgramSettings({
    this.durationDays = 14,
    this.extensionDays = 7,
    this.extensionCount = 1,
    this.testPassPercent = 80,
    this.testAttempts = 3,
    this.attemptGapHours = 24,
    this.demoPassScore = 70,
  });

  final int durationDays;

  /// Muddatni "7 kungacha, 1 marta" uzaytirish mumkin.
  final int extensionDays;
  final int extensionCount;
  final int testPassPercent;
  final int testAttempts;
  final int attemptGapHours;
  final int demoPassScore;

  static const durationRange = (min: 7, max: 30);
  static const extensionRange = (min: 0, max: 14);
  static const passPercentRange = (min: 50, max: 100);
  static const attemptsRange = (min: 1, max: 5);

  ProgramSettings copyWith({
    int? durationDays,
    int? extensionDays,
    int? testPassPercent,
    int? testAttempts,
  }) => ProgramSettings(
    durationDays: durationDays ?? this.durationDays,
    extensionDays: extensionDays ?? this.extensionDays,
    extensionCount: extensionCount,
    testPassPercent: testPassPercent ?? this.testPassPercent,
    testAttempts: testAttempts ?? this.testAttempts,
    attemptGapHours: attemptGapHours,
    demoPassScore: demoPassScore,
  );

  @override
  List<Object?> get props => [
    durationDays,
    extensionDays,
    extensionCount,
    testPassPercent,
    testAttempts,
    attemptGapHours,
    demoPassScore,
  ];
}

/// "1.2" — chiqarilgan versiya; keyingi qoralama "1.3".
final class ProgramVersion extends Equatable
    implements Comparable<ProgramVersion> {
  const ProgramVersion(this.major, this.minor);

  factory ProgramVersion.parse(String s) {
    final p = s.split('.');
    return ProgramVersion(int.parse(p[0]), int.parse(p[1]));
  }

  final int major;
  final int minor;

  ProgramVersion get next => ProgramVersion(major, minor + 1);

  @override
  int compareTo(ProgramVersion other) =>
      major != other.major ? major - other.major : minor - other.minor;

  @override
  String toString() => '$major.$minor';

  @override
  List<Object?> get props => [major, minor];
}

/// Onbording dasturi. Nomzod boshlagan versiyasiga bog'lanadi: yangi versiya
/// faqat keyingi nomzodlarga qo'llanadi.
final class OnboardingProgram extends Equatable {
  const OnboardingProgram({
    required this.version,
    required this.stages,
    required this.settings,
    this.published = false,
  });

  final ProgramVersion version;
  final List<ProgramStage> stages;
  final ProgramSettings settings;
  final bool published;

  OnboardingProgram copyWith({
    ProgramVersion? version,
    List<ProgramStage>? stages,
    ProgramSettings? settings,
    bool? published,
  }) => OnboardingProgram(
    version: version ?? this.version,
    stages: stages ?? this.stages,
    settings: settings ?? this.settings,
    published: published ?? this.published,
  );

  /// Shart matni: test va demo uchun sozlamadan olinadi, shunda ikkalasi
  /// hech qachon bir-biriga zid bo'lmaydi.
  String? noteFor(ProgramStage s) => switch (s.type) {
    StageType.test => "o'tish bali ${settings.testPassPercent}%",
    StageType.demoLesson => "o'tish bali ${settings.demoPassScore}",
    _ => s.note,
  };

  @override
  List<Object?> get props => [version, stages, settings, published];
}

/// Chiqarilgan versiya va (bo'lsa) ustida ishlanayotgan qoralama.
final class ProgramSet extends Equatable {
  const ProgramSet({required this.published, this.draft});

  final OnboardingProgram published;
  final OnboardingProgram? draft;

  /// Tahrirlash uchun: qoralama bo'lmasa — chiqarilgan versiyadan yangisi.
  OnboardingProgram get editable =>
      draft ??
      published.copyWith(version: published.version.next, published: false);

  @override
  List<Object?> get props => [published, draft];
}
