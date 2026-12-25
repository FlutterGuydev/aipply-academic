import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/stages/stage_person_page.dart';
import '../../features/stages/stages_page.dart';
import '../admin_modules.dart';

/// Etap dasturlari: kunlik/haftalik reja, kandidat 14 kun, assistent,
/// o'qituvchi, master, diktator.
/// Modul sahifasi. [m] shu guruhga tegishli bo'lmasa — null.
Widget? careerPage(AdminModule m) => switch (m) {
  AdminModule.stages => const StagesPage(),
  _ => null,
};

/// Modulning ichki sahifalari (masalan, `:id`), [m] yo'li ostida.
List<RouteBase> careerSubRoutes(AdminModule m) => [
  if (m == AdminModule.stages)
    GoRoute(
      path: ':id',
      pageBuilder: (context, state) => NoTransitionPage(
        child: StagePersonPage(teacherId: state.pathParameters['id']!),
      ),
    ),
];
