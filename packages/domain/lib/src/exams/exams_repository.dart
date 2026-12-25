import 'package:equatable/equatable.dart';

import '../academic/calendar.dart';
import '../auth/app_user.dart';
import '../auth/user_role.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../lessons/lesson.dart';
import '../organization/teacher_level.dart';
import 'check_in.dart';
import 'exam_policy.dart';
import 'stage_project.dart';

/// Imtihon, loyiha va kirish-chiqish qoidalari.
enum ExamRule {
  /// Bu etapda imtihon yo'q.
  notApplicable,

  /// Ustoz imtihondan o'tgan.
  alreadyPassed,

  /// 3 urinish ishlatilgan — oyna tugaguncha kutadi.
  lockedOut,

  /// Keyingi urinish sanasi hali kelmagan.
  tooEarly,

  /// Ustozga allaqachon imtihon belgilangan.
  alreadyScheduled,

  /// Imtihon sanasi hali kelmagan — natijani keyin kiriting.
  examNotDue,

  /// Bu etapda loyiha talab qilinmaydi.
  projectNotRequired,

  /// Ustozda ochiq loyiha bor.
  projectAlreadyOpen,

  /// Belgi faqat darsdan 30 daqiqa oldin — dars oxirigacha qo'yiladi.
  checkInWindowClosed,

  /// Belgi allaqachon qo'yilgan.
  alreadyCheckedIn,
}

extension ExamAccess on UserRole {
  /// Imtihon belgilash va natija kiritish.
  bool get canManageExams =>
      this == UserRole.manager ||
      this == UserRole.academicLead ||
      this == UserRole.methodist;

  /// Loyiha berish va taklifni tasdiqlash.
  bool get canAssignProjects =>
      this == UserRole.manager || this == UserRole.academicLead;

  /// Loyihani ko'rib chiqish (hay'at).
  bool get canReviewProjects =>
      this == UserRole.academicLead || this == UserRole.methodist;
}

/// Imtihon topshiradigan ustoz: etap va uning boshlanish sanasi.
final class ExamCandidate extends Equatable {
  const ExamCandidate({
    required this.teacherId,
    required this.teacherName,
    required this.initials,
    required this.branchId,
    required this.level,
    required this.stageStart,
  });

  final String teacherId;
  final String teacherName;
  final String initials;
  final String branchId;
  final TeacherLevel level;
  final DateTime stageStart;

  @override
  List<Object?> get props => [
    teacherId,
    teacherName,
    initials,
    branchId,
    level,
    stageStart,
  ];
}

/// Ustozning imtihon va loyiha holati — keyingi etapga tayyorlik.
final class TeacherExamStatus extends Equatable {
  const TeacherExamStatus({
    required this.candidate,
    required this.exams,
    required this.eligibility,
    this.project,
  });

  factory TeacherExamStatus.build(
    ExamCandidate c,
    List<StageExam> allExams,
    List<StageProject> allProjects,
    DateTime now,
  ) {
    final exams = [
      for (final e in allExams)
        if (e.teacherId == c.teacherId && e.level == c.level) e,
    ]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final projects = [
      for (final p in allProjects)
        if (p.teacherId == c.teacherId && p.level == c.level) p,
    ];
    return TeacherExamStatus(
      candidate: c,
      exams: exams,
      project: projects.lastOrNull,
      eligibility: ExamPolicy.evaluate(
        level: c.level,
        stageStart: c.stageStart,
        attempts: [for (final e in exams) ?e.attempt],
        now: now,
      ),
    );
  }

  final ExamCandidate candidate;

  /// Shu etapdagi imtihonlar (eskisidan yangisiga).
  final List<StageExam> exams;
  final StageProject? project;
  final ExamEligibility eligibility;

  String get teacherId => candidate.teacherId;
  TeacherLevel get level => candidate.level;

  StageExam? get upcoming =>
      exams.where((e) => e.status == StageExamStatus.scheduled).firstOrNull;

  List<StageExam> get completed => [
    for (final e in exams)
      if (e.status == StageExamStatus.completed) e,
  ];

  bool get projectRequired => level.requiresProject;

  bool get projectAccepted => project?.status == ProjectStatus.accepted;

  bool get examPassed => eligibility.state == ExamState.passed;

  /// Keyingi etapga tayyor: imtihondan o'tgan va (kerak bo'lsa) loyiha
  /// qabul qilingan.
  bool get readyForNext => examPassed && (!projectRequired || projectAccepted);

