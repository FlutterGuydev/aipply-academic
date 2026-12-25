import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../presenters/domain_labels.dart';

enum LoginStep { phone, code }

final class LoginState extends Equatable {
  const LoginState({
    this.step = LoginStep.phone,
    this.submitting = false,
    this.challenge,
    this.phoneError,
    this.codeError,
    this.formError,
    this.needsTelegramLink = false,
  });

  final LoginStep step;
  final bool submitting;

  /// Kod yuborilgandan keyin: qaysi raqamga, qachon qayta so'rash mumkin.
  final LoginCodeChallenge? challenge;

  final String? phoneError;
  final String? codeError;

  /// Maydonga tegishli bo'lmagan xato (ruxsat yo'q, internet, limit).
  final String? formError;

  /// Foydalanuvchi botda raqamini hali ulashmagan — "Botni ochish" tugmasi kerak.
  final bool needsTelegramLink;

  LoginState _clean() => LoginState(step: step, challenge: challenge);

  @override
  List<Object?> get props => [
    step,
    submitting,
    challenge,
    phoneError,
    codeError,
    formError,
    needsTelegramLink,
  ];
}

/// Ikki qadamli kirish: raqam → Telegram'dan kelgan kod.
class LoginCubit extends Cubit<LoginState> {
  LoginCubit({required this._requestCode, required this._verifyCode})
    : super(const LoginState());

  final RequestLoginCode _requestCode;
  final VerifyLoginCode _verifyCode;

  /// Foydalanuvchi yozishni boshlasa, eski xato yo'qoladi.
  void clearErrors() {
    final clean = state._clean();
    if (state != clean && !state.submitting) emit(clean);
  }

  /// 1-qadam. [phoneDigits] — +998 dan keyingi 9 ta raqam.
  Future<void> requestCode(String phoneDigits) => _sendCode('998$phoneDigits');

  /// Kod kelmadi — o'sha raqamga qayta yuborish.
  Future<void> resendCode() async {
    final phone = state.challenge?.phone;
    if (phone != null) await _sendCode(phone.digits);
  }

  Future<void> _sendCode(String phone) async {
    if (state.submitting) return; // Ikki marta bosish — bitta so'rov.
    emit(
      LoginState(
        step: state.step,
        challenge: state.challenge,
        submitting: true,
      ),
    );
    final result = await _requestCode(phone);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => _withFailure(failure),
        (challenge) => LoginState(step: LoginStep.code, challenge: challenge),
      ),
    );
  }

  /// 2-qadam.
  Future<void> verify(String code) async {
    final challenge = state.challenge;
    if (challenge == null || state.submitting) return;
    emit(
      LoginState(step: LoginStep.code, challenge: challenge, submitting: true),
    );
    final result = await _verifyCode(
      phone: challenge.phone,
      code: code,
      codeLength: challenge.codeLength,
    );
    if (isClosed) return;
    // Muvaffaqiyatda sessiya o'zgaradi va router o'zi ilovani ochadi.
    emit(result.fold(_withFailure, (_) => state._clean()));
  }

  /// Boshqa raqam bilan kirish.
  void changePhone() => emit(const LoginState());

  LoginState _withFailure(Failure f) {
    final base = (step: state.step, challenge: state.challenge);
    return switch (f) {
      ValidationFailure(field: PhoneNumber.fieldName) => LoginState(
        step: LoginStep.phone,
        phoneError: f.message,
      ),
      ValidationFailure(field: VerifyLoginCode.codeField) ||
      LoginCodeFailure(problem: LoginCodeProblem.invalidCode) => LoginState(
        step: base.step,
        challenge: base.challenge,
        codeError: f.message,
      ),
      LoginCodeFailure(problem: LoginCodeProblem.channelNotLinked) =>
        LoginState(
          step: LoginStep.phone,
          formError: f.message,
          needsTelegramLink: true,
        ),
      _ => LoginState(
        step: base.step,
        challenge: base.challenge,
        formError: f.message,
      ),
    };
  }
}
