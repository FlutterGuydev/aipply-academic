import 'dart:math' as math;

import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Hisobotlar mavjud demo manbalardan hisoblanadi: ustozlar, yuklama, KPI,
/// vazifalar, onbording. Davr tanlansa, hajm shu davrga moslab olinadi.
final class DemoReports {
  DemoReports(this._store);

  final DemoStore _store;

  DateTime get _now => _store.now;

  static int _seed(String id) =>
      id.codeUnits.fold(7, (a, b) => (a * 31 + b) % 9973);

  static String _d1(double v) => v.toStringAsFixed(1).replaceAll('.', ',');
  static String _pct(double ratio) => '${(ratio * 100).round()}%';

  static const _months = [
    'yanvar',
    'fevral',
    'mart',
    'aprel',
    'may',
    'iyun',
    'iyul',
    'avgust',
    'sentabr',
    'oktabr',
    'noyabr',
    'dekabr',
  ];

  static String _cap(String s) => '${s[0].toUpperCase()}${s.substring(1)}';

  DateTime get _monday =>
      _now.dateOnly.subtract(Duration(days: _now.weekday - 1));

  String _periodLabel(ReportPeriod p) {
    switch (p) {
      case ReportPeriod.thisWeek:
        final a = _monday;
        final b = a.add(const Duration(days: 6));
        return a.month == b.month
            ? '${a.day}–${b.day} ${_months[b.month - 1]}'
            : '${a.day} ${_months[a.month - 1]} – ${b.day} ${_months[b.month - 1]}';
      case ReportPeriod.thisMonth:
        return '${_cap(_months[_now.month - 1])} ${_now.year}';
      case ReportPeriod.lastMonth:
        final m = DateTime(_now.year, _now.month - 1);
        return '${_cap(_months[m.month - 1])} ${m.year}';
    }
  }

  /// Davr ichida bitta guruh uchun o'tilgan darslar soni (haftada 3 ta).
  double _weeks(ReportPeriod p) => switch (p) {
    // Dushanba–shanba: o'tgan ish kunlari ulushi.
    ReportPeriod.thisWeek => math.min(_now.weekday, 6) / 6,
    ReportPeriod.thisMonth => _now.day / 7,
    ReportPeriod.lastMonth => 30 / 7,
  };

  Iterable<TeacherSummary> _teachers(String? branchId) => _store
      .teachers
      .teachers
      .where((t) => branchId == null || t.branchId == branchId);

  String _branchName(String id) =>
      _store.branches.where((b) => b.id == id).firstOrNull?.name ?? id;

  AcademicReport report(
    ReportKind kind,
    ReportPeriod period, {
    String? branchId,
  }) => switch (kind) {
    ReportKind.lessonReports => _lessonReports(period, branchId),
    ReportKind.workload => _workload(period, branchId),
    ReportKind.kpi => _kpi(period, branchId),
    ReportKind.tasks => _tasks(period, branchId),
    ReportKind.onboarding => _onboarding(period, branchId),
  };

  AcademicReport _base(
    ReportKind kind,
    ReportPeriod period, {
    required List<ReportMetric> metrics,
    required String barsTitle,
    required List<ReportBar> bars,
    required List<String> columns,
    required List<List<String>> rows,
    Set<int> flagged = const {},
    String? note,
  }) => AcademicReport(
    kind: kind,
    period: period,
    periodLabel: _periodLabel(period),
    generatedAt: _now,
    metrics: metrics,
    barsTitle: barsTitle,
    bars: bars,
    columns: columns,
    rows: rows,
    flaggedRows: flagged,
    note: note,
  );

  // --------------------------------------------------------- dars hisobotlari

  static const lessonReportTarget = 0.85;

