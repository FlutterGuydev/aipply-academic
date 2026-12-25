/// Vazifa holatlari (Jarayon 02). "Muddati o'tgan" saqlanmaydi — muddat va
/// joriy vaqtdan hisoblanadi ([AcademicTask.effectiveStatus]).
enum TaskStatus {
  newTask,
  inProgress,
  inReview,
  rework,
  approved,
  overdue;

  bool get isClosed => this == approved;

  bool canTransitionTo(TaskStatus next) => switch (this) {
    newTask => next == inProgress,
    inProgress => next == inReview,
    inReview => next == approved || next == rework,
    rework => next == inProgress || next == inReview,
    // Muddati o'tgan vazifani ham topshirish mumkin.
    overdue => next == inProgress || next == inReview,
    approved => false,
  };
}

enum TaskPriority { high, medium, low }
