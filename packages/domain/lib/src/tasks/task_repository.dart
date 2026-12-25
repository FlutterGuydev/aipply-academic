import '../auth/app_user.dart';
import '../core/result.dart';
import 'academic_task.dart';
import 'task_file.dart';
import 'task_work.dart';

abstract interface class TaskRepository {
  /// Ustozga berilgan, hali yopilmagan va yaqinda yopilgan vazifalar.
  Future<Result<List<AcademicTask>>> tasksForTeacher(String teacherId);

  Future<Result<TaskDetail>> task(String taskId);

  /// Bajarilmoqda holatiga o'tkazadi va tarixga yozadi.
  Future<Result<TaskDetail>> start(String taskId, {required AppUser by});

  /// Tekshiruvga yuboradi. Server ham holatni qayta tekshiradi — ikki marta
  /// yuborilsa ikkinchisi rad etiladi.
  Future<Result<TaskDetail>> submit(
    String taskId, {
    required AppUser by,
    required List<TaskFile> files,
    String? comment,
  });
}
