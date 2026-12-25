// Saqlash interfeyslari. Firestore implementatsiyasi — firestore.ts da,
// xotiradagisi — testlarda.

import type { CodeRecord } from './codes';

export interface TelegramLink {
  chatId: number;
  telegramUserId: number;
  username?: string;
  firstName?: string;
  linkedAt: number;
}

/** Telefon raqami ↔ Telegram chat bog'lanishi. */
export interface LinkStore {
  get(phone: string): Promise<TelegramLink | null>;
  save(phone: string, link: TelegramLink): Promise<void>;
  remove(phone: string): Promise<void>;
}

/** Kodlar ombori. [update] — atomar: bir vaqtdagi ikki so'rov bir-birini buzmaydi. */
export interface CodeStore {
  update<T>(
    phone: string,
    fn: (current: CodeRecord | undefined) => { next: CodeRecord | null | undefined; result: T },
  ): Promise<T>;
}
