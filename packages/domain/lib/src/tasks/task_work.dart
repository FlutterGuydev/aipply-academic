import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import 'academic_task.dart';
import 'task_file.dart';
import 'task_repository.dart';
import 'task_status.dart';

/// Vazifa tarixidagi voqea (Jarayon 02: berildi → boshlandi → topshirildi →
/// qaytarildi/tasdiqlandi).
enum TaskEventKind { assigned, started, submitted, returned, approved }

final class TaskEvent extends Equatable {
  const TaskEvent({
    required this.kind,
    required this.byName,
    required this.at,
    this.comment,
    this.files = const [],
  });

  final TaskEventKind kind;
  final String byName;
  final DateTime at;
  final String? comment;

  /// Topshirilganda ustoz biriktirgan fayllar.
  final List<TaskFile> files;

  @override
  List<Object?> get props => [kind, byName, at, comment, files];
}

/// Vazifa sahifasi uchun to'liq ma'lumot.
final class TaskDetail extends Equatable {
  const TaskDetail({
    required this.task,
    required this.assignedByName,
    required this.assignedAt,
    this.requirements = const [],
    this.materials = const [],
    this.history = const [],
  });

  final AcademicTask task;
  final String assignedByName;
  final DateTime assignedAt;

  /// "Talablar" — nimani topshirish kerakligi, band-band.
  final List<String> requirements;

  /// Admin biriktirgan materiallar.
  final List<TaskFile> materials;

  /// Eski voqea birinchi.
  final List<TaskEvent> history;

  /// Oxirgi qaytarish: ustoz nimani tuzatishi kerakligini ko'radi.
  TaskEvent? get lastReturn =>
      history.lastWhereOrNull((e) => e.kind == TaskEventKind.returned);

  TaskEvent? get lastSubmission =>
      history.lastWhereOrNull((e) => e.kind == TaskEventKind.submitted);

  /// Necha marta topshirilgan (1-urinish, 2-urinish ...).
  int get submissionCount =>
      history.where((e) => e.kind == TaskEventKind.submitted).length;

  TaskDetail copyWith({AcademicTask? task, List<TaskEvent>? history}) =>
      TaskDetail(
        task: task ?? this.task,
        assignedByName: assignedByName,
        assignedAt: assignedAt,
        requirements: requirements,
        materials: materials,
        history: history ?? this.history,
      );

  @override
  List<Object?> get props => [
    task,
    assignedByName,
    assignedAt,
    requirements,
    materials,
    history,
  ];
}

extension<T> on List<T> {
  T? lastWhereOrNull(bool Function(T) test) {
    for (var i = length - 1; i >= 0; i--) {
      if (test(this[i])) return this[i];
    }
    return null;
  }
}

/// Vazifalar sahifasining uch bo'limi.
enum TaskBucket { active, inReview, done }

final class TaskBoard extends Equatable {
  const TaskBoard({
    required this.active,
    required this.inReview,
    required this.done,
    required this.now,
  });

  /// Ochiq vazifalar: muddati o'tganlari birinchi, keyin muddat bo'yicha.
  final List<AcademicTask> active;
  final List<AcademicTask> inReview;

  /// Tasdiqlanganlar, oxirgisi birinchi.
  final List<AcademicTask> done;
  final DateTime now;

  List<AcademicTask> of(TaskBucket b) => switch (b) {
    TaskBucket.active => active,
    TaskBucket.inReview => inReview,
    TaskBucket.done => done,
  };

  int get overdueCount =>
      active.where((t) => t.effectiveStatus(now) == TaskStatus.overdue).length;

  @override
  List<Object?> get props => [active, inReview, done, now];
}

/// Ustozning barcha vazifalari, bo'limlarga ajratilgan.
final class GetTaskBoard {
  const GetTaskBoard(this._repo, this._clock);
  final TaskRepository _repo;
  final Clock _clock;

