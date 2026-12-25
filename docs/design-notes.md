# Aipply Academy AMS — dizayn tahlili

Manba: Figma "Aipply Academy AMS", sahifa `00–04 · Overview and Design System`
(PNG eksport orqali o'qilgan, 23.12.2026). `05 · Admin Web` va `06 · Teacher Mobile`
sahifalari hali ko'rib chiqilmagan.

## 1. Mahsulot

**Akademik boshqaruv tizimi** — ikkita mahsulot, bitta ma'lumotlar bazasi, bitta holatlar
lug'ati, bitta dizayn tizimi.

| Mahsulot | Kimlar uchun | O'lcham |
|---|---|---|
| Admin veb-panel | Menejer, akademik rahbar, metodist, administrator | 1440 × 1024 |
| Ustoz ilovasi (mobil) | Ustoz, mentor, nomzod (iOS + Android) | 393 × 852 |

Umumiy qoidalar (server tomonda):
- Holat nomlari ikkala mahsulotda bir xil.
- Yuklama, to'qnashuv va muddatni tizim tekshiradi.
- KPI hisoblanadi, lekin jazo yoki daraja **bermaydi** — yakuniy qaror doim odamda.
- Admin har bir qarori audit jurnaliga yoziladi.

Login: telefon raqami (+998 …), "Akademiya bergan raqam". Ustozni admin yaratadi
(Jarayon 01) — ochiq ro'yxatdan o'tish ko'rinmadi, 05/06 sahifalarda tekshirish kerak.

## 2. Admin panel modullari (sidebar guruhlari)

- **Boshqaruv paneli** — kun holati va shoshilinch ishlar
- **Jamoa:** Ustozlar (profil, onbording, tarix, yuklama) · Guruhlar (ustoz, jadval, dastur, xavf)
- **O'quv jarayoni:** O'quv dasturlari (kurs, modul, dars, versiya) · Darslar (tayyorgarlik,
  davomat, hisobot) · Dars jadvali (hafta, oy, to'qnashuv, o'rinbosar) · Vazifalar
- **Sifat va o'sish:** Sifat nazorati (kuzatuv, mezonlar, e'tiroz) · KPI (ball, izoh, tarix) ·
  Rivojlanish (reja, dalillar) · Daraja oshirish (ariza, baholovchilar, qaror) · Intizom
