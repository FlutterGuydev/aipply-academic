# Aipply Academy — Akademik boshqaruv tizimi

Aipply o'quv markazining o'quv bo'limi uchun ikkita mahsulot. Ikkalasi bitta ma'lumot bazasi, bitta holatlar lug'ati va bitta dizayn tizimidan foydalanadi:

| Ilova | Kim uchun | Platforma |
|---|---|---|
| `apps/teacher_app` | Ustoz, mentor, nomzod | iOS, Android (va Web) |
| `apps/admin_web` | Menejer, akademik rahbar, metodist, administrator | Web |

Dizayn manbasi: Figma "Aipply Academy AMS". Tahlil fayllari [docs/design-notes.md](docs/design-notes.md) va [docs/admin-web-screens.md](docs/admin-web-screens.md) da.

## Tuzilma (Clean Architecture)

```
packages/
  domain/            sof Dart: entity, holat mashinalari, repository interfeyslari, use case'lar
  data/              Backend interfeysi va Demo implementatsiyasi (internetsiz)
  firebase_backend/  Firebase implementatsiyasi: Auth (Telegram kodi), Firestore, Functions
  design_system/     Figma tokenlari (light/dark), Inter, Lucide, komponentlar
  app_core/          ikkala ilova uchun umumiy: login, sessiya, DI, holat nomlari, formatlar
apps/
  teacher_app/       ustoz ilovasi (pastki menyu, Bosh sahifa, bildirishnomalar, profil)
  admin_web/         admin panel (sidebar, top bar, Boshqaruv paneli, o'rinbosar oynasi)
firebase/
  functions/         server (TypeScript): kod bilan kirish, Telegram bot, skriptlar
  firestore.rules    xavfsizlik qoidalari
```

Bog'liqliklar faqat ichkariga qarab yo'naladi: `apps → app_core → data → domain`, `apps → firebase_backend → data → domain`. `design_system` domain'ni bilmaydi.

### SOLID qayerda

