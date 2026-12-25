// Emulyatorda to'liq kirish oqimini tekshiradi (Telegram'siz):
//   TELEGRAM_DRY_RUN=1 bilan emulyator ishga tushirilgan bo'lishi kerak —
//   shunda kodlar Telegram o'rniga dev_outbox ga yoziladi.
//
//   npm run e2e

import assert from 'node:assert/strict';

import { COLLECTIONS } from '../src/firestore';
import { emulatorDb, HOSTS, PROJECT_ID, REGION } from './env';
import { SEED_USERS } from './seed';

const db = emulatorDb();
const SARDOR = '998907654321';
const MADINA = '998901234567';

async function call(name: string, data: object): Promise<{ result?: any; error?: { status: string; details?: any } }> {
  const res = await fetch(`http://${HOSTS.functions}/${PROJECT_ID}/${REGION}/${name}`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ data }),
  });
  return (await res.json()) as any;
}

async function lastOutboxCode(chatId: number): Promise<string> {
  const snap = await db.collection(COLLECTIONS.outbox).where('chatId', '==', chatId).get();
  const latest = snap.docs.map((d) => d.data()).sort((a, b) => b.at - a.at)[0];
  const code = latest?.html.match(/<code>(\d{6})<\/code>/)?.[1];
  assert.ok(code, 'dev_outbox da kod topilmadi — emulyator TELEGRAM_DRY_RUN=1 bilan ishga tushirilganmi?');
  return code;
}

async function firestoreGet(path: string, idToken: string): Promise<number> {
  const res = await fetch(`http://${HOSTS.firestore}/v1/projects/${PROJECT_ID}/databases/(default)/documents/${path}`, {
    headers: { authorization: `Bearer ${idToken}` },
  });
  return res.status;
}

const step = (s: string) => console.log(`✔ ${s}`);

async function main() {
  // Tayyorgarlik: xodimlar, soxta Telegram bog'lanishi, eski kodlar tozalanadi.
  for (const { uid, ...data } of SEED_USERS) await db.collection(COLLECTIONS.users).doc(uid).set(data);
  await db.collection(COLLECTIONS.links).doc(SARDOR).set({ chatId: 1001, telegramUserId: 1001, username: 'sardor_test', linkedAt: Date.now() });
  await db.collection(COLLECTIONS.links).doc(MADINA).delete();
  for (const p of [SARDOR, MADINA]) await db.collection(COLLECTIONS.codes).doc(p).delete();

  let r = await call('authRequestCode', { phone: MADINA, audience: 'teacherApp' });
  assert.equal(r.error?.details?.reason, 'channelNotLinked');
  step("Telegram ulanmagan ustoz — 'channelNotLinked'");

  r = await call('authRequestCode', { phone: MADINA, audience: 'adminPanel' });
  assert.equal(r.error?.details?.reason, 'permissionDenied');
  step('ustoz raqamiga admin panel kodi yuborilmadi');

  r = await call('authRequestCode', { phone: '998991112233', audience: 'adminPanel' });
  assert.equal(r.error?.details?.reason, 'accountNotFound');
  step("ro'yxatda yo'q raqam — 'accountNotFound'");

  r = await call('authRequestCode', { phone: '+998 90 765 43 21', audience: 'adminPanel' });
  assert.ok(r.result, JSON.stringify(r));
  assert.equal(r.result.recipientHint, '@sardor_test');
  assert.equal(r.result.codeLength, 6);
  step('menejerga kod yuborildi (dev_outbox)');

  const first = r.result;
  const sentBefore = (await db.collection(COLLECTIONS.outbox).where('chatId', '==', 1001).get()).size;
  r = await call('authRequestCode', { phone: SARDOR, audience: 'adminPanel' });
  assert.deepEqual(r.result, first);
  assert.equal((await db.collection(COLLECTIONS.outbox).where('chatId', '==', 1001).get()).size, sentBefore);
  step('60 soniya ichida qayta so‘rov: yangi kod yo‘q, amaldagisi qaytdi');

  const code = await lastOutboxCode(1001);
  const wrong = code === '000000' ? '111111' : '000000';
  r = await call('authVerifyCode', { phone: SARDOR, code: wrong, audience: 'adminPanel' });
  assert.equal(r.error?.details?.reason, 'invalidCode');
  assert.equal(r.error?.details?.attemptsLeft, 4);
  step("noto'g'ri kod — 4 ta urinish qoldi");

  r = await call('authVerifyCode', { phone: SARDOR, code, audience: 'adminPanel' });
  assert.ok(r.result?.token, JSON.stringify(r));
  step("to'g'ri kod — custom token olindi");

  const again = await call('authVerifyCode', { phone: SARDOR, code, audience: 'adminPanel' });
  assert.equal(again.error?.details?.reason, 'expired');
  step('kod bir martalik — ikkinchi marta ishlamadi');

  // Token → Firebase sessiya (Auth emulyatori).
  const signIn = await fetch(
    `http://${HOSTS.auth}/identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key=fake-api-key`,
    { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ token: r.result.token, returnSecureToken: true }) },
  );
  const { idToken } = (await signIn.json()) as { idToken: string };
  const claims = JSON.parse(Buffer.from(idToken.split('.')[1]!, 'base64url').toString());
  assert.equal(claims.user_id, 'u_sardor');
  assert.equal(claims.role, 'manager');
  step('Firebase sessiyasi: uid=u_sardor, role=manager');

  assert.equal(await firestoreGet('users/u_sardor', idToken), 200);
  assert.equal(await firestoreGet('users/u_madina', idToken), 200);
  step("Firestore: menejer o'z va ustoz profilini o'qiy oladi");
  assert.equal(await firestoreGet(`${COLLECTIONS.links}/${SARDOR}`, idToken), 403);
  assert.equal(await firestoreGet(`${COLLECTIONS.codes}/${SARDOR}`, idToken), 403);
  step('Firestore: Telegram bog‘lanishlari va kodlar ilovaga yopiq');

  const outbox = await db.collection(COLLECTIONS.outbox).where('chatId', '==', 1001).get();
  assert.ok(outbox.docs.some((d) => /Tizimga kirildi/.test(d.data().html)));
  step('kirishdan keyin Telegram’ga ogohlantirish ketdi');

  console.log('\n🎉 E2E: barcha tekshiruvlar o‘tdi');
}

main().catch((e) => {
  console.error('❌', e);
  process.exit(1);
});
