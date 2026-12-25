import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../organization/teacher_level.dart';
import 'content_items.dart' show isValidContentLink;
import 'topics.dart';

/// Mustaqil o'rganish uchun kurs takliflari (TZ 2.2, 5-band; 2.3, 6-band):
/// ustoz foydali kurs topadi va taklif qiladi; pullik bo'lsa akademiya
/// xaridini tasdiqlaydi, tekin bo'lsa darhol o'rganishni boshlaydi.

enum CourseStatus {
  pending,
  approved,
  rejected,
  inProgress,
  completed;

  bool get learnable => this == approved || this == inProgress;
}

enum CourseRule {
  /// Kurs taklifi — assistent va undan yuqori etapdagi ustoz uchun.
  notLearner,

  /// Xaridni faqat akademik rahbar yoki menejer tasdiqlaydi.
  notDecider,

  /// Faqat kutilayotgan taklif bo'yicha qaror qilinadi.
  notPending,

  /// Faqat muallif.
  notOwner,

  /// Kurs hali tasdiqlanmagan (yoki rad etilgan/yakunlangan).
  notLearnable,
}

final class CourseProposal extends Equatable {
  const CourseProposal({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorLevel,
    required this.title,
    required this.platform,
    required this.link,
    required this.topic,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.price,
    this.decidedByName,
    this.decidedAt,
    this.decisionNote,
    this.progress = 0,
    this.takeaway,
    this.completedAt,
  });

  final String id;
  final String authorId;
  final String authorName;
  final TeacherLevel authorLevel;
  final String title;

  /// YouTube, Udemy, Coursera…
  final String platform;
  final String link;

  /// So'mda; null yoki 0 — tekin.
  final int? price;

  /// AI, orkestratsiya, KS…
  final String topic;

  /// Produktga nima foyda beradi.
  final String reason;
  final CourseStatus status;
  final DateTime createdAt;
  final String? decidedByName;
  final DateTime? decidedAt;
  final String? decisionNote;

  /// 0–100.
  final int progress;

  /// Yakunda: nimani o'rgandi, nimani darsga qo'shish mumkin.
  final String? takeaway;
  final DateTime? completedAt;

  bool get isFree => (price ?? 0) == 0;

  CourseProposal copyWith({
    CourseStatus? status,
    String? decidedByName,
    DateTime? decidedAt,
    String? decisionNote,
    int? progress,
    String? takeaway,
    DateTime? completedAt,
  }) => CourseProposal(
    id: id,
    authorId: authorId,
    authorName: authorName,
    authorLevel: authorLevel,
    title: title,
    platform: platform,
    link: link,
    price: price,
    topic: topic,
    reason: reason,
    status: status ?? this.status,
    createdAt: createdAt,
    decidedByName: decidedByName ?? this.decidedByName,
    decidedAt: decidedAt ?? this.decidedAt,
    decisionNote: decisionNote ?? this.decisionNote,
    progress: progress ?? this.progress,
    takeaway: takeaway ?? this.takeaway,
    completedAt: completedAt ?? this.completedAt,
  );

  @override
  List<Object?> get props => [
    id,
    authorId,
    authorName,
    authorLevel,
    title,
    platform,
    link,
    price,
    topic,
    reason,
    status,
    createdAt,
    decidedByName,
    decidedAt,
    decisionNote,
    progress,
    takeaway,
    completedAt,
  ];
}

final class CourseDraft extends Equatable {
  const CourseDraft({
    this.title = '',
    this.platform = '',
    this.link = '',
    this.price,
    this.topic = '',
    this.reason = '',
  });

  final String title;
  final String platform;
  final String link;
  final int? price;
  final String topic;
  final String reason;

  @override
  List<Object?> get props => [title, platform, link, price, topic, reason];
}

abstract interface class CourseProposalRepository {
  Future<Result<List<CourseProposal>>> proposals();

  Future<Result<CourseProposal>> propose(
    CourseDraft draft, {
    required AppUser by,
  });

  Future<Result<CourseProposal>> decide(
    String id, {
    required bool approve,
    String? note,
    required AppUser by,
  });

  Future<Result<CourseProposal>> updateProgress(
    String id,
    int percent, {
    required AppUser by,
  });

  Future<Result<CourseProposal>> complete(
    String id,
    String takeaway, {
    required AppUser by,
  });
}

Map<String, ValidationReason> _text(String field, String? v, int min) {
  final t = v?.trim() ?? '';
  return {
    if (t.isEmpty)
      field: ValidationReason.empty
    else if (t.length < min)
      field: ValidationReason.tooShort,
  };
}

/// Kutilayotganlar birinchi, keyin yangisi.
List<CourseProposal> _sorted(Iterable<CourseProposal> list) =>
    [...list]..sort((a, b) {
      final p = (a.status == CourseStatus.pending ? 0 : 1).compareTo(
        b.status == CourseStatus.pending ? 0 : 1,
      );
      return p != 0 ? p : b.createdAt.compareTo(a.createdAt);
    });

