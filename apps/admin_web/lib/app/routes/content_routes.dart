import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/content/content_admin_page.dart';
import '../../features/trainings/trainings_admin_page.dart';
import '../admin_modules.dart';

/// Dars materiallari va video darsliklar (mavzu taqsimoti, master
/// tekshiruvi), treninglar, kurs takliflari.
/// Modul sahifasi. [m] shu guruhga tegishli bo'lmasa — null.
Widget? contentPage(AdminModule m) => switch (m) {
  AdminModule.content => const ContentAdminPage(),
  AdminModule.trainings => const TrainingsAdminPage(),
  _ => null,
};

/// Modulning ichki sahifalari (masalan, `:id`), [m] yo'li ostida.
List<RouteBase> contentSubRoutes(AdminModule m) => const [];
