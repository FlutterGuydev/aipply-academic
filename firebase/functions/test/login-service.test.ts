import assert from 'node:assert/strict';
import { beforeEach, describe, test } from 'node:test';

import { handleUpdate } from '../src/bot';
import { decideRequest, MAX_CODES_PER_WINDOW, WINDOW_MS } from '../src/codes';
import { LoginService } from '../src/login-service';
import { normalizePhone } from '../src/model';
import { FakeSender, madina, MemoryCodes, MemoryDirectory, MemoryLinks, sardor } from './fakes';

let now = Date.UTC(2026, 11, 23, 6, 0);
let links: MemoryLinks;
let codes: MemoryCodes;
let sender: FakeSender;
let service: LoginService;
const directory = new MemoryDirectory([madina, sardor, { ...madina, uid: 'u_old', phone: '998931112233', active: false }]);

beforeEach(() => {
  now = Date.UTC(2026, 11, 23, 6, 0);
  links = new MemoryLinks();
  codes = new MemoryCodes();
  sender = new FakeSender();
  service = new LoginService({ directory, links, codes, sender, now: () => now, formatTime: () => '23.12.2026 11:00' });
});

const link = (phone: string, chatId = 777) =>
  links.save(phone, { chatId, telegramUserId: chatId, username: 'madina_k', linkedAt: now });

describe('telefon raqami', () => {
  test('turli ko‘rinishlar bitta formatga keladi', () => {
    assert.equal(normalizePhone('+998 90 123-45-67'), '998901234567');
    assert.equal(normalizePhone('901234567'), '998901234567');
    assert.equal(normalizePhone('79001234567'), null);
    assert.equal(normalizePhone(12345), null);
  });
});

describe('kod so‘rash', () => {
  test('ro‘yxatda yo‘q yoki o‘chirilgan raqamga kod yuborilmaydi', async () => {
    assert.deepEqual(await service.requestCode('998991112233', 'teacherApp'), { ok: false, problem: 'accountNotFound' });
    assert.deepEqual(await service.requestCode('998931112233', 'teacherApp'), { ok: false, problem: 'accountNotFound' });
    assert.equal(sender.sent.length, 0);
  });

  test('ustoz raqamiga admin panel kodi yuborilmaydi', async () => {
    await link(madina.phone);
    const r = await service.requestCode(madina.phone, 'adminPanel');
    assert.deepEqual(r, { ok: false, problem: 'permissionDenied' });
    assert.equal(sender.sent.length, 0);
  });

  test('Telegram ulanmagan bo‘lsa — channelNotLinked', async () => {
    assert.deepEqual(await service.requestCode(madina.phone, 'teacherApp'), { ok: false, problem: 'channelNotLinked' });
  });

  test('kod Telegram’ga ketadi, serverda faqat xeshi qoladi', async () => {
    await link(madina.phone);
    const r = await service.requestCode(madina.phone, 'teacherApp');
    assert.ok(r.ok);
    assert.equal(r.value.recipientHint, '@madina_k');
    assert.equal(r.value.codeLength, 6);
    const code = sender.lastCode();
    assert.match(code!, /^\d{6}$/);
    assert.equal(sender.sent[0]!.chatId, 777);
    const stored = JSON.stringify(codes.map.get(madina.phone));
    assert.ok(!stored.includes(`"${code}"`), 'kod ochiq saqlanmasligi kerak');
  });

  test('60 soniya ichida yangi kod yo‘q — amaldagi kod qaytadi', async () => {
    await link(madina.phone);
    const first = await service.requestCode(madina.phone, 'teacherApp');
    now += 30_000;
    const again = await service.requestCode(madina.phone, 'teacherApp');
    assert.deepEqual(again, first, 'sahifa yangilansa — o‘sha kod sahifasi');
    assert.equal(sender.sent.length, 1, 'ikkinchi xabar yuborilmaydi');

    const other = await service.requestCode(madina.phone, 'adminPanel');
    assert.equal(other.ok, false);

    now += 31_000;
    assert.ok((await service.requestCode(madina.phone, 'teacherApp')).ok);
    assert.equal(sender.sent.length, 2);
  });

  test('boshqa ilova uchun kod kutilayotgan bo‘lsa — vaqt bilan rad', async () => {
    await link(sardor.phone, 888);
    // Menejer admin panelga kod so'radi, so'ng ustoz ilovasini ochdi (ruxsat yo'q — oldin rad etiladi).
    await service.requestCode(sardor.phone, 'adminPanel');
    const rec = codes.map.get(sardor.phone)!;
    codes.map.set(sardor.phone, { ...rec, audience: 'teacherApp' });
    const r = await service.requestCode(sardor.phone, 'adminPanel');
    assert.deepEqual(r, { ok: false, problem: 'tooManyRequests', retryAt: rec.resendAt });
  });

  test('soatiga 5 tadan ortiq kod yo‘q', () => {
    let rec = undefined as Parameters<typeof decideRequest>[0];
    let t = now;
    for (let i = 0; i < MAX_CODES_PER_WINDOW; i++) {
      const d = decideRequest(rec, 'teacherApp', t);
      assert.equal(d.kind, 'send');
      if (d.kind !== 'send') return;
      rec = { hash: '', salt: '', audience: 'teacherApp', expiresAt: 0, attempts: 0, resendAt: t + 60_000, windowStart: d.windowStart, sentInWindow: d.sentInWindow };
      t += 61_000;
    }
    assert.deepEqual(decideRequest(rec, 'teacherApp', t), { kind: 'limited', retryAt: now + WINDOW_MS });
    assert.equal(decideRequest(rec, 'teacherApp', now + WINDOW_MS).kind, 'send');
  });

  test('bot bloklangan bo‘lsa — bog‘lanish o‘chadi, limit sarflanmaydi', async () => {
    await link(madina.phone);
    sender.nextResult = { ok: false, unreachable: true, description: 'Forbidden: bot was blocked by the user' };
    assert.deepEqual(await service.requestCode(madina.phone, 'teacherApp'), { ok: false, problem: 'channelNotLinked' });
    assert.equal(await links.get(madina.phone), null);
    assert.equal(codes.map.has(madina.phone), false);
  });
});