  @override
  List<Object?> get props => [candidate, exams, project, eligibility];
}

final class ExamBoard extends Equatable {
  const ExamBoard({
    required this.statuses,
    required this.projects,
    required this.now,
  });

  final List<TeacherExamStatus> statuses;
  final List<StageProject> projects;
  final DateTime now;

  List<StageExam> get scheduled =>
      [for (final s in statuses) ?s.upcoming]
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  /// Oxirgi natijalar (yangisi tepada).
  List<StageExam> get results =>
      [for (final s in statuses) ...s.completed]
        ..sort((a, b) => b.attempt!.takenAt.compareTo(a.attempt!.takenAt));

  int count(ExamState s) =>
      statuses.where((x) => x.eligibility.state == s).length;

  int get ready => statuses.where((s) => s.readyForNext).length;

  int get projectsInReview =>
      projects.where((p) => p.status == ProjectStatus.submitted).length;

  ExamBoard forBranch(String? branchId) => branchId == null
      ? this
      : ExamBoard(
          statuses: [
            for (final s in statuses)
              if (s.candidate.branchId == branchId) s,
          ],
          projects: [
            for (final p in projects)
              if (p.branchId == branchId) p,
          ],
          now: now,
        );

  @override
  List<Object?> get props => [statuses, projects, now];
}

final class NewStageExam extends Equatable {
  const NewStageExam({
    required this.teacherId,
    required this.scheduledAt,
    required this.examinerName,
    required this.format,
  });

  final String? teacherId;
  final DateTime? scheduledAt;
  final String examinerName;
  final ExamFormat? format;

  @override
  List<Object?> get props => [teacherId, scheduledAt, examinerName, format];
}

final class NewStageProject extends Equatable {
  const NewStageProject({
    required this.teacherId,
    required this.title,
    required this.brief,
    this.deadline,
    this.milestones = const [],
  });

  final String? teacherId;
  final String title;
  final String brief;
  final DateTime? deadline;

  /// Bosqich nomlari; muddatlari loyiha muddatigacha teng taqsimlanadi.
  final List<String> milestones;

  @override
  List<Object?> get props => [teacherId, title, brief, deadline, milestones];
}

abstract interface class ExamRepository {
  /// Imtihon topshiradigan (faol, imtihonli etapdagi) ustozlar.
  Future<Result<List<ExamCandidate>>> candidates();
  Future<Result<List<StageExam>>> exams();
  Future<Result<StageExam>> schedule(NewStageExam e, {required AppUser by});
  Future<Result<StageExam>> recordResult(
    String examId,
    ExamAttempt attempt, {
    required AppUser by,
  });
  Future<Result<StageExam>> cancel(String examId, {required AppUser by});
}

abstract interface class ProjectRepository {
  Future<Result<List<StageProject>>> projects();
  Future<Result<StageProject>> projectById(String id);
  Future<Result<StageProject>> create(
    NewStageProject p, {
    required bool proposal,
    required AppUser by,
  });
  Future<Result<StageProject>> approve(
    String id,
    DateTime deadline, {
    required AppUser by,
  });
  Future<Result<StageProject>> setMilestone(
    String id,
    int index, {
    required bool done,
    required AppUser by,
  });
  Future<Result<StageProject>> submit(
    String id, {
    required String link,
    required String note,
    required AppUser by,
  });
  Future<Result<StageProject>> review(
    String id, {
    required bool accept,
    required String comment,
    required AppUser by,
  });
}

abstract interface class CheckInRepository {
  /// [lessons] uchun belgilar (dars id → belgi).
  Future<Result<Map<String, LessonCheckIn>>> checkIns(List<Lesson> lessons);
  Future<Result<LessonCheckIn>> checkIn(
    Lesson lesson,
    DateTime at, {
    required AppUser by,
  });
}

// ---------------------------------------------------------------- use case

Map<String, ValidationReason> _text(String field, String? v, int min) {
  final t = v?.trim() ?? '';
  return {
    if (t.isEmpty)
      field: ValidationReason.empty
    else if (t.length < min)
      field: ValidationReason.tooShort,
  };
}

