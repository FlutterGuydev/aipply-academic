import 'package:equatable/equatable.dart';

import '../core/failure.dart';
import '../core/result.dart';
import 'task_status.dart';

final class AcademicTask extends Equatable {
  const AcademicTask({
    required this.id,
    required this.title,
    required this.deadline,
    required this.status,
    required this.priority,
    required this.assigneeId,
    this.description,
  });

  final String id;
  final String title;
  final String? description;
  final DateTime deadline;

  /// Saqlangan holat. Ko'rsatish uchun [effectiveStatus] dan foydalaning.
  final TaskStatus status;
  final TaskPriority priority;
  final String assigneeId;

  TaskStatus effectiveStatus(DateTime now) {
    final open =
        status == TaskStatus.newTask ||
        status == TaskStatus.inProgress ||
        status == TaskStatus.rework;
    return open && now.isAfter(deadline) ? TaskStatus.overdue : status;
  }

  Result<AcademicTask> transitionTo(TaskStatus next, {required DateTime now}) {
    final current = effectiveStatus(now);
    if (next == TaskStatus.overdue || !current.canTransitionTo(next)) {
      return Result.err(InvalidTransitionFailure(current, next));
    }
    return Result.ok(
      AcademicTask(
        id: id,
        title: title,
        description: description,
        deadline: deadline,
        status: next,
        priority: priority,
        assigneeId: assigneeId,
      ),
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    deadline,
    status,
    priority,
    assigneeId,
  ];
}
