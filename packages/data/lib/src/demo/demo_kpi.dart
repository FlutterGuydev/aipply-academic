import 'package:domain/domain.dart';

import 'demo_store.dart';

/// KPI moduli: oylik natijalar, vaznlar taklifi va e'tirozlar (demo).
///
/// Oxirgi oy yo'nalish ballari ustoz profilidan ([DemoTeachers.kpi]);
/// oldingi oylar uchun ballar oy natijasiga mos ravishda suriladi.
final class DemoKpi {
  DemoKpi(this._store);

  final DemoStore _store;

  DateTime get _now => _store.now;
  DateTime get _nextMonth => DateTime(_now.year, _now.month + 1);
  DateTime get _lastMonth => DateTime(_now.year, _now.month - 1);

  /// Qabul qilingan e'tirozlar: (ustoz, oy, yo'nalish) → yangi ball.
  final _overrides = <(String, DateTime, KpiComponent), double>{};

  // --------------------------------------------------------------- oylar

  List<DateTime> months() => [
    for (final m
        in _store.teachers.kpi('u_madina')?.months ?? const <MonthlyKpi>[])
      if (m.hasEnoughData) m.month,
  ];

  KpiMonth month(DateTime month) {
    final rows = <TeacherKpiRow>[];
    for (final t in _store.teachers.teachers) {
      if (t.status == TeacherStatus.onboarding) continue;
      final report = _store.teachers.kpi(t.id);
      if (report == null || report.months.isEmpty) continue;
      final i = report.months.indexWhere((m) => m.month == month);
      if (i < 0) continue;
      final monthly = report.months[i];
      final latest = report.latest!;
      var scores = <KpiComponent, double>{};
      if (monthly.month == latest.month) {
        scores = {...report.scores};
      } else if (monthly.score != null && latest.score != null) {
        final shift = monthly.score! - latest.score!;
        scores = {
          for (final e in report.scores.entries)
            e.key: ((e.value + shift).clamp(0, 100) * 10).roundToDouble() / 10,
        };
      }
      var total = monthly.score;
      var changed = false;
      for (final c in KpiComponent.values) {
        final o = _overrides[(t.id, month, c)];
        if (o != null) {
          scores[c] = o;
          changed = true;
        }
      }
      if (changed) total = KpiWeights.standard.total(scores);
      rows.add(
        TeacherKpiRow(
          teacherId: t.id,
          name: t.fullName,
          branchId: t.branchId,
          level: t.level,
          scores: scores,
          total: total,
          previousTotal: i > 0 ? report.months[i - 1].score : null,
          openAppeals: _appeals
              .where((a) => a.isOpen && a.teacherId == t.id && a.month == month)
              .length,
        ),
      );
    }
    rows.sort((a, b) {
      if ((a.total == null) != (b.total == null)) {
        return a.total == null ? 1 : -1;
      }
      return (b.total ?? 0).compareTo(a.total ?? 0);
    });
    return KpiMonth(month: month, rows: rows, weights: KpiWeights.standard);
  }

  // ------------------------------------------------------------- vaznlar

  late KpiWeightsProposal? _pending = KpiWeightsProposal(
    id: 'kw_2',
    weights: KpiWeights(const {
      KpiComponent.lessonQuality: 35,
      KpiComponent.studentResults: 25,
      KpiComponent.reportsAndDiscipline: 15,
      KpiComponent.tasks: 10,
      KpiComponent.development: 15,
    }),
    effectiveFrom: _nextMonth,
    proposedByName: 'Nilufar Saidova',
    proposedAt: _store.at(const Duration(days: -1, hours: -2)),
    status: KpiProposalStatus.pending,
    note:
        "Rivojlanish rejasiga ko'proq e'tibor: trening va ochiq darslar "
        'ulushini oshiramiz.',
  );

  KpiWeightsProposal? _upcoming;

  late final List<KpiWeightsProposal> _history = [
    KpiWeightsProposal(
      id: 'kw_1',
      weights: KpiWeights.standard,
      effectiveFrom: DateTime(_now.year, _now.month - 6),
      proposedByName: 'Sardor Umarov',
      proposedAt: DateTime(_now.year, _now.month - 7, 18, 11),
      status: KpiProposalStatus.approved,
      decidedByName: 'Shahnoza Yusupova',
      decidedAt: DateTime(_now.year, _now.month - 7, 22, 16),
    ),
  ];

  KpiSettings settings() => KpiSettings(
    current: KpiWeights.standard,
    nextMonth: _nextMonth,
    pending: _pending,
    upcoming: _upcoming,
    history: [..._history]
      ..sort((a, b) => b.proposedAt.compareTo(a.proposedAt)),
  );

  Result<KpiWeightsProposal> propose(KpiWeights w, String? note, AppUser by) {
    if (_pending != null) {
      return const Result.err(RuleFailure(QualityRule.proposalPending));
    }
    final p = KpiWeightsProposal(
      id: 'kw_${_history.length + 3}',
      weights: w,
      effectiveFrom: _nextMonth,
      proposedByName: by.fullName,
      proposedAt: _now,
      status: KpiProposalStatus.pending,
      note: note,
    );
    _pending = p;
    _store.audit.record(
      by,
      AuditArea.kpi,
      'KPI vaznlarini taklif qildi',
      '${UzMonths.title(_nextMonth)} uchun',
      details: _describe(w),
    );
    return Result.ok(p);
  }

