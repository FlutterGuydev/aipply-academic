import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/checkins/checkins_page.dart';
import '../../features/exams/exams_page.dart';
import '../admin_modules.dart';

/// Imtihon (har 2 oyda, 3 urinish), loyiha (Project), dars intizomi
/// (kirish-chiqish). Modul sahifasi; [m] shu guruhga tegishli bo'lmasa — null.
Widget? examsPage(AdminModule m) => switch (m) {
  AdminModule.exams => const ExamsPage(),
  AdminModule.checkins => const CheckInsPage(),
  _ => null,
};

/// Modulning ichki sahifalari (masalan, `:id`), [m] yo'li ostida.
List<RouteBase> examsSubRoutes(AdminModule m) => const [];
