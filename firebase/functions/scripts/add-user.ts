// Emulyatorga xodim qo'shadi yoki yangilaydi (raqam bo'yicha).
//
//   npm run user:add -- <telefon> <ism> <familiya> <rol>
//   npm run user:add -- 901112233 Ali Valiyev manager
//
// Rollar: teacher, mentor, manager, academicLead, methodist, administrator.
// Eslatma: darslar, vazifalar hali demo ma'lumotda va demo ustozlarga
// bog'langan — yangi ustozning Bosh sahifasi bo'sh ko'rinadi.

import { COLLECTIONS } from '../src/firestore';
import { isRole, normalizePhone, ROLES } from '../src/model';
import { emulatorDb } from './env';

async function main() {
  const [rawPhone, firstName, lastName, role] = process.argv.slice(2);
  const phone = normalizePhone(rawPhone);
  if (!phone || !firstName || !lastName || !isRole(role)) {
    console.error(`Foydalanish: npm run user:add -- <telefon> <ism> <familiya> <rol>\nRollar: ${ROLES.join(', ')}`);
    process.exit(2);
  }
  const db = emulatorDb();
  const users = db.collection(COLLECTIONS.users);
  const existing = await users.where('phone', '==', phone).limit(1).get();
  const ref = existing.docs[0]?.ref ?? users.doc(`u_${phone}`);
  await ref.set(
    {
      phone,
      firstName,
      lastName,
      role,
      branchIds: ['b1', 'b2', 'online'],
      ...(role === 'teacher' ? { level: 'teacher', direction: 'Prompt Engineering' } : {}),
      active: true,
    },
    { merge: true },
  );
  console.log(`✅ ${firstName} ${lastName} (${role}) — +${phone}, uid: ${ref.id}`);
  console.log(`Endi Telegram'da botga /start yozing va raqamingizni ulashing.`);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