  AcademicReport _lessonReports(ReportPeriod period, String? branchId) {
    final weeks = _weeks(period);
    final items =
        [
          for (final t in _teachers(branchId))
            if (t.status == TeacherStatus.active && (t.groupCount ?? 0) > 0)
              () {
                final expected = math.max(
                  1,
                  (t.groupCount! * 3 * weeks).round(),
                );
                final seed = _seed(t.id);
                final rate = switch (t.id) {
                  'u_madina' => 0.96,
                  'u_rustam' => 0.78,
                  'u_kamron' => 0.82,
                  _ => 0.86 + (seed % 12) / 100,
                };
                final submitted = math.min(expected, (expected * rate).round());
                final late = (submitted * (seed % 3) / 25).round();
                return (
                  t: t,
                  expected: expected,
                  submitted: submitted,
                  late: late,
                );
              }(),
        ]..sort(
          (a, b) =>
              (a.submitted / a.expected).compareTo(b.submitted / b.expected),
        );
    final expected = items.fold(0, (s, i) => s + i.expected);
    final submitted = items.fold(0, (s, i) => s + i.submitted);
    final late = items.fold(0, (s, i) => s + i.late);
    final rate = expected == 0 ? 0.0 : submitted / expected;
    final worst = items.firstOrNull;
    return _base(
      ReportKind.lessonReports,
      period,
      metrics: [
        ReportMetric(
          label: 'Topshirilgan hisobotlar',
          value: _pct(rate),
          caption: '$expected tadan $submitted tasi topshirilgan',
          signal: rate >= lessonReportTarget
              ? ReportSignal.good
              : ReportSignal.warning,
        ),
        ReportMetric(
          label: 'Topshirilmagan',
          value: '${expected - submitted}',
          caption: 'Muddat — dars kuni 23:00',
          signal: expected - submitted > 0
              ? ReportSignal.warning
              : ReportSignal.good,
        ),
        ReportMetric(
          label: 'Kechikib topshirilgan',
          value: '$late',
          caption: '23:00 dan keyin',
        ),
        ReportMetric(
          label: "Eng past ko'rsatkich",
          value: worst == null ? '—' : _pct(worst.submitted / worst.expected),
          caption: worst?.t.fullName ?? "Ma'lumot yo'q",
          signal:
              worst != null &&
                  worst.submitted / worst.expected < lessonReportTarget
              ? ReportSignal.bad
              : ReportSignal.neutral,
        ),
      ],
      barsTitle: 'Ustozlar bo\'yicha, %',
      bars: [
        for (final i in items.reversed)
          ReportBar(
            label: i.t.firstName,
            value: i.submitted / i.expected * 100,
            valueLabel: '${(i.submitted / i.expected * 100).round()}',
            flagged: i.submitted / i.expected < lessonReportTarget,
          ),
      ],
      columns: const [
        'Ustoz',
        'Filial',
        'Kutilgan',
        'Topshirilgan',
        'Kechikkan',
        'Ulush',
      ],
      rows: [
        for (final i in items)
          [
            i.t.fullName,
            _branchName(i.t.branchId),
            '${i.expected}',
            '${i.submitted}',
            '${i.late}',
            _pct(i.submitted / i.expected),
          ],
      ],
      flagged: {
        for (final (n, i) in items.indexed)
          if (i.submitted / i.expected < lessonReportTarget) n,
      },
      note:
          "Maqsad — kamida ${(lessonReportTarget * 100).round()}% hisobot "
          "o'z vaqtida topshirilishi.",
    );
  }

  // ----------------------------------------------------------------- yuklama

