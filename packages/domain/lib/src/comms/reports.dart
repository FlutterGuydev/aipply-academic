import 'package:equatable/equatable.dart';

import '../core/result.dart';

/// Hisobotlar katalogi.
enum ReportKind { lessonReports, workload, kpi, tasks, onboarding }

/// Davr: shu hafta, shu oy, o'tgan oy.
enum ReportPeriod { thisWeek, thisMonth, lastMonth }

/// Ko'rsatkich bahosi — rang taqdimot qatlamida tanlanadi.
enum ReportSignal { neutral, good, warning, bad }

/// Yuqoridagi kartalar: "Topshirilgan — 89% — 152 tadan 135 tasi".
final class ReportMetric extends Equatable {
  const ReportMetric({
    required this.label,
    required this.value,
    required this.caption,
    this.signal = ReportSignal.neutral,
  });

  final String label;
  final String value;
  final String caption;
  final ReportSignal signal;

  @override
  List<Object?> get props => [label, value, caption, signal];
}

/// Diagramma ustuni. [flagged] — chegaradan tashqari (masalan, yuklama > 100%).
final class ReportBar extends Equatable {
  const ReportBar({
    required this.label,
    required this.value,
    required this.valueLabel,
    this.flagged = false,
  });

  final String label;
  final double value;
  final String valueLabel;
  final bool flagged;

  @override
  List<Object?> get props => [label, value, valueLabel, flagged];
}

final class AcademicReport extends Equatable {
  const AcademicReport({
    required this.kind,
    required this.period,
    required this.periodLabel,
    required this.generatedAt,
    required this.metrics,
    required this.barsTitle,
    required this.bars,
    required this.columns,
    required this.rows,
    this.flaggedRows = const {},
    this.note,
  });

  final ReportKind kind;
  final ReportPeriod period;

  /// "21–27 dekabr", "Dekabr 2026".
  final String periodLabel;
  final DateTime generatedAt;
  final List<ReportMetric> metrics;
  final String barsTitle;
  final List<ReportBar> bars;

  /// Jadval: sarlavhalar va qatorlar (CSV ham shundan).
  final List<String> columns;
  final List<List<String>> rows;

  /// E'tibor talab qiladigan qatorlar indekslari.
  final Set<int> flaggedRows;
  final String? note;

  bool get isEmpty => rows.isEmpty;

  /// Jadval CSV ko'rinishida (sarlavha + qatorlar).
  String toCsv() => Csv.encode([columns, ...rows]);

  @override
  List<Object?> get props => [
    kind,
    period,
    periodLabel,
    generatedAt,
    metrics,
    barsTitle,
    bars,
    columns,
    rows,
    flaggedRows,
    note,
  ];
}

/// RFC 4180: vergul, qo'shtirnoq yoki yangi qator bo'lsa — qiymat qo'shtirnoqqa
/// olinadi, ichidagi qo'shtirnoq ikkilanadi. Qatorlar CRLF bilan ajraladi.
abstract final class Csv {
  static String field(String v) {
    final needsQuotes =
        v.contains(',') ||
        v.contains('"') ||
        v.contains('\n') ||
        v.contains('\r') ||
        v.startsWith(' ') ||
        v.endsWith(' ');
    return needsQuotes ? '"${v.replaceAll('"', '""')}"' : v;
  }

  static String encode(List<List<String>> rows) =>
      rows.map((r) => r.map(field).join(',')).join('\r\n');
}

abstract interface class ReportRepository {
  /// [branchId] null — barcha filiallar.
  Future<Result<AcademicReport>> report(
    ReportKind kind,
    ReportPeriod period, {
    String? branchId,
  });
}

final class GetReport {
  const GetReport(this._repo);
  final ReportRepository _repo;

  Future<Result<AcademicReport>> call(
    ReportKind kind,
    ReportPeriod period, {
    String? branchId,
  }) => _repo.report(kind, period, branchId: branchId);
}
