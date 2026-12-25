import '../core/failure.dart';
import '../core/result.dart';
import 'app_user.dart';
import 'auth_repository.dart';
import 'login_code.dart';
import 'phone_number.dart';
import 'user_role.dart';

/// 1-qadam: raqamni tekshiradi va kirish kodini so'raydi.
final class RequestLoginCode {
  const RequestLoginCode(this._auth, {required this.audience});

  final AuthRepository _auth;
  final AppAudience audience;

  Future<Result<LoginCodeChallenge>> call(String phone) async =>
      switch (PhoneNumber.parse(phone)) {
        Err(:final failure) => Result.err(failure),
        Ok(:final value) => await _auth.requestLoginCode(
          phone: value,
          audience: audience,
        ),
      };
}

/// 2-qadam: kodni tekshiradi. Rol shu ilovaga ruxsat bermasa — sessiya yopiladi.
final class VerifyLoginCode {
  const VerifyLoginCode(this._auth, {required this.audience});

  final AuthRepository _auth;
  final AppAudience audience;

  static const codeField = 'code';

  Future<Result<AppUser>> call({
    required PhoneNumber phone,
    required String code,
    int codeLength = LoginCodeChallenge.defaultCodeLength,
  }) async {
    final digits = code.replaceAll(RegExp(r'\s'), '');
    if (digits.isEmpty) {
      return const Result.err(
        ValidationFailure(codeField, ValidationReason.empty),
      );
    }
    if (digits.length != codeLength || !RegExp(r'^\d+$').hasMatch(digits)) {
      return const Result.err(
        ValidationFailure(codeField, ValidationReason.invalidFormat),
      );
    }

    final result = await _auth.verifyLoginCode(
      phone: phone,
      code: digits,
      audience: audience,
    );
    if (result case Ok(:final value) when !value.role.canAccess(audience)) {
      await _auth.signOut();
      return const Result.err(PermissionDeniedFailure());
    }
    return result;
  }
}

final class SignOut {
  const SignOut(this._auth);
  final AuthRepository _auth;

  Future<void> call() => _auth.signOut();
}
