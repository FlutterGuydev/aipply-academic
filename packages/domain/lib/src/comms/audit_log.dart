import 'package:equatable/equatable.dart';

import '../audit/audit.dart';
import '../core/clock.dart';
import '../core/result.dart';

/// Davr: bugun, 7 kun, 30 kun, hammasi.
enum AuditPeriod {
  today(0),
  week(7),
  month(30),
  all(null);

  const AuditPeriod(this.days);

  /// null — chegara yo'q; 0 — faqat bugun.
  final int? days;
}

final class AuditFilter extends Equatable {
  const AuditFilter({
    this.area,
    this.actor,
    this.period = AuditPeriod.month,
    this.query = '',
  });

  final AuditArea? area;
  final String? actor;
  final AuditPeriod period;
  final String query;

  bool get isEmpty =>
      area == null &&
      actor == null &&
      period == AuditPeriod.month &&
      query.trim().isEmpty;

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp('[ʻʼ‘’`\']'), "'");

  bool matches(AuditEntry e, DateTime now) {
    if (area != null && e.area != area) return false;
    if (actor != null && e.actorName != actor) return false;
    final days = period.days;
    if (days != null) {
      final from = now.dateOnly.subtract(Duration(days: days));
      if (e.at.isBefore(from)) return false;
    }
    final q = _norm(query.trim());
    if (q.isEmpty) return true;
    final text = _norm(
      '${e.actorName} ${e.action} ${e.target} ${e.details ?? ''}',
    );
    return q.split(RegExp(r'\s+')).every(text.contains);
  }

  List<AuditEntry> apply(Iterable<AuditEntry> all, DateTime now) =>
      all.where((e) => matches(e, now)).toList();

  AuditFilter copyWith({
    AuditArea? Function()? area,
    String? Function()? actor,
    AuditPeriod? period,
    String? query,
  }) => AuditFilter(
    area: area != null ? area() : this.area,
    actor: actor != null ? actor() : this.actor,
    period: period ?? this.period,
    query: query ?? this.query,
  );

  @override
  List<Object?> get props => [area, actor, period, query];
}

abstract interface class AuditRepository {
  Future<Result<List<AuditEntry>>> entries();
}

final class GetAuditLog {
  const GetAuditLog(this._repo);
  final AuditRepository _repo;

  /// Yangisidan eskisiga. Vaqti bir xil yozuvlar repository tartibida qoladi.
  Future<Result<List<AuditEntry>>> call() async =>
      (await _repo.entries()).map((l) {
        final indexed = l.indexed.toList()
          ..sort((a, b) {
            final byTime = b.$2.at.compareTo(a.$2.at);
            return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
          });
        return [for (final (_, e) in indexed) e];
      });
}
