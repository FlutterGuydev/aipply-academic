import 'package:domain/domain.dart';

import '../demo/demo_engagement.dart';
import '../demo/demo_store.dart';

/// Gamifikatsiya (tanga, reyting, oy ustozi), o'quvchi bahosi, madaniyat
/// (qadriyatlar, odob-axloq, networking): repository'lar (Abstract Factory'ning
/// bo'lagi). [Backend.engagement] orqali olinadi. Xonalar grafigi va
/// eslatmalar mavjud sozlamalar va dars jadvali repository'laridan quriladi.
abstract interface class EngagementBackend {
  EngagementRepository get engagement;
}

Future<T> _delay<T>(T Function() body) =>
    Future.delayed(DemoStore.latency, body);

final class DemoEngagementBackend implements EngagementBackend {
  DemoEngagementBackend(DemoStore store) : _data = DemoEngagement(store);

  final DemoEngagement _data;

  @override
  late final EngagementRepository engagement = _DemoEngagementRepository(_data);
}

final class _DemoEngagementRepository implements EngagementRepository {
  _DemoEngagementRepository(this._data);

  final DemoEngagement _data;

  @override
  Future<Result<CoinRules>> coinRules() => _delay(() => Result.ok(_data.rules));

  @override
  Future<Result<CoinRules>> saveCoinRules(
    CoinRules rules, {
    required AppUser by,
  }) => _delay(() => Result.ok(_data.saveRules(rules, by)));

  @override
  Future<Result<List<TaskSubmissionRecord>>> taskSubmissions(
    DateTime from,
    DateTime to,
  ) => _delay(() => Result.ok(_data.taskSubmissions(from, to)));

  @override
  Future<Result<TeacherOfMonth?>> teacherOfMonth(DateTime month) =>
      _delay(() => Result.ok(_data.winner(month)));

  @override
  Future<Result<TeacherOfMonth?>> latestTeacherOfMonth() =>
      _delay(() => Result.ok(_data.latestWinner));

  @override
  Future<Result<TeacherOfMonth>> confirmTeacherOfMonth(
    TeacherOfMonth winner, {
    required AppUser by,
  }) => _delay(() {
    // Server ham tekshiradi: ikki marta tasdiqlanmaydi.
    if (_data.winner(winner.month) != null) {
      return const Result.err(RuleFailure(EngagementRule.alreadyConfirmed));
    }
    return Result.ok(_data.confirm(winner, by));
  });

  @override
  Future<Result<List<StudentRating>>> ratings() =>
      _delay(() => Result.ok(List.unmodifiable(_data.ratings)));

  @override
  Future<Result<List<StudentRating>>> addRatings(
    List<StudentRating> ratings, {
    required AppUser by,
  }) => _delay(() => Result.ok(_data.addRatings(ratings, by)));

  @override
  Future<Result<Map<CultureKind, CultureDoc>>> cultureDocs() =>
      _delay(() => Result.ok(Map.unmodifiable(_data.docs)));

  @override
  Future<Result<Map<CultureKind, Map<String, int>>>> cultureAcks() => _delay(
    () => Result.ok({
      for (final MapEntry(:key, :value) in _data.acks.entries)
        key: Map.unmodifiable(value),
    }),
  );

  @override
  Future<Result<CultureDoc>> publishCulture(
    CultureKind kind,
    List<CultureItem> items, {
    required AppUser by,
  }) => _delay(() => Result.ok(_data.publish(kind, items, by)));

  @override
  Future<Result<void>> acknowledgeCulture(
    CultureKind kind,
    int version, {
    required AppUser by,
  }) => _delay(() {
    if (_data.docs[kind]?.version != version) {
      return const Result.err(NotFoundFailure());
    }
    _data.acknowledge(kind, version, by);
    return const Result.ok(null);
  });

  @override
  Future<Result<List<StaffProfile>>> staffDirectory() =>
      _delay(() => Result.ok(_data.staff));

  @override
  Future<Result<StaffProfile>> updateStaff(
    String id, {
    required String position,
    required String duties,
    required String? telegram,
    required AppUser by,
  }) => _delay(
    () => _data.updateStaff(
      id,
      position: position,
      duties: duties,
      telegram: telegram,
      by: by,
    ),
  );
}
