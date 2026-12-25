// Server domeni: rollar, foydalanuvchi va telefon raqami.
// Bu fayl Firebase'ni bilmaydi — testlarda to'g'ridan-to'g'ri ishlatiladi.

export type Audience = 'teacherApp' | 'adminPanel';

export const ROLES = [
  'teacher',
  'mentor',
  'manager',
  'academicLead',
  'methodist',
  'administrator',
] as const;
export type Role = (typeof ROLES)[number];

const STAFF: ReadonlySet<Role> = new Set([
  'manager',
  'academicLead',
  'methodist',
  'administrator',
]);

export const isRole = (v: unknown): v is Role =>
  typeof v === 'string' && (ROLES as readonly string[]).includes(v);

export const isAudience = (v: unknown): v is Audience =>
  v === 'teacherApp' || v === 'adminPanel';

/** Flutter'dagi UserRole.canAccess bilan bir xil qoida. */
export const canAccess = (role: Role, audience: Audience): boolean =>
  audience === 'adminPanel' ? STAFF.has(role) : !STAFF.has(role);

export const audienceLabel = (a: Audience): string =>
  a === 'adminPanel' ? 'Admin panel' : "O'qituvchi ilovasi";

/** Tizimdagi xodim. Hozir Firestore'dan, keyin Aipply API'dan keladi. */
export interface DirectoryUser {
  uid: string;
  /** 998XXXXXXXXX */
  phone: string;
  firstName: string;
  lastName: string;
  role: Role;
  branchIds: string[];
  active: boolean;
}

/**
 * Foydalanuvchilar manbai (DIP). Aipply ulanganda faqat shu interfeysning
 * yangi implementatsiyasi yoziladi — kirish mantiqi o'zgarmaydi.
 */
export interface UserDirectory {
  findByPhone(phone: string): Promise<DirectoryUser | null>;
}

/**
 * Raqamni 998XXXXXXXXX ko'rinishiga keltiradi. Telegram "+998…" yoki
 * "998…" yuboradi, ilova esa 9 xonali raqam yuborishi mumkin.
 */
export function normalizePhone(input: unknown): string | null {
  if (typeof input !== 'string') return null;
  let d = input.replace(/\D/g, '');
  if (d.length === 9) d = `998${d}`;
  return d.length === 12 && d.startsWith('998') ? d : null;
}

/** +998 90 *** ** 67 — loglar uchun. */
export const maskPhone = (p: string): string =>
  `+${p.slice(0, 3)} ${p.slice(3, 5)} *** ** ${p.slice(10)}`;
