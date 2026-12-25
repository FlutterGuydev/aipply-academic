import '../core/result.dart';
import 'app_user.dart';
import 'login_code.dart';
import 'phone_number.dart';
import 'user_role.dart';

/// Kirish va sessiya. Hisoblarni admin yaratadi — ochiq ro'yxatdan o'tish yo'q.
///
/// Kirish ikki qadamli: telefon raqami → bir martalik kod (Telegram bot
/// orqali keladi) → sessiya. Kodni yaratish, yuborish va tekshirish serverda.
abstract interface class AuthRepository {
  /// Joriy sessiya o'zgarishlari (kirdi / chiqdi).
  Stream<AppUser?> watchSession();

  AppUser? get currentUser;

  /// Foydalanuvchiga kirish kodini yuboradi. Server rol shu ilovaga
  /// ruxsat berishini kod yuborishdan oldin tekshiradi.
  Future<Result<LoginCodeChallenge>> requestLoginCode({
    required PhoneNumber phone,
    required AppAudience audience,
  });

  /// Kodni tekshiradi va to'g'ri bo'lsa sessiya ochadi.
  Future<Result<AppUser>> verifyLoginCode({
    required PhoneNumber phone,
    required String code,
    required AppAudience audience,
  });

  Future<void> signOut();
}
