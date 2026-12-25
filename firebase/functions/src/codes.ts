// Bir martalik kirish kodlari: yaratish, xeshlash va cheklov qoidalari.
// Sof funksiyalar — vaqt tashqaridan beriladi, shuning uchun to'liq testlanadi.

import { createHmac, randomBytes, randomInt, timingSafeEqual } from 'node:crypto';

export const CODE_LENGTH = 6;
export const CODE_TTL_MS = 5 * 60_000;
export const RESEND_AFTER_MS = 60_000;
export const MAX_ATTEMPTS = 5;
/** Bir soatda bitta raqamga ko'pi bilan shuncha kod. */
export const MAX_CODES_PER_WINDOW = 5;
export const WINDOW_MS = 60 * 60_000;

/** Firestore'da saqlanadigan yozuv. Kodning o'zi saqlanmaydi — faqat xeshi. */
export interface CodeRecord {
  hash: string;
  salt: string;
  audience: string;
  expiresAt: number;
  resendAt: number;
  attempts: number;
  windowStart: number;
  sentInWindow: number;
}

export const generateCode = (): string =>
  randomInt(0, 10 ** CODE_LENGTH).toString().padStart(CODE_LENGTH, '0');

export const newSalt = (): string => randomBytes(16).toString('hex');

export const hashCode = (code: string, salt: string): string =>
  createHmac('sha256', salt).update(code).digest('hex');

export function codeMatches(code: string, record: CodeRecord): boolean {
  const a = Buffer.from(hashCode(code, record.salt), 'hex');
  const b = Buffer.from(record.hash, 'hex');
  return a.length === b.length && timingSafeEqual(a, b);
}

export type RequestDecision =
  | { kind: 'send'; windowStart: number; sentInWindow: number }
  /** Shu ilova uchun yuborilgan kod hali amal qiladi — yangisi yuborilmaydi. */
  | { kind: 'pending'; expiresAt: number; resendAt: number }
  | { kind: 'limited'; retryAt: number };

/** Yangi kod yuborish mumkinmi: 60 soniyada bitta va soatiga 5 tadan ko'p emas. */
export function decideRequest(
  existing: CodeRecord | undefined,
  audience: string,
  now: number,
): RequestDecision {
  if (!existing) return { kind: 'send', windowStart: now, sentInWindow: 1 };
  if (now < existing.resendAt) {
    // Sahifa yangilansa ham foydalanuvchi oldingi kodni kirita oladi.
    const usable = existing.audience === audience && now <= existing.expiresAt && existing.attempts < MAX_ATTEMPTS;
    return usable
      ? { kind: 'pending', expiresAt: existing.expiresAt, resendAt: existing.resendAt }
      : { kind: 'limited', retryAt: existing.resendAt };
  }

  const windowOver = now >= existing.windowStart + WINDOW_MS;
  if (windowOver) return { kind: 'send', windowStart: now, sentInWindow: 1 };
  if (existing.sentInWindow >= MAX_CODES_PER_WINDOW) {
    return { kind: 'limited', retryAt: existing.windowStart + WINDOW_MS };
  }
  return { kind: 'send', windowStart: existing.windowStart, sentInWindow: existing.sentInWindow + 1 };
}

export type VerifyDecision =
  | { kind: 'ok' }
  | { kind: 'expired' }
  | { kind: 'tooManyAttempts' }
  | { kind: 'invalidCode'; attempts: number; attemptsLeft: number };

export function decideVerify(
  record: CodeRecord | undefined,
  code: string,
  audience: string,
  now: number,
): VerifyDecision {
  if (!record || now > record.expiresAt || record.audience !== audience) {
    return { kind: 'expired' };
  }
  if (record.attempts >= MAX_ATTEMPTS) return { kind: 'tooManyAttempts' };
  if (codeMatches(code, record)) return { kind: 'ok' };

  const attempts = record.attempts + 1;
  return attempts >= MAX_ATTEMPTS
    ? { kind: 'tooManyAttempts' }
    : { kind: 'invalidCode', attempts, attemptsLeft: MAX_ATTEMPTS - attempts };
}