Future<Result<ExamBoard>> _board(
  ExamRepository exams,
  ProjectRepository projects,
  DateTime now,
) async {
  final (cR, eR, pR) = await (
    exams.candidates(),
    exams.exams(),
    projects.projects(),
  ).wait;
  for (final r in [cR.failureOrNull, eR.failureOrNull, pR.failureOrNull]) {
    if (r != null) return Result.err(r);
  }
  final list = pR.valueOrNull!;
  return Result.ok(
    ExamBoard(
      statuses:
          [
            for (final c in cR.valueOrNull!)
              TeacherExamStatus.build(c, eR.valueOrNull!, list, now),
          ]..sort(
            (a, b) =>
                a.candidate.teacherName.compareTo(b.candidate.teacherName),
          ),
      projects: [...list]
        ..sort((a, b) => a.teacherName.compareTo(b.teacherName)),
      now: now,
    ),
  );
}

Future<Result<TeacherExamStatus>> _status(
  ExamRepository exams,
  ProjectRepository projects,
  String teacherId,
  DateTime now,
) async {
  final b = await _board(exams, projects, now);
  if (b.failureOrNull case final f?) return Result.err(f);
  final s = b.valueOrNull!.statuses
      .where((s) => s.teacherId == teacherId)
      .firstOrNull;
  return s == null ? const Result.err(NotFoundFailure()) : Result.ok(s);
}

final class GetExamBoard {
  const GetExamBoard(this._exams, this._projects, this._clock);
  final ExamRepository _exams;
  final ProjectRepository _projects;
  final Clock _clock;

  Future<Result<ExamBoard>> call() => _board(_exams, _projects, _clock.now());
}

/// Ustoz (yoki admin) uchun bitta ustoz holati. Imtihonsiz etapda —
/// [NotFoundFailure].
final class GetTeacherExamStatus {
  const GetTeacherExamStatus(this._exams, this._projects, this._clock);
  final ExamRepository _exams;
  final ProjectRepository _projects;
  final Clock _clock;

  Future<Result<TeacherExamStatus>> call(String teacherId) =>
      _status(_exams, _projects, teacherId, _clock.now());
}

final class ScheduleStageExam {
  const ScheduleStageExam(this._exams, this._projects, this._clock);
  final ExamRepository _exams;
  final ProjectRepository _projects;
  final Clock _clock;

  static const teacherField = 'examTeacher';
  static const dateField = 'examDate';
  static const examinerField = 'examExaminer';
  static const formatField = 'examFormat';
  static const examinerMin = 3;

  Map<String, ValidationReason> validate(NewStageExam e) => {
    if (e.teacherId == null) teacherField: ValidationReason.empty,
    if (e.scheduledAt == null)
      dateField: ValidationReason.empty
    else if (e.scheduledAt!.isBefore(_clock.now()))
      dateField: ValidationReason.inPast,
    ..._text(examinerField, e.examinerName, examinerMin),
    if (e.format == null) formatField: ValidationReason.empty,
  };

  Future<Result<StageExam>> call(NewStageExam e, {required AppUser by}) async {
    if (!by.role.canManageExams) {
      return const Result.err(PermissionDeniedFailure());
    }
    final errors = validate(e);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final s = await _status(_exams, _projects, e.teacherId!, _clock.now());
    if (s.failureOrNull case final f?) {
      return Result.err(
        f is NotFoundFailure ? const RuleFailure(ExamRule.notApplicable) : f,
      );
    }
    final status = s.valueOrNull!;
    final el = status.eligibility;
    if (status.upcoming != null) {
      return const Result.err(RuleFailure(ExamRule.alreadyScheduled));
    }
    switch (el.state) {
      case ExamState.notApplicable:
        return const Result.err(RuleFailure(ExamRule.notApplicable));
      case ExamState.passed:
        return const Result.err(RuleFailure(ExamRule.alreadyPassed));
      case ExamState.locked:
        return const Result.err(RuleFailure(ExamRule.lockedOut));
      case ExamState.waiting || ExamState.allowed:
        final next = el.nextAllowedAt;
        if (next != null && e.scheduledAt!.dateOnly.isBefore(next.dateOnly)) {
          return const Result.err(RuleFailure(ExamRule.tooEarly));
        }
    }
    return _exams.schedule(
      NewStageExam(
        teacherId: e.teacherId,
        scheduledAt: e.scheduledAt,
        examinerName: e.examinerName.trim(),
        format: e.format,
      ),
      by: by,
    );
  }
}

final class RecordExamResult {
  const RecordExamResult(this._exams, this._projects, this._clock);
  final ExamRepository _exams;
  final ProjectRepository _projects;
  final Clock _clock;

