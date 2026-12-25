import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../auth/user_role.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import 'work_days.dart';

/// Intizom qoidalari. Chora KPI ga avtomatik ta'sir qilmaydi.
enum DisciplineRule {
  /// Tushuntirish olinmagan va uning muddati hali o'tmagan.
  explanationPending,

  /// Yozma ogohlantirishni faqat akademik rahbar beradi.
  writtenWarningLeadOnly,

  /// E'tiroz muddati (qarordan keyin 5 ish kuni) o'tgan.
  appealWindowClosed,

  /// "Chora yo'q" qaroriga e'tiroz bildirilmaydi.
  nothingToAppeal,

  /// Tushuntirish muddati o'tgan — endi ustoz yozolmaydi, qaror kutiladi.
  explanationDeadlinePassed,
}

extension DisciplineAccess on UserRole {
  /// Ish ochish, tushuntirish so'rash, qaror, e'tirozni qayd etish.
  bool get canHandleDiscipline =>
      this == UserRole.manager || this == UserRole.academicLead;

  /// E'tirozni ko'rib chiqish — faqat akademik rahbar.
  bool get canResolveDisciplineAppeals => this == UserRole.academicLead;
}

enum DisciplineType { lateReport, lateForLesson, missedLesson, ethics }

/// Ochilgan → Tushuntirish so'ralgan → Tushuntirish olindi → Qaror qabul
/// qilindi → (E'tiroz) → Yopilgan.
enum DisciplineStatus {
  opened,
  explanationRequested,
  explanationReceived,
  decided,
  appealed,
  closed;

  bool get isActive =>
      this == opened ||
      this == explanationRequested ||
      this == explanationReceived;

  bool canTransitionTo(DisciplineStatus next) => switch (this) {
    opened => next == explanationRequested,
    explanationRequested => next == explanationReceived || next == decided,
    explanationReceived => next == decided,
    decided => next == appealed || next == closed,
    appealed => next == closed,
    closed => false,
  };
}

enum DisciplineMeasure { none, verbalWarning, writtenWarning }

enum DisciplineEventKind {
  opened,
  explanationRequested,
  explanationReceived,
  decided,
  appealed,
  appealKept,
  appealCancelled,
  closed,
}

final class DisciplineEvent extends Equatable {
  const DisciplineEvent({
    required this.kind,
    required this.at,
    required this.byName,
    this.comment,
  });

  final DisciplineEventKind kind;
  final DateTime at;
  final String byName;
  final String? comment;

  @override
  List<Object?> get props => [kind, at, byName, comment];
}

final class DisciplineCase extends Equatable {
  const DisciplineCase({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.initials,
    required this.branchId,
    required this.type,
    required this.incidentDate,
    required this.description,
    required this.status,
    required this.history,
    this.explanationDue,
    this.explanation,
    this.measure,
    this.decidedAt,
    this.decisionNote,
    this.appealNote,
    this.measureCancelled = false,
  });

  /// Tushuntirish uchun muddat — 2 ish kuni.
  static const explanationWorkDays = 2;

  /// E'tiroz muddati — qarordan keyin 5 ish kuni.
  static const appealWorkDays = 5;

  final String id;
  final String teacherId;
  final String teacherName;
  final String initials;
  final String branchId;
  final DisciplineType type;
  final DateTime incidentDate;
  final String description;
  final DisciplineStatus status;

  /// Eskisidan yangisiga.
  final List<DisciplineEvent> history;
  final DateTime? explanationDue;
  final String? explanation;
  final DisciplineMeasure? measure;
  final DateTime? decidedAt;
  final String? decisionNote;
  final String? appealNote;

  /// E'tiroz qabul qilinib, chora bekor qilingan.
  final bool measureCancelled;

  DateTime get openedAt => history.first.at;

  bool explanationOverdue(DateTime now) =>
      status == DisciplineStatus.explanationRequested &&
      explanationDue != null &&
      now.isAfter(explanationDue!);

  /// Qaror: tushuntirish olingan yoki uning muddati o'tgan.
  bool canDecide(DateTime now) =>
      status == DisciplineStatus.explanationReceived || explanationOverdue(now);

  DateTime? get appealDue =>
      decidedAt == null ? null : WorkDays.deadline(decidedAt!, appealWorkDays);

