import 'package:domain/domain.dart';

import '../demo/demo_career.dart';
import '../demo/demo_store.dart';

/// Etap dasturlari: kunlik/haftalik reja, kandidat 14 kun, assistent,
/// o'qituvchi, master, diktator — repository'lar (Abstract Factory'ning
/// bo'lagi). [Backend.career] orqali olinadi.
abstract interface class CareerBackend {
  CareerRepository get career;
}

Future<T> _delay<T>(T Function() body) =>
    Future.delayed(DemoStore.latency, body);

final class DemoCareerBackend implements CareerBackend {
  DemoCareerBackend(this._store);

  final DemoStore _store;

  late final DemoCareer _data = DemoCareer(_store);

  @override
  late final CareerRepository career = _DemoCareerRepository(_data);

  /// Faqat testlar uchun: davr testining to'g'ri javoblari (savol id → variant).
  Map<String, int> answerKey(String teacherId, String periodKey) =>
      _data.answerKey(teacherId, periodKey);
}

final class _DemoCareerRepository implements CareerRepository {
  _DemoCareerRepository(this._data);
  final DemoCareer _data;

  @override
  Future<Result<List<CareerEnrollment>>> enrollments() =>
      _delay(() => Result.ok(_data.enrollments()));

  @override
  Future<Result<CareerEnrollment>> enrollment(String teacherId) => _delay(
    () => switch (_data.enrollment(teacherId)) {
      final e? => Result.ok(e),
      null => const Result.err(NotFoundFailure()),
    },
  );

  @override
  Future<Result<CareerProgress>> progress(String teacherId) => _delay(
    () => switch (_data.progress(teacherId)) {
      final p? => Result.ok(p),
      null => const Result.err(NotFoundFailure()),
    },
  );

  @override
  Future<Result<CareerProgress>> complete(
    String teacherId,
    String itemId, {
    required AppUser by,
  }) => _delay(() => _data.complete(teacherId, itemId, by));

  @override
  Future<Result<CareerProgress>> observe(
    String teacherId,
    String itemId,
    LessonObservation observation, {
    required AppUser by,
  }) => _delay(() => _data.observe(teacherId, itemId, observation, by));

  @override
  Future<Result<StageTest>> test(String teacherId, String periodKey) => _delay(
    () => switch (_data.test(teacherId, periodKey)) {
      final t? => Result.ok(t),
      null => const Result.err(NotFoundFailure()),
    },
  );

  @override
  Future<Result<StageTestResult>> submitTest(
    String teacherId,
    String periodKey,
    Map<String, int> answers, {
    required AppUser by,
  }) => _delay(() => _data.submitTest(teacherId, periodKey, answers, by));
}