  static const scoreField = 'examScore';
  static const commentField = 'examComment';

  /// O'tish bali (100 dan).
  static const passMark = 70;
  static const maxScore = 100;

  /// Yiqilganda izoh majburiy — ustoz nimaga tayyorlanishini bilsin.
  static const commentMin = 10;

  Map<String, ValidationReason> validate(int? score, String comment) => {
    if (score == null)
      scoreField: ValidationReason.empty
    else if (score < 0 || score > maxScore)
      scoreField: ValidationReason.invalidFormat,
    if (score != null && score < passMark)
      ..._text(commentField, comment, commentMin),
  };

  Future<Result<StageExam>> call(
    StageExam exam, {
    required int? score,
    required String comment,
    required AppUser by,
  }) async {
    if (!by.role.canManageExams) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (exam.status != StageExamStatus.scheduled) {
      return Result.err(
        InvalidTransitionFailure(exam.status, StageExamStatus.completed),
      );
    }
    final now = _clock.now();
    if (now.dateOnly.isBefore(exam.scheduledAt.dateOnly)) {
      return const Result.err(RuleFailure(ExamRule.examNotDue));
    }
    final errors = validate(score, comment);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final s = await _status(_exams, _projects, exam.teacherId, now);
    if (s.failureOrNull case final f?) return Result.err(f);
    final el = s.valueOrNull!.eligibility;
    if (el.state == ExamState.locked) {
      return const Result.err(RuleFailure(ExamRule.lockedOut));
    }
    if (el.state == ExamState.passed) {
      return const Result.err(RuleFailure(ExamRule.alreadyPassed));
    }
    if (!el.canTakeNow) return const Result.err(RuleFailure(ExamRule.tooEarly));
    final text = comment.trim();
    return _exams.recordResult(
      exam.id,
      ExamAttempt(
        takenAt: now,
        score: score!,
        passMark: passMark,
        maxScore: maxScore,
        examinerName: exam.examinerName,
        comment: text.isEmpty ? null : text,
      ),
      by: by,
    );
  }
}

final class CancelStageExam {
  const CancelStageExam(this._exams);
  final ExamRepository _exams;

  Future<Result<StageExam>> call(StageExam exam, {required AppUser by}) async {
    if (!by.role.canManageExams) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (exam.status != StageExamStatus.scheduled) {
      return Result.err(
        InvalidTransitionFailure(exam.status, StageExamStatus.cancelled),
      );
    }
    return _exams.cancel(exam.id, by: by);
  }
}

// ----------------------------------------------------------------- loyiha

Future<Result<StageProject>> _withProject(
  ProjectRepository repo,
  String id,
  ProjectStatus next,
  Future<Result<StageProject>> Function(StageProject p) body,
) async {
  final r = await repo.projectById(id);
  if (r.failureOrNull case final f?) return Result.err(f);
  final p = r.valueOrNull!;
  if (!p.status.canTransitionTo(next)) {
    return Result.err(InvalidTransitionFailure(p.status, next));
  }
  return body(p);
}

/// Loyiha yaratish: admin beradi ([proposal] = false) yoki ustoz o'zi
/// taklif qiladi ([proposal] = true, tasdiqni kutadi).
final class CreateStageProject {
  const CreateStageProject(this._exams, this._projects, this._clock);
  final ExamRepository _exams;
  final ProjectRepository _projects;
  final Clock _clock;

  static const teacherField = 'projectTeacher';
  static const titleField = 'projectTitle';
  static const briefField = 'projectBrief';
  static const deadlineField = 'projectDeadline';
  static const titleMin = 10;
  static const briefMin = 30;

  /// Muddat: kamida 7 kun, ko'pi bilan 90 kun.
  static const minDays = 7;
  static const maxDays = 90;

  Map<String, ValidationReason> validate(
    NewStageProject p, {
    required bool proposal,
  }) {
    final now = _clock.now().dateOnly;
    final d = p.deadline?.dateOnly;
    return {
      if (p.teacherId == null) teacherField: ValidationReason.empty,
      ..._text(titleField, p.title, titleMin),
      ..._text(briefField, p.brief, briefMin),
      if (!proposal && d == null)
        deadlineField: ValidationReason.empty
      else if (d != null && d.isBefore(now))
        deadlineField: ValidationReason.inPast
      else if (d != null &&
          (d.difference(now).inDays < minDays ||
              d.difference(now).inDays > maxDays))
        deadlineField: ValidationReason.invalidFormat,
    };
  }