  bool appealOpen(DateTime now) =>
      status == DisciplineStatus.decided &&
      measure != DisciplineMeasure.none &&
      appealDue != null &&
      !now.isAfter(appealDue!);

  /// Amalda qo'llanayotgan chora (bekor qilingan bo'lsa — yo'q).
  DisciplineMeasure? get effectiveMeasure =>
      measureCancelled ? DisciplineMeasure.none : measure;

  DisciplineCase copyWith({
    DisciplineStatus? status,
    DisciplineEvent? event,
    DateTime? explanationDue,
    String? explanation,
    DisciplineMeasure? measure,
    DateTime? decidedAt,
    String? decisionNote,
    String? appealNote,
    bool? measureCancelled,
  }) => DisciplineCase(
    id: id,
    teacherId: teacherId,
    teacherName: teacherName,
    initials: initials,
    branchId: branchId,
    type: type,
    incidentDate: incidentDate,
    description: description,
    status: status ?? this.status,
    history: [...history, ?event],
    explanationDue: explanationDue ?? this.explanationDue,
    explanation: explanation ?? this.explanation,
    measure: measure ?? this.measure,
    decidedAt: decidedAt ?? this.decidedAt,
    decisionNote: decisionNote ?? this.decisionNote,
    appealNote: appealNote ?? this.appealNote,
    measureCancelled: measureCancelled ?? this.measureCancelled,
  );

  @override
  List<Object?> get props => [
    id,
    teacherId,
    teacherName,
    initials,
    branchId,
    type,
    incidentDate,
    description,
    status,
    history,
    explanationDue,
    explanation,
    measure,
    decidedAt,
    decisionNote,
    appealNote,
    measureCancelled,
  ];
}

enum DisciplineTab { active, decided, closed }

final class DisciplineBoard extends Equatable {
  const DisciplineBoard({required this.cases, required this.now});

  final List<DisciplineCase> cases;
  final DateTime now;

  List<DisciplineCase> of(DisciplineTab tab) => [
    for (final c in cases)
      if (switch (tab) {
        DisciplineTab.active => c.status.isActive,
        DisciplineTab.decided =>
          c.status == DisciplineStatus.decided ||
              c.status == DisciplineStatus.appealed,
        DisciplineTab.closed => c.status == DisciplineStatus.closed,
      })
        c,
  ];

  int get openCount => cases.where((c) => c.status.isActive).length;
  int get overdueExplanations =>
      cases.where((c) => c.explanationOverdue(now)).length;
  int get appeals =>
      cases.where((c) => c.status == DisciplineStatus.appealed).length;

  /// Shu oyda qabul qilingan qarorlar.
  int get decidedThisMonth => cases
      .where(
        (c) =>
            c.decidedAt != null &&
            c.decidedAt!.year == now.year &&
            c.decidedAt!.month == now.month,
      )
      .length;

  DisciplineBoard forBranch(String? branchId) => branchId == null
      ? this
      : DisciplineBoard(
          cases: cases.where((c) => c.branchId == branchId).toList(),
          now: now,
        );

  @override
  List<Object?> get props => [cases, now];
}

final class NewDisciplineCase extends Equatable {
  const NewDisciplineCase({
    required this.teacherId,
    required this.type,
    required this.incidentDate,
    required this.description,
  });

  final String? teacherId;
  final DisciplineType? type;
  final DateTime? incidentDate;
  final String description;

  @override
  List<Object?> get props => [teacherId, type, incidentDate, description];
}

abstract interface class DisciplineRepository {
  Future<Result<List<DisciplineCase>>> cases();
  Future<Result<DisciplineCase>> caseById(String id);
  Future<Result<DisciplineCase>> open(
    NewDisciplineCase c, {
    required AppUser by,
  });
  Future<Result<DisciplineCase>> requestExplanation(
    String id, {
    required DateTime due,
    required AppUser by,
  });
  Future<Result<DisciplineCase>> recordExplanation(
    String id,
    String text, {
    required AppUser by,
  });
  Future<Result<DisciplineCase>> decide(
    String id,
    DisciplineMeasure measure,
    String note, {
    required AppUser by,
  });
  Future<Result<DisciplineCase>> appeal(
    String id,
    String note, {
    required AppUser by,
  });

  /// [keep] — chora kuchda qoladi; aks holda bekor qilinadi. Ish yopiladi.
  Future<Result<DisciplineCase>> resolveAppeal(
    String id, {
    required bool keep,
    required String note,
    required AppUser by,
  });
  Future<Result<DisciplineCase>> close(String id, {required AppUser by});
}

