import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../organization/teacher_level.dart';
import '../performance/performance.dart';
import 'quality_access.dart';

/// KPI yo'nalishlari vaznlari (jami aniq 100, har biri 5–50).
final class KpiWeights extends Equatable {
  const KpiWeights(this.values);

  /// Amaldagi standart vaznlar: 35/25/20/10/10.
  static final standard = KpiWeights({
    for (final c in KpiComponent.values) c: c.weight,
  });

  static const minWeight = 5;
  static const maxWeight = 50;
  static const sumField = 'kpiWeightsSum';

  static String field(KpiComponent c) => 'kpiWeight.${c.name}';

  final Map<KpiComponent, int> values;

  int of(KpiComponent c) => values[c] ?? 0;

  int get sum => KpiComponent.values.fold(0, (s, c) => s + of(c));

  /// KPI = Σ ball × vazn. Biror yo'nalish bo'yicha ball bo'lmasa — null
  /// ("Kam ma'lumot").
  double? total(Map<KpiComponent, double> scores) {
    if (!KpiComponent.values.every(scores.containsKey)) return null;
    final sum = KpiComponent.values.fold<double>(
      0,
      (s, c) => s + contribution(c, scores[c]!),
    );
    return (sum * 10).roundToDouble() / 10;
  }

  double contribution(KpiComponent c, double score) => score * of(c) / 100;

  Map<String, ValidationReason> validate() => {
    for (final c in KpiComponent.values)
      if (!values.containsKey(c))
        field(c): ValidationReason.empty
      else if (of(c) < minWeight || of(c) > maxWeight)
        field(c): ValidationReason.invalidFormat,
    if (sum != 100) sumField: ValidationReason.invalidFormat,
  };

  @override
  List<Object?> get props => [for (final c in KpiComponent.values) values[c]];
}

/// Ball oralig'i: a'lo ≥ 85, xavf < 75.
enum KpiBand {
  excellent,
  good,
  risk,
  insufficient;

  static const excellentFrom = 85.0;
  static const riskBelow = 75.0;

  static KpiBand of(double? total) => total == null
      ? insufficient
      : total >= excellentFrom
      ? excellent
      : total < riskBelow
      ? risk
      : good;
}

/// KPI jadvalidagi bitta ustoz.
final class TeacherKpiRow extends Equatable {
  const TeacherKpiRow({
    required this.teacherId,
    required this.name,
    required this.branchId,
    required this.level,
    required this.scores,
    required this.total,
    this.previousTotal,
    this.openAppeals = 0,
  });

  final String teacherId;
  final String name;
  final String branchId;
  final TeacherLevel level;

  /// Yo'nalishlar bo'yicha ball (0..100). Yetishmasa — "Kam ma'lumot".
  final Map<KpiComponent, double> scores;
  final double? total;
  final double? previousTotal;
  final int openAppeals;

  KpiBand get band => KpiBand.of(total);

  double? get delta => total == null || previousTotal == null
      ? null
      : ((total! - previousTotal!) * 10).roundToDouble() / 10;

  @override
  List<Object?> get props => [
    teacherId,
    name,
    branchId,
    level,
    scores,
    total,
    previousTotal,
    openAppeals,
  ];
}

/// Bir oyning KPI natijalari.
final class KpiMonth extends Equatable {
  const KpiMonth({
    required this.month,
    required this.rows,
    required this.weights,
  });

  /// Oyning birinchi kuni.
  final DateTime month;
  final List<TeacherKpiRow> rows;

  /// Shu oy hisoblangan vaznlar.
  final KpiWeights weights;

  List<TeacherKpiRow> inBranch(String? branchId) => [
    for (final r in rows)
      if (branchId == null || r.branchId == branchId) r,
  ];

  double? average([String? branchId]) {
    final t = [
      for (final r in inBranch(branchId))
        if (r.total != null) r.total!,
    ];
    if (t.isEmpty) return null;
    return ((t.reduce((a, b) => a + b) / t.length) * 10).roundToDouble() / 10;
  }

  int count(KpiBand band, [String? branchId]) =>
      inBranch(branchId).where((r) => r.band == band).length;

  @override
  List<Object?> get props => [month, rows, weights];
}

/// Tanlangan oy va mavjud (yakunlangan) oylar.
final class KpiOverview extends Equatable {
  const KpiOverview({required this.months, required this.selected});

  /// Eskisidan yangisiga.
  final List<DateTime> months;
  final KpiMonth selected;

