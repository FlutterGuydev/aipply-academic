import '../core/result.dart';
import 'lesson.dart';

abstract interface class LessonRepository {
  /// Ustozning shu kundagi darslari, vaqt bo'yicha tartiblangan.
  Future<Result<List<Lesson>>> lessonsForTeacher(
    String teacherId,
    DateTime day,
  );

  /// Ustozning [from] (kiradi) va [to] (kirmaydi) oralig'idagi darslari.
  Future<Result<List<Lesson>>> lessonsForTeacherBetween(
    String teacherId,
    DateTime from,
    DateTime to,
  );

  /// Filialdagi barcha darslar (admin uchun). [branchId] null — barcha filiallar.
  Future<Result<List<Lesson>>> lessonsOn(DateTime day, {String? branchId});
}
