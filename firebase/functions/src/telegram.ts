// Telegram Bot API bilan ishlash. Token faqat serverda — ilovaga hech qachon tushmaydi.

export interface SendResult {
  ok: boolean;
  /** Foydalanuvchi botni bloklagan yoki chat yo'q — bog'lanishni o'chirish kerak. */
  unreachable: boolean;
  description?: string;
}

/** Xabar yuboruvchi (DIP): testlarda va emulyatorda soxta implementatsiya. */
export interface MessageSender {
  send(chatId: number, html: string, replyMarkup?: object): Promise<SendResult>;
}

export interface TelegramUser {
  id: number;
  is_bot?: boolean;
  first_name?: string;
  username?: string;
}

export interface TelegramUpdate {
  update_id: number;
  message?: {
    message_id: number;
    from?: TelegramUser;
    chat: { id: number; type: string };
    text?: string;
    contact?: { phone_number: string; user_id?: number; first_name?: string };
  };
}

export class TelegramApi implements MessageSender {
  constructor(private readonly token: string) {}

  async call<T>(method: string, body: object = {}): Promise<{ ok: boolean; result?: T; description?: string; error_code?: number }> {
    const res = await fetch(`https://api.telegram.org/bot${this.token}/${method}`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(method === 'getUpdates' ? 40_000 : 10_000),
    });
    return (await res.json()) as { ok: boolean; result?: T; description?: string; error_code?: number };
  }

  async send(chatId: number, html: string, replyMarkup?: object): Promise<SendResult> {
    try {
      const r = await this.call('sendMessage', {
        chat_id: chatId,
        text: html,
        parse_mode: 'HTML',
        link_preview_options: { is_disabled: true },
        ...(replyMarkup ? { reply_markup: replyMarkup } : {}),
      });
      return {
        ok: r.ok,
        // 403: bot bloklangan; 400 "chat not found": chat o'chirilgan.
        unreachable: !r.ok && (r.error_code === 403 || /chat not found/i.test(r.description ?? '')),
        description: r.description,
      };
    } catch (e) {
      return { ok: false, unreachable: false, description: String(e) };
    }
  }
}

/** HTML parse_mode uchun xavfsiz matn. */
export const escapeHtml = (s: string): string =>
  s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
