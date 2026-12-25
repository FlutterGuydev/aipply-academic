import 'package:equatable/equatable.dart';

import 'phone_number.dart';

/// Yuborilgan kirish kodi haqida server javobi. Kodning o'zi bu yerda yo'q —
/// u faqat foydalanuvchining Telegram'iga boradi.
final class LoginCodeChallenge extends Equatable {
  const LoginCodeChallenge({
    required this.phone,
    required this.expiresAt,
    required this.resendAt,
    this.codeLength = defaultCodeLength,
    this.recipientHint,
  });

  static const defaultCodeLength = 6;

  final PhoneNumber phone;

  /// Shu vaqtdan keyin kod qabul qilinmaydi.
  final DateTime expiresAt;

  /// Shu vaqtgacha yangi kod so'rab bo'lmaydi.
  final DateTime resendAt;

  final int codeLength;

  /// Kod qayerga ketgani, masalan "@madina_k". Bo'lmasligi mumkin.
  final String? recipientHint;

  @override
  List<Object?> get props => [
    phone,
    expiresAt,
    resendAt,
    codeLength,
    recipientHint,
  ];
}