- **S (yagona vazifa).** Har bir use case bitta ish bajaradi (`RequestLoginCode`, `VerifyLoginCode`, `GetTeacherHome`, `SendSubstituteOffer`). Holat nomlari va xato matnlari faqat [domain_labels.dart](packages/app_core/lib/src/presenters/domain_labels.dart) da turadi.
- **O (kengayishga ochiq, o'zgarishga yopiq).** Yangi backend qo'shish uchun `Backend` interfeysining yangi implementatsiyasi yoziladi, ilova kodi o'zgarmaydi. Yangi admin modul qo'shish uchun `AdminModule` ro'yxatiga bitta yozuv kiritiladi.
- **L (o'rnini bosish).** `DemoBackend` va `FirebaseBackend` bir xil shartnomaga amal qiladi (kod qoidalari ham bir xil). Ilova ulardan qaysi biri ishlayotganini bilmaydi.
- **I (interfeyslarni ajratish).** Har bir ma'lumot manbasi uchun kichik, alohida repository bor (`LessonRepository`, `TaskRepository`, `PerformanceRepository`, ...).
- **D (bog'liqlikni teskari aylantirish).** Domain hech narsaga bog'liq emas. Implementatsiya faqat [service_locator.dart](packages/app_core/lib/src/di/service_locator.dart) da tanlanadi. Serverda ham shunday: kirish mantiqi `UserDirectory`, `MessageSender`, `CodeStore` interfeyslariga bog'langan, Firestore va Telegram faqat [index.ts](firebase/functions/src/index.ts) da ulanadi.

### Kodda yozilgan biznes qoidalari

- Dars holatlari (7 ta) va vazifa holatlari (6 ta) holat mashinasi sifatida yozilgan, noto'g'ri o'tishlar rad etiladi. "Muddati o'tgan" holati saqlanmaydi, joriy vaqtdan hisoblanadi.
- Ustoz admin panelga kira olmaydi, admin xodim esa ustoz ilovasiga kira olmaydi. Rol mos kelmasa, sessiya darhol yopiladi.
- Yuklama chegarasidan oshgan ustozga o'rinbosarlik taklifi yuborilmaydi.
- KPI vaznlari (35/25/20/10/10) va ustoz darajalariga ko'ra guruh chegaralari kodda belgilangan.
- Admin paneli har 60 soniyada yangilanadi. Tugma ikki marta bosilsa ham bitta so'rov ketadi.

## Kirish: telefon raqami + Telegram kodi

Parol yo'q. Kirish ikki qadamli:

1. Xodim bir marta [@aipplydepartmentuquvbulim_bot](https://t.me/aipplydepartmentuquvbulim_bot) ni ochadi, `/start` ni bosadi va **«Raqamni ulashish»** tugmasi orqali raqamini yuboradi. Bot faqat tizimdagi (`users`) raqamni va faqat egasining o'z kontaktini qabul qiladi.
2. Ilovada raqamini kiritadi, so'ng botga kelgan 6 xonali kodni yozadi. Server Firebase custom token beradi va rol tokenga yoziladi.

Server qoidalari ([login-service.ts](firebase/functions/src/login-service.ts)):
- Kod 5 daqiqa amal qiladi va bir martalik. Serverda kodning o'zi emas, faqat HMAC xeshi saqlanadi.
- Bitta kod uchun 5 ta urinish beriladi. Yangi kodni 60 soniyada bir marta va soatiga ko'pi bilan 5 marta so'rash mumkin. 60 soniya ichida qayta so'ralsa, amaldagi kod qaytariladi (sahifa yangilanganda ham ishlaydi).
- Rol ilovaga mos kelmasa (masalan, ustoz admin panelga kirmoqchi bo'lsa), kod umuman yuborilmaydi.
- Har kirishdan keyin Telegram'ga "Tizimga kirildi" ogohlantirishi boradi.
- Foydalanuvchi botni bloklasa, bog'lanish o'chiriladi.
- Bot tokeni faqat serverda turadi: [functions/.secret.local](firebase/functions) da (git'ga tushmaydi), production'da esa Secret Manager'da.

**Aipply ulanganda** faqat `UserDirectory` uchun yangi implementatsiya yoziladi (`AipplyUserDirectory`: raqam bo'yicha xodimni Aipply API'dan oladi). Kod, Telegram va ilova o'zgarmaydi.

## Ishga tushirish

Talablar:
- Flutter 3.50+ (`C:\src\flutter`).
- JDK 17 (`C:\src\jdk-17`): Android build uchun.
- JDK 25 (`C:\src\jdk-25`): Firebase emulyatorlari uchun.
- Node 22 va firebase-tools.

### 1) Demo rejim: internetsiz, Telegram'siz

```bash
flutter pub get                      # workspace ildizida
cd apps/teacher_app && flutter run -d chrome
cd apps/admin_web   && flutter run -d chrome
```

Demo rejimda kod doim `123456`.

| Rol | Telefon | Ilova |
|---|---|---|
| Ustoz — Madina Karimova | +998 90 123 45 67 | teacher_app |
| Menejer — Sardor Umarov | +998 90 765 43 21 | admin_web |
| Metodist — Nilufar Saidova | +998 93 555 00 11 | admin_web |
| Akademik rahbar — Shahnoza Yusupova | +998 90 999 00 11 | admin_web |

Admin panelda "3-filial (yangi)" filialini tanlasangiz, bo'sh holat ko'rinadi.

### 2) Emulyator rejimi: haqiqiy Telegram kodi bilan

Uchta terminal oching. Birinchisida emulyatorni ishga tushiring:

```bash
# 1-terminal: Firebase emulyatorlari (Auth, Firestore, Functions; UI: http://127.0.0.1:4000)
cd firebase/functions && npm install && npm run build
cd .. && JAVA_HOME=C:/src/jdk-25 firebase emulators:start --project demo-aipply \
          --import=./.emulator-data --export-on-exit=./.emulator-data
```

`--import` ni faqat `.emulator-data` papkasi paydo bo'lgandan keyin qo'shing. U emulyator birinchi marta to'xtatilganda yaratiladi.

Ikkinchi terminalda xodimlarni qo'shing va botni ishga tushiring:

```bash
# 2-terminal: xodimlar va bot
cd firebase/functions
npm run seed                                            # 3 ta demo xodim
npm run user:add -- 901234567 Ism Familiya manager      # o'zingizning raqamingiz
npm run bot:poll                                        # bot shu kompyuterda ishlaydi
```

Uchinchi terminalda ilovani oching:

```bash
# 3-terminal: ilova
cd apps/admin_web && flutter run -d chrome --dart-define=BACKEND=emulator
```

Telefonda sinash uchun kompyuterning IP manzilini bering, masalan `--dart-define=EMULATOR_HOST=192.168.1.10`. Bu holda emulyatorlar ham `0.0.0.0` da tinglashi kerak. Android emulyatori uchun manzil `10.0.2.2`.

### Testlar

```bash
cd packages/domain && dart test           # 204
cd packages/data && dart test             # 108
cd packages/app_core && flutter test      # 11
cd packages/firebase_backend && flutter test  # 5
cd apps/teacher_app && flutter test       # 31 (kirish, Vazifalar, Jadval, dars ishi, etaplar, imtihon, material, reyting)
cd apps/admin_web && flutter test         # 49 (barcha admin modullari oqimlari)
cd firebase/functions && npm test         # 18 (server mantig'i va bot)
# Emulyator TELEGRAM_DRY_RUN=1 bilan ishga tushirilgan bo'lsa (kodlar dev_outbox ga yoziladi):
cd firebase/functions && npm run e2e      # 12 bosqichli to'liq tekshiruv
```

## Holat (24.12.2026)

Tayyor:
- Kirish: telefon raqami + Telegram kodi (server, bot, Firebase Auth, Firestore qoidalari). Hozircha emulyatorda ishlaydi.
- Ustoz ilovasi: Bosh sahifa (yuklanish, xato va darssiz kun holatlari bilan), bildirishnomalar, profil. Tungi "shisha" uslub: to'q ko'k fon va nurli dog'lar (`AmsBackdrop`), shaffof kartochkalar, xiralashgan pastki menyu, oltin sarlavhalar (`AmsColors.night`, `AmsTheme.night()`). Admin panel light/dark rejimda qoladi.
- Ustoz ilovasi, Vazifalar: Faol / Tekshiruvda / Yakunlangan bo'limlari, vazifa sahifasi (talablar, materiallar, tarix), boshlash va tekshiruvga yuborish. Qoidalar:
  - Kamida bitta fayl biriktiriladi, har biri 20 MB gacha.
  - Qaytarilgan vazifani qayta yuborishda nima tuzatilgani yoziladi (kamida 10 belgi).
  - Ikki marta bosish ikkinchi topshiriq yaratmaydi: holat allaqachon "Tekshiruvda" bo'lsa, server rad etadi.
  - Muddati o'tgan vazifalar ro'yxat boshida, ogohlantirish bilan.
  - Fayl qurilmadan tanlanadi (`AttachmentPicker`). Hozircha faqat nomi va hajmi saqlanadi; faylning o'zini Firebase Storage'ga yuklash backend bilan birga qo'shiladi.
- Ustoz ilovasi, Jadval: hafta (dushanbadan), kunlar qatori, hafta yig'indisi (darslar, soat, kutilayotgan hisobotlar), oldingi/keyingi hafta, dars tafsiloti oynasi. Bekor qilingan dars yuklamaga kirmaydi. Bosh sahifadagi dars va vazifa kartalari ham shu sahifalarni ochadi.
- Admin panel: sidebar (24 modul), filial tanlash, Boshqaruv paneli (8 ta KPI kartochkasi va barcha bo'limlar), dars tafsiloti va o'rinbosar tanlash, bildirishnomalar, bo'sh filial holati.
- Admin panel, Ustozlar moduli (14 ekran): ro'yxat (qidiruv, filtrlar, sahifalash, "natija yo'q" holati), nomzod qo'shish (telefon tekshiruvi, takroriy raqam), profil va 7 ta tab (Umumiy, Yuklama, KPI, Baholash, Rivojlanish, Daraja tarixi, Faoliyat), profilni tahrirlash. Qoidalar:
  - Tahrirlash faqat menejerga ruxsat etilgan, metodist faqat ko'radi.
  - Haftalik chegarani o'zgartirish akademik rahbar tasdig'iga yuboriladi.
  - Moslashuvdagi ustozning holatini qo'lda o'zgartirib bo'lmaydi.
  - Har bir o'zgarish muallifi bilan faoliyat tarixiga yoziladi.
- Admin panel, Onbording moduli (13 ekran): nomzodlar ro'yxati, dastur versiyalari (qoralama → chiqarish), nomzod sahifasi va 6 ta tab (Bosqichlar, Videolar, Test natijasi, Amaliy topshiriq, Demo dars, Yakuniy qaror). Qoidalar:
  - Dasturni akademik rahbar yoki menejer o'zgartiradi; yangi versiya faqat yangi nomzodlarga qo'llanadi. "Istisnosiz" bosqich o'chirilmaydi.
  - Amaliy topshiriq va demo darsni metodist baholaydi (1–5, vaznli ball /100). Izohsiz qaytarib bo'lmaydi (kamida 20 belgi).
  - Chegaradan past ball bilan tasdiqlash tavsiya qilinmaydi.
  - Yakuniy qarorni faqat akademik rahbar qiladi: tasdiqda ustoz Faol va Assistent bo'ladi, rad etishda arxivga o'tadi.
  - "Muddati o'tgan" holati saqlanmaydi, bosqich muddatidan hisoblanadi.
- Admin panel, qolgan 15 modul (dizayn eksportisiz, `docs/` dagi qoidalar asosida). Har bir modul o'z guruhida: `academic`, `quality`, `growth`, `comms` (domain `src/<guruh>/`, data `modules/<guruh>_backend.dart`, app_core `presenters/modules`, `di/modules`, admin `app/routes/<guruh>_routes.dart`). Har bir o'zgarish audit jurnaliga yoziladi.
  - **Guruhlar:** ro'yxat va guruh sahifasi, guruh yaratish, ustozni almashtirish (daraja limiti, yuklama, vaqt to'qnashuvi tekshiriladi), jadval/xonani o'zgartirish.
  - **O'quv dasturlari:** kurslar, modullar va darslar; versiya Qoralama → Tekshiruvda → Chiqarilgan → Arxivda. Boshlagan guruh o'z versiyasida qoladi.
  - **Darslar:** kun bo'yicha barcha darslar, bekor qilish (sabab bilan), hisobot eslatmasi va qabul qilish, o'rinbosar.
  - **Dars jadvali:** hafta to'ri, to'qnashuvlar (xona va ustoz), darsni ko'chirish.
  - **Vazifalar:** barcha vazifalar, vazifa yaratish (ustoz ilovasiga tushadi), tasdiqlash, izoh bilan qaytarish, muddatni uzaytirish.
  - **Sifat nazorati:** kuzatuv rejalashtirish, 5 mezonli baholash, e'tirozlarni hal qilish (baholovchining o'zi hal qilmaydi).
  - **KPI:** oylik natijalar, vaznlar taklifi (jami 100) va akademik rahbar tasdig'i, KPI e'tirozlari.
  - **Rivojlanish:** choraklik rejalar, maqsad qo'shish va tasdiqlash, mentor izohi va suhbat sanasi.
  - **Daraja oshirish:** talablar, baholovchilar tavsiyasi, akademik rahbar qarori (kamida 2 ijobiy tavsiya). Tasdiqda daraja va daraja tarixi o'zgaradi.
  - **Intizom:** holat ochish, tushuntirish (2 ish kuni), qaror (yozma ogohlantirish faqat akademik rahbar), e'tiroz (5 ish kuni). KPI ga avtomatik ta'sir qilmaydi.
  - **Uchrashuvlar, E'lonlar:** uchrashuv rejalash, natija va topshiriqlar; e'lon chiqarish (auditoriya, tasdiqlash muddati), kim tasdiqlagani, eslatma. Ustoz ilovasida e'lon ochiladi va "O'qidim" bilan tasdiqlanadi.
  - **Hisobotlar, Audit jurnali, Sozlamalar:** 5 ta hisobot (davr, filial, CSV), barcha o'zgarishlar jurnali (filtr, qidiruv), filiallar va xonalar, dars qoidalari, bildirishnomalar, rollar.
  - Yuqoridagi umumiy qidiruv: bo'limlar, ustozlar, guruhlar va bugungi darslar.
- **Etaplar tizimi** (yig'ilish TZ si, [docs/tz-etaplar.md](docs/tz-etaplar.md)): 6 etap — Kandidat (2 hafta) → Assistent (2 oy, 4 mln) → O'qituvchi (6 oygacha, 7 mln) → Master (6 oy, 8,5 mln) → Diktator (6 oy, 11 mln) → Diktator Level 2 ($1000). Yangi guruhlar: `career`, `exams`, `content`, `engagement`.
  - **Etap dasturlari** (ustoz `/career`, admin `/stages`): kunlik (kandidat) va haftalik rejalar, ogohlantirishlar, kunlik/haftalik test (70%, 3 urinish). Kandidatning 14 kunlik rejasi: har kuni A video, B darsga kirish (kuzatuv varag'i bilan), C metodika, D test; o'tish mezonlari (KS 100%, test ≥70%, 28 soat, mini-dars ≥70, rahbar qarori). Grafiklar: KS videolari (reja va haqiqiy), kunlik test ballari 70% chegarasi bilan, mezonlar halqasi.
  - **Imtihon va loyiha** (har 2 oyda, 3 urinish), darsga check-in (admin `/exams`, `/checkins`).
  - **Material va videolar** (haftasiga 3 tadan, master tekshiruvi), treninglar, kurs takliflari (admin `/content`, `/trainings`).
  - **Reyting va madaniyat:** tangalar, "Oy ustozi", o'quvchi baholari, qadriyatlar, odob-axloq, networking, xonalar to'ri va eslatmalar (admin `/rating`, `/culture`).
  - AI kursi ikkiga bo'lindi: "Sun'iy intellekt: Founder" va "Creator" (3 840 000 so'm). Ilova ichida chat yo'q.

Keyingi bosqichlar:
1. **Firebase loyihasi.** Ketma-ketlik:
   - Loyihani yaratish va Blaze tarifini yoqish.
   - `flutterfire configure` va `BackendFactory` ga `production` rejimini qo'shish.
   - Maxfiy kalitlarni o'rnatish: `firebase functions:secrets:set TELEGRAM_BOT_TOKEN`, `TELEGRAM_WEBHOOK_SECRET`.
   - Deploy qilish va `setWebhook` (secret_token bilan).
   - Service account'ga "Service Account Token Creator" rolini berish (custom token uchun).
   - Keyin darslar, vazifalar va boshqa ma'lumotlarni demo'dan Firestore'ga ko'chirish.
2. **Aipply API.** `AipplyUserDirectory`: xodimlar ro'yxatini Aipply'dan olish.
3. **Ustoz ilovasi.** Offline saqlash; TZ dagi ochiq savollar ([docs/tz-etaplar.md](docs/tz-etaplar.md)) hal qilingach etap qoidalarini aniqlashtirish.
4. **Admin panel.** 4–17-qator modullari dizaynsiz qurilgan — Figma eksporti kelganda ko'rinishini moslashtirish. Boshqaruv panelidagi raqamlar hozircha demo'da qat'iy (modullardagi o'zgarishlar ularga ta'sir qilmaydi).
5. **Onbording bildirishnomalari.** Muddatdan 1 kun oldin nomzodga, topshiriq kelganda metodistga, oxirgi bosqichda rahbarga.
6. **iOS.** Mac yoki bulut CI (Codemagic) orqali yig'ish.

Eslatma: tipografiya o'lchamlari va radiuslar Figma eksport rasmidan o'lchab olingan. Ular Figma Dev Mode'dagi qiymatlar bilan tekshirilishi kerak ([ams_tokens.dart](packages/design_system/lib/src/tokens/ams_tokens.dart)).
