import 'package:domain/domain.dart';
import 'package:test/test.dart';

/// Repozitoriy chaqirilmasligi kerak bo'lgan holatlar uchun.
final class _NoRepo implements TaskRepository {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('chaqirilmasin');
}

void main() {
  final now = DateTime(2026, 12, 23, 12);
  final clock = FixedClock(now);

  AcademicTask task(TaskStatus s, {Duration due = const Duration(days: 1)}) =>
      AcademicTask(
        id: 't',
        title: 'Vazifa',
        deadline: now.add(due),
        status: s,
        priority: TaskPriority.medium,
        assigneeId: 'u',
      );

  final user = AppUser(
    id: 'u',
    firstName: 'A',
    lastName: 'B',
    phone: PhoneNumber.parse('901234567').valueOrNull!,
    role: UserRole.teacher,
  );

  group('SubmitTask', () {
    final s = SubmitTask(_NoRepo(), clock);

    test('20 MB dan katta fayl rad etiladi', () {
      expect(
        s.validate(
          task(TaskStatus.inProgress),
          files: const [TaskFile('video.mp4', TaskFile.maxSizeKb + 1)],
          comment: '',
        ),
        {SubmitTask.filesField: ValidationReason.invalidFormat},
      );
    });

    test('juda uzun izoh rad etiladi, oddiy topshiriqda izoh ixtiyoriy', () {
      final files = const [TaskFile('a.pdf', 10)];
      expect(
        s.validate(task(TaskStatus.inProgress), files: files, comment: ''),
        isEmpty,
      );
      expect(
        s.validate(
          task(TaskStatus.inProgress),
          files: files,
          comment: 'x' * (SubmitTask.commentMax + 1),
        ),
        {SubmitTask.commentField: ValidationReason.invalidFormat},
      );
    });

    test("yangi vazifani boshlamasdan topshirib bo'lmaydi", () async {
      final r = await s(
        task(TaskStatus.newTask),
        by: user,
        files: const [TaskFile('a.pdf', 10)],
        comment: '',
      );
      expect(r.failureOrNull, isA<InvalidTransitionFailure>());
    });

    test("tasdiqlangan vazifani qayta boshlab bo'lmaydi", () async {
      final r = await StartTask(_NoRepo(), clock)(
        task(TaskStatus.approved, due: const Duration(days: -1)),
        by: user,
      );
      expect(r.failureOrNull, isA<InvalidTransitionFailure>());
    });
  });

  group('Hafta', () {
    test('dushanbadan boshlanadi, yil chegarasida ham', () {
      expect(weekStart(DateTime(2026, 12, 23, 18)), DateTime(2026, 12, 21));
      expect(weekStart(DateTime(2026, 12, 21)), DateTime(2026, 12, 21));
      expect(weekStart(DateTime(2027, 1, 3)), DateTime(2026, 12, 28));
    });
  });
}
