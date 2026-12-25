// Kod bilan kirish mantiqi. Barcha tashqi narsalar (foydalanuvchilar ro'yxati,
// Telegram, ombor, vaqt) konstruktor orqali beriladi — mantiq Firebase'siz testlanadi.

import {
  CODE_LENGTH,
  CODE_TTL_MS,
  MAX_ATTEMPTS,
  RESEND_AFTER_MS,
  decideRequest,
  decideVerify,
  generateCode,
  hashCode,
  newSalt,
  type CodeRecord,
  type VerifyDecision,
} from './codes';
import {
  audienceLabel,
  canAccess,
  type Audience,
  type DirectoryUser,
  type UserDirectory,
} from './model';
import type { CodeStore, LinkStore } from './stores';
import { escapeHtml, type MessageSender } from './telegram';

/** Ilovaga qaytadigan xato sabablari — Flutter'dagi LoginCodeProblem bilan bir xil. */
export type LoginProblem =
  | 'accountNotFound'
  | 'channelNotLinked'
  | 'invalidCode'
  | 'expired'
  | 'tooManyAttempts'
  | 'tooManyRequests'
  | 'permissionDenied'
  | 'deliveryFailed';

export type Outcome<T> =
  | { ok: true; value: T }
  | { ok: false; problem: LoginProblem; retryAt?: number; attemptsLeft?: number };

export interface Challenge {
  expiresAt: number;
  resendAt: number;
  codeLength: number;
  recipientHint: string | null;
}

export interface LoginServiceDeps {
  directory: UserDirectory;
  links: LinkStore;
  codes: CodeStore;
  sender: MessageSender;
  now: () => number;
  /** Kirish xabaridagi vaqt uchun. */
  formatTime: (ms: number) => string;
}

const fail = <T>(problem: LoginProblem, extra: { retryAt?: number; attemptsLeft?: number } = {}): Outcome<T> => ({
  ok: false,
  problem,
  ...extra,
});

export class LoginService {
  constructor(private readonly d: LoginServiceDeps) {}

  /** Tekshiradi va foydalanuvchining Telegram'iga kod yuboradi. */
  async requestCode(phone: string, audience: Audience): Promise<Outcome<Challenge>> {
    const user = await this.d.directory.findByPhone(phone);
    if (!user || !user.active) return fail('accountNotFound');
    if (!canAccess(user.role, audience)) return fail('permissionDenied');

    const link = await this.d.links.get(phone);
    if (!link) return fail('channelNotLinked');

    const now = this.d.now();
    const code = generateCode();
    const salt = newSalt();

    // 1) Joy band qilinadi (atomar), 2) xabar yuboriladi. Yuborilmasa — qaytariladi.
    type Reservation =
      | { kind: 'limited'; retryAt: number }
      | { kind: 'pending'; expiresAt: number; resendAt: number }
      | { kind: 'reserved'; previous: CodeRecord | undefined };
    const reserved = await this.d.codes.update<Reservation>(phone, (current) => {
      const decision = decideRequest(current, audience, now);
      switch (decision.kind) {
        case 'limited':
        case 'pending':
          return { next: undefined, result: decision };
        case 'send':
          return {
            next: {
              hash: hashCode(code, salt),
              salt,
              audience,
              expiresAt: now + CODE_TTL_MS,
              resendAt: now + RESEND_AFTER_MS,
              attempts: 0,
              windowStart: decision.windowStart,
              sentInWindow: decision.sentInWindow,
            },
            result: { kind: 'reserved', previous: current },
          };
      }
    });
    const recipientHint = link.username ? `@${link.username}` : null;
    if (reserved.kind === 'limited') return fail('tooManyRequests', { retryAt: reserved.retryAt });
    if (reserved.kind === 'pending') {
      return {
        ok: true,
        value: { expiresAt: reserved.expiresAt, resendAt: reserved.resendAt, codeLength: CODE_LENGTH, recipientHint },
      };
    }

    const sent = await this.d.sender.send(link.chatId, codeMessage(code, audience));
    if (!sent.ok) {
      await this.d.codes.update(phone, () => ({ next: reserved.previous ?? null, result: null }));
      if (sent.unreachable) {
        await this.d.links.remove(phone);
        return fail('channelNotLinked');
      }
      return fail('deliveryFailed');
    }

    return {
      ok: true,
      value: {
        expiresAt: now + CODE_TTL_MS,
        resendAt: now + RESEND_AFTER_MS,
        codeLength: CODE_LENGTH,
        recipientHint,
      },
    };
  }

  /** Kodni tekshiradi. To'g'ri bo'lsa — kod o'chiriladi va foydalanuvchi qaytadi. */
  async verifyCode(phone: string, code: string, audience: Audience): Promise<Outcome<DirectoryUser>> {
    const now = this.d.now();
    const decision = await this.d.codes.update<VerifyDecision>(phone, (current) => {
      const v = decideVerify(current, code, audience, now);
      switch (v.kind) {
        case 'ok':
          return { next: null, result: v };
        case 'invalidCode':
          return { next: { ...current!, attempts: v.attempts }, result: v };
        case 'tooManyAttempts':
          return { next: { ...current!, attempts: MAX_ATTEMPTS }, result: v };
        case 'expired':
          return { next: undefined, result: v };
      }
    });

    switch (decision.kind) {
      case 'expired':
        return fail('expired');
      case 'tooManyAttempts':
        return fail('tooManyAttempts');
      case 'invalidCode':
        return fail('invalidCode', { attemptsLeft: decision.attemptsLeft });
      case 'ok':
        break;
    }

    // Kod yuborilgandan keyin rol yoki holat o'zgargan bo'lishi mumkin.
    const user = await this.d.directory.findByPhone(phone);
    if (!user || !user.active) return fail('accountNotFound');
    if (!canAccess(user.role, audience)) return fail('permissionDenied');

    const link = await this.d.links.get(phone);
    if (link) {
      // Xavfsizlik: har bir kirish haqida xabar. Yuborilmasa ham kirish davom etadi.
      await this.d.sender.send(
        link.chatId,
        `✅ Tizimga kirildi: <b>${audienceLabel(audience)}</b>, ${escapeHtml(this.d.formatTime(now))}.\n` +
          "Bu siz bo'lmasangiz, menejeringizga darhol xabar bering.",
      );
    }
    return { ok: true, value: user };
  }
}

export const codeMessage = (code: string, audience: Audience): string =>
  `🔐 <b>Aipply Academy</b> — kirish kodi\n\n` +
  `<code>${code}</code>\n\n` +
  `${audienceLabel(audience)} uchun. Kod 5 daqiqa amal qiladi.\n` +
  `Kodni hech kimga bermang — Aipply xodimlari uni so'ramaydi.`;
