/// Dars holatlari — ikkala mahsulotda bir xil so'zlar bilan ko'rsatiladi.
///
/// Asosiy oqim: Rejalashtirilgan → Tayyorlanmoqda → Dars ketmoqda →
/// Hisobot kutilmoqda → Tugadi.
/// Alohida holatlar: O'rinbosar kerak, Bekor qilingan.
enum LessonStatus {
  planned,
  preparing,
  inProgress,
  awaitingReport,
  finished,
  substituteNeeded,
  cancelled;

  bool get isFinal => this == finished || this == cancelled;

  /// Jarayon 03 (tayyorgarlik va hisobot) va Jarayon 06 (o'rinbosar) qoidalari.
  bool canTransitionTo(LessonStatus next) => switch (this) {
    planned => const {preparing, substituteNeeded, cancelled}.contains(next),
    preparing => const {inProgress, substituteNeeded, cancelled}.contains(next),
    inProgress => next == awaitingReport,
    awaitingReport => next == finished,
    // O'rinbosar qabul qilsa — dars yana rejalashtirilgan bo'ladi.
    substituteNeeded => const {planned, cancelled}.contains(next),
    finished || cancelled => false,
  };
}