  AcademicReport _workload(ReportPeriod period, String? branchId) {
    final items = [
      for (final t in _teachers(branchId))
        if (_store.teachers.workload(t.id) case final w?)
          () {
            final h = w.history.map((e) => e.hours).toList();
            final booked = switch (period) {
              ReportPeriod.thisWeek => w.workload.bookedHours,
              ReportPeriod.thisMonth =>
                h.skip(h.length - 4).fold(0.0, (s, v) => s + v) / 4,
              ReportPeriod.lastMonth =>
                h.take(2).fold(0.0, (s, v) => s + v) / 2,
            };
            return (
              t: t,
              load: Workload(
                bookedHours: (booked * 10).roundToDouble() / 10,
                limitHours: w.workload.limitHours,
              ),
            );
          }(),
    ]..sort((a, b) => b.load.ratio.compareTo(a.load.ratio));
    final over = items.where((i) => i.load.level == WorkloadLevel.over).length;
    final high = items.where((i) => i.load.level == WorkloadLevel.high).length;
    final avg = items.isEmpty
        ? 0.0
        : items.fold(0.0, (s, i) => s + i.load.ratio) / items.length;
    final free = items.fold(
      0.0,
      (s, i) => s + math.max(0, i.load.limitHours - i.load.bookedHours),
    );
    String state(Workload w) => switch (w.level) {
      WorkloadLevel.over => 'Ortiqcha',
      WorkloadLevel.high => 'Yuqori',
      WorkloadLevel.normal => "Me'yorda",
    };
    return _base(
      ReportKind.workload,
      period,
      metrics: [
        ReportMetric(
          label: "O'rtacha yuklama",
          value: _pct(avg),
          caption: '${items.length} ustoz, haftalik chegaradan',
        ),
        ReportMetric(
          label: 'Chegaradan oshgan',
          value: '$over',
          caption: over == 0
              ? "Hech kim yo'q"
              : "O'rinbosarlikka taklif qilinmaydi",
          signal: over > 0 ? ReportSignal.bad : ReportSignal.good,
        ),
        ReportMetric(
          label: 'Yuqori yuklama',
          value: '$high',
          caption: '90–100%, yangi dars tasdiq bilan',
          signal: high > 0 ? ReportSignal.warning : ReportSignal.neutral,
        ),
        ReportMetric(
          label: "Bo'sh sig'im",
          value: '${_d1(free)} soat',
          caption: 'Haftasiga, chegaragacha',
        ),
      ],
      barsTitle: 'Yuklama, % (chegara — 100)',
      bars: [
        for (final i in items)
          ReportBar(
            label: i.t.firstName,
            value: i.load.ratio * 100,
            valueLabel: '${(i.load.ratio * 100).round()}',
            flagged: i.load.level == WorkloadLevel.over,
          ),
      ],
      columns: const [
        'Ustoz',
        'Filial',
        'Band soat',
        'Chegara',
        'Yuklama',
        'Holat',
      ],
      rows: [
        for (final i in items)
          [
            i.t.fullName,
            _branchName(i.t.branchId),
            _d1(i.load.bookedHours),
            _d1(i.load.limitHours),
            _pct(i.load.ratio),
            state(i.load),
          ],
      ],
      flagged: {
        for (final (n, i) in items.indexed)
          if (i.load.level == WorkloadLevel.over) n,
      },
      note: period == ReportPeriod.thisWeek
          ? null
          : "Davr bo'yicha haftalik o'rtacha.",
    );
  }

  // --------------------------------------------------------------------- KPI

  static const kpiAttention = 75.0;

  AcademicReport _kpi(ReportPeriod period, String? branchId) {
    final items = [
      for (final t in _teachers(branchId))
        if (t.status == TeacherStatus.active)
          if (_store.teachers.kpi(t.id) case final k?)
            () {
              final done = k.finalized;
              final score = done.lastOrNull?.score;
              final prev = done.length > 1 ? done[done.length - 2].score : null;
              return (t: t, k: k, score: score, prev: prev);
            }(),
    ]..sort((a, b) => (b.score ?? -1).compareTo(a.score ?? -1));
    final scored = items.where((i) => i.score != null).toList();
    final noData = items.length - scored.length;
    final avg = scored.isEmpty
        ? null
        : scored.fold(0.0, (s, i) => s + i.score!) / scored.length;
    int bucket(double lo, double hi) =>
        scored.where((i) => i.score! >= lo && i.score! < hi).length;
    final last = DateTime(_now.year, _now.month - 1);
    final top = scored.firstOrNull;
    final bottom = scored.lastOrNull;
    return _base(
      ReportKind.kpi,
      period,
      metrics: [
        ReportMetric(
          label: "O'rtacha KPI",
          value: avg == null ? '—' : _d1(avg),
          caption: '${scored.length} ustoz, ${_months[last.month - 1]}',
        ),
        ReportMetric(
          label: 'Eng yuqori',
          value: top == null ? '—' : _d1(top.score!),
          caption: top?.t.fullName ?? "Ma'lumot yo'q",
          signal: ReportSignal.good,
        ),
        ReportMetric(
          label: "E'tibor kerak",
          value: '${scored.where((i) => i.score! < kpiAttention).length}',
          caption: bottom == null
              ? "${_d1(kpiAttention)} dan past"
              : 'Eng past: ${bottom.t.fullName}, ${_d1(bottom.score!)}',
          signal: scored.any((i) => i.score! < kpiAttention)
              ? ReportSignal.warning
              : ReportSignal.good,
        ),
        ReportMetric(
          label: "Kam ma'lumot",
          value: '$noData',
          caption: 'Ball chiqarilmagan',
        ),
      ],
      barsTitle: "Taqsimot, ustozlar soni",
      bars: [
        ReportBar(
          label: '90+',
          value: bucket(90, 101).toDouble(),
          valueLabel: '${bucket(90, 101)}',
        ),
        ReportBar(
          label: '80–89',
          value: bucket(80, 90).toDouble(),
          valueLabel: '${bucket(80, 90)}',
        ),
        ReportBar(
          label: '75–79',
          value: bucket(75, 80).toDouble(),
          valueLabel: '${bucket(75, 80)}',
        ),
        ReportBar(
          label: '<75',
          value: bucket(0, 75).toDouble(),
          valueLabel: '${bucket(0, 75)}',
          flagged: bucket(0, 75) > 0,
        ),
        ReportBar(
          label: "Kam ma'l.",
          value: noData.toDouble(),
          valueLabel: '$noData',
        ),
      ],
      columns: const [
        'Ustoz',
        'Filial',
        'KPI',
        "O'zgarish",
        'Dars sifati',
        'Hisobot va intizom',
      ],
      rows: [
        for (final i in items)
          [
            i.t.fullName,
            _branchName(i.t.branchId),
            i.score == null ? "Kam ma'lumot" : _d1(i.score!),
            i.score == null || i.prev == null
                ? '—'
                : '${i.score! >= i.prev! ? '+' : '−'}${_d1((i.score! - i.prev!).abs())}',
            i.k.scores[KpiComponent.lessonQuality]?.round().toString() ?? '—',
            i.k.scores[KpiComponent.reportsAndDiscipline]?.round().toString() ??
                '—',
          ],
      ],
      flagged: {
        for (final (n, i) in items.indexed)
          if (i.score != null && i.score! < kpiAttention) n,
      },
      note: period == ReportPeriod.lastMonth
          ? 'KPI qaror uchun asos — jazo yoki daraja bermaydi.'
          : '${_cap(_months[_now.month - 1])} hali yakunlanmagan — oxirgi '
                'yakunlangan oy (${_months[last.month - 1]}) ko\'rsatilgan.',
    );
  }

