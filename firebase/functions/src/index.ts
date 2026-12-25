// Cloud Functions kirish nuqtasi (composition root): implementatsiyalar
// faqat shu yerda tanlanadi.

import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { defineSecret } from 'firebase-functions/params';
import { setGlobalOptions } from 'firebase-functions/v2';
import { HttpsError, onCall, onRequest, type FunctionsErrorCode } from 'firebase-functions/v2/https';

import { handleUpdate } from './bot';
import { FirestoreCodeStore, FirestoreLinkStore, FirestoreUserDirectory, OutboxSender } from './firestore';
import { LoginService, type LoginProblem, type Outcome } from './login-service';
import { isAudience, maskPhone, normalizePhone } from './model';
import { TelegramApi, type MessageSender, type TelegramUpdate } from './telegram';

initializeApp();
setGlobalOptions({ region: 'europe-west1', maxInstances: 10 });

const botToken = defineSecret('TELEGRAM_BOT_TOKEN');
const webhookSecret = defineSecret('TELEGRAM_WEBHOOK_SECRET');

const isEmulator = process.env.FUNCTIONS_EMULATOR === 'true';
const dryRun = isEmulator && process.env.TELEGRAM_DRY_RUN === '1';

const tashkentTime = new Intl.DateTimeFormat('uz-UZ', {
  timeZone: 'Asia/Tashkent',
  day: '2-digit',
  month: '2-digit',
  year: 'numeric',
  hour: '2-digit',
  minute: '2-digit',
  hour12: false,
});

function deps() {
  const db = getFirestore();
  const sender: MessageSender = dryRun ? new OutboxSender(db) : new TelegramApi(botToken.value());
  return {
    directory: new FirestoreUserDirectory(db),
    links: new FirestoreLinkStore(db),
    codes: new FirestoreCodeStore(db),
    sender,
    now: () => Date.now(),
    formatTime: (ms: number) => tashkentTime.format(ms),
  };
}

const errorCode: Record<LoginProblem, FunctionsErrorCode> = {
  accountNotFound: 'not-found',
  channelNotLinked: 'failed-precondition',
  invalidCode: 'invalid-argument',
  expired: 'deadline-exceeded',
  tooManyAttempts: 'resource-exhausted',
  tooManyRequests: 'resource-exhausted',
  permissionDenied: 'permission-denied',
  deliveryFailed: 'unavailable',
};

/** Xato ilovaga `details.reason` bilan boradi — ilova shunga qarab matn tanlaydi. */
function unwrap<T>(o: Outcome<T>): T {
  if (o.ok) return o.value;
  throw new HttpsError(errorCode[o.problem], o.problem, {
    reason: o.problem,
    ...(o.retryAt !== undefined ? { retryAt: o.retryAt } : {}),
    ...(o.attemptsLeft !== undefined ? { attemptsLeft: o.attemptsLeft } : {}),
  });
}

function parseInput(data: unknown): { phone: string; audience: 'teacherApp' | 'adminPanel'; code?: string } {
  const d = (data ?? {}) as Record<string, unknown>;
  const phone = normalizePhone(d.phone);
  if (!phone) throw new HttpsError('invalid-argument', 'phone', { reason: 'invalidPhone' });
  if (!isAudience(d.audience)) throw new HttpsError('invalid-argument', 'audience', { reason: 'invalidAudience' });
  const code = typeof d.code === 'string' ? d.code.replace(/\s/g, '') : undefined;
  return { phone, audience: d.audience, ...(code !== undefined ? { code } : {}) };
}

/** 1-qadam: kod so'rash. */
export const authRequestCode = onCall({ secrets: [botToken] }, async (req) => {
  const { phone, audience } = parseInput(req.data);
  const outcome = await new LoginService(deps()).requestCode(phone, audience);
  logger.info('authRequestCode', { phone: maskPhone(phone), audience, result: outcome.ok ? 'sent' : outcome.problem });
  return unwrap(outcome);
});

/** 2-qadam: kodni tekshirish → Firebase custom token (rol bilan). */
export const authVerifyCode = onCall({ secrets: [botToken] }, async (req) => {
  const { phone, audience, code } = parseInput(req.data);
  if (!code || !/^\d{6}$/.test(code)) throw new HttpsError('invalid-argument', 'code', { reason: 'invalidCode' });

  const outcome = await new LoginService(deps()).verifyCode(phone, code, audience);
  logger.info('authVerifyCode', { phone: maskPhone(phone), audience, result: outcome.ok ? 'ok' : outcome.problem });
  const user = unwrap(outcome);

  // Rol tokenga yoziladi — Firestore qoidalari shunga tayanadi.
  const token = await getAuth().createCustomToken(user.uid, { role: user.role, branchIds: user.branchIds });
  return { token };
});

/** Telegram webhook. Emulyatorda o'rniga `npm run bot:poll` ishlatiladi. */
export const telegramWebhook = onRequest({ secrets: [botToken, webhookSecret] }, async (req, res) => {
  if (req.method !== 'POST' || req.get('x-telegram-bot-api-secret-token') !== webhookSecret.value()) {
    res.status(401).send('unauthorized');
    return;
  }
  try {
    const d = deps();
    await handleUpdate(req.body as TelegramUpdate, d);
  } catch (e) {
    // 200 qaytariladi: aks holda Telegram bir xil xabarni qayta-qayta yuboradi.
    logger.error('telegramWebhook', e);
  }
  res.status(200).send('ok');
});
