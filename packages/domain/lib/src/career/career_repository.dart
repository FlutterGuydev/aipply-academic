import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../organization/teacher_level.dart';
import 'agenda.dart';
import 'stage_catalog.dart';

/// Etap dasturi qoidalari (UI matni app_core'da).
enum CareerRule {
  /// Kelajakdagi kun/hafta bandini oldindan belgilab bo'lmaydi.
  futureItem,

  /// Band allaqachon bajarilgan (haftalik kvota to'lgan).
  alreadyDone,

  /// Test bandi faqat testdan o'tib yopiladi.
  testOnlyByPassing,

  /// Material, trening va tekshiruv o'z bo'limida topshiriladi.
  completedElsewhere,

  /// Vazifa hali kelishilmagan (TZ'dagi ochiq savol).
  notAgreed,

  /// Shu davr testidan allaqachon o'tilgan.
  testAlreadyPassed,

  /// Shu davr testiga urinishlar tugagan.
  noAttemptsLeft,

  /// Darsga kirish bandi kuzatish chek-listi bilan yopiladi.
  observationRequired,
}

/// Test savoli (to'g'ri javob ilovaga yuborilmaydi — server tekshiradi).
final class TestQuestion extends Equatable {
  const TestQuestion({
    required this.id,
    required this.text,
    required this.options,
  });

  final String id;
  final String text;
  final List<String> options;

  @override
  List<Object?> get props => [id, text, options];
}

/// Kunlik (kandidat) yoki haftalik test.
final class StageTest extends Equatable {
  const StageTest({
    required this.periodKey,
    required this.level,
    required this.title,
    required this.questions,
    this.results = const [],
  });

  final String periodKey;
  final TeacherLevel level;
  final String title;
  final List<TestQuestion> questions;

  /// Shu davrdagi urinishlar.
  final List<StageTestResult> results;

  int get attemptsUsed => results.length;
  int get attemptsLeft => (StageCatalog.testAttempts - attemptsUsed).clamp(
    0,
    StageCatalog.testAttempts,
  );
  bool get passed => results.any((r) => r.passed);
  StageTestResult? get best => results.isEmpty
      ? null
      : results.reduce((a, b) => b.score > a.score ? b : a);

  @override
  List<Object?> get props => [periodKey, level, title, questions, results];
}

abstract interface class CareerRepository {
  /// Faol va onbordingdagi ustozlarning etapdagi o'rni.
  Future<Result<List<CareerEnrollment>>> enrollments();

  Future<Result<CareerEnrollment>> enrollment(String teacherId);

  Future<Result<CareerProgress>> progress(String teacherId);

  /// Bandni bir marta bajarilgan deb belgilaydi.
  Future<Result<CareerProgress>> complete(
    String teacherId,
    String itemId, {
    required AppUser by,
  });

  /// Darsni kuzatish yozuvini saqlaydi va bandni bajarilgan deb belgilaydi.
  Future<Result<CareerProgress>> observe(
    String teacherId,
    String itemId,
    LessonObservation observation, {
    required AppUser by,
  });

  Future<Result<StageTest>> test(String teacherId, String periodKey);

  /// Javoblarni tekshiradi: savol id → tanlangan variant.
  Future<Result<StageTestResult>> submitTest(
    String teacherId,
    String periodKey,
    Map<String, int> answers, {
    required AppUser by,
  });
}

// ------------------------------------------------------------- use case'lar

/// Ustozning (yoki admin drilldown'da — istalgan ustozning) rejasi.
final class GetTeacherAgenda {
  const GetTeacherAgenda(this._repo, this._clock);
  final CareerRepository _repo;
  final Clock _clock;

  Future<Result<StageAgenda>> call(String teacherId) async {
    final (e, p) = await (
      _repo.enrollment(teacherId),
      _repo.progress(teacherId),
    ).wait;
    if (e.failureOrNull case final f?) return Result.err(f);
    if (p.failureOrNull case final f?) return Result.err(f);
    return Result.ok(
      ProgramEngine.build(
        enrollment: e.valueOrNull!,
        progress: p.valueOrNull!,
        now: _clock.now(),
      ),
    );
  }
}