  // ---------------------------------------------------------------- vazifalar

  AcademicReport _tasks(ReportPeriod period, String? branchId) {
    final factor = switch (period) {
      ReportPeriod.thisWeek => 0.35,
      ReportPeriod.thisMonth => 1.0,
      ReportPeriod.lastMonth => 1.2,
    };
    final items = [
      for (final t in _teachers(branchId))
        if (t.status == TeacherStatus.active)
          () {
            if (t.id == _store.madina.id) {
              // Madina vazifalari — haqiqiy demo ma'lumotdan.
              final list = _store.tasks.where((x) => x.assigneeId == t.id);
              int count(TaskStatus s) =>
                  list.where((x) => x.effectiveStatus(_now) == s).length;
              return (
                t: t,
                given: list.length,
                approved: count(TaskStatus.approved),
                review: count(TaskStatus.inReview),
                overdue: count(TaskStatus.overdue),
              );
            }
            final seed = _seed(t.id);
            final given = math.max(1, ((4 + seed % 4) * factor).round());
            final overdue = seed % 5 == 0 ? 1 : 0;
            final review = math.min(given - overdue, seed % 2);
            final approved = math.max(
              0,
              ((given - overdue - review) * 0.8).round(),
            );
            return (
              t: t,
              given: given,
              approved: approved,
              review: review,
              overdue: overdue,
            );
          }(),
    ]..sort((a, b) => b.overdue.compareTo(a.overdue));
    final given = items.fold(0, (s, i) => s + i.given);
    final approved = items.fold(0, (s, i) => s + i.approved);
    final review = items.fold(0, (s, i) => s + i.review);
    final overdue = items.fold(0, (s, i) => s + i.overdue);
    final open = given - approved - review - overdue;
    return _base(
      ReportKind.tasks,
      period,
      metrics: [
        ReportMetric(
          label: 'Berilgan vazifalar',
          value: '$given',
          caption: '${items.length} ustozga',
        ),
        ReportMetric(
          label: 'Tasdiqlangan',
          value: given == 0 ? '—' : _pct(approved / given),
          caption: '$given tadan $approved tasi',
          signal: ReportSignal.good,
        ),
        ReportMetric(
          label: 'Tekshiruvda',
          value: '$review',
          caption: 'Natija kutilmoqda',
        ),
        ReportMetric(
          label: "Muddati o'tgan",
          value: '$overdue',
          caption: overdue == 0 ? "Yo'q" : 'Ustoz bilan gaplashing',
          signal: overdue > 0 ? ReportSignal.bad : ReportSignal.good,
        ),
      ],
      barsTitle: "Holatlar bo'yicha",
      bars: [
        ReportBar(
          label: 'Tasdiqlangan',
          value: approved.toDouble(),
          valueLabel: '$approved',
        ),
        ReportBar(
          label: 'Bajarilmoqda',
          value: open.toDouble(),
          valueLabel: '$open',
        ),
        ReportBar(
          label: 'Tekshiruvda',
          value: review.toDouble(),
          valueLabel: '$review',
        ),
        ReportBar(
          label: "Muddati o'tgan",
          value: overdue.toDouble(),
          valueLabel: '$overdue',
          flagged: overdue > 0,
        ),
      ],
      columns: const [
        'Ustoz',
        'Berilgan',
        'Tasdiqlangan',
        'Tekshiruvda',
        "Muddati o'tgan",
        'Bajarilish',
      ],
      rows: [
        for (final i in items)
          [
            i.t.fullName,
            '${i.given}',
            '${i.approved}',
            '${i.review}',
            '${i.overdue}',
            i.given == 0 ? '—' : _pct(i.approved / i.given),
          ],
      ],
      flagged: {
        for (final (n, i) in items.indexed)
          if (i.overdue > 0) n,
      },
    );
  }

