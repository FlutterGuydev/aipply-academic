import type { CodeRecord } from '../src/codes';
import type { DirectoryUser, UserDirectory } from '../src/model';
import type { CodeStore, LinkStore, TelegramLink } from '../src/stores';
import type { MessageSender, SendResult } from '../src/telegram';

export class MemoryDirectory implements UserDirectory {
  constructor(public users: DirectoryUser[]) {}
  async findByPhone(phone: string) {
    return this.users.find((u) => u.phone === phone) ?? null;
  }
}

export class MemoryLinks implements LinkStore {
  map = new Map<string, TelegramLink>();
  async get(phone: string) {
    return this.map.get(phone) ?? null;
  }
  async save(phone: string, link: TelegramLink) {
    this.map.set(phone, link);
  }
  async remove(phone: string) {
    this.map.delete(phone);
  }
}

export class MemoryCodes implements CodeStore {
  map = new Map<string, CodeRecord>();
  async update<T>(phone: string, fn: (c: CodeRecord | undefined) => { next: CodeRecord | null | undefined; result: T }) {
    const { next, result } = fn(this.map.get(phone));
    if (next === null) this.map.delete(phone);
    else if (next !== undefined) this.map.set(phone, next);
    return result;
  }
}

export class FakeSender implements MessageSender {
  sent: { chatId: number; html: string; markup?: object }[] = [];
  nextResult: SendResult = { ok: true, unreachable: false };
  async send(chatId: number, html: string, markup?: object) {
    this.sent.push({ chatId, html, ...(markup ? { markup } : {}) });
    return this.nextResult;
  }
  /** Oxirgi yuborilgan xabardagi 6 xonali kod. */
  lastCode(): string | undefined {
    return this.sent.at(-1)?.html.match(/<code>(\d{6})<\/code>/)?.[1];
  }
}

export const madina: DirectoryUser = {
  uid: 'u_madina',
  phone: '998901234567',
  firstName: 'Madina',
  lastName: 'Karimova',
  role: 'teacher',
  branchIds: ['b1'],
  active: true,
};

export const sardor: DirectoryUser = {
  uid: 'u_sardor',
  phone: '998907654321',
  firstName: 'Sardor',
  lastName: 'Umarov',
  role: 'manager',
  branchIds: ['b1', 'b2'],
  active: true,
};