  @override
  List<Object?> get props => [months, selected];
}

enum KpiProposalStatus { pending, approved, rejected }

/// Keyingi oy uchun vaznlar taklifi (akademik rahbar tasdiqlaydi).
final class KpiWeightsProposal extends Equatable {
  const KpiWeightsProposal({
    required this.id,
    required this.weights,
    required this.effectiveFrom,
    required this.proposedByName,
    required this.proposedAt,
    required this.status,
    this.note,
    this.decidedByName,
    this.decidedAt,
    this.decisionComment,
  });

  final String id;
  final KpiWeights weights;

  /// Qaysi oydan amal qiladi (oyning birinchi kuni).
  final DateTime effectiveFrom;
  final String proposedByName;
  final DateTime proposedAt;
  final KpiProposalStatus status;
  final String? note;
  final String? decidedByName;
  final DateTime? decidedAt;
  final String? decisionComment;

  @override
  List<Object?> get props => [
    id,
    weights,
    effectiveFrom,
    proposedByName,
    proposedAt,
    status,
    note,
    decidedByName,
    decidedAt,
    decisionComment,
  ];
}

final class KpiSettings extends Equatable {
  const KpiSettings({
    required this.current,
    required this.nextMonth,
    this.pending,
    this.upcoming,
    this.history = const [],
  });

  /// Hozir amaldagi vaznlar.
  final KpiWeights current;

  /// Taklif shu oydan amal qiladi.
  final DateTime nextMonth;

  /// Ko'rib chiqilayotgan taklif.
  final KpiWeightsProposal? pending;

  /// Tasdiqlangan, keyingi oydan amal qiladigan vaznlar.
  final KpiWeightsProposal? upcoming;

  /// Ko'rib chiqilgan takliflar, yangisi birinchi.
  final List<KpiWeightsProposal> history;

  @override
  List<Object?> get props => [current, nextMonth, pending, upcoming, history];
}

enum KpiAppealStatus { open, accepted, rejected }

/// Ustozning KPI bo'yicha e'tirozi (bitta yo'nalish).
final class KpiAppeal extends Equatable {
  const KpiAppeal({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.month,
    required this.component,
    required this.currentScore,
    required this.reason,
    required this.filedAt,
    this.status = KpiAppealStatus.open,
    this.resolvedByName,
    this.resolvedAt,
    this.comment,
    this.newScore,
  });

  final String id;
  final String teacherId;
  final String teacherName;
  final DateTime month;
  final KpiComponent component;
  final double currentScore;
  final String reason;
  final DateTime filedAt;
  final KpiAppealStatus status;
  final String? resolvedByName;
  final DateTime? resolvedAt;
  final String? comment;
  final double? newScore;

  bool get isOpen => status == KpiAppealStatus.open;

  @override
  List<Object?> get props => [
    id,
    teacherId,
    teacherName,
    month,
    component,
    currentScore,
    reason,
    filedAt,
    status,
    resolvedByName,
    resolvedAt,
    comment,
    newScore,
  ];
}

abstract interface class KpiRepository {
  /// Yakunlangan oylar, eskisidan yangisiga.
  Future<Result<List<DateTime>>> months();
  Future<Result<KpiMonth>> month(DateTime month);
  Future<Result<KpiSettings>> settings();

  Future<Result<KpiWeightsProposal>> proposeWeights(
    KpiWeights weights, {
    String? note,
    required AppUser by,
  });

  Future<Result<KpiWeightsProposal>> decideWeights(
    String proposalId, {
    required bool approve,
    String? comment,
    required AppUser by,
  });

  Future<Result<List<KpiAppeal>>> appeals();

  Future<Result<KpiAppeal>> resolveAppeal(
    String appealId, {
    required bool accept,
    double? newScore,
    required String comment,
    required AppUser by,
  });
}

/// KPI sahifasi: [month] null — oxirgi yakunlangan oy.
final class GetKpiOverview {
  const GetKpiOverview(this._repo);
  final KpiRepository _repo;

  Future<Result<KpiOverview>> call({DateTime? month}) async {
    final months = await _repo.months();
    final list = months.valueOrNull;
    if (list == null) return Result.err(months.failureOrNull!);
    if (list.isEmpty) return const Result.err(NotFoundFailure());
    final pick = month != null && list.contains(month) ? month : list.last;
    return (await _repo.month(pick))
        .map((m) => KpiOverview(months: list, selected: m));
  }
}

