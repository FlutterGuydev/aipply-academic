import 'package:equatable/equatable.dart';

/// Domain xatolari. Foydalanuvchiga ko'rsatiladigan matn taqdimot qatlamida
/// tanlanadi (SRP): domain faqat xato turini biladi.
sealed class Failure extends Equatable {
  const Failure();

  @override
  List<Object?> get props => [];
}

/// Internet yo'q yoki serverga ulanib bo'lmadi.
final class NetworkFailure extends Failure {
  const NetworkFailure();
}

/// Server javob bermadi yoki kutilmagan xato.
final class ServerFailure extends Failure {
  const ServerFailure([this.details]);
  final String? details;

  @override
  List<Object?> get props => [details];
}

/// Kirish kodi bilan bog'liq muammo.
final class LoginCodeFailure extends Failure {
  const LoginCodeFailure(this.problem, {this.retryAt, this.attemptsLeft});

  final LoginCodeProblem problem;

  /// [LoginCodeProblem.tooManyRequests] da: qachon qayta so'rash mumkin.
  final DateTime? retryAt;

  /// [LoginCodeProblem.invalidCode] da: nechta urinish qoldi.
  final int? attemptsLeft;

  @override
  List<Object?> get props => [problem, retryAt, attemptsLeft];
}

enum LoginCodeProblem {
  /// Raqam tizimda ro'yxatdan o'tmagan.
  accountNotFound,

  /// Foydalanuvchi hali Telegram botda raqamini ulashmagan.
  channelNotLinked,

  /// Kod noto'g'ri.
  invalidCode,

  /// Kod muddati o'tgan yoki so'ralmagan.
  expired,

  /// Bitta kod uchun urinishlar tugadi.
  tooManyAttempts,

  /// Kod juda tez-tez so'ralmoqda.
  tooManyRequests,
}

/// Bu bo'lim foydalanuvchi roliga ochiq emas.
final class PermissionDeniedFailure extends Failure {
  const PermissionDeniedFailure();
}

/// So'ralgan yozuv topilmadi.
final class NotFoundFailure extends Failure {
  const NotFoundFailure();
}

/// Kiritilgan qiymat noto'g'ri. [field] — qaysi maydon.
final class ValidationFailure extends Failure {
  const ValidationFailure(this.field, this.reason);
  final String field;
  final ValidationReason reason;

  @override
  List<Object?> get props => [field, reason];
}

enum ValidationReason { empty, invalidFormat, tooShort, inPast }

/// Formada bir nechta maydon noto'g'ri: "2 ta maydonni to'g'rilang".
final class InvalidFormFailure extends Failure {
  const InvalidFormFailure(this.fields);

  /// Maydon nomi → sabab.
  final Map<String, ValidationReason> fields;

  @override
  List<Object?> get props => [fields];
}

/// Shunday yozuv allaqachon bor (masalan, telefon raqami takrorlandi).
/// [existingId] — mavjud yozuv: UI uni ochib ko'rsatadi.
final class AlreadyExistsFailure extends Failure {
  const AlreadyExistsFailure(this.field, this.existingId);
  final String field;
  final String existingId;

  @override
  List<Object?> get props => [field, existingId];
}

/// Holatlar oqimi ruxsat bermaydigan o'tish (masalan, Tugadi → Rejalashtirilgan).
final class InvalidTransitionFailure extends Failure {
  const InvalidTransitionFailure(this.from, this.to);
  final Object from;
  final Object to;

  @override
  List<Object?> get props => [from, to];
}

/// Biznes qoidasi buzilmoqda (masalan, yuklamasi oshgan ustozga taklif).
final class BusinessRuleFailure extends Failure {
  const BusinessRuleFailure(this.rule);
  final BusinessRule rule;

  @override
  List<Object?> get props => [rule];
}

/// Modulga xos biznes qoidasi buzilmoqda. [rule] — modul o'z enum'ini beradi
/// (masalan, `GroupRule.teacherAtLimit`); matnni taqdimot qatlami tanlaydi.
final class RuleFailure extends Failure {
  const RuleFailure(this.rule);
  final Enum rule;

  @override
  List<Object?> get props => [rule];
}

enum BusinessRule {
  substituteOverloaded,
  substituteBusy,
  lessonNotAwaitingSubstitute,

  /// Onbording: "Istisnosiz" bosqichni dasturdan olib tashlab bo'lmaydi.
  strictStage,

  /// Onbording: chiqariladigan qoralama yo'q.
  nothingToPublish,

  /// Onbording: ball o'tish chegarasidan past — tasdiqlash tavsiya qilinmaydi.
  belowPassScore,

  /// Onbording: barcha bosqichlar tasdiqlanmaguncha nomzod tasdiqlanmaydi.
  stagesIncomplete,
}
