import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../organization/teacher_level.dart';
import '../teachers/teacher_repository.dart';
import 'engagement_access.dart';
import 'engagement_repository.dart';

/// O'quvchi bahosi (TZ 4.6). Anonim: o'quvchi ismi saqlanmaydi.
/// Hozir admin kiritadi (import); keyin o'quvchi kanali shu modelga yozadi.
final class StudentRating extends Equatable {
  const StudentRating({
    required this.id,
    required this.teacherId,
    required this.groupCode,
    required this.month,
    required this.score,
    required this.createdAt,
    this.comment,
  });

  final String id;
  final String teacherId;
  final String groupCode;

  /// Baho qaysi oy uchun (oyning 1-kuni).
  final DateTime month;

  /// 1..5.
  final int score;
  final String? comment;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    teacherId,
    groupCode,
    month,
    score,
    comment,
    createdAt,
  ];
}

/// Ustoz bahosining yig'indisi.
final class RatingSummary extends Equatable {
  const RatingSummary({
    required this.average,
    required this.count,
    required this.distribution,
    required this.trend,
    required this.recentComments,
  });

  factory RatingSummary.of(List<StudentRating> ratings, DateTime now) {
    final month = EngagementDates.monthOf(now);
    final prev = EngagementDates.previous(month);
    double? avg(Iterable<StudentRating> list) =>
        list.isEmpty ? null : list.fold(0, (s, r) => s + r.score) / list.length;
    final current = avg(ratings.where((r) => r.month == month));
    final before = avg(ratings.where((r) => r.month == prev));
    final sorted = [...ratings]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return RatingSummary(
      average: avg(ratings) ?? 0,
      count: ratings.length,
      distribution: [
        for (var s = 1; s <= 5; s++) ratings.where((r) => r.score == s).length,
      ],
      trend: current != null && before != null ? current - before : null,
      recentComments: [
        for (final r in sorted)
          if (r.comment != null) r,
      ].take(5).toList(),
    );
  }

  static const empty = RatingSummary(
    average: 0,
    count: 0,
    distribution: [0, 0, 0, 0, 0],
    trend: null,
    recentComments: [],
  );

  /// Shu qiymatdan past o'rtacha (kamida [minCount] baho bilan) — ogohlantirish.
  static const lowThreshold = 4.0;
  static const minCount = 5;

  final double average;
  final int count;

  /// 1..5 baholar soni (indeks 0 — "1").
  final List<int> distribution;

  /// Shu oy o'rtachasi − o'tgan oy o'rtachasi; ma'lumot yetmasa null.
  final double? trend;
  final List<StudentRating> recentComments;

  bool get isLow => count >= minCount && average < lowThreshold;

  @override
  List<Object?> get props => [
    average,
    count,
    distribution,
    trend,
    recentComments,
  ];
}

/// Reytingdagi ustoz qatori.
final class TeacherRatingRow extends Equatable {
  const TeacherRatingRow({
    required this.teacherId,
    required this.name,
    required this.initials,
    required this.level,
    required this.branchId,
    required this.summary,
  });

  final String teacherId;
  final String name;
  final String initials;
  final TeacherLevel level;
  final String branchId;
  final RatingSummary summary;

  @override
  List<Object?> get props => [
    teacherId,
    name,
    initials,
    level,
    branchId,
    summary,
  ];
}

final class RatingBoard extends Equatable {
  const RatingBoard({required this.rows, required this.total});

  /// O'rtacha baho bo'yicha kamayish tartibida (bahosizlar oxirida).
  final List<TeacherRatingRow> rows;
  final int total;

  /// Past baholi ustozlar (TZ: o'quv bo'limi e'tiboriga).
  List<TeacherRatingRow> get alerts => [
    for (final r in rows)
      if (r.summary.isLow) r,
  ];

  @override
  List<Object?> get props => [rows, total];
}

final class GetRatingBoard {
  const GetRatingBoard(this._repo, this._teachers, this._clock);

