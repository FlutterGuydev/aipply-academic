import 'package:domain/domain.dart';

import '../demo/demo_calendar.dart';
import '../demo/demo_curricula.dart';
import '../demo/demo_groups.dart';
import '../demo/demo_store.dart';

/// Guruhlar, O'quv dasturlari, Darslar, Dars jadvali modullari repository'lari
/// (Abstract Factory'ning bo'lagi). [Backend.academic] orqali olinadi;
/// Firebase ulanganda shu interfeys almashadi.
abstract interface class AcademicBackend {
  GroupRepository get groups;
  CurriculumRepository get curricula;
  LessonCalendarRepository get calendar;

  /// Ustoz ilovasi: darsga tayyorgarlik va dars hisoboti (Jarayon 03).
  LessonWorkRepository get lessonWork;
}

Future<T> _delay<T>(T Function() body) =>
    Future.delayed(DemoStore.latency, body);

final class DemoAcademicBackend implements AcademicBackend {
  DemoAcademicBackend(this._store);

  final DemoStore _store;

  late final _curricula = DemoCurricula(_store);
  late final _groups = DemoGroups(_store, _curricula);
  late final _calendar = DemoCalendar(_store, _groups, _curricula);

  @override
  late final GroupRepository groups = _DemoGroupRepository(
    _store,
    _groups,
    _calendar,
  );
  @override
  late final CurriculumRepository curricula = _DemoCurriculumRepository(
    _curricula,
    _groups,
  );
  @override
  late final LessonCalendarRepository calendar = _DemoCalendarRepository(
    _calendar,
    _groups,
  );
  @override
  late final LessonWorkRepository lessonWork = _DemoLessonWorkRepository(
    _store,
  );
}

final class _DemoLessonWorkRepository implements LessonWorkRepository {
  _DemoLessonWorkRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<LessonWork>> work(String lessonId) => _delay(() {
    final w = _store.lessonWork.work(lessonId);
    return w == null ? const Result.err(NotFoundFailure()) : Result.ok(w);
  });

  @override
  Future<Result<LessonWork>> startPreparation(
    String lessonId, {
    required AppUser by,
  }) => _delay(() => _store.lessonWork.start(lessonId, by));

  @override
  Future<Result<LessonWork>> setPreparationItem(
    String lessonId,
    String itemId, {
    required bool done,
    required AppUser by,
  }) => _delay(
    () => _store.lessonWork.setItem(lessonId, itemId, done: done, by: by),
  );

  @override
  Future<Result<LessonWork>> submitReport(
    String lessonId,
    LessonReportInput input, {
    required AppUser by,
  }) => _delay(() => _store.lessonWork.submit(lessonId, input, by));
}

final class _DemoGroupRepository implements GroupRepository {
  _DemoGroupRepository(this._store, this._groups, this._calendar);

  final DemoStore _store;
  final DemoGroups _groups;
  final DemoCalendar _calendar;

  @override
  Future<Result<GroupsOverview>> groups() => _delay(() {
    final today = _store.now.dateOnly;
    final lessons = _calendar.between(
      today,
      DateTime(today.year, today.month, today.day + 1),
    );
    return Result.ok(
      GroupsOverview(
        groups: List.unmodifiable(_groups.groups),
        awaitingSubstitute: {
          for (final l in lessons)
            if (l.status == LessonStatus.substituteNeeded) l.groupId,
        },
      ),
    );
  });

  @override
  Future<Result<GroupDetail>> group(String id) => _delay(() {
    final g = _groups.byId(id);
    if (g == null) return const Result.err(NotFoundFailure());
    final now = _store.now;
    final today = now.dateOnly;
    final upcoming = _calendar
        .between(today, DateTime(today.year, today.month, today.day + 21))
        .where(
          (l) =>
              l.groupId == id &&
              l.lesson.endsAt.isAfter(now) &&
              l.status != LessonStatus.finished,
        )
        .map((l) => l.lesson)
        .take(5)
        .toList();
    return Result.ok(
      GroupDetail(
        group: g,
        upcoming: upcoming,
        teacher: _groups
            .teacherOptions()
            .where((t) => t.id == g.teacherId)
            .firstOrNull,
      ),
    );
  });

