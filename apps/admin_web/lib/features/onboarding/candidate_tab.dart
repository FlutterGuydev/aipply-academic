import 'package:domain/domain.dart';

/// Nomzod sahifasi bo'limlari. [key] — manzildagi `?tab=` qiymati.
enum CandidateTab {
  stages('bosqichlar', 'Bosqichlar'),
  videos('videolar', 'Videolar'),
  test('test', 'Test natijasi'),
  practical('amaliy', 'Amaliy topshiriq'),
  demo('demo', 'Demo dars'),
  decision('qaror', 'Yakuniy qaror');

  const CandidateTab(this.key, this.label);
  final String key;
  final String label;

  static CandidateTab parse(String? key) =>
      values.where((t) => t.key == key).firstOrNull ?? stages;

  /// Bosqichni ochganda qaysi bo'limga o'tiladi.
  static CandidateTab forStage(StageType type) => switch (type) {
    StageType.videos => videos,
    StageType.test => test,
    StageType.practical => practical,
    StageType.demoLesson || StageType.conclusion => demo,
    StageType.decision => decision,
    StageType.info || StageType.observation || StageType.report => stages,
  };
}
