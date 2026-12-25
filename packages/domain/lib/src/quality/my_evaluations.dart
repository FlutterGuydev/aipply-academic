import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import 'observations.dart';
import 'quality_access.dart';

/// Jarayon 04, ustoz tomoni: o'z natijalarini ko'radi, "Yangi natija"ni
/// qabul qiladi yoki [evaluationAppealDays] kun ichida e'tiroz bildiradi.
/// E'tiroz admin paneldagi "Sifat nazorati › E'tirozlar"ga tushadi.
extension EvaluationResponse on Observation {
  /// E'tiroz muddati: e'lon qilingandan [evaluationAppealDays] kun.
  DateTime? get appealDue =>
      publishedAt?.add(const Duration(days: evaluationAppealDays));

  /// Ustoz javobini kutayotgan natija.
  bool get awaitsResponse => status == ObservationStatus.newResult;

  bool appealOpen(DateTime now) =>
      awaitsResponse && appealDue != null && !now.isAfter(appealDue!);
}

/// Ustozning o'z baholashlari (Interface Segregation: admin
/// [ObservationRepository] ga tegmaydi).
abstract interface class MyEvaluationsRepository {
  /// Ustozning e'lon qilingan va belgilangan kuzatuvlari.
  Future<Result<List<Observation>>> evaluationsOf(String teacherId);

  /// Yangi natija → Yakunlangan.
  Future<Result<Observation>> accept(String id, {required AppUser by});

  /// Yangi natija → E'tiroz.
  Future<Result<Observation>> appeal(
    String id,
    String reason, {
    required AppUser by,
  });
}

/// Ustozning e'lon qilingan natijalari: javob kutayotganlari tepada,
/// keyin eng yangisi.
final class GetMyEvaluations {
  const GetMyEvaluations(this._repo);
  final MyEvaluationsRepository _repo;

  Future<Result<List<Observation>>> call(AppUser me) async =>
      (await _repo.evaluationsOf(me.id)).map(
        (list) =>
            list
                .where(
                  (o) =>
                      o.teacherId == me.id &&
                      o.status != ObservationStatus.scheduled,
                )
                .toList()
              ..sort((a, b) {
                if (a.awaitsResponse != b.awaitsResponse) {
                  return a.awaitsResponse ? -1 : 1;
                }
                return b.scheduledAt.compareTo(a.scheduledAt);
              }),
      );
}

/// "Qabul qilish": natija yakunlanadi.
final class AcceptEvaluation {
  const AcceptEvaluation(this._repo);
  final MyEvaluationsRepository _repo;

  Future<Result<Observation>> call(Observation o, {required AppUser by}) async {
    if (o.teacherId != by.id) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (!o.awaitsResponse) {
      return Result.err(
        InvalidTransitionFailure(o.status, ObservationStatus.finalized),
      );
    }
    return _repo.accept(o.id, by: by);
  }
}

/// "E'tiroz bildirish": muddat ichida, kamida [qualityCommentMin] belgi.
final class AppealEvaluation {
  const AppealEvaluation(this._repo, this._clock);
  final MyEvaluationsRepository _repo;
  final Clock _clock;

  static const reasonField = 'evaluationAppealReason';

  Map<String, ValidationReason> validate(String reason) {
    final t = reason.trim();
    return {
      if (t.isEmpty)
        reasonField: ValidationReason.empty
      else if (t.length < qualityCommentMin)
        reasonField: ValidationReason.tooShort,
    };
  }

  Future<Result<Observation>> call(
    Observation o,
    String reason, {
    required AppUser by,
  }) async {
    if (o.teacherId != by.id) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (!o.awaitsResponse) {
      return Result.err(
        InvalidTransitionFailure(o.status, ObservationStatus.appealed),
      );
    }
    if (!o.appealOpen(_clock.now())) {
      return const Result.err(RuleFailure(QualityRule.appealWindowClosed));
    }
    final errors = validate(reason);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.appeal(o.id, reason.trim(), by: by);
  }
}
