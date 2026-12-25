import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/kpi/kpi_page.dart';
import '../../features/quality/quality_page.dart';
import '../../features/tasks/tasks_admin_page.dart';
import '../admin_modules.dart';

/// Vazifalar, Sifat nazorati va KPI sahifalari. [m] shu guruhga tegishli
/// bo'lmasa — null.
Widget? qualityPage(AdminModule m) => switch (m) {
  AdminModule.tasks => const TasksAdminPage(),
  AdminModule.quality => const QualityPage(),
  AdminModule.kpi => const KpiPage(),
  _ => null,
};

/// Ichki sahifalar yo'q: tafsilotlar drawer'da ochiladi.
List<RouteBase> qualitySubRoutes(AdminModule m) => const [];
