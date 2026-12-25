import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Admin panel modullari (Figma: 01 — Product Overview).
/// Yangi modul qo'shish — shu ro'yxatga bitta yozuv va bitta sahifa (OCP).
enum AdminModule {
  dashboard(
    '/',
    LucideIcons.layoutGrid,
    'Boshqaruv paneli',
    null,
    'Kun holati va shoshilinch ishlar',
  ),
  teachers(
    '/teachers',
    LucideIcons.users,
    'Ustozlar',
    'Jamoa',
    'Profil, onbording, tarix, yuklama',
  ),
  groups(
    '/groups',
    LucideIcons.boxes,
    'Guruhlar',
    'Jamoa',
    'Ustoz, jadval, dastur va xavf',
  ),
  curricula(
    '/curricula',
    LucideIcons.bookOpen,
    "O'quv dasturlari",
    "O'quv jarayoni",
    'Kurs, modul, dars, versiya',
  ),
  lessons(
    '/lessons',
    LucideIcons.presentation,
    'Darslar',
    "O'quv jarayoni",
    'Tayyorgarlik, davomat, hisobot',
  ),
  schedule(
    '/schedule',
    LucideIcons.calendarDays,
    'Dars jadvali',
    "O'quv jarayoni",
    "Hafta, oy, to'qnashuv, o'rinbosar",
  ),
  checkins(
    '/checkins',
    LucideIcons.doorOpen,
    'Kirish-chiqish',
    "O'quv jarayoni",
    'Darsga kelish, kechikish, intizom',
  ),
  tasks(
    '/tasks',
    LucideIcons.listChecks,
    'Vazifalar',
    "O'quv jarayoni",
    'Berish, topshirish, tekshirish',
  ),
  quality(
    '/quality',
    LucideIcons.circleCheck,
    'Sifat nazorati',
    "Sifat va o'sish",
    "Kuzatuv, mezonlar, e'tiroz",
  ),
  kpi('/kpi', LucideIcons.gauge, 'KPI', "Sifat va o'sish", 'Ball, izoh, tarix'),
  growth(
    '/growth',
    LucideIcons.trendingUp,
    'Rivojlanish',
    "Sifat va o'sish",
    'Reja va dalillar',
  ),
  promotion(
    '/promotion',
    LucideIcons.award,
    'Daraja oshirish',
    "Sifat va o'sish",
    'Ariza, baholovchilar, qaror',
  ),
  discipline(
    '/discipline',
    LucideIcons.scale,
    'Intizom',
    "Sifat va o'sish",
    "Holat, tushuntirish, e'tiroz",
  ),
  stages(
    '/stages',
    LucideIcons.route,
    'Etap dasturlari',
    'Etaplar',
    'Kandidatdan diktatorgacha kunlik reja',
  ),
  exams(
    '/exams',
    LucideIcons.fileCheck,
    'Imtihon va loyiha',
    'Etaplar',
    'Har 2 oyda imtihon, 3 urinish, Project',
  ),
  content(
    '/content',
    LucideIcons.clapperboard,
    'Material va videolar',
    'Etaplar',
    'Mavzu taqsimoti, master tekshiruvi',
  ),
  trainings(
    '/trainings',
    LucideIcons.graduationCap,
    'Trening va kurslar',
    'Etaplar',
    'Haftalik treninglar, kurs takliflari',
  ),
  rating(
    '/rating',
    LucideIcons.trophy,
    'Reyting va tangalar',
    'Madaniyat',
    "O'quvchi bahosi, coin, oy ustozi",
  ),
  culture(
    '/culture',
    LucideIcons.heartHandshake,
    'Jamoa va qadriyatlar',
    'Madaniyat',
    'Qadriyatlar, odob-axloq, networking',
  ),
  meetings(
    '/meetings',
    LucideIcons.handshake,
    'Uchrashuvlar',
    'Aloqa',
    'Kun tartibi va natija',
  ),
  announcements(
    '/announcements',
    LucideIcons.megaphone,
    "E'lonlar",
    'Aloqa',
    "Kimga, qachon, kim o'qidi",
  ),
  reports(
    '/reports',
    LucideIcons.chartColumn,
    'Hisobotlar',
    'Nazorat',
    "Ko'rsatkichlar va eksport",
  ),
  audit(
    '/audit',
    LucideIcons.history,
    'Audit jurnali',
    'Nazorat',
    'Kim, nima, qachon',
  ),
  settings(
    '/settings',
    LucideIcons.settings,
    'Sozlamalar',
    'Nazorat',
    'Rollar, chegaralar, qoidalar',
  );

  const AdminModule(
    this.path,
    this.icon,
    this.label,
    this.section,
    this.description,
  );

  final String path;
  final IconData icon;
  final String label;
  final String? section;
  final String description;

  static AdminModule fromLocation(String location) => values.lastWhere(
    (m) => m.path == '/' ? location == '/' : location.startsWith(m.path),
    orElse: () => dashboard,
  );

  /// Sidebar bo'limlari, Figma'dagi tartibda.
  static List<AmsNavSection> sections(Map<AdminModule, int> badges) {
    final result = <AmsNavSection>[];
    for (final m in values) {
      final item = AmsNavItem(
        id: m.name,
        icon: m.icon,
        label: m.label,
        badge: badges[m] ?? 0,
      );
      if (result.isNotEmpty && result.last.title == m.section) {
        result.last.items.add(item);
      } else {
        result.add(AmsNavSection(title: m.section, items: [item]));
      }
    }
    return result;
  }
}