describe('kodni tekshirish', () => {
  beforeEach(() => link(madina.phone));

  test('to‘g‘ri kod — kirish, kod bir martalik', async () => {
    await service.requestCode(madina.phone, 'teacherApp');
    const code = sender.lastCode()!;
    const r = await service.verifyCode(madina.phone, code, 'teacherApp');
    assert.deepEqual(r, { ok: true, value: madina });
    assert.match(sender.sent.at(-1)!.html, /Tizimga kirildi/);
    assert.deepEqual(await service.verifyCode(madina.phone, code, 'teacherApp'), { ok: false, problem: 'expired' });
  });

  test('5 daqiqadan keyin kod eskiradi', async () => {
    await service.requestCode(madina.phone, 'teacherApp');
    const code = sender.lastCode()!;
    now += 5 * 60_000 + 1;
    assert.deepEqual(await service.verifyCode(madina.phone, code, 'teacherApp'), { ok: false, problem: 'expired' });
  });

  test('boshqa ilova uchun so‘ralgan kod bu yerda ishlamaydi', async () => {
    await link(sardor.phone, 888);
    await service.requestCode(sardor.phone, 'adminPanel');
    const code = sender.lastCode()!;
    assert.deepEqual(await service.verifyCode(sardor.phone, code, 'teacherApp'), { ok: false, problem: 'expired' });
  });

  test('5 ta xato urinishdan keyin to‘g‘ri kod ham qabul qilinmaydi', async () => {
    await service.requestCode(madina.phone, 'teacherApp');
    const code = sender.lastCode()!;
    const wrong = code === '000000' ? '111111' : '000000';
    assert.deepEqual(await service.verifyCode(madina.phone, wrong, 'teacherApp'), { ok: false, problem: 'invalidCode', attemptsLeft: 4 });
    for (let i = 0; i < 3; i++) await service.verifyCode(madina.phone, wrong, 'teacherApp');
    assert.deepEqual(await service.verifyCode(madina.phone, wrong, 'teacherApp'), { ok: false, problem: 'tooManyAttempts' });
    assert.deepEqual(await service.verifyCode(madina.phone, code, 'teacherApp'), { ok: false, problem: 'tooManyAttempts' });
  });
});

describe('Telegram bot', () => {
  const deps = () => ({ directory, links, sender, now: () => now });
  const from = { id: 501, first_name: 'Madina', username: 'madina_k' };
  const chat = { id: 501, type: 'private' };

  test('/start — raqam ulashish tugmasi chiqadi', async () => {
    await handleUpdate({ update_id: 1, message: { message_id: 1, from, chat, text: '/start' } }, deps());
    assert.match(sender.sent[0]!.html, /raqamingizni ulashing/);
    assert.ok(JSON.stringify(sender.sent[0]!.markup).includes('request_contact'));
  });

  test('o‘z raqamini ulashsa — bog‘lanadi', async () => {
    await handleUpdate(
      { update_id: 2, message: { message_id: 2, from, chat, contact: { phone_number: '+998901234567', user_id: 501 } } },
      deps(),
    );
    assert.deepEqual(await links.get(madina.phone), { chatId: 501, telegramUserId: 501, username: 'madina_k', firstName: 'Madina', linkedAt: now });
    assert.match(sender.sent[0]!.html, /Madina, raqamingiz ulandi/);
  });

  test('birovning kontaktini yuborib bo‘lmaydi', async () => {
    await handleUpdate(
      { update_id: 3, message: { message_id: 3, from, chat, contact: { phone_number: '998907654321', user_id: 999 } } },
      deps(),
    );
    assert.equal(await links.get(sardor.phone), null);
    assert.match(sender.sent[0]!.html, /o'zingizning raqamingizni/);
  });

  test('tizimda yo‘q raqam bog‘lanmaydi', async () => {
    await handleUpdate(
      { update_id: 4, message: { message_id: 4, from, chat, contact: { phone_number: '998991112233', user_id: 501 } } },
      deps(),
    );
    assert.equal(links.map.size, 0);
    assert.match(sender.sent[0]!.html, /topilmadi/);
  });

  test('guruh chatlari e’tiborsiz qoldiriladi', async () => {
    await handleUpdate(
      { update_id: 5, message: { message_id: 5, from, chat: { id: -100, type: 'group' }, text: '/start' } },
      deps(),
    );
    assert.equal(sender.sent.length, 0);
  });
});