  @override
  Future<Result<GroupFormOptions>> formOptions() =>
      _delay(() => Result.ok(_groups.formOptions()));

  @override
  Future<Result<AcademicGroup>> create(NewGroup group, {required AppUser by}) =>
      _delay(() => _groups.create(group, by));

  @override
  Future<Result<AcademicGroup>> changeTeacher(
    String groupId,
    String teacherId, {
    required AppUser by,
  }) => _delay(() => _groups.changeTeacher(groupId, teacherId, by));

  @override
  Future<Result<AcademicGroup>> reschedule(
    String groupId, {
    required WeeklySlot slot,
    required String room,
    required AppUser by,
  }) => _delay(() => _groups.reschedule(groupId, slot, room, by));
}

final class _DemoCurriculumRepository implements CurriculumRepository {
  _DemoCurriculumRepository(this._curricula, this._groups);

  final DemoCurricula _curricula;
  final DemoGroups _groups;

  @override
  Future<Result<List<CourseOverview>>> courses() => _delay(
    () => Result.ok([
      for (final c in DemoCurricula.courses)
        CourseOverview(
          course: Course(
            id: c.id,
            name: c.name,
            prefix: c.prefix,
            lessonCount: _curricula.publishedOf(c.id)?.lessonCount ?? 0,
            price: c.price,
          ),
          published: _curricula.publishedOf(c.id),
          working: _curricula
              .ofCourse(c.id)
              .where((v) => v.status.isWorking)
              .firstOrNull,
          groupCount: _groups.groups.where((g) => g.courseId == c.id).length,
        ),
    ]),
  );

  @override
  Future<Result<CourseDetail>> course(String courseId) => _delay(() {
    final c = DemoCurricula.course(courseId);
    if (c == null) return const Result.err(NotFoundFailure());
    final versions = _curricula.ofCourse(courseId);
    return Result.ok(
      CourseDetail(
        course: Course(
          id: c.id,
          name: c.name,
          prefix: c.prefix,
          lessonCount: _curricula.publishedOf(c.id)?.lessonCount ?? 0,
          price: c.price,
        ),
        versions: versions,
        groupsByVersion: {
          for (final v in versions)
            v.id: [
              for (final g in _groups.groups)
                if (g.versionId == v.id) g.code,
            ],
        },
      ),
    );
  });

  @override
  Future<Result<CurriculumVersion>> createDraft(
    String courseId, {
    required AppUser by,
  }) => _delay(() => _curricula.createDraft(courseId, by));

  @override
  Future<Result<CurriculumVersion>> save(
    CurriculumVersion version, {
    required AppUser by,
    required String action,
  }) => _delay(() => _curricula.save(version, by, action));
}

final class _DemoCalendarRepository implements LessonCalendarRepository {
  _DemoCalendarRepository(this._calendar, this._groups);

  final DemoCalendar _calendar;
  final DemoGroups _groups;

  @override
  Future<Result<List<CalendarLesson>>> between(
    DateTime from,
    DateTime to, {
    String? branchId,
  }) =>
      _delay(() => Result.ok(_calendar.between(from, to, branchId: branchId)));

  @override
  Future<Result<Workload?>> teacherWorkload(String teacherId) =>
      _delay(() => Result.ok(_groups.workloadOf(teacherId)));

  @override
  Future<Result<CalendarLesson>> cancel(
    String lessonId, {
    required String reason,
    required AppUser by,
  }) => _delay(() => _calendar.cancel(lessonId, reason, by));

  @override
  Future<Result<CalendarLesson>> remindReport(
    String lessonId, {
    required AppUser by,
  }) => _delay(() => _calendar.remind(lessonId, by));

  @override
  Future<Result<CalendarLesson>> acceptReport(
    String lessonId, {
    required AppUser by,
  }) => _delay(() => _calendar.accept(lessonId, by));

  @override
  Future<Result<CalendarLesson>> move(
    String lessonId,
    LessonMove to, {
    required AppUser by,
  }) => _delay(() => _calendar.move(lessonId, to, by));
}
