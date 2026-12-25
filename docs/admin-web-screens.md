# Aipply Academy — Admin web paneli ekranlari

Manba: Figma "Aipply Academy AMS" eksporti (admin web, 1440px kenglik). Mahsulot: **Aipply Academy — Akademik boshqaruv tizimi**. Ushbu hujjat ekranlarni Flutter'da qurish uchun UI matnlari, ma'lumot maydonlari va biznes qoidalarini qayd etadi. UI matnlari dizayndagidek ko'chirilgan.

## Mundarija

**Qator 1 — Boshqaruv paneli** (7 ekran)
1. Asosiy ko'rinish · 2. Dars tafsiloti va o'rinbosar · 3. Bildirishnomalar · 4. Yuklanmoqda · 5. Xato · 6. Yangi filial, bo'sh holat · 7. Tungi ko'rinish

**Qator 2 — Ustozlarni boshqarish** (14 ekran)
1. Ro'yxat · 2. Filtrlar · 3. Nomzod qo'shish · 4. Xato: raqam noto'g'ri · 5. Profil: umumiy · 6. Yuklama · 7. KPI · 8. Baholashlar · 9. Rivojlanish rejasi · 10. Daraja tarixi · 11. Faoliyat tarixi · 12. Profilni tahrirlash · 13. Saqlandi · 14. Natija topilmadi

**Qator 3 — Yangi ustoz onbordingi** (13 ekran)
1. Nomzodlar ro'yxati · 2. Dastur tuzish · 3. Nomzod profili · 4. Videolar · 5. Test natijasi · 6. Amaliy topshiriqni tekshirish · 7. Qayta ishlashga yuborish · 8. 2-versiya, tasdiqlashga tayyor · 9. Demo darsni baholash · 10. Yakuniy qaror · 11. Tasdiqlash oynasi · 12. Tasdiqlandi · 13. Rad etish

Bo'sh eksport fayllari: `r1_08.png`, `r3_14.png`.

---

## Qator 1 — Boshqaruv paneli

### Jarayon izohi

**Maqsad**
Rahbar kunni bitta ekranda ko'radi va qaror kutayotgan ishga darhol o'tadi.

**Mas'ul**
O'quv ishlari menejeri, akademik rahbar.

**Boshlanish sharti**
Foydalanuvchi tizimga kirgan va unga kamida bitta filial biriktirilgan.

**Qadamlar**
1. Tizim roli bo'yicha ko'rsatkichlarni yuklaydi.
2. Rahbar avval qizil ogohlantirishni ko'radi.
3. Ogohlantirishdagi tugma dars tafsilotini ochadi.
4. Rahbar o'rinbosar tanlaydi yoki boshqa ko'rsatkichga o'tadi.
5. Har bir raqam uning ortidagi ro'yxatni ochadi.

**Ustoz ilovasida**
Ustoz faqat o'z darsi, vazifasi va yuklamasini ko'radi. Bu panel unga ochilmaydi.

**Tizim javobi**
Ma'lumot har 60 soniyada yangilanadi. Harakat audit jurnaliga yoziladi.

**Dars holatlari**
Rejalashtirilgan, Tayyorlanmoqda, Dars ketmoqda, Hisobot kutilmoqda, Tugadi. Alohida holat: O'rinbosar kerak, Bekor qilingan.

**Bildirishnomalar**
O'rinbosar topilmasa, menejerga darsdan 4 soat oldin va 2 soat oldin xabar boradi.

**Xato holatlari**
Server javob bermasa, xato ekrani va Qayta urinish tugmasi chiqadi. Yangi filialda bo'sh holat ko'rinadi.

**Natija**
Qaror kutayotgan har bir ishning egasi va keyingi qadami bor.

### Ekranlar

