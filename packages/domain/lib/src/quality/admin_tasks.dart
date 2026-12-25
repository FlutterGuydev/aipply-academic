import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../tasks/academic_task.dart';
import '../tasks/task_status.dart';
import '../tasks/task_work.dart';
import 'quality_access.dart';

/// Admin ro'yxatidagi bitta vazifa: kimga berilgan, kim bergan.
final class TaskRow extends Equatable {
  const TaskRow({
    required this.task,
    required this.assigneeName,
    required this.branchId,
    required this.assignedByName,
    required this.assignedAt,
  });

  final AcademicTask task;
  final String assigneeName;
  final String branchId;
  final String assignedByName;
  final DateTime assignedAt;

  @override
  List<Object?> get props => [
    task,
    assigneeName,
    branchId,
    assignedByName,
    assignedAt,
  ];
}

/// Vazifalar sahifasining tablari.
enum AdminTaskTab {
  all,
  overdue,
  inReview,
  active,
  approved;

  bool matches(TaskStatus s) => switch (this) {
    all => true,
    overdue => s == TaskStatus.overdue,
    inReview => s == TaskStatus.inReview,
    active =>
      s == TaskStatus.newTask ||
          s == TaskStatus.inProgress ||
          s == TaskStatus.rework,
    approved => s == TaskStatus.approved,
  };
}

/// Qidiruv (vazifa nomi yoki ustoz), ustoz va filial bo'yicha filtr.
final class AdminTaskFilter extends Equatable {
  const AdminTaskFilter({this.query = '', this.assigneeId, this.branchId});

  final String query;
  final String? assigneeId;
  final String? branchId;

  bool matches(TaskRow r) {
    if (branchId != null && r.branchId != branchId) return false;
    if (assigneeId != null && r.task.assigneeId != assigneeId) return false;
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return r.task.title.toLowerCase().contains(q) ||
        r.assigneeName.toLowerCase().contains(q);
  }

  AdminTaskFilter copyWith({
    String? query,
    String? Function()? assigneeId,
    String? Function()? branchId,
  }) => AdminTaskFilter(
    query: query ?? this.query,
    assigneeId: assigneeId != null ? assigneeId() : this.assigneeId,
    branchId: branchId != null ? branchId() : this.branchId,
  );

  @override
  List<Object?> get props => [query, assigneeId, branchId];
}

/// Barcha vazifalar va ulardan hisoblangan ko'rsatkichlar.
final class TaskOverview extends Equatable {
  const TaskOverview({required this.rows, required this.now});

  final List<TaskRow> rows;
  final DateTime now;

  TaskStatus statusOf(TaskRow r) => r.task.effectiveStatus(now);

  /// Tab bo'yicha: muddati o'tganlari birinchi, keyin muddat bo'yicha;
  /// tasdiqlanganlar — oxirgisi birinchi.
  List<TaskRow> of(
    AdminTaskTab tab, [
    AdminTaskFilter filter = const AdminTaskFilter(),
  ]) {
    final list = rows
        .where((r) => tab.matches(statusOf(r)) && filter.matches(r))
        .toList();
    int rank(TaskRow r) => switch (statusOf(r)) {
      TaskStatus.overdue => 0,
      TaskStatus.approved => 2,
      _ => 1,
    };
    list.sort((a, b) {
      final ra = rank(a), rb = rank(b);
      if (ra != rb) return ra.compareTo(rb);
      return ra == 2
          ? b.task.deadline.compareTo(a.task.deadline)
          : a.task.deadline.compareTo(b.task.deadline);
    });
    return list;
  }

  int count(
    AdminTaskTab tab, [
    AdminTaskFilter filter = const AdminTaskFilter(),
  ]) => rows.where((r) => tab.matches(statusOf(r)) && filter.matches(r)).length;

