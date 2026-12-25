import 'package:domain/domain.dart';

import '../demo/demo_kpi.dart';
import '../demo/demo_quality.dart';
import '../demo/demo_store.dart';

/// Vazifalar (admin), Sifat nazorati, KPI modullari repository'lari (Abstract
/// Factory'ning bo'lagi). [Backend.quality] orqali olinadi; Firebase
/// ulanganda shu interfeys almashadi.
abstract interface class QualityBackend {
  TaskAdminRepository get taskAdmin;
  ObservationRepository get observations;
  KpiRepository get kpi;

  /// Ustoz ilovasi: o'z baholashlari, qabul qilish va e'tiroz.
  MyEvaluationsRepository get myEvaluations;
}

final class DemoQualityBackend implements QualityBackend {
  DemoQualityBackend(this._store);

  final DemoStore _store;

  @override
  late final TaskAdminRepository taskAdmin = DemoTaskAdminRepository(_store);

  /// Admin va ustoz bir xil kuzatuvlar ro'yxati bilan ishlaydi.
  // Darhol yuklanadi: e'tiroz bildirilgan baholash ustoz profiliga ham tushadi.
  late final DemoObservations _observations = DemoObservations(_store)..all;

  @override
  late final ObservationRepository observations = DemoObservationRepository(
    _observations,
  );
  @override
  late final KpiRepository kpi = DemoKpiRepository(DemoKpi(_store));
  @override
  late final MyEvaluationsRepository myEvaluations =
      DemoMyEvaluationsRepository(_observations);
}

Future<T> _delay<T>(T Function() body) =>
    Future.delayed(DemoStore.latency, body);

final class DemoTaskAdminRepository implements TaskAdminRepository {
  DemoTaskAdminRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<List<TaskRow>>> allTasks() => _delay(
    () => Result.ok([for (final t in _store.tasks) _store.taskBook.row(t)]),
  );

  @override
  Future<Result<List<AcademicTask>>> create(
    NewTask task, {
    required AppUser by,
  }) => _delay(() {
    final created = <AcademicTask>[];
    for (final id in task.assigneeIds) {
      final teacher = _store.teachers.byId(id);
      if (teacher == null) return const Result.err(NotFoundFailure());
      final t = _store.taskBook.add(
        AcademicTask(
          id: 't_n${_store.tasks.length}_$id',
          title: task.title,
          description: task.description.isEmpty ? null : task.description,
          deadline: task.deadline!,
          status: TaskStatus.newTask,
          priority: task.priority,
          assigneeId: id,
        ),
        by: by,
        requirements: task.requirements,
      );
      created.add(t);
      _store.teachers.log(id, 'Yangi vazifa berildi', task.title);
      if (id == _store.madina.id) {
        _store.notifications.insert(
          0,
          AppNotification(
            id: 'n_${t.id}',
            kind: NotificationKind.task,
            title: 'Yangi vazifa',
            body: task.title,
            createdAt: _store.now,
            isRead: false,
          ),
        );
      }
    }
    _store.audit.record(
      by,
      AuditArea.tasks,
      'Vazifa berdi',
      task.title,
      details: created.length == 1
          ? _store.teachers.byId(created.first.assigneeId)?.fullName
          : '${created.length} ustoz',
    );
    return Result.ok(created);
  });

  String _target(String taskId) {
    final t = _store.tasks.where((t) => t.id == taskId).firstOrNull;
    if (t == null) return taskId;
    final who = _store.teachers.byId(t.assigneeId)?.fullName;
    return who == null ? t.title : '${t.title}, $who';
  }

  @override
  Future<Result<TaskDetail>> approve(
    String taskId, {
    required AppUser by,
    String? comment,
  }) => _delay(() {
    final r = _store.taskBook.transition(
      taskId,
      TaskStatus.approved,
      TaskEvent(
        kind: TaskEventKind.approved,
        byName: by.fullName,
        at: _store.now,
        comment: comment,
      ),
    );
    if (r.isOk) {
      _store.audit.record(
        by,
        AuditArea.tasks,
        'Vazifani tasdiqladi',
        _target(taskId),
        details: comment,
      );
    }
    return r;
  });