// ---------------------------------------------------------------- use case

/// Matnli maydon: bo'sh emas va kamida [min] belgi.
Map<String, ValidationReason> _text(String field, String? v, int min) {
  final t = v?.trim() ?? '';
  return {
    if (t.isEmpty)
      field: ValidationReason.empty
    else if (t.length < min)
      field: ValidationReason.tooShort,
  };
}

/// Ish holatini tekshiradi va [body] ni bajaradi.
Future<Result<DisciplineCase>> _withCase(
  DisciplineRepository repo,
  String id,
  DisciplineStatus next,
  Future<Result<DisciplineCase>> Function(DisciplineCase c) body,
) async {
  final current = await repo.caseById(id);
  if (current.failureOrNull case final f?) return Result.err(f);
  final c = current.valueOrNull!;
  if (!c.status.canTransitionTo(next)) {
    return Result.err(InvalidTransitionFailure(c.status, next));
  }
  return body(c);
}

final class GetDisciplineBoard {
  const GetDisciplineBoard(this._repo, this._clock);
  final DisciplineRepository _repo;
  final Clock _clock;

  /// Yangi ochilganlar tepada.
  Future<Result<DisciplineBoard>> call() async => (await _repo.cases()).map(
    (list) => DisciplineBoard(
      cases: [...list]..sort((a, b) => b.openedAt.compareTo(a.openedAt)),
      now: _clock.now(),
    ),
  );
}

final class GetDisciplineCase {
  const GetDisciplineCase(this._repo);
  final DisciplineRepository _repo;

  Future<Result<DisciplineCase>> call(String id) => _repo.caseById(id);
}

final class OpenDisciplineCase {
  const OpenDisciplineCase(this._repo, this._clock);
  final DisciplineRepository _repo;
  final Clock _clock;

  static const teacherField = 'disciplineTeacher';
  static const typeField = 'disciplineType';
  static const dateField = 'disciplineDate';
  static const descriptionField = 'disciplineDescription';
  static const descriptionMin = 20;

  Map<String, ValidationReason> validate(NewDisciplineCase c) => {
    if (c.teacherId == null) teacherField: ValidationReason.empty,
    if (c.type == null) typeField: ValidationReason.empty,
    if (c.incidentDate == null)
      dateField: ValidationReason.empty
    else if (c.incidentDate!.dateOnly.isAfter(_clock.now().dateOnly))
      dateField: ValidationReason.invalidFormat,
    ..._text(descriptionField, c.description, descriptionMin),
  };

  Future<Result<DisciplineCase>> call(
    NewDisciplineCase c, {
    required AppUser by,
  }) async {
    if (!by.role.canHandleDiscipline) {
      return const Result.err(PermissionDeniedFailure());
    }
    final errors = validate(c);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.open(
      NewDisciplineCase(
        teacherId: c.teacherId,
        type: c.type,
        incidentDate: c.incidentDate!.dateOnly,
        description: c.description.trim(),
      ),
      by: by,
    );
  }
}

final class RequestExplanation {
  const RequestExplanation(this._repo, this._clock);
  final DisciplineRepository _repo;
  final Clock _clock;

  Future<Result<DisciplineCase>> call(String id, {required AppUser by}) async {
    if (!by.role.canHandleDiscipline) {
      return const Result.err(PermissionDeniedFailure());
    }
    return _withCase(
      _repo,
      id,
      DisciplineStatus.explanationRequested,
      (_) => _repo.requestExplanation(
        id,
        due: WorkDays.deadline(
          _clock.now(),
          DisciplineCase.explanationWorkDays,
        ),
        by: by,
      ),
    );
  }
}

final class RecordExplanation {
  const RecordExplanation(this._repo);
  final DisciplineRepository _repo;

  static const field = 'disciplineExplanation';
  static const min = 10;

  Map<String, ValidationReason> validate(String text) =>
      _text(field, text, min);

  Future<Result<DisciplineCase>> call(
    String id,
    String text, {
    required AppUser by,
  }) async {
    if (!by.role.canHandleDiscipline) {
      return const Result.err(PermissionDeniedFailure());
    }
    return _withCase(_repo, id, DisciplineStatus.explanationReceived, (_) {
      final errors = validate(text);
      if (errors.isNotEmpty) {
        return Future.value(Result.err(InvalidFormFailure(errors)));
      }
      return _repo.recordExplanation(id, text.trim(), by: by);
    });
  }
}