  /// Muddati 24 soatdan ko'proq o'tganlar.
  int overdueOverDay([AdminTaskFilter filter = const AdminTaskFilter()]) => rows
      .where(
        (r) =>
            filter.matches(r) &&
            statusOf(r) == TaskStatus.overdue &&
            now.difference(r.task.deadline) > const Duration(hours: 24),
      )
      .length;

  /// Kutilayotgan: ochiq yoki tekshiruvda, muddati o'tmagan.
  int pending([AdminTaskFilter filter = const AdminTaskFilter()]) =>
      rows.where((r) {
        final s = statusOf(r);
        return filter.matches(r) &&
            s != TaskStatus.overdue &&
            s != TaskStatus.approved;
      }).length;

  /// Kutilayotganlardan bugun tugaydiganlari.
  int dueToday([AdminTaskFilter filter = const AdminTaskFilter()]) =>
      rows.where((r) {
        final s = statusOf(r);
        return filter.matches(r) &&
            s != TaskStatus.overdue &&
            s != TaskStatus.approved &&
            r.task.deadline.isSameDay(now);
      }).length;

  @override
  List<Object?> get props => [rows, now];
}

/// "+ Vazifa yaratish" formasi: har bir ustozga alohida vazifa yaratiladi.
final class NewTask extends Equatable {
  const NewTask({
    required this.title,
    required this.assigneeIds,
    required this.deadline,
    this.description = '',
    this.requirements = const [],
    this.priority = TaskPriority.medium,
  });

  final String title;
  final String description;
  final List<String> requirements;
  final List<String> assigneeIds;
  final DateTime? deadline;
  final TaskPriority priority;

  @override
  List<Object?> get props => [
    title,
    description,
    requirements,
    assigneeIds,
    deadline,
    priority,
  ];
}

abstract interface class TaskAdminRepository {
  /// Barcha ustozlarning vazifalari.
  Future<Result<List<TaskRow>>> allTasks();

  /// Har bir ustozga bittadan vazifa; ustoz ilovasida darhol ko'rinadi.
  Future<Result<List<AcademicTask>>> create(
    NewTask task, {
    required AppUser by,
  });

  Future<Result<TaskDetail>> approve(
    String taskId, {
    required AppUser by,
    String? comment,
  });

  Future<Result<TaskDetail>> returnForRework(
    String taskId, {
    required AppUser by,
    required String comment,
  });

  Future<Result<TaskDetail>> extendDeadline(
    String taskId, {
    required AppUser by,
    required DateTime deadline,
    required String reason,
  });
}

final class GetTaskOverview {
  const GetTaskOverview(this._repo, this._clock);
  final TaskAdminRepository _repo;
  final Clock _clock;

  Future<Result<TaskOverview>> call() async => (await _repo.allTasks()).map(
    (rows) => TaskOverview(rows: rows, now: _clock.now()),
  );
}

final class CreateTasks {
  const CreateTasks(this._repo, this._clock);
  final TaskAdminRepository _repo;
  final Clock _clock;

  static const titleField = 'newTaskTitle';
  static const assigneesField = 'newTaskAssignees';
  static const deadlineField = 'newTaskDeadline';
  static const descriptionField = 'newTaskDescription';
  static const titleMin = 3;
  static const descriptionMax = 2000;

  Map<String, ValidationReason> validate(NewTask t) {
    final title = t.title.trim();
    final d = t.deadline;
    return {
      if (title.isEmpty)
        titleField: ValidationReason.empty
      else if (title.length < titleMin)
        titleField: ValidationReason.tooShort,
      if (t.assigneeIds.isEmpty) assigneesField: ValidationReason.empty,
      if (d == null)
        deadlineField: ValidationReason.empty
      else if (!d.isAfter(_clock.now()))
        deadlineField: ValidationReason.inPast,
      if (t.description.trim().length > descriptionMax)
        descriptionField: ValidationReason.invalidFormat,
    };
  }