  @override
  Future<Result<TaskDetail>> returnForRework(
    String taskId, {
    required AppUser by,
    required String comment,
  }) => _delay(() {
    final r = _store.taskBook.transition(
      taskId,
      TaskStatus.rework,
      TaskEvent(
        kind: TaskEventKind.returned,
        byName: by.fullName,
        at: _store.now,
        comment: comment,
      ),
    );
    if (r.isOk) {
      _store.audit.record(
        by,
        AuditArea.tasks,
        'Vazifani qayta ishlashga qaytardi',
        _target(taskId),
        details: comment,
      );
    }
    return r;
  });

  @override
  Future<Result<TaskDetail>> extendDeadline(
    String taskId, {
    required AppUser by,
    required DateTime deadline,
    required String reason,
  }) => _delay(() {
    final r = _store.taskBook.setDeadline(taskId, deadline);
    if (r.valueOrNull case final d?) {
      final when =
          '${deadline.day.toString().padLeft(2, '0')}.'
          '${deadline.month.toString().padLeft(2, '0')}.${deadline.year}';
      _store.teachers.log(
        d.task.assigneeId,
        'Vazifa muddati uzaytirildi',
        '${d.task.title}, $when gacha',
      );
      _store.audit.record(
        by,
        AuditArea.tasks,
        'Muddatni uzaytirdi',
        _target(taskId),
        details: '$when gacha. Sabab: $reason',
      );
    }
    return r;
  });
}

final class DemoObservationRepository implements ObservationRepository {
  DemoObservationRepository(this._data);
  final DemoObservations _data;

  @override
  Future<Result<List<Observation>>> observations() =>
      _delay(() => Result.ok(_data.all));

  @override
  Future<Result<ObservationOptions>> options() =>
      _delay(() => Result.ok(_data.options()));

  @override
  Future<Result<Observation>> schedule(
    NewObservation observation, {
    required AppUser by,
  }) => _delay(() => _data.schedule(observation, by));

  @override
  Future<Result<Observation>> evaluate(
    String id, {
    required Map<ObservationCriterion, int> marks,
    required String comment,
    required AppUser by,
  }) => _delay(() => _data.evaluate(id, marks, comment, by));

  @override
  Future<Result<Observation>> resolveAppeal(
    String id, {
    required AppealDecision decision,
    int? newScore,
    required String comment,
    required AppUser by,
  }) => _delay(() => _data.resolveAppeal(id, decision, newScore, comment, by));
}

final class DemoMyEvaluationsRepository implements MyEvaluationsRepository {
  DemoMyEvaluationsRepository(this._data);
  final DemoObservations _data;

  @override
  Future<Result<List<Observation>>> evaluationsOf(String teacherId) =>
      _delay(() => Result.ok(_data.ofTeacher(teacherId)));

  @override
  Future<Result<Observation>> accept(String id, {required AppUser by}) =>
      _delay(() => _data.accept(id, by));

  @override
  Future<Result<Observation>> appeal(
    String id,
    String reason, {
    required AppUser by,
  }) => _delay(() => _data.appeal(id, reason, by));
}

final class DemoKpiRepository implements KpiRepository {
  DemoKpiRepository(this._data);
  final DemoKpi _data;

  @override
  Future<Result<List<DateTime>>> months() =>
      _delay(() => Result.ok(_data.months()));

  @override
  Future<Result<KpiMonth>> month(DateTime month) =>
      _delay(() => Result.ok(_data.month(month)));

  @override
  Future<Result<KpiSettings>> settings() =>
      _delay(() => Result.ok(_data.settings()));

  @override
  Future<Result<KpiWeightsProposal>> proposeWeights(
    KpiWeights weights, {
    String? note,
    required AppUser by,
  }) => _delay(() => _data.propose(weights, note, by));

  @override
  Future<Result<KpiWeightsProposal>> decideWeights(
    String proposalId, {
    required bool approve,
    String? comment,
    required AppUser by,
  }) => _delay(() => _data.decide(proposalId, approve, comment, by));

  @override
  Future<Result<List<KpiAppeal>>> appeals() =>
      _delay(() => Result.ok(_data.appeals()));

  @override
  Future<Result<KpiAppeal>> resolveAppeal(
    String appealId, {
    required bool accept,
    double? newScore,
    required String comment,
    required AppUser by,
  }) => _delay(() => _data.resolve(appealId, accept, newScore, comment, by));
}