final class DecideDisciplineCase {
  const DecideDisciplineCase(this._repo, this._clock);
  final DisciplineRepository _repo;
  final Clock _clock;

  static const measureField = 'disciplineMeasure';
  static const noteField = 'disciplineNote';
  static const noteMin = 20;

  Map<String, ValidationReason> validate(
    DisciplineMeasure? measure,
    String note,
  ) => {
    if (measure == null) measureField: ValidationReason.empty,
    ..._text(noteField, note, noteMin),
  };

  Future<Result<DisciplineCase>> call(
    String id,
    DisciplineMeasure? measure,
    String note, {
    required AppUser by,
  }) async {
    if (!by.role.canHandleDiscipline) {
      return const Result.err(PermissionDeniedFailure());
    }
    return _withCase(_repo, id, DisciplineStatus.decided, (c) async {
      if (!c.canDecide(_clock.now())) {
        return const Result.err(RuleFailure(DisciplineRule.explanationPending));
      }
      final errors = validate(measure, note);
      if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
      if (measure == DisciplineMeasure.writtenWarning &&
          by.role != UserRole.academicLead) {
        return const Result.err(
          RuleFailure(DisciplineRule.writtenWarningLeadOnly),
        );
      }
      return _repo.decide(id, measure!, note.trim(), by: by);
    });
  }
}

final class RegisterDisciplineAppeal {
  const RegisterDisciplineAppeal(this._repo, this._clock);
  final DisciplineRepository _repo;
  final Clock _clock;

  static const field = 'disciplineAppeal';
  static const min = 20;

  Map<String, ValidationReason> validate(String note) =>
      _text(field, note, min);

  Future<Result<DisciplineCase>> call(
    String id,
    String note, {
    required AppUser by,
  }) async {
    if (!by.role.canHandleDiscipline) {
      return const Result.err(PermissionDeniedFailure());
    }
    return _withCase(_repo, id, DisciplineStatus.appealed, (c) async {
      if (c.measure == DisciplineMeasure.none) {
        return const Result.err(RuleFailure(DisciplineRule.nothingToAppeal));
      }
      if (!c.appealOpen(_clock.now())) {
        return const Result.err(RuleFailure(DisciplineRule.appealWindowClosed));
      }
      final errors = validate(note);
      if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
      return _repo.appeal(id, note.trim(), by: by);
    });
  }
}

final class ResolveDisciplineAppeal {
  const ResolveDisciplineAppeal(this._repo);
  final DisciplineRepository _repo;

  static const field = 'disciplineAppealDecision';
  static const min = 20;

  Map<String, ValidationReason> validate(String note) =>
      _text(field, note, min);

  Future<Result<DisciplineCase>> call(
    String id, {
    required bool keep,
    required String note,
    required AppUser by,
  }) async {
    if (!by.role.canResolveDisciplineAppeals) {
      return const Result.err(PermissionDeniedFailure());
    }
    final current = await _repo.caseById(id);
    if (current.failureOrNull case final f?) return Result.err(f);
    final c = current.valueOrNull!;
    if (c.status != DisciplineStatus.appealed) {
      return Result.err(
        InvalidTransitionFailure(c.status, DisciplineStatus.closed),
      );
    }
    final errors = validate(note);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.resolveAppeal(id, keep: keep, note: note.trim(), by: by);
  }
}

/// Qarordan keyin: ustoz qarorni qabul qildi yoki e'tiroz muddati tugadi.
final class CloseDisciplineCase {
  const CloseDisciplineCase(this._repo);
  final DisciplineRepository _repo;

  Future<Result<DisciplineCase>> call(String id, {required AppUser by}) async {
    if (!by.role.canHandleDiscipline) {
      return const Result.err(PermissionDeniedFailure());
    }
    final current = await _repo.caseById(id);
    if (current.failureOrNull case final f?) return Result.err(f);
    final c = current.valueOrNull!;
    // E'tiroz ko'rib chiqilmoqda bo'lsa, faqat [ResolveDisciplineAppeal].
    if (c.status != DisciplineStatus.decided) {
      return Result.err(
        InvalidTransitionFailure(c.status, DisciplineStatus.closed),
      );
    }
    return _repo.close(id, by: by);
  }
}