- **Aloqa:** Uchrashuvlar · E'lonlar (kimga, qachon, kim o'qidi)
- **Nazorat:** Hisobotlar (ko'rsatkichlar, eksport) · Audit jurnali · Sozlamalar (rollar, chegaralar, qoidalar)

Top bar: global qidiruv, "Demo ma'lumot" belgisi, filial tanlash (Barcha filiallar / 1-filial /
2-filial / Onlayn), bildirishnomalar, foydalanuvchi (ism + lavozim).

## 3. Ustoz ilovasi

Bottom bar: **Bosh sahifa · Vazifalar · Jadval · Rivojlanish · Profil**. Alohida: Bildirishnomalar.
Vazifasi: bugungi ishni ko'rsatish, darsni o'tkazish va hisobot yuborish, vazifa topshirish,
izohga javob, rivojlanish yo'li va arizani kuzatish.

## 4. Ustoz darajalari

Daraja = tajriba. Admin lavozimlari alohida, darajaga bog'liq emas.

1. Nomzod — onbording
2. Kichik mentor — 3 guruhda yordamchi
3. Mentor — 4 tagacha guruh
4. O'qituvchi — 6 tagacha guruh
5. Katta o'qituvchi — 6 guruh, mentorlik
6. Master o'qituvchi — 6 guruh va loyiha

## 5. Biznes jarayonlar (9 ta)

Har qadamda bajaruvchi: **Admin**, **Ustoz** yoki **Tizim**.

1. **Yangi ustoz onbordingi** (Akademik rahbar; nomzod suhbatdan o'tgan). Admin nomzodni yaratadi →
   onbording dasturi → tizim 1-bosqichni ochadi → ustoz: tanishuv, video/metodika, bilim testi,
   amaliy topshiriq → admin tekshiradi → ustoz dars kuzatuvi hisoboti, demo dars → admin baholaydi,
   yakuniy tasdiq. Test < 80% → qayta urinish; zaif topshiriq → izoh bilan qayta. Natija: Kichik mentor.
2. **Akademik vazifa berish** (Menejer; ustoz faol). Admin yaratadi, ustoz+muddat → tizim yuklamani
   tekshiradi, xabar → ustoz ochadi, bajaradi, fayl yuklaydi, topshiradi → admin tasdiqlaydi/qaytaradi →
   tizim tarix va KPI dalillariga yozadi. Muddat o'tsa: ustozga, 24 soatdan keyin menejerga xabar.
   Ikki marta bosish bitta topshiriq yaratadi (idempotentlik). Yakun: Tasdiqlangan.
3. **Darsga tayyorgarlik va hisobot** (Ustoz; dars jadvalda). Tizim eslatadi → tayyorgarlik bandlari →
   material → darsni boshlash → davomat → o'tilgan mavzu → uy vazifasi → hisobot → admin ko'radi →
   tizim dastur va davomatni yangilaydi. **Internet yo'q: hisobot telefonda saqlanadi.**
   Xato bo'lsa: tuzatish so'rovi. Yakun: Tugadi, dastur oldinga siljiydi.
4. **Dars sifatini baholash** (Metodist). Kuzatuv rejasi → mezonlar bo'yicha ball → dalil/izoh →
   tizim vaznli ball → e'lon → ustoz ko'radi, qabul yoki e'tiroz → e'tirozni boshqa baholovchi ko'radi →
   tuzatish rejasi. Izohsiz past ball saqlanmaydi. E'tiroz muddati 5 ish kuni.
5. **Daraja oshirish** (Akademik rahbar). Tizim talablar bajarilganini bildiradi → ustoz ariza →
   tizim dalillarni yig'adi → 2 baholovchi → ochiq dars va suhbat → tavsiya → tasdiq/to'xtatib turish/rad →
   ustoz qaror va sababni ko'radi. Rad: yozma sabab, yetishmagan talablar, 5 ish kuni e'tiroz.
   Yangi daraja aniq sanadan kuchga kiradi; tizim o'zi daraja bermaydi.
6. **O'rinbosar ustoz** (Menejer). Ustoz kela olmasligini bildiradi → tizim ta'sirlangan darslarni
   topadi → admin mos o'rinbosarlarni ko'radi, taklif yuboradi → o'rinbosar qabul qiladi → tizim jadvalni
   yangilaydi → o'rinbosar dars o'tadi, hisobot. Rad: keyingi nomzod; hech kim yo'q: ko'chirish/bekor.
   Soatlar o'rinbosarga yoziladi.
7. **Intizom** (Akademik rahbar). Admin holatni faktlar bilan yozadi → ustozga maxfiy xabar →
   ustoz tushuntirish → admin dalillar, qaror (yopish/suhbat/ogohlantirish) → ustoz ko'radi, e'tiroz →
   boshqa rahbar ko'radi. Tushuntirish muddati o'tmaguncha qaror tugmasi yopiq.
8. **O'quv dasturini tasdiqlash** (Metodist). Kurs qoralamasi → modul va darslar → material va mezon →
   tekshirishga → boshqa metodist ko'radi → tasdiq/qaytarish → tizim versiya chiqaradi → ustoz ko'radi.
   Materialsiz dars yuborilmaydi; muallif o'z dasturini tasdiqlay olmaydi. Yangi versiya yangi
   guruhlarga, eskilari o'z versiyasida qoladi.
9. **KPI hisoblash** (Menejer; oy yakunlangan). Tizim dalillarni yig'adi, yetarliligini tekshiradi,
   vaznli ball → admin tekshiradi, sabab bilan tuzatadi, oyni yopadi → ustoz ball va izohni ko'radi,
   savol/e'tiroz. Dalil kam: «Kam ma'lumot», ball ko'rsatilmaydi.

## 6. Holatlar lug'ati

- **Dars (7):** Rejalashtirilgan · Tayyorlanmoqda · Dars ketmoqda · Hisobot kutilmoqda · Tugadi ·
  O'rinbosar kerak · Bekor qilingan
- **Vazifa (6):** Yangi · Bajarilmoqda · Tekshiruvda · Qayta ishlash · Tasdiqlangan · Muddati o'tgan
  (+ muhimlik: Yuqori …)
- **Daraja kartasi:** Tugallangan · Hozirgi daraja · Keyingi daraja · Qulflangan
- **Ustoz:** Faol (boshqalari 05/06 da)
- **Badge tonlari (7):** neutral, brand, info, success, warning, danger, accent

## 7. Design tokens

Shrift: **Inter**. Ikonlar: **Lucide**, 24×24, stroke 1.75. Sana: DD.MM.YYYY, hafta dushanbadan.
Light va Dark — bir xil nomli parallel kolleksiyalar.

| Token | Light | Dark |
|---|---|---|
| bg/canvas | #F4F6FB | #0A1124 |
| bg/surface | #FFFFFF | #121C36 |
| bg/subtle | #EBF0F8 | #1C2847 |
| bg/nav | #0B1B3F | #070D1D |
| bg/nav-selected | #24407F | #1D3169 |
| border/default | #D8E0EC | #2D3B61 |
| border/strong | #75839E | #7B8BB0 |
| text/primary | #0B1B3F | #EEF2FB |
| text/secondary | #4A5875 | #AAB7D4 |
| text/on-brand | #FFFFFF | #0A1124 |
| text/on-nav | #C3CEE6 | #AAB7D4 |
| text/on-nav-strong | #FFFFFF | #FFFFFF |
| brand/primary | #1F4FE0 | #86A8FF |
| brand/hover | #1A43C2 | #A3BDFF |
| brand/pressed | #16389F | #B4C9FF |
| brand/subtle | #E6EDFF | #1D3169 |
| brand/text | #1B43BD | #B4C9FF |
| accent/default | #0E7490 | #5CC8DF |
| accent/subtle | #DDF2F7 | #123C4A |
| success/text | #0F7A4D | #5FD39C |
| success/subtle | #DFF4E9 | #123D2C |
| warning/text | #8F5200 | #F2BC5C |
| warning/subtle | #FFF0D2 | #44300C |
| danger/text | #B42318 | #FF9B8F |
| danger/subtle | #FDE8E5 | #4B1D1A |
| info/text | #1D5FA8 | #8CC0F7 |
| info/subtle | #E1EEFC | #17355A |
| chart/primary | #1F4FE0 | #86A8FF |
| chart/accent | #0E9CB8 | #5CC8DF |
| chart/success | #14955E | #5FD39C |
| chart/warning | #D98200 | #F2BC5C |
| chart/danger | #D0382B | #FF9B8F |

Tipografiya uslublari: Display, H1, H2, H3, Body, Body Small, Body Small Medium, Label,
Button Large, Caption, Caption Strong, Tab Label, Metric. (Aniq o'lchamlar — Figma'dan olinadi.)

Space: 2, 4, 6, 8, 12, 16, 20, 24, 32, 40, 48, 64.
Radius: chip, control, card, hero, sheet, full. Elevation: 1, 2, 3. (Aniq qiymatlar — Figma'dan.)

## 8. Komponentlar

- Button: veb 44 px, **mobil 48 px**; 4 variant (primary, secondary, ghost, danger) × 6 holat
  (default, hover, pressed, focus, disabled, loading)
- Badge (7 ton), Avatar (24/32/40/64, initsiallar), Progress bar (4 ton)
- Input/Field (7 holat: empty, filled, focus, hover, disabled, success, error + yordamchi matn)
- Select, Dropdown menu, Search (ustoz, guruh yoki dars qidirish)
- Checkbox, Radio, Switch; File uploader (4 holat; PDF, DOCX, PPTX, 50 MB gacha); Date picker
- Sidebar + Top bar (veb), Bottom bar (mobil), Tab
- KPI card, List row, Table cell, Lesson card, Task card, Teacher card, Grade card, Rubric row (1–5, vazn %)
- Column chart va Ring (raqam doim belgi yonida), Calendar event
- Alert (info/success/warning/danger + "Hal qilish"), Toast, Notification row (o'qilgan/o'qilmagan)
- State va Skeleton: bo'sh, yuklanmadi, internet yo'q, bosqich qulflangan, ruxsat yo'q, muvaffaqiyat
- Overlay: modal, drawer, bottom sheet, tasdiqlash dialogi ("Bu amal audit jurnaliga yoziladi")