#### r1_01.png — 1. Asosiy ko'rinish
- **Umumiy qobiq (barcha ekranlarda bir xil):**
  - Sidebar (to'q ko'k): logotip "Aipply Academy"; "Boshqaruv paneli" (faol); guruhlar (yig'iladigan, chevron bilan):
    - **Jamoa:** Ustozlar, Guruhlar
    - **O'quv jarayoni:** O'quv dasturlari, Darslar, Dars jadvali, Vazifalar (qizil badge **6**)
    - **Sifat va o'sish:** Sifat nazorati (badge **3**), KPI, Rivojlanish, Daraja oshirish (badge **2**), Intizom
    - **Aloqa:** Uchrashuvlar, E'lonlar
    - **Nazorat:** Hisobotlar, Audit jurnali, Sozlamalar
  - Top bar: qidiruv "Ustoz, guruh yoki dars qidirish"; teal yorliq "Demo ma'lumot"; filial tanlagich "Barcha filiallar" (dropdown, joy belgisi); qo'ng'iroqcha (qizil nuqta — o'qilmagan bor); foydalanuvchi avatari "SU" — "Sardor Umarov", "O'quv ishlari menejeri".
- **Sarlavha:** "Boshqaruv paneli"; pastida "Chorshanba, 23.12.2026, 11:50". Tugmalar: "Hisobotni yuklash" (outline, hujjat ikonkasi), "+ Vazifa yaratish" (primary ko'k).
- **Alert (qizil fon):** "SIP-21 guruhiga o'rinbosar topilmagan" / "Dars bugun 15:00 da boshlanadi. 3 soat 10 daqiqa qoldi." O'ngda havola "O'rinbosar tanlash →".
- **KPI kartalari (2 qator x 4):**
  | Label | Qiymat | Izoh | Havola |
  |---|---|---|---|
  | Bugungi darslar | 14 | 5 tasi tugadi, 1 tasi ketmoqda | Jadvalni ochish → |
  | Muddati o'tgan vazifalar | 6 | 4 tasi 24 soatdan oshgan | Vazifalarni ko'rish → |
  | Baholash navbati | 3 | Eng eskisi 2 kun kutmoqda | Navbatni ochish → |
  | Daraja arizalari | 2 | 1 tasi yakuniy qarorda | Arizalarni ko'rish → |
  | Faol ustozlar | 16 | 1 nafari ta'tilda | Ro'yxatni ochish → |
  | Faol guruhlar | 24 | 2 tasida yuqori xavf | Guruhlarni ko'rish → |
  | Kutilayotgan vazifalar | 18 | 7 tasi bugun tugaydi | Vazifalarni ko'rish → |
  | Dars hisobotlari | 89% | 152 tadan 135 tasi topshirilgan | Hisobotlarni ochish → |
  - Har bir kartada o'ng yuqorida rangli ikonka (muddati o'tgan — qizil, baholash — sariq, daraja — sariq, hisobot — yashil, qolganlar — ko'k/kulrang).
- **"Bugungi darslar" jadvali** (havola "To'liq jadval →"). Ustunlar: **Vaqt | Guruh va mavzu | Ustoz | Holat**.
  | Vaqt | Guruh, xona / mavzu | Ustoz (avatar initsial, rol) | Holat badge |
  |---|---|---|---|
  | 09:00–10:30 | SIP-24, 201-xona / Promptni bosqichlarga bo'lish | MK Madina Karimova, O'qituvchi | Hisobot kutilmoqda (sariq/to'q sariq) |
  | 11:30–13:00 | PE-08, 203-xona / Rol va vazifa berish | RQ Rustam Qodirov | Dars ketmoqda (teal) |
  | 14:00–15:30 | PE-11, 204-xona / Kontekst bilan ishlash | MK Madina Karimova | Tayyorlanmoqda (sariq) |
  | 15:00–16:30 | SIP-21, 205-xona / Matnni tahrirlash | KY Kamron Yo'ldoshev | O'rinbosar kerak (qizil) |
  | 18:30–20:00 | AIF-07, Onlayn / AI modellarining cheklovlari | MK Madina Karimova | Rejalashtirilgan (ko'k) |
- **"Qaror kutmoqda" ro'yxati** (havola "Hammasi →"); har bir qator: ikonka, sarlavha, izoh, badge, chevron:
  - Madina Karimova — "Katta o'qituvchi darajasiga ariza" — **2 kun** (sariq)
  - Zarina Holmatova — "Onbording, 12 bosqichdan 11 tasi" — **Yangi** (ko'k)
  - Prompt Engineering 2.2.0 — "O'quv dasturi versiyasi" — **Yangi** (ko'k)
  - Baholashga e'tiroz — "PE-08, Rustam Qodirov" — **Bugun** (qizil)
  - KPI sozlamasi — "Yanvar 2027 uchun vaznlar" — **5 kun** (kulrang)
- **"Ustozlar yuklamasi"** (havola "Taqsimot →") — progress barlar (soat/limit):
  - Rustam Qodirov — "44,8/40 soat, ortiqcha" (qizil matn, qizil bar 100%)
  - Madina Karimova — 38/40 soat (to'q sariq bar)
  - Nilufar Saidova — 30/40 soat (ko'k)
  - Kamron Yo'ldoshev — 24/40 soat (ko'k)
- **"Akademik ogohlantirishlar"** (havola "Hammasi →"); ikonka + sarlavha + izoh + daraja badge + chevron:
  - "204-xona ikki marta band" — "24.12.2026, 14:00, SIP-21 va PE-11" — **Yuqori** (qizil)
  - "Rustam Qodirov yuklamasi 112%" — "Haftalik chegaradan yuqori" — **Yuqori** (qizil)
  - "AV-03 dasturdan orqada" — "Davomat 64%" — **O'rta** (sariq)
- **"So'nggi harakatlar"** (havola "Audit jurnali →") — vaqt + harakat + obyekt:
  - 11:42 Dilnoza Rahimova hisobot yubordi — SIP-22, 8-dars
  - 10:20 Nilufar Saidova baholashni yakunladi — PE-11, 11-dars, 86 ball
  - 09:55 SIP-20 xonasi o'zgardi — 201-xonadan 205-xonaga
  - 09:10 Sardor Umarov vazifa berdi — Haftalik bilim testi, 16 ustoz

#### r1_02.png — 2. Dars tafsiloti va o'rinbosar
- Asosiy ekran xiralashgan; o'ngdan **drawer** (≈480px).
- Drawer sarlavhasi: "SIP-21, 14-dars" / "Matnni tahrirlash"; yopish "×".
- Holat badge: **O'rinbosar kerak** (qizil).
- Kalit–qiymat ro'yxati:
  - Vaqt — 23.12.2026, 15:00–16:30
  - Xona — 205-xona
  - Ustoz — Kamron Yo'ldoshev
  - Sabab — Kelolmaydi, 08:40 da xabar bergan
  - O'quvchilar — 14 nafar
- **"Mos o'rinbosarlar"** kartalari (avatar, ism, izoh, badge):
  - NS Nilufar Saidova — "Bo'sh, yuklama 30/40 soat" — **Mos** (yashil)
  - DR Dilnoza Rahimova — "Bo'sh, yuklama 34/40 soat" — **Mos** (yashil)
  - RQ Rustam Qodirov — "Yuklama 44,8/40 soat" — **Chegara** (qizil)
- Qoida matni: "Yuklama chegarasidan oshgan ustozga taklif yuborilmaydi."
- Footer tugmalari: "Darsni ko'chirish" (outline), "Taklif yuborish" (primary).

#### r1_03.png — 3. Bildirishnomalar
- O'ngdan drawer: sarlavha "Bildirishnomalar", izoh "2 ta o'qilmagan", yopish "×".
- Ro'yxat (ikonka, sarlavha, matn, vaqt; o'qilmaganlar och-ko'k fon + ko'k nuqta):
  - **O'rinbosar topilmagan** — "SIP-21, bugun 15:00 dagi dars ustozsiz." — 11:00 (o'qilmagan)
  - **Yakuniy tasdiq kerak** — "Zarina Holmatova 11-bosqichni tugatdi." — 10:45 (o'qilmagan)
  - **Baholashga e'tiroz** — "Rustam Qodirov PE-08 baholashiga e'tiroz bildirdi." — 09:30
  - **Ariza kutmoqda** — "Madina Karimova, Katta o'qituvchi darajasi." — 21.12.2026
- Footer: "Hammasini o'qilgan qilish" (outline).

#### r1_04.png — 4. Yuklanmoqda
- Sarlavha va tugmalar ko'rinadi; kontent o'rnida skeleton: 8 ta KPI karta skeleti (2x4) va pastda 5 qatorli ro'yxat skeleti (avatar kvadrat + 2 chiziq).

#### r1_05.png — 5. Xato
- Markazda karta: qizil doira ichida ogohlantirish ikonkasi; sarlavha "Ma'lumot yuklanmadi"; matn "Server javob bermadi. Internetni tekshiring va qayta urining. Kiritilgan ma'lumotlar o'zgarmagan."; tugma "Qayta urinish" (outline).

#### r1_06.png — 6. Yangi filial, bo'sh holat
- Markazda karta: ko'k inbox ikonkasi; sarlavha "Bu filialda hali dars yo'q"; matn "Avval guruh yarating va unga ustoz biriktiring. Keyin ko'rsatkichlar shu yerda chiqadi."; tugma "Guruh yaratish" (outline).

#### r1_07.png — 7. Tungi ko'rinish
- 1-ekranning dark mode varianti (to'q ko'k fon, kartalar to'qroq, badge ranglari shu tonlarda saqlanadi, alert to'q qizil fon). Kontent 1-ekran bilan bir xil — ilova light/dark mavzuni qo'llab-quvvatlashi kerak.

#### r1_08.png — bo'sh
- Fayl bo'sh (faqat fon) — tavsif yo'q.

---

## Qator 2 — Ustozlarni boshqarish

### Jarayon izohi

**Maqsad**
Har bir ustozning holati, yuklamasi va o'sishi bitta profilda turadi.

**Mas'ul**
O'quv ishlari menejeri. Ko'rish: akademik rahbar, metodist.

**Boshlanish sharti**
Foydalanuvchida «Ustozlar» bo'limiga ruxsat bor.

**Qadamlar**
1. Menejer ro'yxatdan ustozni qidiradi yoki filtrlaydi.
2. «Ochish» profilni ochadi.
3. Profil bo'limlari yuklama, KPI, baholash, reja va tarixni ko'rsatadi.
4. Yangi odam «Nomzod qo'shish» bilan kiritiladi va onbordingga o'tadi.
5. O'zgarish saqlanadi va tarixga yoziladi.

**Ustoz ilovasida**
Ustoz o'z ma'lumotini «Profil» bo'limida ko'radi. Daraja va holatni o'zi o'zgartira olmaydi.

**Tizim javobi**
Telefon raqami takrorlansa, saqlash to'xtaydi va mavjud profil ko'rsatiladi.

**Holatlar**
Moslashuvda, Faol, Vaqtincha faol emas, Arxivda.

**Bildirishnomalar**
Yangi nomzodga SMS orqali kirish havolasi. Mentorga biriktirish xabari.

**Xato holatlari**
Noto'g'ri raqam, takroriy raqam, natija topilmadi, ruxsat yo'q.

**Natija**
Ma'lumot bir joyda. Har bir o'zgarishning muallifi va sanasi bor.

### Ekranlar

> Eslatma: bu qatordagi PNG'larda ekran sarlavhasi yuqoridan qisman kesilgan; sarlavhalar ko'rinib turgan qismidan tiklangan.

#### r2_01.png — 1. Ro'yxat
- Sidebar'da faol: "Ustozlar".
- **Sarlavha:** "Ustozlar"; izoh "16 faol, 2 moslashuvda, 1 vaqtincha faol emas". Tugmalar: "Onbording" (outline, odam+ ikonka), "+ Nomzod qo'shish" (primary).
- **Filtr qatori:** qidiruv "Ism yoki telefon"; dropdownlar "Holat: hammasi", "Daraja: hammasi", "Yo'nalish: hammasi"; o'ngda "Filtrlar" (voronka ikonka, link uslubi).
- **Jadval** ustunlari: **Ustoz | Daraja | Guruhlar | Yuklama | KPI, noyabr | Holat | (amal)**.
  - Ustoz: avatar initsial + ism + filial ("1-filial"). Yuklama: progress bar + foiz (≤85% to'q sariq/ko'k, >100% qizil). Amal: "Ochish" havolasi.
  | Ustoz | Daraja | Guruhlar | Yuklama | KPI | Holat |
  |---|---|---|---|---|---|
  | Madina Karimova | O'qituvchi | 4 | 95% (to'q sariq) | 85,9 | Faol (yashil) |
  | Dilnoza Rahimova | Katta o'qituvchi | 4 | 85% (to'q sariq) | 90,2 | Faol |
  | Rustam Qodirov | O'qituvchi | 5 | 112% (qizil) | 78,1 | Faol |
  | Kamron Yo'ldoshev | O'qituvchi | 3 | 60% (ko'k) | 72,1 | Faol |
  | Nilufar Saidova | Katta o'qituvchi | 3 | 75% | 88,4 | Faol |
  | Zilola Ergasheva | Mentor | 3 | 74% | 82,4 | Faol |
  | Jasur Toshmatov | Kichik mentor | 2 | 58% | Kam ma'lumot | Faol |
  | Bekzod Aliyev | Nomzod | – | – | – | Moslashuvda (ko'k) |
  | Laylo Normatova | O'qituvchi | – | – | 80,6 | Vaqtincha faol emas (kulrang) |
- **Pagination:** "19 tadan 1–9"; tugmalar "Oldingi" (disabled, kulrang), "Keyingi".
- Darajalar ro'yxati (ma'lumotdan): Nomzod, Kichik mentor, Mentor, O'qituvchi, Katta o'qituvchi.

#### r2_02.png — 2. Filtrlar
- O'ngdan drawer: "Filtrlar" / "19 ustozdan 4 tasi mos"; yopish "×".
- **Holat** (checkbox): Faol (✓), Moslashuvda, Vaqtincha faol emas.
- **Daraja** (checkbox): O'qituvchi (✓), Katta o'qituvchi, Mentor.
- **Yuklama** (radio): Hammasi (tanlangan), 90% dan yuqori.
- Footer: "Tozalash" (outline), "Natijani ko'rish" (primary).

#### r2_03.png — 3. Nomzod qo'shish
- Markaziy **modal**: sarlavha "Nomzod qo'shish", izoh "Saqlangach, onbording dasturi avtomatik ochiladi"; yopish "×".
- Maydonlar (2 ustunli grid):
  - Ism — "Bekzod" (matn)
  - Familiya — "Aliyev" (matn)
  - Telefon raqami — "+998 90 123 45 67" (to'liq kenglik, telefon); yordamchi matn "Kirish havolasi shu raqamga boradi"
  - Filial — "1-filial" (tanlov)
  - Yo'nalish — "Prompt Engineering" (tanlov)
  - Mentor — "Dilnoza Rahimova" (tanlov); yordamchi "Hozir 1 nomzodi bor"
  - Onbording boshlanishi — "18.12.2026" (sana); yordamchi "14 kunlik dastur"
- Footer: "Bekor qilish" (outline), "Saqlash" (primary).

#### r2_04.png — 4. Xato: raqam noto'g'ri
- Xuddi shu modal; izoh "1 ta maydonni to'g'rilang".
- Telefon maydoni qizil chegarali, qiymat "+998 90 123 45", o'ngda qizil × ikonka; xato matni: "Raqam to'liq emas. 9 ta raqam kiriting".
- Modal ichida qizil alert: "Nomzod saqlanmadi" / "Telefon raqamini to'g'rilang va qayta saqlang."
- Validatsiya: +998 dan keyin 9 ta raqam majburiy.

#### r2_05.png — 5. Profil: umumiy
- **Sarlavha:** "Madina Karimova"; breadcrumb "Ustozlar / Profil". Tugmalar: "Tahrirlash" (outline), "+ Vazifa berish" (primary).
- **Profil kartasi:** avatar "MK"; ism + badge "Faol" (yashil) + "O'qituvchi" (ko'k); izoh "14.05.2026 dan shu darajada. 1-filial. Mentori: Dilnoza Rahimova"; o'ngda "Telefon" — "+998 90 *** ** 00" (maskalangan).
- **Tablar:** Umumiy | Yuklama | KPI | Baholash | Rivojlanish | Daraja tarixi | Faoliyat (faol: Umumiy).
- **KPI kartalari:**
  - KPI, noyabr — 85,9 — "O'tgan oyga nisbatan +2,8"
  - Sifat bali — 84 — "Oxirgi 3 ta baholash"
  - Yuklama — 38/40 soat — "Yuqori" (to'q sariq matn)
  - Hisobotlar — 96% — "Oxirgi 30 kun"
- **"Guruhlar" jadvali:** ustunlar **Guruh | Kurs | Jadval | Dars | Xavf**:
  - SIP-24 | Sun'iy Intellekt Pro | Du, Cho, Ju 09:00 | 9/24 | Past (yashil)
  - PE-11 | Prompt Engineering | Du, Cho, Ju 14:00 | 12/24 | Past
  - AIF-07 | AI asoslari | Du, Cho, Ju 18:30 | 3/12 | Past
  - AV-03 | AI vositalari | Se, Pa, Sha 10:00 | 8/12 | Yuqori (qizil)
- **"Kompetensiyalar"** (progress bar, x/5): Fan bilimi 4/5, Metodika 4/5, Muloqot 5/5, Vaqtni boshqarish 3/5.
- **"Yaqin sanalar"** ro'yxati: "Haftalik bilim testi" — "Bugun 20:00" — badge **Bugun** (sariq); "Dars vaqtini rejalash treningi" — "26.12.2026" — **3 kun** (kulrang); har birida chevron.
- **"Ochiq ariza"**: "Katta o'qituvchi darajasi" — "2 ta tavsiya olingan, qaror kutmoqda" — badge **Ko'rilmoqda** (sariq), chevron.

#### r2_06.png — 6. Yuklama
- Profil sarlavhasi/kartasi bir xil; faol tab: **Yuklama**.
- Sariq alert: "Yuklama yuqori" / "40 soatdan 38 soat band. Yangi guruh qo'shilsa, chegara oshadi."
- **"Shu hafta, soatlar taqsimoti"** (progress barlar): Dars berish 24 soat; Tayyorgarlik 6 soat; Hisobot va tekshirish 4 soat; Uchrashuv va trening 4 soat.
- **"Oxirgi 6 hafta, soat"** — ustunli diagramma: 16.11 → 32, 23.11 → 34, 30.11 → 36, 07.12 → 35, 14.12 → 37, 21.12 → 38.
- **"Haftalik darslar"** jadvali: ustunlar **Kun | Guruh | Vaqt | Xona | Mavzu**:
  - Dushanba | SIP-24 | 09:00–10:30 | 201-xona | Aniq vazifa qo'yish
  - Dushanba | PE-11 | 14:00–15:30 | 204-xona | Prompt tuzilmasi
  - Seshanba | AV-03 | 10:00–11:30 | 202-xona | Jadval bilan ishlash
  - Chorshanba | SIP-24 | 09:00–10:30 | 201-xona | Promptni bosqichlarga bo'lish
  - Chorshanba | PE-11 | 14:00–15:30 | 204-xona | Kontekst bilan ishlash (ro'yxat pastga davom etadi)

#### r2_07.png — 7. KPI
- Faol tab: **KPI**.
- KPI kartalari: "Noyabr balli" — 85,9 — "A'lo. Ma'lumot yetarli"; "Yakunlangan oylar" — 6 — "Iyun–noyabr"; "E'tirozlar" — 0 — "Ochiq e'tiroz yo'q".
- **"6 oylik KPI"** ustunli diagramma: Iyun 79,8; Iyul 81,2; Avgust 80,4; Sentabr 82,7; Oktabr 83,1; Noyabr 85,9.
- **"Ball nimadan yig'ildi"** jadvali: ustunlar **Yo'nalish | Vazn | Ball | Hissa**:
  - Dars sifati | 35% | 84 | 29,4
  - O'quvchi natijasi | 25% | 86 | 21,5
  - Hisobot va intizom | 20% | 96 | 19,2
  - Vazifalar | 10% | 88 | 8,8
  - Rivojlanish | 10% | 70 | 7,0
  - Formula: Hissa = Ball × Vazn; KPI = hissalar yig'indisi.
- Ko'k info alert: "KPI o'zi qaror qilmaydi" / "Ball suhbat va rivojlanish rejasi uchun asos bo'ladi. Daraja yoki chora bo'yicha qarorni rahbar qabul qiladi."

#### r2_08.png — 8. Baholashlar
- Faol tab: **Baholash**.
- Karta "Dars baholashlari"; tugma "+ Kuzatuv belgilash" (outline).
- Jadval ustunlari: **Sana | Guruh va dars | Baholovchi | Ball | Holat | (amal "Ochish")**:
  - 21.12.2026 | PE-11, 11-dars | NS Nilufar Saidova, Metodist | 86 | Yangi natija (ko'k)
  - 02.12.2026 | SIP-24, 3-dars | Nilufar Saidova, Metodist | 84 | Yakunlangan (yashil)
  - 11.11.2026 | PE-11, 2-dars | DR Dilnoza Rahimova, Metodist | 82 | Yakunlangan
  - 14.10.2026 | AV-03, 1-dars | Dilnoza Rahimova, Metodist | 81 | Yakunlangan

#### r2_09.png — 9. Rivojlanish rejasi
- Faol tab: **Rivojlanish**.
- Karta "Rivojlanish rejasi, 2026-yil 4-chorak"; o'ngda ko'k badge "4 maqsaddan 2 tasi".
- Jadval ustunlari: **Maqsad | Dalil | Muddat | Holat**:
  - Mentorlik qilish | 1 mentorlik hisoboti | 10.12.2026 | Tasdiqlangan (yashil)
  - Ochiq dars o'tish | Kuzatuv, 86 ball | 21.12.2026 | Tasdiqlangan (yashil)
  - Vaqtni rejalash treningi | Sertifikat | 28.12.2026 | Bajarilmoqda (ko'k)
  - 2 ta trening o'tish | Trening rejasi va fikrlar | 20.01.2027 | Boshlanmagan (kulrang)
- **"Mentor izohi"** kartasi: matn "Dars vaqtini rejalashga e'tibor bering. Amaliy qismga kamida 50 daqiqa qoldiring."; "Mentor" — Dilnoza Rahimova; "Keyingi suhbat" — 29.12.2026; tugma "+ Maqsad qo'shish" (outline).

#### r2_10.png — 10. Daraja tarixi
- Faol tab: **Daraja tarixi**.
- Karta "Daraja yo'li" — vertikal bosqichlar ro'yxati (ikonka, nom, izoh, badge):
  - Nomzod — "Onbording 13 kunda yakunlangan" — **Tugallangan** (yashil, ✓ ikonka)
  - Kichik mentor — "2025-yil dekabr – 2026-yil fevral" — **Tugallangan**
  - Mentor — "2026-yil fevral – may" — **Tugallangan**
  - O'qituvchi — "14.05.2026 dan. 6 tagacha guruh" — **Hozirgi daraja** (ko'k, karta ko'k chegara bilan ajratilgan)
  - Katta o'qituvchi — "Ariza ko'rib chiqilmoqda. 7 talabdan 7 tasi bajarilgan" — **Keyingi daraja** (sariq, o'sish ikonka)
  - Master o'qituvchi — "Katta o'qituvchi darajasidan keyin" — **Qulflangan** (kulrang, qulf ikonka, matn xira)
- Pastki izoh: "Har bir daraja qarori yozma asos, sana va tasdiqlagan rahbar bilan saqlanadi."
- Daraja ketma-ketligi: Nomzod → Kichik mentor → Mentor → O'qituvchi → Katta o'qituvchi → Master o'qituvchi. Har bir darajada guruh limiti bor (O'qituvchi: 6 tagacha guruh) va talablar ro'yxati (x/7).

#### r2_11.png — 11. Faoliyat tarixi
- Faol tab: **Faoliyat**.
- Karta "Faoliyat tarixi"; o'ngda davr tanlagich "Oxirgi 30 kun" (dropdown).
- Ro'yxat (sana-vaqt | harakat | tafsilot):
  - 23.12.2026, 10:32 — SIP-24 darsini yakunladi — "Hisobot kutilmoqda, muddat bugun 23:00"
  - 21.12.2026, 16:10 — Katta o'qituvchi darajasiga ariza topshirdi — "7 ta dalil biriktirilgan"
  - 21.12.2026, 14:00 — PE-11 darsi baholandi — "Nilufar Saidova, 86 ball"
  - 18.12.2026, 18:20 — Vazifani topshirdi — "2-modul test savollari, tasdiqlangan"
  - 14.12.2026, 09:15 — AV-03 guruhiga biriktirildi — "Sardor Umarov, sabab: ustoz almashdi"
  - 01.12.2026, 12:00 — Noyabr KPI yakunlandi — "85,9 ball"
- Qoida: dars hisobotining muddati — dars kuni 23:00.

#### r2_12.png — 12. Profilni tahrirlash
- Profil (Umumiy tab) xiralashgan; o'ngdan drawer "Profilni tahrirlash" / "Madina Karimova"; yopish "×".
- Maydonlar:
  - Ism — "Madina"; Familiya — "Karimova" (yonma-yon)
  - Filial — "1-filial" (tanlov)
  - Yo'nalish — "Prompt Engineering, AI asoslari" (ko'p tanlov)
  - Mentor — "Dilnoza Rahimova" (tanlov)
  - Haftalik chegara — "40 soat" (raqam); yordamchi "O'zgartirish uchun akademik rahbar tasdig'i kerak"
  - Holat — "Faol" (tanlov)
- Ko'k info alert: "Daraja bu yerda o'zgarmaydi" / "Daraja faqat ariza va rahbar qarori bilan o'zgaradi."
- Footer: "Bekor qilish" (outline), "Saqlash" (primary).

#### r2_13.png — 13. Saqlandi
- Profil "Umumiy" tab (5-ekran bilan bir xil kontent); o'ng yuqorida to'q rangli toast: ✓ "Profil saqlandi".

#### r2_14.png — 14. Natija topilmadi
- Ustozlar ro'yxati; qidiruv maydonida "Karimov Aziz" (× tozalash tugmasi bilan); filtrlar "Holat: Faol", "Daraja: hammasi".
- Jadval o'rnida bo'sh holat kartasi: inbox ikonkasi; "Hech kim topilmadi"; "Ism yozilishini tekshiring yoki filtrlarni tozalang."; tugma "Filtrlarni tozalash" (outline).

---

## Qator 3 — Yangi ustoz onbordingi

### Jarayon izohi

**Maqsad**
Nomzod 14 kunda darsga tayyor bo'ladi va buni dalil bilan ko'rsatadi.

**Mas'ul**
Akademik rahbar. Tekshiradi: metodist. Yordam beradi: mentor.

**Boshlanish sharti**
Nomzod profili yaratilgan va dastur biriktirilgan.

**Qadamlar**
1. Rahbar dastur tuzadi yoki tayyor shablonni oladi.
2. Nomzod video, test va topshiriqlarni ilovada bajaradi.
3. Metodist amaliy topshiriqni mezonlar bo'yicha tekshiradi.
4. Zaif joy bo'lsa, izoh bilan qayta ishlashga yuboradi.
5. Metodist demo darsni baholaydi va tavsiya yozadi.
6. Rahbar yakuniy qaror qiladi: tasdiq, qaytarish yoki rad etish.

**Ustoz ilovasida**
«Onbording» bosh sahifasi, 12 bosqich, test, topshiriq, natija va yakun ekranlari.

**Tizim javobi**
Bosqich tasdiqlansa, keyingisi ochiladi. Tasdiqdan keyin holat Faol, daraja Kichik mentor bo'ladi.

**Bosqich holatlari**
Yopiq, Ochiq, Tekshiruvda, Qayta ishlash, Tasdiqlangan, Rad etilgan.

**Bildirishnomalar**
Muddatdan 1 kun oldin nomzodga. Topshiriq kelganda metodistga. Oxirgi bosqichda rahbarga.

**Xato holatlari**
Testdan 3 marta o'ta olmasa, metodist suhbat o'tkazadi. Izohsiz qaytarish mumkin emas.

**Natija**
Yangi ustoz faol. Yordamchi sifatida mentorga biriktiriladi.

### Ekranlar

#### r3_01.png — 1. Nomzodlar ro'yxati
- Sidebar'da faol: "Ustozlar" (onbording Ustozlar bo'limi ichida).
- **Sarlavha:** "Onbording"; izoh "14 kunlik dastur, versiya 1.2". Tugmalar: "Dasturni sozlash" (outline, tishli g'ildirak), "+ Nomzod qo'shish" (primary).
- **KPI kartalari:**
  | Label | Qiymat | Izoh | Havola |
  |---|---|---|---|
  | Faol nomzodlar | 3 | 1 nafari oxirgi bosqichda | Ro'yxatni ko'rish → |
  | Tekshiruv kutmoqda | 1 | 2 ish kuni ichida | Topshiriqni ochish → |
  | Yakuniy tasdiqda | 1 | Rahbar qarori kerak | Qarorga o'tish → |
  | O'rtacha davomiylik | 13 kun | Oxirgi 5 nomzod | Hisobotni ochish → |
- **"Nomzodlar" jadvali**, o'ngda filtr "Holat: hammasi" (dropdown). Ustunlar: **Nomzod | Bosqichlar | Hozirgi bosqich | Muddat | Mentor | Holat | (amal "Ochish")**:
  - BA Bekzod Aliyev, "6-kun, jami 14" | progress 5/12 (ko'k) | 6. Bilim testi | 23.12.2026 | Dilnoza Rahimova | **Jarayonda** (ko'k)
  - ZH Zarina Holmatova, "14-kun, jami 14" | 11/12 (ko'k) | 12. Yakuniy tasdiq | 23.12.2026 | Madina Karimova | **Tekshiruvda** (teal)
  - SR Sevara Rustamova, "9-kun, jami 14" | 8/12 (to'q sariq) | 9. Amaliy topshiriq | 22.12.2026 | Nilufar Saidova | **Muddati o'tgan** (qizil)

#### r3_02.png — 2. Dastur tuzish
- **Sarlavha:** "Onbording dasturi"; izoh "Versiya 1.3, qoralama". Tugmalar: "Qoralama saqlash" (outline), "Versiyani chiqarish" (primary).
- **"Bosqichlar"** kartasi, o'ngda "+ Bosqich qo'shish" (link-tugma). Har bir bosqich qatori: "⋯" (drag/menyu), tartib raqami, nom, izoh (kun, qo'shimcha shart), badge:
  1. Shaxsiy ma'lumotlar — 1-kun — Majburiy (kulrang)
  2. Akademiya bilan tanishuv — 1-kun — Majburiy
  3. Odob-axloq qoidalari — 2-kun — Majburiy
  4. Metodika bilan tanishuv — 2-kun — Majburiy
  5. Majburiy videodarslar — 4-kun, 5 ta video — Majburiy
  6. Bilim testi — 6-kun, o'tish bali 80% — Majburiy
  7. Dars kuzatuvi — 7-kun — Majburiy
  8. Kuzatuv hisoboti — 8-kun — Majburiy
  9. Amaliy topshiriq — 10-kun, metodist tekshiradi — Majburiy
  10. Demo dars — 12-kun, o'tish bali 70 — **Istisnosiz** (qizil)
  11. Metodist xulosasi — 13-kun — Majburiy
  12. Yakuniy tasdiq — 14-kun, rahbar qarori — **Istisnosiz** (qizil)
- **"Sozlamalar"** kartasi (maydonlar):
  - Davomiyligi — "14 kun"
  - Uzaytirish — "7 kungacha, 1 marta"
  - Test o'tish bali — "80%"
  - Urinishlar soni — "3 ta"; yordamchi "Oralig'i 24 soat"
- Ko'k info alert: "Faqat yangi nomzodlarga" / "Boshlagan nomzodlar 1.2-versiyada davom etadi."
- Qoida: dastur versiyalanadi (qoralama → chiqarilgan); nomzod boshlagan versiyasiga bog'lanadi.

#### r3_03.png — 3. Nomzod profili
- **Sarlavha:** "Bekzod Aliyev"; breadcrumb "Ustozlar / Onbording. 6-kun, 23.12.2026".
- **Profil kartasi:** avatar "BA"; badge "Moslashuvda" (ko'k) + "Nomzod" (ko'k); izoh "1-filial. Prompt Engineering. Mentori: Dilnoza Rahimova"; o'ngda "Boshlangan" — 18.12.2026, "Yakuniy muddat" — 31.12.2026.
- **Tablar:** Bosqichlar | Videolar | Test natijasi | Amaliy topshiriq | Demo dars | Yakuniy qaror (faol: Bosqichlar).
- Karta "12 bosqichdan 5 tasi tasdiqlangan" — bosqichlar ro'yxati (ikonka, "N. Nom", izoh, badge, chevron):
  - 1. Shaxsiy ma'lumotlar … 5. Majburiy videodarslar — izoh "Tasdiqlangan" — **Tasdiqlangan** (yashil, ✓ ikonka)
  - 6. Bilim testi — "Hozirgi bosqich" — **Ochiq** (ko'k matn; qator och-ko'k fon bilan ajratilgan, soat ikonka)
  - 7. Dars kuzatuvi … 12. Yakuniy tasdiq — "Oldingi bosqichdan keyin ochiladi" — **Yopiq** (kulrang, qulf ikonka)
- **"Jarayon"** kartasi: "Bajarildi" 42% (progress bar); "Rejadan" — Kechikish yo'q; "Oxirgi faollik" — Bugun, 09:40.
- **"Mentor"** kartasi: DR Dilnoza Rahimova, Katta o'qituvchi; tugma "Mentorni almashtirish" (outline).

#### r3_04.png — 4. Videolar
- Breadcrumb "Ustozlar / Onbording. 21.12.2026"; faol tab: **Videolar**.
- Karta "Majburiy videodarslar, 5 tadan 5 tasi"; o'ngda badge "Bosqich tasdiqlangan" (yashil).
- Jadval ustunlari: **Video | Davomiyligi | Ko'rilgan | Nazorat savoli | Sana**:
  - Dars boshlanishini qanday tuzamiz | 9 daqiqa | 100% (yashil bar) | To'g'ri (yashil) | 20.12.2026
  - Savol berish usullari | 11 daqiqa | 100% | To'g'ri | 20.12.2026
  - Amaliy darsni qanday tuzamiz | 12 daqiqa | 96% | To'g'ri | 21.12.2026
  - Guruhda ishlash | 8 daqiqa | 100% | **2-urinishda** (sariq) | 21.12.2026
  - Darsni yakunlash va hisobot | 10 daqiqa | 94% | To'g'ri | 21.12.2026
- Ko'k info alert: "Video ko'rish bilimni tasdiqlamaydi" / "Bilim keyingi bosqichdagi test va amaliy topshiriq bilan tekshiriladi."

#### r3_05.png — 5. Test natijasi
- Breadcrumb "Ustozlar / Onbording. 23.12.2026"; faol tab: **Test natijasi**.
- Karta "Bilim testi, 2-urinish", badge **O'tdi** (yashil); doiraviy progress "85%"; qiymatlar:
  - To'g'ri javob — 20 tadan 17 ta
  - O'tish bali — 80%
  - Sarflangan vaqt — 24 daqiqa
  - Sana — 23.12.2026, 17:20
- **"Urinishlar"** jadvali: ustunlar **Urinish | Sana | Ball | Natija**:
  - 1-urinish | 22.12.2026 | 70% | O'tmadi (sariq/to'q sariq)
  - 2-urinish | 23.12.2026 | 85% | O'tdi (yashil)
- **"Mavzular bo'yicha"** (progress barlar, to'g'ri/jami): Metodika 6/6 (yashil); Odob-axloq qoidalari 5/5 (yashil); Kurs mazmuni 4/6 (to'q sariq); Dars vaqtini rejalash 2/3 (to'q sariq).

#### r3_06.png — 6. Amaliy topshiriqni tekshirish
- **Top bar farqi:** foydalanuvchi "NS" — "Nilufar Saidova", "Metodist" (metodist roli ko'rinishi).
- Breadcrumb "Ustozlar / Onbording. 26.12.2026"; faol tab: **Amaliy topshiriq**.
- **Chap karta** "Topshiriq: 2 soatlik dars rejasi, 1-versiya"; tavsif "«Prompt tuzilmasi» mavzusiga to'liq dars rejasi, amaliy topshiriq va baholash mezoni."
  - Hujjat preview bloki "Dars-rejasi.docx": Kirish: 10 daqiqa; Yangi mavzu: 35 daqiqa; **Amaliy mashg'ulot: 30 daqiqa** (qizil — muammoli qator); Xulosa va uy vazifasi: 20 daqiqa.
  - Biriktirilgan fayllar (ikonka, nom, hajm, chevron): "Dars-rejasi.docx" — 340 KB; "Amaliy-topshiriq.pdf" — 5,8 MB.
  - Sariq ogohlantirish: "Amaliy qism qisqa" / "Dasturda kamida 50 daqiqa talab qilinadi."
- **O'ng karta "Baholash mezonlari"** — har bir mezon uchun 1–5 segmentli tanlov (tanlangani ko'k):
  - Dars tuzilishi — "Vazni 40%" — tanlangan **2**
  - Amaliy topshiriq — "Vazni 35%" — tanlangan **3**
  - Baholash mezoni — "Vazni 25%" — tanlangan **4**
  - "Umumiy ball" — **57 / 100**
  - Formula: Σ (baho / 5 × vazn) → 2/5×40 + 3/5×35 + 4/5×25 = 16 + 21 + 20 = 57.
  - Tugmalar: "Rad etish" (qizil outline), "Qayta ishlashga yuborish" (outline), "Tasdiqlash" (primary).

#### r3_07.png — 7. Qayta ishlashga yuborish
- 6-ekran xiralashgan; markaziy **modal** "Qayta ishlashga yuborish" / "Bekzod Aliyev, 9. Amaliy topshiriq"; yopish "×".
- Maydonlar:
  - Nimani tuzatish kerak — "Amaliy mashg'ulotga kamida 50 daqiqa ajrating" (matn); yordamchi "Majburiy, kamida 20 belgi"
  - Yangi muddat — "27.12.2026, 18:00" (sana-vaqt)
- Ko'k info alert: "Nomzodga xabar boradi" / "Oldingi versiya va izoh tarixda saqlanadi."
- Footer: "Bekor qilish" (outline), "Yuborish" (primary).

#### r3_08.png — 8. 2-versiya, tasdiqlashga tayyor
- Metodist ko'rinishi; breadcrumb "Ustozlar / Onbording. 27.12.2026"; toast (o'ng yuqori, to'q): ✓ "Topshiriq tasdiqlandi".
- Chap karta "Topshiriq: 2 soatlik dars rejasi, 2-versiya"; preview'da **Amaliy mashg'ulot: 55 daqiqa** (yashil); fayllar avvalgidek.
- Yashil alert: "Izoh bajarilgan" / "Amaliy qism 55 daqiqaga uzaytirildi."
- Baholash: Dars tuzilishi **4**, Amaliy topshiriq **4**, Baholash mezoni **5** → "Umumiy ball" **85 / 100**. Tugmalar o'sha uchtasi.
- Topshiriq versiyalanadi (1-versiya, 2-versiya ...).

#### r3_09.png — 9. Demo darsni baholash
- Metodist ko'rinishi (NS Nilufar Saidova); breadcrumb "Ustozlar / Onbording. 29.12.2026"; faol tab: **Demo dars**.
- Chap karta "Demo darsni baholash", badge **Tekshiruvda** (teal). Mezonlar (1–5 segmentli tanlov, vazn bilan):
  - Mavzuni tushuntirish — Vazni 25% — **5**
  - Dars tuzilishi — Vazni 20% — **4**
  - Guruh bilan ishlash — Vazni 20% — **3**
  - Amaliy mashg'ulot — Vazni 20% — **4**
  - Vaqtni boshqarish — Vazni 15% — **3**
  - Hisob: 25 + 16 + 12 + 16 + 9 = 78.
- **"Natija"** kartasi: doiraviy ko'rsatkich **78**; "O'tish bali" — 70; "Guruh" — "PE-11, mehmon dars"; "Davomiyligi" — 40 daqiqa.
- **"Metodist xulosasi"** kartasi: matn "Mavzuni aniq tushuntiradi. Guruh bilan ishlashda birinchi oy mentor kuzatuvi kerak."; "Tavsiya" — Tasdiqlash; tugmalar "Qayta demo belgilash" (outline), "Xulosani yuborish" (primary).

#### r3_10.png — 10. Yakuniy qaror
- **Top bar farqi:** foydalanuvchi "SY" — "Shahnoza Yusupova", "Akademik rahbar".
- Breadcrumb "Ustozlar / Onbording. 31.12.2026"; faol tab: **Yakuniy qaror**.
- **"Dalillar"** kartasi (ikonka, sarlavha, izoh, badge, chevron):
  - 11 bosqich tasdiqlangan — "12 tadan 11 tasi" — **Tayyor** (yashil)
  - Bilim testi — "85%, 2-urinish" — **O'tdi** (yashil)
  - Amaliy topshiriq — "85 ball, 2-versiya" — **O'tdi**
  - Demo dars — "78 ball, chegara 70" — **O'tdi**
  - Metodist xulosasi — "Nilufar Saidova tasdiqlashni tavsiya qiladi" — **Tavsiya** (ko'k)
- **"Qaror"** kartasi (forma):
  - Birinchi lavozim — "Kichik mentor, yordamchi" (tanlov)
  - Biriktiriladigan mentor — "Dilnoza Rahimova" (tanlov)
  - Qaror izohi — "Birinchi oy mentor kuzatuvida ishlaydi" (matn); yordamchi "Majburiy"
  - Tugmalar (vertikal): "Tasdiqlash" (primary), "Bosqichga qaytarish" (outline), "Rad etish" (qizil outline)
  - Izoh: "Mustaqil dars berish huquqi alohida beriladi."

#### r3_11.png — 11. Tasdiqlash oynasi
- 10-ekran xiralashgan; markazda tasdiq dialogi: sarlavha "Bekzod Aliyevni tasdiqlaysizmi?"; matn "Holati Faol, darajasi Kichik mentor bo'ladi. Qaror audit jurnaliga yoziladi."; tugmalar "Ortga" (outline), "Tasdiqlash" (primary).

#### r3_12.png — 12. Tasdiqlandi
- Akademik rahbar ko'rinishi; toast ✓ "Qaror saqlandi".
- Profil kartasidagi badge'lar o'zgargan: **Faol** (yashil) + **Kichik mentor** (ko'k).
- Yashil alert: "Onbording yakunlandi" / "Bekzod Aliyev endi Kichik mentor. Mentori Dilnoza Rahimova."; o'ngda havola "Profilni ochish →".
- **"Qaror tarixi"** ro'yxati (ikonka, sarlavha, izoh, badge, chevron):
  - Tasdiqlandi — "Shahnoza Yusupova, 31.12.2026, 15:40" — **Tasdiqlangan** (yashil)
  - Mentorga biriktirildi — "Dilnoza Rahimova, PE-11 guruhida yordamchi" — **Yangi** (ko'k)

#### r3_13.png — 13. Rad etish
- 10-ekran xiralashgan; markaziy modal "Nomzodni rad etish" / "Bekzod Aliyev"; yopish "×".
- Maydonlar:
  - Sabab — "Demo darsda chegara ballga yetmadi" (matn); yordamchi "Majburiy, nomzodga ko'rinadi"
  - Checkbox (belgilangan): "Nomzod 60 kundan keyin qayta topshirishi mumkin"
- Sariq ogohlantirish: "Bu qaror kirish huquqini yopadi" / "Ma'lumotlar arxivda saqlanadi. E'tiroz muddati 5 ish kuni."
- Footer: "Bekor qilish" (outline), "Rad etish" (qizil outline — destruktiv).

#### r3_14.png — bo'sh
- Fayl bo'sh (faqat fon) — tavsif yo'q.

---

## Ilova — ma'lumot modeli uchun asosiy obyektlar (ekranlardan kelib chiqqan)

- **Foydalanuvchi / rol:** O'quv ishlari menejeri, Akademik rahbar, Metodist, Mentor, Ustoz (ustoz admin panelni ko'rmaydi). Foydalanuvchi ≥1 filialga biriktiriladi; top bar'da filial tanlagich ("Barcha filiallar").
- **Filial:** nom ("1-filial").
- **Ustoz:** ism, familiya, telefon (+998 + 9 raqam, unikal; profilda maskalanadi), filial, yo'nalish(lar), mentor, daraja (+ darajaga o'tgan sana), holat (Moslashuvda / Faol / Vaqtincha faol emas / Arxivda), haftalik chegara (soat, standart 40; o'zgartirish akademik rahbar tasdig'i bilan), kompetensiyalar (Fan bilimi, Metodika, Muloqot, Vaqtni boshqarish — x/5).
- **Daraja:** Nomzod → Kichik mentor → Mentor → O'qituvchi → Katta o'qituvchi → Master o'qituvchi; guruh limiti, talablar ro'yxati; daraja tarixi (sana, yozma asos, tasdiqlagan rahbar). Daraja faqat ariza + rahbar qarori bilan o'zgaradi.
- **Daraja arizasi:** ustoz, maqsad daraja, dalillar (7 ta), tavsiyalar soni, holat (Ko'rilmoqda ...).
- **Guruh:** kod (SIP-24, PE-11, AIF-07, AV-03), kurs, jadval (kunlar + vaqt), xona/Onlayn, dars progressi (9/24), xavf (Past / O'rta / Yuqori), davomat.
- **Dars:** guruh, tartib raqami (14-dars), mavzu, sana-vaqt oralig'i, xona, ustoz, o'quvchilar soni, holat (Rejalashtirilgan, Tayyorlanmoqda, Dars ketmoqda, Hisobot kutilmoqda, Tugadi + O'rinbosar kerak, Bekor qilingan), yo'qlik sababi, o'rinbosar takliflari. Hisobot muddati — dars kuni 23:00.
- **Yuklama:** haftalik soatlar toifalar bo'yicha (Dars berish, Tayyorgarlik, Hisobot va tekshirish, Uchrashuv va trening), haftalik tarix; >100% — "ortiqcha/Chegara", chegaradan oshganga o'rinbosar taklifi yuborilmaydi.
- **KPI (oylik):** komponentlar vazn bilan (Dars sifati 35%, O'quvchi natijasi 25%, Hisobot va intizom 20%, Vazifalar 10%, Rivojlanish 10%), ball, hissa = ball × vazn; e'tirozlar; "Kam ma'lumot" holati; KPI vaznlari oylik sozlanadi.
- **Dars baholash (kuzatuv):** sana, guruh+dars, baholovchi (metodist), ball, holat (Yangi natija / Yakunlangan), e'tiroz.
- **Rivojlanish rejasi (chorak):** maqsadlar (maqsad, dalil, muddat, holat: Boshlanmagan / Bajarilmoqda / Tasdiqlangan), mentor izohi, keyingi suhbat sanasi.
- **Vazifa:** nomi, tayinlangan ustozlar, muddat, holat (muddati o'tgan / kutilayotgan / tasdiqlangan).
- **Onbording dasturi:** versiya (qoralama / chiqarilgan), davomiylik (14 kun), uzaytirish (7 kungacha, 1 marta), test o'tish bali (80%), urinishlar (3, oralig'i 24 soat), 12 bosqich (tartib, nom, kun, turi: Majburiy / Istisnosiz, qo'shimcha parametr — video soni, o'tish bali, tekshiruvchi). Boshlagan nomzod o'z versiyasida qoladi.
- **Nomzod onbordingi:** nomzod, dastur versiyasi, boshlangan sana, yakuniy muddat, mentor, joriy bosqich, foiz, oxirgi faollik, holat (Jarayonda / Tekshiruvda / Muddati o'tgan). Bosqich holati: Yopiq, Ochiq, Tekshiruvda, Qayta ishlash, Tasdiqlangan, Rad etilgan.
- **Video ko'rish:** video, davomiylik, ko'rilgan %, nazorat savoli natijasi (To'g'ri / N-urinishda), sana.
- **Test urinishi:** urinish raqami, sana, ball %, to'g'ri javoblar (17/20), sarflangan vaqt, natija (O'tdi / O'tmadi), mavzular bo'yicha natija.
- **Amaliy topshiriq:** versiyalar (1, 2 ...), fayllar (nom, hajm), baholash mezonlari (1–5, vazn), umumiy ball (/100), qayta ishlash izohi (≥20 belgi, majburiy) + yangi muddat.
- **Demo dars:** guruh, davomiylik, 5 mezon (vazn bilan), ball, o'tish bali (70), metodist xulosasi + tavsiya.
- **Yakuniy qaror:** turi (Tasdiqlash / Bosqichga qaytarish / Rad etish), birinchi lavozim, biriktiriladigan mentor, izoh (majburiy); rad etishda sabab (nomzodga ko'rinadi), 60 kundan keyin qayta topshirish bayrog'i, e'tiroz muddati 5 ish kuni. Tasdiqlanganda holat Faol, daraja Kichik mentor.
- **Bildirishnoma:** turi, sarlavha, matn, vaqt, o'qilgan/o'qilmagan.
- **Akademik ogohlantirish:** sarlavha, tafsilot, daraja (Yuqori / O'rta).
- **Audit jurnali / faoliyat tarixi:** vaqt, muallif, harakat, obyekt, tafsilot — har bir o'zgarish yoziladi.
