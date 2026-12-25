import 'package:equatable/equatable.dart';

import '../core/failure.dart';
import '../core/result.dart';

/// O'zbekiston telefon raqami: +998 XX XXX XX XX.
/// Qiymat obyekti: yaratilgan bo'lsa — demak to'g'ri.
final class PhoneNumber extends Equatable {
  const PhoneNumber._(this.digits);

  /// Faqat raqamlar, 998 bilan boshlanadi, 12 ta belgi.
  final String digits;

  static const fieldName = 'phone';

  static Result<PhoneNumber> parse(String input) {
    var d = input.replaceAll(RegExp(r'\D'), '');
    if (d.isEmpty) {
      return const Result.err(
        ValidationFailure(fieldName, ValidationReason.empty),
      );
    }
    if (d.length == 9) d = '998$d';
    // "+998 90 123 45" — raqam to'liq emas (alohida xabar: "9 ta raqam kiriting").
    if (d.length < 9 || (d.startsWith('998') && d.length < 12)) {
      return const Result.err(
        ValidationFailure(fieldName, ValidationReason.tooShort),
      );
    }
    if (d.length != 12 || !d.startsWith('998')) {
      return const Result.err(
        ValidationFailure(fieldName, ValidationReason.invalidFormat),
      );
    }
    return Result.ok(PhoneNumber._(d));
  }

  /// +998 90 123 45 67
  String get formatted =>
      '+${digits.substring(0, 3)} ${digits.substring(3, 5)} '
      '${digits.substring(5, 8)} ${digits.substring(8, 10)} '
      '${digits.substring(10)}';

  /// +998 90 *** ** 67 — ro'yxatlarda maxfiy ko'rinish.
  String get masked =>
      '+${digits.substring(0, 3)} ${digits.substring(3, 5)} *** ** '
      '${digits.substring(10)}';

  @override
  List<Object?> get props => [digits];

  @override
  String toString() => formatted;
}