  Future<Result<List<AcademicTask>>> call(NewTask t, {required AppUser by}) {
    if (!by.role.canAssignTasks) {
      return Future.value(const Result.err(PermissionDeniedFailure()));
    }
    final errors = validate(t);
    if (errors.isNotEmpty) {
      return Future.value(Result.err(InvalidFormFailure(errors)));
    }
    return _repo.create(
      NewTask(
        title: t.title.trim(),
        description: t.description.trim(),
        requirements: [
          for (final r in t.requirements)
            if (r.trim().isNotEmpty) r.trim(),
        ],
        assigneeIds: t.assigneeIds.toSet().toList(),
        deadline: t.deadline,
        priority: t.priority,
      ),
      by: by,
    );
  }
}

/// Topshirilgan vazifani tekshirish: tasdiqlash yoki izoh bilan qaytarish.
final class ReviewTask {
  const ReviewTask(this._repo, this._clock);
  final TaskAdminRepository _repo;
  final Clock _clock;

  static const commentField = 'taskReviewComment';

  Failure? _check(AcademicTask task, AppUser by, TaskStatus next) {
    if (!by.role.canReviewTasks) return const PermissionDeniedFailure();
    final s = task.effectiveStatus(_clock.now());
    if (s != TaskStatus.inReview) return InvalidTransitionFailure(s, next);
    return null;
  }

  Future<Result<TaskDetail>> approve(
    AcademicTask task, {
    required AppUser by,
    String comment = '',
  }) async {
    if (_check(task, by, TaskStatus.approved) case final f?) {
      return Result.err(f);
    }
    final text = comment.trim();
    return _repo.approve(task.id, by: by, comment: text.isEmpty ? null : text);
  }

  /// Izoh majburiy, kamida [qualityCommentMin] belgi: ustoz nimani
  /// tuzatishini bilishi kerak.
  Future<Result<TaskDetail>> returnForRework(
    AcademicTask task, {
    required AppUser by,
    required String comment,
  }) async {
    if (_check(task, by, TaskStatus.rework) case final f?) {
      return Result.err(f);
    }
    final text = comment.trim();
    if (text.isEmpty) {
      return const Result.err(
        ValidationFailure(commentField, ValidationReason.empty),
      );
    }
    if (text.length < qualityCommentMin) {
      return const Result.err(
        ValidationFailure(commentField, ValidationReason.tooShort),
      );
    }
    return _repo.returnForRework(task.id, by: by, comment: text);
  }
}

/// Muddatni uzaytirish: faqat yopilmagan, tekshiruvda bo'lmagan vazifa;
/// yangi muddat kelajakda va avvalgisidan keyin; sabab yoziladi.
final class ExtendTaskDeadline {
  const ExtendTaskDeadline(this._repo, this._clock);
  final TaskAdminRepository _repo;
  final Clock _clock;

  static const deadlineField = 'extendDeadline';
  static const reasonField = 'extendReason';
  static const reasonMin = 10;

  Future<Result<TaskDetail>> call(
    AcademicTask task, {
    required AppUser by,
    required DateTime? deadline,
    required String reason,
  }) async {
    if (!by.role.canAssignTasks) {
      return const Result.err(PermissionDeniedFailure());
    }
    final now = _clock.now();
    final s = task.effectiveStatus(now);
    if (s == TaskStatus.approved || s == TaskStatus.inReview) {
      return Result.err(InvalidTransitionFailure(s, s));
    }
    final text = reason.trim();
    final errors = {
      if (deadline == null)
        deadlineField: ValidationReason.empty
      else if (!deadline.isAfter(now))
        deadlineField: ValidationReason.inPast
      else if (!deadline.isAfter(task.deadline))
        deadlineField: ValidationReason.invalidFormat,
      if (text.isEmpty)
        reasonField: ValidationReason.empty
      else if (text.length < reasonMin)
        reasonField: ValidationReason.tooShort,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.extendDeadline(
      task.id,
      by: by,
      deadline: deadline!,
      reason: text,
    );
  }
}