final class GetKpiSettings {
  const GetKpiSettings(this._repo);
  final KpiRepository _repo;

  Future<Result<KpiSettings>> call() => _repo.settings();
}

final class GetKpiAppeals {
  const GetKpiAppeals(this._repo);
  final KpiRepository _repo;

  /// Ochiqlari birinchi, keyin yangisi birinchi.
  Future<Result<List<KpiAppeal>>> call() async => (await _repo.appeals()).map(
    (list) => [...list]
      ..sort((a, b) {
        if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
        return b.filedAt.compareTo(a.filedAt);
      }),
  );
}

/// Vaznlar taklifi: yig'indisi 100, har biri 5–50; bir vaqtda bitta taklif.
final class ProposeKpiWeights {
  const ProposeKpiWeights(this._repo);
  final KpiRepository _repo;

  Future<Result<KpiWeightsProposal>> call(
    KpiWeights weights, {
    String note = '',
    required AppUser by,
  }) async {
    if (!by.role.canProposeKpiWeights) {
      return const Result.err(PermissionDeniedFailure());
    }
    final errors = weights.validate();
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final s = await _repo.settings();
    final settings = s.valueOrNull;
    if (settings == null) return Result.err(s.failureOrNull!);
    if (settings.pending != null) {
      return const Result.err(RuleFailure(QualityRule.proposalPending));
    }
    if (weights == (settings.upcoming?.weights ?? settings.current)) {
      return const Result.err(RuleFailure(QualityRule.weightsUnchanged));
    }
    final text = note.trim();
    return _repo.proposeWeights(
      weights,
      note: text.isEmpty ? null : text,
      by: by,
    );
  }
}

/// Akademik rahbar qarori. Rad etishda sabab majburiy.
final class DecideKpiWeights {
  const DecideKpiWeights(this._repo);
  final KpiRepository _repo;

  static const commentField = 'kpiDecisionComment';

  Future<Result<KpiWeightsProposal>> call(
    KpiWeightsProposal p, {
    required bool approve,
    String comment = '',
    required AppUser by,
  }) async {
    if (!by.role.canDecideKpiWeights) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (p.status != KpiProposalStatus.pending) {
      return Result.err(
        InvalidTransitionFailure(
          p.status,
          approve ? KpiProposalStatus.approved : KpiProposalStatus.rejected,
        ),
      );
    }
    final text = comment.trim();
    if (!approve && text.isEmpty) {
      return const Result.err(
        ValidationFailure(commentField, ValidationReason.empty),
      );
    }
    if (!approve && text.length < qualityCommentMin) {
      return const Result.err(
        ValidationFailure(commentField, ValidationReason.tooShort),
      );
    }
    return _repo.decideWeights(
      p.id,
      approve: approve,
      comment: text.isEmpty ? null : text,
      by: by,
    );
  }
}

/// KPI e'tirozi: qabul qilinsa — yo'nalish bali yangilanadi.
final class ResolveKpiAppeal {
  const ResolveKpiAppeal(this._repo);
  final KpiRepository _repo;

  static const scoreField = 'kpiAppealScore';
  static const commentField = 'kpiAppealComment';

  Future<Result<KpiAppeal>> call(
    KpiAppeal a, {
    required bool accept,
    double? newScore,
    required String comment,
    required AppUser by,
  }) async {
    if (!by.role.canResolveKpiAppeals) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (!a.isOpen) {
      return Result.err(
        InvalidTransitionFailure(
          a.status,
          accept ? KpiAppealStatus.accepted : KpiAppealStatus.rejected,
        ),
      );
    }
    final text = comment.trim();
    final errors = {
      if (accept && newScore == null)
        scoreField: ValidationReason.empty
      else if (accept && (newScore! < 0 || newScore > 100))
        scoreField: ValidationReason.invalidFormat,
      if (text.isEmpty)
        commentField: ValidationReason.empty
      else if (text.length < qualityCommentMin)
        commentField: ValidationReason.tooShort,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    if (accept && newScore == a.currentScore) {
      return const Result.err(RuleFailure(QualityRule.scoreUnchanged));
    }
    return _repo.resolveAppeal(
      a.id,
      accept: accept,
      newScore: accept ? newScore : null,
      comment: text,
      by: by,
    );
  }
}

/// Keyingi oyning birinchi kuni.
DateTime nextMonthOf(Clock clock) {
  final n = clock.now();
  return DateTime(n.year, n.month + 1);
}
