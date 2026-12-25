// Emulyatorga demo xodimlarni yozadi. ID'lar ilovadagi demo ma'lumotlar bilan bir xil,
// shuning uchun kirgandan keyin Bosh sahifa va panel to'ldirilgan ko'rinadi.
//
//   npm run seed

import { COLLECTIONS } from '../src/firestore';
import { emulatorDb } from './env';

export const SEED_USERS = [
  {
    uid: 'u_madina',
    phone: '998901234567',
    firstName: 'Madina',
    lastName: 'Karimova',
    role: 'teacher',
    level: 'teacher',
    branchIds: ['b1'],
    direction: 'Prompt Engineering',
    active: true,
  },
  {
    uid: 'u_sardor',
    phone: '998907654321',
    firstName: 'Sardor',
    lastName: 'Umarov',
    role: 'manager',
    branchIds: ['b1', 'b2', 'online'],
    active: true,
  },
  {
    uid: 'u_nilufar',
    phone: '998935550011',
    firstName: 'Nilufar',
    lastName: 'Saidova',
    role: 'methodist',
    branchIds: ['b1', 'b2'],
    active: true,
  },
  {
    uid: 'u_shahnoza',
    phone: '998909990011',
    firstName: 'Shahnoza',
    lastName: 'Yusupova',
    role: 'academicLead',
    branchIds: ['b1', 'b2', 'online'],
    active: true,
  },
];

async function main() {
  const db = emulatorDb();
  const batch = db.batch();
  for (const { uid, ...data } of SEED_USERS) {
    batch.set(db.collection(COLLECTIONS.users).doc(uid), data, { merge: true });
  }
  await batch.commit();
  console.log(`✅ ${SEED_USERS.length} ta xodim yozildi: ${SEED_USERS.map((u) => `${u.firstName} (${u.role})`).join(', ')}`);
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e);
    process.exit(1);
  });
}