final class GetCourseProposals {
  const GetCourseProposals(this._repo);
  final CourseProposalRepository _repo;

  Future<Result<List<CourseProposal>>> call() async =>
      (await _repo.proposals()).map(_sorted);
}

final class GetMyCourses {
  const GetMyCourses(this._repo);
  final CourseProposalRepository _repo;

  Future<Result<List<CourseProposal>>> call(AppUser me) async =>
      (await _repo.proposals()).map(
        (all) => _sorted(all.where((c) => c.authorId == me.id)),
      );
}

final class ProposeCourse {
  const ProposeCourse(this._repo);
  final CourseProposalRepository _repo;

  static const titleField = 'course.title';
  static const platformField = 'course.platform';
  static const linkField = 'course.link';
  static const priceField = 'course.price';
  static const topicField = 'course.topic';
  static const reasonField = 'course.reason';
  static const titleMin = 5;
  static const reasonMin = 30;

  Future<Result<CourseProposal>> call(
    CourseDraft d, {
    required AppUser by,
  }) async {
    if (!ContentAccess.proposesCourses(by)) {
      return const Result.err(RuleFailure(CourseRule.notLearner));
    }
    final errors = <String, ValidationReason>{
      ..._text(titleField, d.title, titleMin),
      if (d.platform.trim().isEmpty) platformField: ValidationReason.empty,
      if (d.link.trim().isEmpty)
        linkField: ValidationReason.empty
      else if (!isValidContentLink(d.link))
        linkField: ValidationReason.invalidFormat,
      if ((d.price ?? 0) < 0) priceField: ValidationReason.invalidFormat,
      if (d.topic.trim().isEmpty) topicField: ValidationReason.empty,
      ..._text(reasonField, d.reason, reasonMin),
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.propose(d, by: by);
  }
}

final class DecideCourseProposal {
  const DecideCourseProposal(this._repo);
  final CourseProposalRepository _repo;

  static const noteField = 'course.note';
  static const noteMin = 10;

  Future<Result<CourseProposal>> call(
    String id, {
    required bool approve,
    String? note,
    required AppUser by,
  }) async {
    if (!ContentAccess.decidesCourses(by)) {
      return const Result.err(RuleFailure(CourseRule.notDecider));
    }
    final all = await _repo.proposals();
    if (all.failureOrNull case final f?) return Result.err(f);
    final c = all.valueOrNull!.where((c) => c.id == id).firstOrNull;
    if (c == null) return const Result.err(NotFoundFailure());
    if (c.status != CourseStatus.pending) {
      return const Result.err(RuleFailure(CourseRule.notPending));
    }
    if (!approve) {
      final errors = _text(noteField, note, noteMin);
      if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    }
    final n = note?.trim();
    return _repo.decide(
      id,
      approve: approve,
      note: n == null || n.isEmpty ? null : n,
      by: by,
    );
  }
}

Future<Result<CourseProposal>> _own(
  CourseProposalRepository repo,
  String id,
  AppUser by,
) async {
  final all = await repo.proposals();
  if (all.failureOrNull case final f?) return Result.err(f);
  final c = all.valueOrNull!.where((c) => c.id == id).firstOrNull;
  if (c == null) return const Result.err(NotFoundFailure());
  if (c.authorId != by.id) {
    return const Result.err(RuleFailure(CourseRule.notOwner));
  }
  if (!c.status.learnable) {
    return const Result.err(RuleFailure(CourseRule.notLearnable));
  }
  return Result.ok(c);
}

final class UpdateCourseProgress {
  const UpdateCourseProgress(this._repo);
  final CourseProposalRepository _repo;

  static const progressField = 'course.progress';

  Future<Result<CourseProposal>> call(
    String id,
    int percent, {
    required AppUser by,
  }) async {
    if (percent < 0 || percent > 100) {
      return const Result.err(
        ValidationFailure(progressField, ValidationReason.invalidFormat),
      );
    }
    final c = await _own(_repo, id, by);
    if (c.failureOrNull case final f?) return Result.err(f);
    return _repo.updateProgress(id, percent, by: by);
  }
}

final class CompleteCourse {
  const CompleteCourse(this._repo);
  final CourseProposalRepository _repo;

  static const takeawayField = 'course.takeaway';
  static const takeawayMin = 30;

  Future<Result<CourseProposal>> call(
    String id,
    String takeaway, {
    required AppUser by,
  }) async {
    final errors = _text(takeawayField, takeaway, takeawayMin);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final c = await _own(_repo, id, by);
    if (c.failureOrNull case final f?) return Result.err(f);
    return _repo.complete(id, takeaway.trim(), by: by);
  }
}
