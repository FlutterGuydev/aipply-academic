import 'package:url_launcher/url_launcher.dart';

/// Kirish kodlari keladigan Telegram bot.
/// Boshqa bot uchun: `--dart-define=TELEGRAM_BOT=<username>`.
abstract final class TelegramBot {
  static const username = String.fromEnvironment(
    'TELEGRAM_BOT',
    defaultValue: 'aipplydepartmentuquvbulim_bot',
  );

  static String get handle => '@$username';

  /// `start=login` — bot /start ni ko'radi va raqam ulashish tugmasini chiqaradi.
  static final Uri startUri = Uri.parse('https://t.me/$username?start=login');

  /// Telegram ilovasida (bo'lmasa brauzerda) botni ochadi.
  static Future<bool> open() =>
      launchUrl(startUri, mode: LaunchMode.externalApplication);
}