  // ---------------------------------------------------------------- onbording

  static const _candidateStatus = {
    CandidateStatus.inProgress: 'Jarayonda',
    CandidateStatus.inReview: 'Tekshiruvda',
    CandidateStatus.rework: 'Qayta ishlashda',
    CandidateStatus.overdue: "Muddati o'tgan",
    CandidateStatus.awaitingDecision: 'Yakuniy tasdiqda',
    CandidateStatus.approved: 'Tasdiqlangan',
    CandidateStatus.rejected: 'Rad etilgan',
  };

  AcademicReport _onboarding(ReportPeriod period, String? branchId) {
    final list = [
      for (final c in _store.onboarding.candidates())
        if (branchId == null || c.candidate.branchId == branchId) c,
    ];
    final durations = _store.onboarding.recentDurations;
    final avg = durations.isEmpty
        ? 0.0
        : durations.fold(0, (s, d) => s + d) / durations.length;
    final overdue = list
        .where((c) => c.statusAt(_now) == CandidateStatus.overdue)
        .length;
    final deciding = list
        .where((c) => c.statusAt(_now) == CandidateStatus.awaitingDecision)
        .length;
    return _base(
      ReportKind.onboarding,
      period,
      metrics: [
        ReportMetric(
          label: 'Faol nomzodlar',
          value: '${list.length}',
          caption: deciding == 0
              ? "Yakuniy tasdiqda hech kim yo'q"
              : '$deciding nafari yakuniy tasdiqda',
        ),
        ReportMetric(
          label: "O'rtacha davomiylik",
          value: '${avg.round()} kun',
          caption: 'Oxirgi ${durations.length} nomzod',
          signal: avg <= 14 ? ReportSignal.good : ReportSignal.warning,
        ),
        ReportMetric(
          label: 'Kechikayotgan',
          value: '$overdue',
          caption: 'Bosqich muddati o\'tgan',
          signal: overdue > 0 ? ReportSignal.bad : ReportSignal.good,
        ),
        ReportMetric(
          label: "O'rtacha bajarilish",
          value: list.isEmpty
              ? '—'
              : _pct(list.fold(0.0, (s, c) => s + c.progress) / list.length),
          caption: 'Tasdiqlangan bosqichlar',
        ),
      ],
      barsTitle: 'Oxirgi nomzodlar davomiyligi, kun (dastur — 14)',
      bars: [
        for (final (i, d) in durations.indexed)
          ReportBar(
            label: '${i + 1}-nomzod',
            value: d.toDouble(),
            valueLabel: '$d',
            flagged: d > 14,
          ),
      ],
      columns: const [
        'Nomzod',
        'Filial',
        'Bosqichlar',
        'Hozirgi bosqich',
        'Kun',
        'Holat',
      ],
      rows: [
        for (final c in list)
          [
            c.candidate.fullName,
            _branchName(c.candidate.branchId),
            '${c.approvedCount}/${c.stages.length}',
            c.current == null
                ? 'Hammasi tasdiqlangan'
                : '${c.currentOrder}. ${c.current!.stage.title}',
            '${c.dayOf(_now)}/${c.durationDays}',
            _candidateStatus[c.statusAt(_now)]!,
          ],
      ],
      flagged: {
        for (final (n, c) in list.indexed)
          if (c.statusAt(_now) == CandidateStatus.overdue) n,
      },
      note: 'Onbording holati joriy — davr faqat sarlavhaga ta\'sir qiladi.',
    );
  }
}
