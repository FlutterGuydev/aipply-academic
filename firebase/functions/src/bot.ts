// Telegram bot suhbati: foydalanuvchi raqamini ulashadi — shu bilan
// telefon raqami va Telegram chat bog'lanadi. Kodlar keyin shu chatga keladi.

import { normalizePhone, type UserDirectory } from './model';
import type { LinkStore } from './stores';
import { escapeHtml, type MessageSender, type TelegramUpdate } from './telegram';

export interface BotDeps {
  directory: UserDirectory;
  links: LinkStore;
  sender: MessageSender;
  now: () => number;
}

const shareContactKeyboard = {
  keyboard: [[{ text: '📱 Raqamni ulashish', request_contact: true }]],
  resize_keyboard: true,
  one_time_keyboard: true,
};
const removeKeyboard = { remove_keyboard: true };

export const BOT_TEXT = {
  welcome:
    '👋 <b>Aipply Academy</b> — akademik boshqaruv tizimi.\n\n' +
    "Tizimga kirish kodlari shu yerga keladi. Buning uchun telefon raqamingizni ulashing — pastdagi tugmani bosing.",
  notOwnContact: "Faqat o'zingizning raqamingizni ulashing — pastdagi tugmani bosing.",
  notFound:
    "Bu raqam Aipply Academy tizimida topilmadi.\nMenejeringizdan raqamingizni tizimga qo'shishni so'rang, so'ng qayta urining.",
  linked: (name: string) =>
    `✅ ${escapeHtml(name)}, raqamingiz ulandi.\n\n` +
    "Endi ilovada telefon raqamingizni kiriting — kirish kodi shu chatga keladi.",
  help:
    "Ilovada telefon raqamingizni kiriting — kirish kodi shu yerga keladi.\n" +
    "Raqamni qayta ulash uchun /start ni bosing.",
} as const;

export async function handleUpdate(update: TelegramUpdate, d: BotDeps): Promise<void> {
  const msg = update.message;
  // Faqat shaxsiy chat: guruhda kod yuborish xavfli.
  if (!msg || msg.chat.type !== 'private' || !msg.from || msg.from.is_bot) return;
  const chatId = msg.chat.id;

  if (msg.contact) {
    // Boshqa odamning kontaktini yuborib, uning kodlarini olib bo'lmasin.
    if (msg.contact.user_id !== msg.from.id) {
      await d.sender.send(chatId, BOT_TEXT.notOwnContact, shareContactKeyboard);
      return;
    }
    const phone = normalizePhone(msg.contact.phone_number);
    const user = phone ? await d.directory.findByPhone(phone) : null;
    if (!phone || !user || !user.active) {
      await d.sender.send(chatId, BOT_TEXT.notFound, removeKeyboard);
      return;
    }
    await d.links.save(phone, {
      chatId,
      telegramUserId: msg.from.id,
      ...(msg.from.username ? { username: msg.from.username } : {}),
      ...(msg.from.first_name ? { firstName: msg.from.first_name } : {}),
      linkedAt: d.now(),
    });
    await d.sender.send(chatId, BOT_TEXT.linked(user.firstName), removeKeyboard);
    return;
  }

  if (msg.text?.startsWith('/start')) {
    await d.sender.send(chatId, BOT_TEXT.welcome, shareContactKeyboard);
    return;
  }
  await d.sender.send(chatId, BOT_TEXT.help);
}