final class GetMyAgenda {
  const GetMyAgenda(this._agenda);
  final GetTeacherAgenda _agenda;

  Future<Result<StageAgenda>> call(AppUser me) => _agenda(me.id);
}

/// Bandni bajarilgan deb belgilaydi. Faqat o'z rejasi, faqat bugungi
/// (haftalik) yoki kechikkan band, test va boshqa bo'lim ishlaridan tashqari.
final class CompleteAgendaItem {
  const CompleteAgendaItem(this._repo, this._agenda);
  final CareerRepository _repo;
  final GetTeacherAgenda _agenda;

  Future<Result<StageAgenda>> call(
    AppUser me,
    String teacherId,
    String itemId,
  ) async {
    if (me.id != teacherId) {
      return const Result.err(PermissionDeniedFailure());
    }
    final a = await _agenda(teacherId);
    if (a.failureOrNull case final f?) return Result.err(f);
    final item = a.valueOrNull!.item(itemId);
    if (item == null) {
      return const Result.err(RuleFailure(CareerRule.futureItem));
    }
    if (item.isTest) {
      return const Result.err(RuleFailure(CareerRule.testOnlyByPassing));
    }
    if (item.completedElsewhere) {
      return const Result.err(RuleFailure(CareerRule.completedElsewhere));
    }
    if (!item.agreed) {
      return const Result.err(RuleFailure(CareerRule.notAgreed));
    }
    if (item.isDone) {
      return const Result.err(RuleFailure(CareerRule.alreadyDone));
    }
    if (item.kind == AgendaKind.attendLesson) {
      return const Result.err(RuleFailure(CareerRule.observationRequired));
    }
    final r = await _repo.complete(teacherId, itemId, by: me);
    if (r.failureOrNull case final f?) return Result.err(f);
    return _agenda(teacherId);
  }
}

/// B bandi: "Darsga keldim" + kuzatish chek-listi + eng foydali usul.
/// Faqat bugungi yoki kechikkan darsga kirish bandi uchun.
final class SubmitLessonObservation {
  const SubmitLessonObservation(this._repo, this._agenda);
  final CareerRepository _repo;
  final GetTeacherAgenda _agenda;

  static const checkInField = 'checkIn';

  Future<Result<StageAgenda>> call(
    AppUser me,
    String teacherId,
    String itemId,
    LessonObservation observation,
  ) async {
    if (me.id != teacherId) {
      return const Result.err(PermissionDeniedFailure());
    }
    final a = await _agenda(teacherId);
    if (a.failureOrNull case final f?) return Result.err(f);
    final item = a.valueOrNull!.item(itemId);
    if (item == null) {
      return const Result.err(RuleFailure(CareerRule.futureItem));
    }
    if (item.kind != AgendaKind.attendLesson) {
      return const Result.err(NotFoundFailure());
    }
    if (item.isDone) {
      return const Result.err(RuleFailure(CareerRule.alreadyDone));
    }
    if (!observation.checkedIn) {
      return const Result.err(
        ValidationFailure(checkInField, ValidationReason.empty),
      );
    }
    final clean = LessonObservation(
      checkedIn: true,
      covered: {
        for (final i in observation.covered)
          if (i >= 0 && i < StageCatalog.observationChecklist.length) i,
      },
      note: observation.note.trim(),
    );
    final r = await _repo.observe(teacherId, itemId, clean, by: me);
    if (r.failureOrNull case final f?) return Result.err(f);
    return _agenda(teacherId);
  }
}

/// Joriy davr testi (kandidatda — bugungi, qolganlarda — shu haftalik).
final class GetStageTest {
  const GetStageTest(this._repo, this._agenda);
  final CareerRepository _repo;
  final GetTeacherAgenda _agenda;

  Future<Result<StageTest>> call(AppUser me) async {
    final a = await _agenda(me.id);
    if (a.failureOrNull case final f?) return Result.err(f);
    return _repo.test(me.id, a.valueOrNull!.testPeriodKey);
  }
}

final class SubmitStageTest {
  const SubmitStageTest(this._repo, this._agenda);
  final CareerRepository _repo;
  final GetTeacherAgenda _agenda;

  static const answersField = 'answers';

