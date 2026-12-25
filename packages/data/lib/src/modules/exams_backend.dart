import 'package:domain/domain.dart';

import '../demo/demo_exams.dart';
import '../demo/demo_store.dart';

/// Imtihon (har 2 oyda, 3 urinish), loyiha (Project), dars intizomi
/// (kirish-chiqish): repository'lar (Abstract Factory'ning bo'lagi).
/// [Backend.exams] orqali olinadi; Firebase ulanganda shu interfeys almashadi.
abstract interface class ExamsBackend {
  ExamRepository get exams;
  ProjectRepository get projects;
  CheckInRepository get checkIns;
}

Future<T> _delay<T>(T Function() body) =>
    Future.delayed(DemoStore.latency, body);

final class DemoExamsBackend implements ExamsBackend {
  DemoExamsBackend(DemoStore store) : _data = DemoExams(store);

  final DemoExams _data;

  @override
  late final ExamRepository exams = _DemoExamRepository(_data);
  @override
  late final ProjectRepository projects = _DemoProjectRepository(_data);
  @override
  late final CheckInRepository checkIns = _DemoCheckInRepository(_data);
}

final class _DemoExamRepository implements ExamRepository {
  _DemoExamRepository(this._data);
  final DemoExams _data;

  @override
  Future<Result<List<ExamCandidate>>> candidates() =>
      _delay(() => Result.ok(_data.candidates));

  @override
  Future<Result<List<StageExam>>> exams() =>
      _delay(() => Result.ok(_data.exams));

  @override
  Future<Result<StageExam>> schedule(NewStageExam e, {required AppUser by}) =>
      _delay(() => _data.schedule(e, by));

  @override
  Future<Result<StageExam>> recordResult(
    String examId,
    ExamAttempt attempt, {
    required AppUser by,
  }) => _delay(() => _data.recordResult(examId, attempt, by));

  @override
  Future<Result<StageExam>> cancel(String examId, {required AppUser by}) =>
      _delay(() => _data.cancel(examId, by));
}

final class _DemoProjectRepository implements ProjectRepository {
  _DemoProjectRepository(this._data);
  final DemoExams _data;

  @override
  Future<Result<List<StageProject>>> projects() =>
      _delay(() => Result.ok(_data.projects));

  @override
  Future<Result<StageProject>> projectById(String id) => _delay(() {
    final p = _data.projectById(id);
    return p == null ? const Result.err(NotFoundFailure()) : Result.ok(p);
  });

  @override
  Future<Result<StageProject>> create(
    NewStageProject p, {
    required bool proposal,
    required AppUser by,
  }) => _delay(() => _data.create(p, proposal, by));

  @override
  Future<Result<StageProject>> approve(
    String id,
    DateTime deadline, {
    required AppUser by,
  }) => _delay(() => _data.approve(id, deadline, by));

  @override
  Future<Result<StageProject>> setMilestone(
    String id,
    int index, {
    required bool done,
    required AppUser by,
  }) => _delay(() => _data.setMilestone(id, index, done));

  @override
  Future<Result<StageProject>> submit(
    String id, {
    required String link,
    required String note,
    required AppUser by,
  }) => _delay(() => _data.submit(id, link, note, by));

  @override
  Future<Result<StageProject>> review(
    String id, {
    required bool accept,
    required String comment,
    required AppUser by,
  }) => _delay(() => _data.review(id, accept, comment, by));
}

final class _DemoCheckInRepository implements CheckInRepository {
  _DemoCheckInRepository(this._data);
  final DemoExams _data;

  @override
  Future<Result<Map<String, LessonCheckIn>>> checkIns(List<Lesson> lessons) =>
      _delay(() => Result.ok(_data.checkIns(lessons)));

  @override
  Future<Result<LessonCheckIn>> checkIn(
    Lesson lesson,
    DateTime at, {
    required AppUser by,
  }) => _delay(() => _data.checkIn(lesson, at, by));
}