  Result<KpiWeightsProposal> decide(
    String id,
    bool approve,
    String? comment,
    AppUser by,
  ) {
    final p = _pending;
    if (p == null || p.id != id) return const Result.err(NotFoundFailure());
    final decided = KpiWeightsProposal(
      id: p.id,
      weights: p.weights,
      effectiveFrom: p.effectiveFrom,
      proposedByName: p.proposedByName,
      proposedAt: p.proposedAt,
      status: approve ? KpiProposalStatus.approved : KpiProposalStatus.rejected,
      note: p.note,
      decidedByName: by.fullName,
      decidedAt: _now,
      decisionComment: comment,
    );
    _pending = null;
    if (approve) _upcoming = decided;
    _history.add(decided);
    _store.audit.record(
      by,
      AuditArea.kpi,
      approve ? 'KPI vaznlarini tasdiqladi' : 'KPI vaznlarini rad etdi',
      '${UzMonths.title(p.effectiveFrom)} uchun',
      details: approve ? _describe(p.weights) : comment,
    );
    return Result.ok(decided);
  }

  static String _describe(KpiWeights w) =>
      [for (final c in KpiComponent.values) '${w.of(c)}'].join('/');

  // ------------------------------------------------------------ e'tirozlar

  late final List<KpiAppeal> _appeals = [
    KpiAppeal(
      id: 'ka_1',
      teacherId: 'u_rustam',
      teacherName: 'Rustam Qodirov',
      month: _lastMonth,
      component: KpiComponent.reportsAndDiscipline,
      currentScore: _store.teachers
          .kpi('u_rustam')!
          .scores[KpiComponent.reportsAndDiscipline]!,
      reason:
          "2 ta hisobot kechikkan deb hisoblangan, lekin o'sha kuni tizim "
          "ishlamagan. Texnik bo'lim tasdig'i ilova qilingan.",
      filedAt: _store.at(const Duration(days: -3, hours: -4)),
    ),
    KpiAppeal(
      id: 'ka_0',
      teacherId: 'u_shahzoda',
      teacherName: 'Shahzoda Mirzayeva',
      month: DateTime(_lastMonth.year, _lastMonth.month - 1),
      component: KpiComponent.tasks,
      currentScore: 70,
      reason:
          "Vazifa muddati uzaytirilgan edi, kechikish hisoblanmasligi kerak.",
      filedAt: DateTime(_now.year, _now.month - 1, 4, 10),
      status: KpiAppealStatus.accepted,
      resolvedByName: 'Sardor Umarov',
      resolvedAt: DateTime(_now.year, _now.month - 1, 6, 15),
      comment: "Muddat rasman uzaytirilgan, vazifalar bali qayta hisoblandi.",
      newScore: 82,
    ),
  ];

  List<KpiAppeal> appeals() => List.unmodifiable(_appeals);

  Result<KpiAppeal> resolve(
    String id,
    bool accept,
    double? newScore,
    String comment,
    AppUser by,
  ) {
    final i = _appeals.indexWhere((a) => a.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    final a = _appeals[i];
    if (!a.isOpen) {
      return Result.err(
        InvalidTransitionFailure(a.status, KpiAppealStatus.accepted),
      );
    }
    final resolved = KpiAppeal(
      id: a.id,
      teacherId: a.teacherId,
      teacherName: a.teacherName,
      month: a.month,
      component: a.component,
      currentScore: a.currentScore,
      reason: a.reason,
      filedAt: a.filedAt,
      status: accept ? KpiAppealStatus.accepted : KpiAppealStatus.rejected,
      resolvedByName: by.fullName,
      resolvedAt: _now,
      comment: comment,
      newScore: newScore,
    );
    _appeals[i] = resolved;
    if (accept) _overrides[(a.teacherId, a.month, a.component)] = newScore!;
    _store.teachers.log(
      a.teacherId,
      "KPI e'tirozi ko'rib chiqildi",
      accept ? 'Qabul qilindi, yangi ball ${_n(newScore!)}' : 'Rad etildi',
    );
    _store.audit.record(
      by,
      AuditArea.kpi,
      accept ? "KPI e'tirozini qabul qildi" : "KPI e'tirozini rad etdi",
      '${a.teacherName}, ${UzMonths.title(a.month)}',
      details: comment,
    );
    return Result.ok(resolved);
  }

  static String _n(double v) => v == v.roundToDouble()
      ? '${v.round()}'
      : v.toStringAsFixed(1).replaceAll('.', ',');
}

/// "Yanvar 2027" — audit matnlari uchun (data qatlami app_core'ni bilmaydi).
abstract final class UzMonths {
  static const _names = [
    'Yanvar',
    'Fevral',
    'Mart',
    'Aprel',
    'May',
    'Iyun',
    'Iyul',
    'Avgust',
    'Sentabr',
    'Oktabr',
    'Noyabr',
    'Dekabr',
  ];

  static String title(DateTime d) => '${_names[d.month - 1]} ${d.year}';
}
