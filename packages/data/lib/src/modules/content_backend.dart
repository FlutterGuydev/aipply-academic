import 'package:domain/domain.dart';

import '../demo/demo_content.dart';
import '../demo/demo_store.dart';

/// Dars materiallari va video darsliklar (mavzu taqsimoti, master
/// tekshiruvi), treninglar, kurs takliflari: repository'lar (Abstract
/// Factory'ning bo'lagi). [Backend.content] orqali olinadi.
abstract interface class ContentBackend {
  ContentRepository get content;
  TrainingRepository get trainings;
  CourseProposalRepository get courses;
}

Future<T> _delay<T>(T Function() body) =>
    Future.delayed(DemoStore.latency, body);

final class DemoContentBackend implements ContentBackend {
  DemoContentBackend(DemoStore store) : _data = DemoContent(store);

  final DemoContent _data;

  @override
  late final ContentRepository content = _DemoContentRepository(_data);
  @override
  late final TrainingRepository trainings = _DemoTrainingRepository(_data);
  @override
  late final CourseProposalRepository courses = _DemoCourseRepository(_data);
}

final class _DemoContentRepository implements ContentRepository {
  _DemoContentRepository(this._d);
  final DemoContent _d;

  @override
  Future<Result<List<ContentPerson>>> producers() =>
      _delay(() => Result.ok(_d.producers));

  @override
  Future<Result<Map<String, List<ContentTopic>>>> topicOverrides(
    DateTime weekStart,
  ) => _delay(() => Result.ok(_d.overridesOf(weekStart)));

  @override
  Future<Result<List<ContentItem>>> items() =>
      _delay(() => Result.ok(_d.items));

  @override
  Future<Result<ContentItem>> save(
    ContentDraft draft,
    DateTime weekStart, {
    required AppUser by,
  }) => _delay(() => _d.save(draft, weekStart, by));

  @override
  Future<Result<ContentItem>> submit(String id, {required AppUser by}) =>
      _delay(() => _d.submit(id, by));

  @override
  Future<Result<ContentItem>> review(
    String id,
    ContentReviewInput input, {
    required AppUser by,
  }) => _delay(() => _d.review(id, input, by));

  @override
  Future<Result<void>> setTopics(
    String teacherId,
    DateTime weekStart,
    List<ContentTopic> topics, {
    required AppUser by,
  }) => _delay(() => _d.setTopics(teacherId, weekStart, topics, by));
}

final class _DemoTrainingRepository implements TrainingRepository {
  _DemoTrainingRepository(this._d);
  final DemoContent _d;

  @override
  Future<Result<List<Training>>> trainings() =>
      _delay(() => Result.ok(_d.trainings));

  @override
  Future<Result<List<ContentPerson>>> hosts() =>
      _delay(() => Result.ok(_d.hosts));

  @override
  Future<Result<Training>> schedule(
    TrainingDraft draft, {
    required AppUser by,
  }) => _delay(() => _d.schedule(draft, by));

  @override
  Future<Result<Training>> markAttendance(
    String id,
    Set<String> attended, {
    required AppUser by,
  }) => _delay(() => _d.markAttendance(id, attended, by));

  @override
  Future<Result<Training>> leaveFeedback(
    String id,
    int rating,
    String? note, {
    required AppUser by,
  }) => _delay(() => _d.feedback(id, rating, note, by));

  @override
  Future<Result<Training>> cancel(
    String id,
    String reason, {
    required AppUser by,
  }) => _delay(() => _d.cancel(id, reason, by));
}

final class _DemoCourseRepository implements CourseProposalRepository {
  _DemoCourseRepository(this._d);
  final DemoContent _d;

  @override
  Future<Result<List<CourseProposal>>> proposals() =>
      _delay(() => Result.ok(_d.courses));

  @override
  Future<Result<CourseProposal>> propose(
    CourseDraft draft, {
    required AppUser by,
  }) => _delay(() => _d.propose(draft, by));

  @override
  Future<Result<CourseProposal>> decide(
    String id, {
    required bool approve,
    String? note,
    required AppUser by,
  }) => _delay(() => _d.decide(id, approve, note, by));

  @override
  Future<Result<CourseProposal>> updateProgress(
    String id,
    int percent, {
    required AppUser by,
  }) => _delay(() => _d.progress(id, percent, by));

  @override
  Future<Result<CourseProposal>> complete(
    String id,
    String takeaway, {
    required AppUser by,
  }) => _delay(() => _d.complete(id, takeaway, by));
}