  Future<Result<StageTestResult>> call(
    AppUser me,
    String periodKey,
    Map<String, int> answers,
  ) async {
    final a = await _agenda(me.id);
    if (a.failureOrNull case final f?) return Result.err(f);
    final agenda = a.valueOrNull!;
    // Faqat joriy yoki kechikkan davr testi.
    final allowed = {
      agenda.testPeriodKey,
      for (final i in agenda.overdue) ?i.periodKey,
    };
    if (!allowed.contains(periodKey)) {
      return const Result.err(RuleFailure(CareerRule.futureItem));
    }
    final t = await _repo.test(me.id, periodKey);
    if (t.failureOrNull case final f?) return Result.err(f);
    final test = t.valueOrNull!;
    if (test.passed) {
      return const Result.err(RuleFailure(CareerRule.testAlreadyPassed));
    }
    if (test.attemptsLeft == 0) {
      return const Result.err(RuleFailure(CareerRule.noAttemptsLeft));
    }
    final missing = test.questions.any((q) => !answers.containsKey(q.id));
    if (missing) {
      return const Result.err(
        ValidationFailure(answersField, ValidationReason.empty),
      );
    }
    return _repo.submitTest(me.id, periodKey, answers, by: me);
  }
}

/// Admin "Etap dasturlari": etaplar bo'yicha sonlar va har bir ustoz rejasi.
final class StageOverview extends Equatable {
  const StageOverview({required this.agendas});

  final List<StageAgenda> agendas;

  int countOf(TeacherLevel l) => agendas.where((a) => a.level == l).length;

  List<StageAgenda> of(TeacherLevel l) => [
    for (final a in agendas)
      if (a.level == l) a,
  ];

  /// Kechikkan bandi yoki ogohlantirishi borlar.
  List<StageAgenda> get attention => [
    for (final a in agendas)
      if (a.warnings.isNotEmpty) a,
  ];

  @override
  List<Object?> get props => [agendas];
}

final class GetStageOverview {
  const GetStageOverview(this._repo, this._agenda);
  final CareerRepository _repo;
  final GetTeacherAgenda _agenda;

  Future<Result<StageOverview>> call({String? branchId}) async {
    final r = await _repo.enrollments();
    if (r.failureOrNull case final f?) return Result.err(f);
    final list = [
      for (final e in r.valueOrNull!)
        if (branchId == null || e.branchId == branchId) e,
    ];
    final results = await Future.wait([
      for (final e in list) _agenda(e.teacherId),
    ]);
    final agendas = <StageAgenda>[];
    for (final a in results) {
      if (a.failureOrNull case final f?) return Result.err(f);
      agendas.add(a.valueOrNull!);
    }
    agendas.sort((a, b) {
      final l = a.level.rank.compareTo(b.level.rank);
      return l != 0
          ? l
          : a.enrollment.fullName.compareTo(b.enrollment.fullName);
    });
    return Result.ok(StageOverview(agendas: agendas));
  }
}

/// Admin drilldown: reja va to'liq tarix (barcha testlar).
final class CareerDetail extends Equatable {
  const CareerDetail({required this.agenda, required this.progress});

  final StageAgenda agenda;
  final CareerProgress progress;

  /// Testlar, eng yangisi birinchi.
  List<StageTestResult> get testHistory =>
      [...progress.tests]..sort((a, b) => b.takenAt.compareTo(a.takenAt));

  @override
  List<Object?> get props => [agenda, progress];
}

final class GetCareerDetail {
  const GetCareerDetail(this._repo, this._clock);
  final CareerRepository _repo;
  final Clock _clock;

  Future<Result<CareerDetail>> call(String teacherId) async {
    final (e, p) = await (
      _repo.enrollment(teacherId),
      _repo.progress(teacherId),
    ).wait;
    if (e.failureOrNull case final f?) return Result.err(f);
    if (p.failureOrNull case final f?) return Result.err(f);
    final progress = p.valueOrNull!;
    return Result.ok(
      CareerDetail(
        agenda: ProgramEngine.build(
          enrollment: e.valueOrNull!,
          progress: progress,
          now: _clock.now(),
        ),
        progress: progress,
      ),
    );
  }
}
