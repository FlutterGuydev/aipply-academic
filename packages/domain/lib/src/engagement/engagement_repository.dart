import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/result.dart';
import 'coins.dart';
import 'culture.dart';
import 'ratings.dart';

/// Topshirilgan vazifa (tanga hisobi uchun).
final class TaskSubmissionRecord extends Equatable {
  const TaskSubmissionRecord({
    required this.taskId,
    required this.teacherId,
    required this.title,
    required this.submittedAt,
    required this.deadline,
  });

  final String taskId;
  final String teacherId;
  final String title;
  final DateTime submittedAt;
  final DateTime deadline;

  @override
  List<Object?> get props => [taskId, teacherId, title, submittedAt, deadline];
}

/// Gamifikatsiya, o'quvchi baholari, madaniyat va networking ma'lumotlari.
/// Darslar va xonalar mavjud repository'lardan olinadi (GetCoinBoard,
/// GetRoomBoard) — bu yerda takrorlanmaydi.
abstract interface class EngagementRepository {
  // Tangalar.
  Future<Result<CoinRules>> coinRules();
  Future<Result<CoinRules>> saveCoinRules(
    CoinRules rules, {
    required AppUser by,
  });

  /// [from] (kiradi) va [to] (kirmaydi) oralig'ida dedlayni bo'lgan va
  /// topshirilgan vazifalar.
  Future<Result<List<TaskSubmissionRecord>>> taskSubmissions(
    DateTime from,
    DateTime to,
  );

  /// Oy uchun tasdiqlangan "Oy ustozi" (bo'lmasa null).
  Future<Result<TeacherOfMonth?>> teacherOfMonth(DateTime month);

  /// Oxirgi tasdiqlangan "Oy ustozi" (ustoz ilovasi banneri uchun).
  Future<Result<TeacherOfMonth?>> latestTeacherOfMonth();
  Future<Result<TeacherOfMonth>> confirmTeacherOfMonth(
    TeacherOfMonth winner, {
    required AppUser by,
  });

  // O'quvchi baholari.
  Future<Result<List<StudentRating>>> ratings();
  Future<Result<List<StudentRating>>> addRatings(
    List<StudentRating> ratings, {
    required AppUser by,
  });

  // Madaniyat.
  Future<Result<Map<CultureKind, CultureDoc>>> cultureDocs();

  /// Hujjat turi → (foydalanuvchi id → tasdiqlagan versiya).
  Future<Result<Map<CultureKind, Map<String, int>>>> cultureAcks();
  Future<Result<CultureDoc>> publishCulture(
    CultureKind kind,
    List<CultureItem> items, {
    required AppUser by,
  });
  Future<Result<void>> acknowledgeCulture(
    CultureKind kind,
    int version, {
    required AppUser by,
  });

  // Networking.
  Future<Result<List<StaffProfile>>> staffDirectory();
  Future<Result<StaffProfile>> updateStaff(
    String id, {
    required String position,
    required String duties,
    required String? telegram,
    required AppUser by,
  });
}
