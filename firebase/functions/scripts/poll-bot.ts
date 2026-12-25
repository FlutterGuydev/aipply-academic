// Ishlab chiqish rejimi: Telegram'dan xabarlarni long-polling bilan oladi va
// webhook bilan bir xil handleUpdate'ga beradi. Emulyator localhost'da bo'lgani
// uchun Telegram webhook unga yeta olmaydi — shuning uchun shu skript.
//
//   npm run bot:poll

import { handleUpdate } from '../src/bot';
import { FirestoreLinkStore, FirestoreUserDirectory } from '../src/firestore';
import { TelegramApi, type TelegramUpdate } from '../src/telegram';
import { emulatorDb, readSecret } from './env';

async function main() {
  const db = emulatorDb();
  const api = new TelegramApi(readSecret('TELEGRAM_BOT_TOKEN'));
  const me = await api.call<{ username: string }>('getMe');
  if (!me.ok) throw new Error(`Token ishlamadi: ${me.description}`);

  // Webhook o'rnatilgan bo'lsa getUpdates ishlamaydi.
  await api.call('deleteWebhook', { drop_pending_updates: false });
  console.log(`🤖 @${me.result!.username} tinglanmoqda (emulyator: ${process.env.FIRESTORE_EMULATOR_HOST}). To'xtatish: Ctrl+C`);

  const deps = {
    directory: new FirestoreUserDirectory(db),
    links: new FirestoreLinkStore(db),
    sender: api,
    now: () => Date.now(),
  };

  let offset = 0;
  for (;;) {
    try {
      const r = await api.call<TelegramUpdate[]>('getUpdates', {
        offset,
        timeout: 30,
        allowed_updates: ['message'],
      });
      if (!r.ok) {
        console.error('getUpdates:', r.description);
        await new Promise((res) => setTimeout(res, 3000));
        continue;
      }
      for (const u of r.result ?? []) {
        offset = u.update_id + 1;
        const m = u.message;
        console.log(`← ${m?.from?.username ?? m?.from?.id}: ${m?.contact ? '[kontakt]' : (m?.text ?? '[boshqa]')}`);
        await handleUpdate(u, deps).catch((e) => console.error('handleUpdate:', e));
      }
    } catch (e) {
      console.error('Tarmoq xatosi:', (e as Error).message);
      await new Promise((res) => setTimeout(res, 3000));
    }
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
