// Firestore implementatsiyalari.
//   users/{uid}             — xodimlar (Aipply ulanguncha shu yerda)
//   telegram_links/{phone}  — raqam ↔ Telegram chat
//   login_codes/{phone}     — kod xeshi va cheklovlar
// Oxirgi ikkalasiga ilovadan kirish yopiq (firestore.rules).

import type { Firestore } from 'firebase-admin/firestore';

import type { CodeRecord } from './codes';
import { isRole, type DirectoryUser, type UserDirectory } from './model';
import type { CodeStore, LinkStore, TelegramLink } from './stores';
import type { MessageSender, SendResult } from './telegram';

export const COLLECTIONS = {
  users: 'users',
  links: 'telegram_links',
  codes: 'login_codes',
  outbox: 'dev_outbox',
} as const;

export class FirestoreUserDirectory implements UserDirectory {
  constructor(private readonly db: Firestore) {}

  async findByPhone(phone: string): Promise<DirectoryUser | null> {
    const snap = await this.db.collection(COLLECTIONS.users).where('phone', '==', phone).limit(1).get();
    const doc = snap.docs[0];
    if (!doc) return null;
    const d = doc.data();
    if (!isRole(d.role)) return null;
    return {
      uid: doc.id,
      phone: String(d.phone),
      firstName: String(d.firstName ?? ''),
      lastName: String(d.lastName ?? ''),
      role: d.role,
      branchIds: Array.isArray(d.branchIds) ? d.branchIds.map(String) : [],
      active: d.active !== false,
    };
  }
}

export class FirestoreLinkStore implements LinkStore {
  constructor(private readonly db: Firestore) {}

  private ref = (phone: string) => this.db.collection(COLLECTIONS.links).doc(phone);

  async get(phone: string): Promise<TelegramLink | null> {
    const snap = await this.ref(phone).get();
    return snap.exists ? (snap.data() as TelegramLink) : null;
  }

  async save(phone: string, link: TelegramLink): Promise<void> {
    await this.ref(phone).set(link);
  }

  async remove(phone: string): Promise<void> {
    await this.ref(phone).delete();
  }
}

export class FirestoreCodeStore implements CodeStore {
  constructor(private readonly db: Firestore) {}

  update<T>(
    phone: string,
    fn: (current: CodeRecord | undefined) => { next: CodeRecord | null | undefined; result: T },
  ): Promise<T> {
    const ref = this.db.collection(COLLECTIONS.codes).doc(phone);
    return this.db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const { next, result } = fn(snap.exists ? (snap.data() as CodeRecord) : undefined);
      if (next === null) tx.delete(ref);
      else if (next !== undefined) tx.set(ref, next);
      return result;
    });
  }
}

/**
 * Faqat emulyatorda (TELEGRAM_DRY_RUN=1): xabarlar Telegram o'rniga
 * dev_outbox ga yoziladi. Avtomatik testlar kodni shu yerdan o'qiydi.
 */
export class OutboxSender implements MessageSender {
  constructor(private readonly db: Firestore) {}

  async send(chatId: number, html: string): Promise<SendResult> {
    await this.db.collection(COLLECTIONS.outbox).add({ chatId, html, at: Date.now() });
    return { ok: true, unreachable: false };
  }
}
