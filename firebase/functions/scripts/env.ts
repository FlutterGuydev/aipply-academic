// Skriptlar uchun umumiy sozlama: emulyatorga ulanish va .secret.local ni o'qish.
// Skriptlar faqat emulyator bilan ishlaydi — haqiqiy bazaga tasodifan yozib qo'ymaslik uchun.

import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

export const PROJECT_ID = 'demo-aipply';
export const REGION = 'europe-west1';
export const HOSTS = {
  firestore: '127.0.0.1:8080',
  auth: '127.0.0.1:9099',
  functions: '127.0.0.1:5001',
};

export function emulatorDb() {
  process.env.FIRESTORE_EMULATOR_HOST ??= HOSTS.firestore;
  process.env.FIREBASE_AUTH_EMULATOR_HOST ??= HOSTS.auth;
  process.env.GCLOUD_PROJECT ??= PROJECT_ID;
  if (!getApps().length) initializeApp({ projectId: PROJECT_ID });
  return getFirestore();
}

/** functions/.secret.local dan qiymat (KEY=VALUE qatorlari). */
export function readSecret(name: string): string {
  if (process.env[name]) return process.env[name]!;
  const file = join(__dirname, '..', '.secret.local');
  const line = readFileSync(file, 'utf8')
    .split(/\r?\n/)
    .find((l) => l.startsWith(`${name}=`));
  if (!line) throw new Error(`${name} topilmadi: ${file}`);
  return line.slice(name.length + 1).trim();
}