  final EngagementRepository _repo;
  final TeacherRepository _teachers;
  final Clock _clock;

  Future<Result<RatingBoard>> call({String? branchId}) async {
    final (ratingsR, teachersR) = await (
      _repo.ratings(),
      _teachers.teachers(),
    ).wait;
    final failure = ratingsR.failureOrNull ?? teachersR.failureOrNull;
    if (failure != null) return Result.err(failure);
    final now = _clock.now();
    final ratings = ratingsR.valueOrNull!;
    final rows =
        [
          for (final t in teachersR.valueOrNull!)
            if (t.status == TeacherStatus.active &&
                (branchId == null || t.branchId == branchId))
              TeacherRatingRow(
                teacherId: t.id,
                name: t.fullName,
                initials: t.initials,
                level: t.level,
                branchId: t.branchId,
                summary: RatingSummary.of([
                  for (final r in ratings)
                    if (r.teacherId == t.id) r,
                ], now),
              ),
        ]..sort((a, b) {
          if (a.summary.count == 0 || b.summary.count == 0) {
            return b.summary.count.compareTo(a.summary.count);
          }
          final byAvg = b.summary.average.compareTo(a.summary.average);
          return byAvg != 0 ? byAvg : a.name.compareTo(b.name);
        });
    return Result.ok(
      RatingBoard(
        rows: rows,
        total: rows.fold(0, (s, r) => s + r.summary.count),
      ),
    );
  }
}

/// Bitta ustozning bahosi (profil sarlavhasi va ustoz ilovasi).
final class GetTeacherRating {
  const GetTeacherRating(this._repo, this._clock);

  final EngagementRepository _repo;
  final Clock _clock;

  Future<Result<RatingSummary>> call(String teacherId) async =>
      (await _repo.ratings()).map(
        (all) => RatingSummary.of([
          for (final r in all)
            if (r.teacherId == teacherId) r,
        ], _clock.now()),
      );
}

/// Bir guruhdan kelgan baholar to'plami (so'rovnoma natijasi).
final class NewRatingBatch extends Equatable {
  const NewRatingBatch({
    this.teacherId,
    this.groupCode,
    this.scores = const [],
    this.comment,
  });

  final String? teacherId;
  final String? groupCode;
  final List<int> scores;
  final String? comment;

  @override
  List<Object?> get props => [teacherId, groupCode, scores, comment];
}

final class AddStudentRatings {
  const AddStudentRatings(this._repo, this._clock);

  final EngagementRepository _repo;
  final Clock _clock;

  static const teacherField = 'rating-teacher';
  static const groupField = 'rating-group';
  static const scoresField = 'rating-scores';
  static const commentField = 'rating-comment';
  static const commentMax = 300;

  Future<Result<List<StudentRating>>> call(
    NewRatingBatch batch, {
    required AppUser by,
  }) async {
    if (!by.role.canEnterRatings) {
      return const Result.err(PermissionDeniedFailure());
    }
    final comment = batch.comment?.trim();
    final errors = <String, ValidationReason>{
      if (batch.teacherId == null) teacherField: ValidationReason.empty,
      if ((batch.groupCode ?? '').trim().isEmpty)
        groupField: ValidationReason.empty,
      if (batch.scores.isEmpty)
        scoresField: ValidationReason.empty
      else if (batch.scores.any((s) => s < 1 || s > 5))
        scoresField: ValidationReason.invalidFormat,
      if (comment != null && comment.length > commentMax)
        commentField: ValidationReason.invalidFormat,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final now = _clock.now();
    final month = EngagementDates.monthOf(now);
    return _repo.addRatings([
      for (final (i, s) in batch.scores.indexed)
        StudentRating(
          id: '',
          teacherId: batch.teacherId!,
          groupCode: batch.groupCode!.trim(),
          month: month,
          score: s,
          // Izoh to'plamning birinchi bahosiga biriktiriladi.
          comment: i == 0 && (comment?.isNotEmpty ?? false) ? comment : null,
          createdAt: now,
        ),
    ], by: by);
  }
}