  Future<Result<StageProject>> call(
    NewStageProject p, {
    required bool proposal,
    required AppUser by,
  }) async {
    final allowed = proposal ? by.id == p.teacherId : by.role.canAssignProjects;
    if (!allowed) return const Result.err(PermissionDeniedFailure());
    final errors = validate(p, proposal: proposal);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final s = await _status(_exams, _projects, p.teacherId!, _clock.now());
    if (s.failureOrNull case final f?) {
      return Result.err(
        f is NotFoundFailure
            ? const RuleFailure(ExamRule.projectNotRequired)
            : f,
      );
    }
    final status = s.valueOrNull!;
    if (!status.projectRequired) {
      return const Result.err(RuleFailure(ExamRule.projectNotRequired));
    }
    if (status.project != null) {
      return const Result.err(RuleFailure(ExamRule.projectAlreadyOpen));
    }
    return _projects.create(
      NewStageProject(
        teacherId: p.teacherId,
        title: p.title.trim(),
        brief: p.brief.trim(),
        deadline: p.deadline?.dateOnly,
        milestones: [
          for (final m in p.milestones)
            if (m.trim().isNotEmpty) m.trim(),
        ],
      ),
      proposal: proposal,
      by: by,
    );
  }
}

/// Ustoz taklif qilgan mavzuni tasdiqlash va muddat belgilash.
final class ApproveStageProject {
  const ApproveStageProject(this._projects, this._clock);
  final ProjectRepository _projects;
  final Clock _clock;

  Future<Result<StageProject>> call(
    String id,
    DateTime? deadline, {
    required AppUser by,
  }) async {
    if (!by.role.canAssignProjects) {
      return const Result.err(PermissionDeniedFailure());
    }
    final now = _clock.now().dateOnly;
    final d = deadline?.dateOnly;
    if (d == null) {
      return const Result.err(
        InvalidFormFailure({
          CreateStageProject.deadlineField: ValidationReason.empty,
        }),
      );
    }
    final days = d.difference(now).inDays;
    if (days < CreateStageProject.minDays ||
        days > CreateStageProject.maxDays) {
      return const Result.err(
        InvalidFormFailure({
          CreateStageProject.deadlineField: ValidationReason.invalidFormat,
        }),
      );
    }
    return _withProject(
      _projects,
      id,
      ProjectStatus.inProgress,
      (_) => _projects.approve(id, d, by: by),
    );
  }
}

final class ToggleProjectMilestone {
  const ToggleProjectMilestone(this._projects);
  final ProjectRepository _projects;

  Future<Result<StageProject>> call(
    String id,
    int index, {
    required bool done,
    required AppUser by,
  }) async {
    final r = await _projects.projectById(id);
    if (r.failureOrNull case final f?) return Result.err(f);
    final p = r.valueOrNull!;
    if (p.teacherId != by.id) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (!p.status.canSubmit) {
      return Result.err(InvalidTransitionFailure(p.status, p.status));
    }
    if (index < 0 || index >= p.milestones.length) {
      return const Result.err(NotFoundFailure());
    }
    return _projects.setMilestone(id, index, done: done, by: by);
  }
}

final class SubmitStageProject {
  const SubmitStageProject(this._projects);
  final ProjectRepository _projects;

  static const linkField = 'projectLink';
  static const noteField = 'projectNote';
  static const noteMin = 20;

  static bool validLink(String v) {
    final uri = Uri.tryParse(v.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.contains('.');
  }

  Map<String, ValidationReason> validate(String link, String note) => {
    if (link.trim().isEmpty)
      linkField: ValidationReason.empty
    else if (!validLink(link))
      linkField: ValidationReason.invalidFormat,
    ..._text(noteField, note, noteMin),
  };

  Future<Result<StageProject>> call(
    String id, {
    required String link,
    required String note,
    required AppUser by,
  }) async {
    final errors = validate(link, note);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _withProject(_projects, id, ProjectStatus.submitted, (p) async {
      if (p.teacherId != by.id) {
        return const Result.err(PermissionDeniedFailure());
      }
      return _projects.submit(id, link: link.trim(), note: note.trim(), by: by);
    });
  }
}

final class ReviewStageProject {
  const ReviewStageProject(this._projects);
  final ProjectRepository _projects;

  static const commentField = 'projectReview';

