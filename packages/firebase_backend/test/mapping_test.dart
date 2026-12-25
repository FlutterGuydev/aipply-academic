import 'package:domain/domain.dart';
import 'package:firebase_backend/firebase_backend.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('server xatosi → Failure', () {
    Failure map(String code, Object? details) =>
        FirebaseAuthRepository.mapFunctionsError(code, details);

    test('sabab details.reason dan olinadi', () {
      expect(
        map('failed-precondition', {'reason': 'channelNotLinked'}),
        const LoginCodeFailure(LoginCodeProblem.channelNotLinked),
      );
      expect(
        map('invalid-argument', {'reason': 'invalidCode', 'attemptsLeft': 3}),
        const LoginCodeFailure(LoginCodeProblem.invalidCode, attemptsLeft: 3),
      );
      expect(
        map('permission-denied', {'reason': 'permissionDenied'}),
        const PermissionDeniedFailure(),
      );
    });

    test('retryAt millisekunddan vaqtga aylanadi', () {
      final f = map('resource-exhausted', {
        'reason': 'tooManyRequests',
        'retryAt': 1798000000000,
      });
      expect(
        (f as LoginCodeFailure).retryAt,
        DateTime.fromMillisecondsSinceEpoch(1798000000000),
      );
    });

    test("sababsiz xato: tarmoq yoki server", () {
      expect(map('unavailable', null), const NetworkFailure());
      expect(map('internal', null), const ServerFailure('internal'));
    });
  });

  group('users/{uid} → AppUser', () {
    test("to'liq hujjat", () {
      final u = UserMapper.fromFirestore('u_madina', {
        'phone': '998901234567',
        'firstName': 'Madina',
        'lastName': 'Karimova',
        'role': 'teacher',
        'level': 'teacher',
        'branchIds': ['b1'],
        'direction': 'Prompt Engineering',
      })!;
      expect(u.fullName, 'Madina Karimova');
      expect(u.role, UserRole.teacher);
      expect(u.level, TeacherLevel.teacher);
      expect(u.branchIds, ['b1']);
    });

    test("noma'lum rol yoki raqam — null, ilova yiqilmaydi", () {
      expect(
        UserMapper.fromFirestore('x', {
          'phone': '998901234567',
          'role': 'boss',
        }),
        isNull,
      );
      expect(
        UserMapper.fromFirestore('x', {'phone': '123', 'role': 'teacher'}),
        isNull,
      );
    });
  });
}