  Future<Result<TaskBoard>> call(String teacherId) async {
    final now = _clock.now();
    return (await _repo.tasksForTeacher(teacherId)).map((tasks) {
      final active = <AcademicTask>[];
      final review = <AcademicTask>[];
      final done = <AcademicTask>[];
      for (final t in tasks) {
        switch (t.effectiveStatus(now)) {
          case TaskStatus.approved:
            done.add(t);
          case TaskStatus.inReview:
            review.add(t);
          case _:
            active.add(t);
        }
      }
      int overdueFirst(AcademicTask a, AcademicTask b) {
        final ao = a.effectiveStatus(now) == TaskStatus.overdue;
        final bo = b.effectiveStatus(now) == TaskStatus.overdue;
        if (ao != bo) return ao ? -1 : 1;
        return a.deadline.compareTo(b.deadline);
      }

      return TaskBoard(
        active: active..sort(overdueFirst),
        inReview: review..sort((a, b) => a.deadline.compareTo(b.deadline)),
        done: done..sort((a, b) => b.deadline.compareTo(a.deadline)),
        now: now,
      );
    });
  }
}

final class GetTaskDetail {
  const GetTaskDetail(this._repo);
  final TaskRepository _repo;

  Future<Result<TaskDetail>> call(String taskId) => _repo.task(taskId);
}

/// "Boshlash": Yangi (yoki muddati o'tgan yangi) → Bajarilmoqda.
final class StartTask {
  const StartTask(this._repo, this._clock);
  final TaskRepository _repo;
  final Clock _clock;

  Future<Result<TaskDetail>> call(AcademicTask task, {required AppUser by}) {
    final status = task.effectiveStatus(_clock.now());
    if (!status.canTransitionTo(TaskStatus.inProgress)) {
      return Future.value(
        Result.err(InvalidTransitionFailure(status, TaskStatus.inProgress)),
      );
    }
    return _repo.start(task.id, by: by);
  }
}

/// Natijani tekshiruvga yuborish.
///
/// Qoidalar: kamida bitta fayl; fayl 20 MB dan oshmaydi; qayta ishlashdan
/// keyin nima tuzatilgani izohda yoziladi.
/// Ikki marta bosish ikkinchi topshiriq yaratmaydi: holat allaqachon
/// "Tekshiruvda" bo'lsa, o'tish rad etiladi.
final class SubmitTask {
  const SubmitTask(this._repo, this._clock);
  final TaskRepository _repo;
  final Clock _clock;

  static const filesField = 'taskFiles';
  static const commentField = 'taskComment';
  static const reworkCommentMin = 10;
  static const commentMax = 1000;

  /// UI ham shu tekshiruvdan foydalanadi (bitta qoida — bitta joy).
  Map<String, ValidationReason> validate(
    AcademicTask task, {
    required List<TaskFile> files,
    required String comment,
  }) {
    final text = comment.trim();
    final rework = task.status == TaskStatus.rework;
    return {
      if (files.isEmpty)
        filesField: ValidationReason.empty
      else if (files.any((f) => f.tooLarge))
        filesField: ValidationReason.invalidFormat,
      if (rework && text.isEmpty)
        commentField: ValidationReason.empty
      else if (rework && text.length < reworkCommentMin)
        commentField: ValidationReason.tooShort
      else if (text.length > commentMax)
        commentField: ValidationReason.invalidFormat,
    };
  }

  Future<Result<TaskDetail>> call(
    AcademicTask task, {
    required AppUser by,
    required List<TaskFile> files,
    required String comment,
  }) {
    final status = task.effectiveStatus(_clock.now());
    if (!status.canTransitionTo(TaskStatus.inReview)) {
      return Future.value(
        Result.err(InvalidTransitionFailure(status, TaskStatus.inReview)),
      );
    }
    final errors = validate(task, files: files, comment: comment);
    if (errors.isNotEmpty) {
      return Future.value(Result.err(InvalidFormFailure(errors)));
    }
    final text = comment.trim();
    return _repo.submit(
      task.id,
      by: by,
      files: files,
      comment: text.isEmpty ? null : text,
    );
  }
}