  /// Qaytarishda izoh majburiy.
  static const commentMin = 20;

  Map<String, ValidationReason> validate(
    String comment, {
    required bool accept,
  }) => accept ? const {} : _text(commentField, comment, commentMin);

  Future<Result<StageProject>> call(
    String id, {
    required bool accept,
    required String comment,
    required AppUser by,
  }) async {
    if (!by.role.canReviewProjects) {
      return const Result.err(PermissionDeniedFailure());
    }
    final errors = validate(comment, accept: accept);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _withProject(
      _projects,
      id,
      accept ? ProjectStatus.accepted : ProjectStatus.returned,
      (_) =>
          _projects.review(id, accept: accept, comment: comment.trim(), by: by),
    );
  }
}

// ----------------------------------------------------------- kirish-chiqish

/// "Darsga keldim": faqat o'z darsi, belgi oynasi ichida, bir marta.
final class CheckInToLesson {
  const CheckInToLesson(this._repo, this._clock);
  final CheckInRepository _repo;
  final Clock _clock;

  Future<Result<LessonCheckIn>> call(
    Lesson lesson, {
    required AppUser by,
  }) async {
    if (lesson.teacherId != by.id) {
      return const Result.err(PermissionDeniedFailure());
    }
    final now = _clock.now();
    if (!CheckInPolicy.windowOpen(lesson, now)) {
      return const Result.err(RuleFailure(ExamRule.checkInWindowClosed));
    }
    final existing = await _repo.checkIns([lesson]);
    if (existing.failureOrNull case final f?) return Result.err(f);
    if (existing.valueOrNull!.containsKey(lesson.id)) {
      return const Result.err(RuleFailure(ExamRule.alreadyCheckedIn));
    }
    return _repo.checkIn(lesson, now, by: by);
  }
}

/// Bitta dars belgisi (yo'q bo'lsa — null).
final class GetLessonCheckIn {
  const GetLessonCheckIn(this._repo);
  final CheckInRepository _repo;

  Future<Result<LessonCheckIn?>> call(Lesson lesson) async =>
      (await _repo.checkIns([lesson])).map((m) => m[lesson.id]);
}

Future<Result<List<CheckInRow>>> _rows(
  LessonCalendarRepository calendar,
  CheckInRepository repo,
  DateTime from,
  DateTime to,
  DateTime now,
) async {
  final lessons = await calendar.between(from, to);
  if (lessons.failureOrNull case final f?) return Result.err(f);
  final list = lessons.valueOrNull!;
  final marks = await repo.checkIns([for (final l in list) l.lesson]);
  if (marks.failureOrNull case final f?) return Result.err(f);
  final m = marks.valueOrNull!;
  return Result.ok(
    [
      for (final l in list)
        CheckInRow(
          lesson: l.lesson,
          branchId: l.branchId,
          checkInAt: m[l.id]?.at,
          state: CheckInPolicy.state(l.lesson, m[l.id]?.at, now),
          lateMinutes: CheckInPolicy.lateMinutes(l.lesson, m[l.id]?.at),
        ),
    ]..sort((a, b) => a.lesson.startsAt.compareTo(b.lesson.startsAt)),
  );
}

final class GetCheckInDay {
  const GetCheckInDay(this._calendar, this._repo, this._clock);
  final LessonCalendarRepository _calendar;
  final CheckInRepository _repo;
  final Clock _clock;

  Future<Result<CheckInDay>> call(DateTime date) async {
    final day = date.dateOnly;
    final now = _clock.now();
    return (await _rows(
      _calendar,
      _repo,
      day,
      DateTime(day.year, day.month, day.day + 1),
      now,
    )).map((rows) => CheckInDay(date: day, rows: rows, now: now));
  }
}

/// Oy boshidan bugungacha (yoki o'tgan oy uchun — oy oxirigacha).
final class GetMonthlyPunctuality {
  const GetMonthlyPunctuality(this._calendar, this._repo, this._clock);
  final LessonCalendarRepository _calendar;
  final CheckInRepository _repo;
  final Clock _clock;

  Future<Result<List<CheckInRow>>> rows(DateTime month) {
    final now = _clock.now();
    final from = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return _rows(
      _calendar,
      _repo,
      from,
      end.isBefore(tomorrow) ? end : tomorrow,
      now,
    );
  }

  Future<Result<List<TeacherPunctuality>>> call(DateTime month) async =>
      (await rows(month)).map(punctualityOf);
}
