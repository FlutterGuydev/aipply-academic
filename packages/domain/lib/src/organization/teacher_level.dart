/// Ustoz etaplari (docs/tz-etaplar.md, 1-bo'lim): Kandidat → Assistent →
/// O'qituvchi → Master → Diktator → Diktator Level 2.
enum TeacherLevel {
  candidate(
    1,
    title: 'Kandidat',
    maxGroups: 0,
    durationDays: 14,
    salary: 0,
    testCadence: TestCadence.daily,
  ),
  assistant(
    2,
    title: 'Assistent',
    maxGroups: 3,
    durationDays: 60,
    salary: 4000000,
  ),
  teacher(
    3,
    title: "O'qituvchi",
    maxGroups: 6,
    durationDays: 180,
    salary: 7000000,
    examEveryDays: 60,
    requiresProject: true,
  ),
  master(
    4,
    title: 'Master',
    maxGroups: 6,
    durationDays: 180,
    salary: 8500000,
    examEveryDays: 60,
    requiresProject: true,
  ),
  dictator(
    5,
    title: 'Diktator',
    maxGroups: 6,
    durationDays: 180,
    salary: 11000000,
    examEveryDays: 60,
  ),
  dictatorPro(6, title: 'Diktator Level 2', maxGroups: 6, salaryUsd: 1000);

  const TeacherLevel(
    this.rank, {
    required this.title,
    required this.maxGroups,
    this.durationDays,
    this.salary,
    this.salaryUsd,
    this.testCadence = TestCadence.weekly,
    this.examEveryDays,
    this.requiresProject = false,
  });

  /// 1..6 — "1-etap" … "6-etap".
  final int rank;

  /// Etap nomi (5–6-etap nomlari vaqtincha, TZ 6-bo'lim).
  final String title;

  /// Shu etapda ustozga biriktirilishi mumkin bo'lgan guruhlar soni.
  final int maxGroups;

  /// Etap davomiyligi (kun). O'qituvchi uchun — eng ko'pi; oxirgisida yo'q.
  final int? durationDays;

  /// Oylik (so'm); oxirgi etapda — [salaryUsd].
  final int? salary;
  final int? salaryUsd;

  /// Kandidat har kuni, qolganlar har hafta test yechadi.
  final TestCadence testCadence;

  /// Keyingi etapga imtihon oralig'i (har 2 oyda), bo'lmasa — null.
  final int? examEveryDays;

  /// Keyingi etapga o'tish uchun loyiha (Project) talab qilinadi.
  final bool requiresProject;

  TeacherLevel? get next =>
      rank < TeacherLevel.values.length ? TeacherLevel.values[rank] : null;

  bool canLeadGroups(int count) => count <= maxGroups;
}

enum TestCadence { daily, weekly }

/// Ustozning tizimdagi holati.
enum TeacherStatus { onboarding, active, inactive, archived }
