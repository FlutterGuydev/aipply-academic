import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/discipline/case_page.dart';
import '../../features/discipline/discipline_page.dart';
import '../../features/growth/growth_page.dart';
import '../../features/growth/plan_page.dart';
import '../../features/promotion/application_page.dart';
import '../../features/promotion/promotion_page.dart';
import '../admin_modules.dart';

/// Rivojlanish, Daraja oshirish, Intizom sahifalari. Boshqa modul — null.
Widget? growthPage(AdminModule m) => switch (m) {
  AdminModule.growth => const GrowthPage(),
  AdminModule.promotion => const PromotionPage(),
  AdminModule.discipline => const DisciplinePage(),
  _ => null,
};

/// Ichki sahifalar: `/growth/:id` (ustoz rejasi), `/promotion/:id` (ariza),
/// `/discipline/:id` (intizom ishi).
List<RouteBase> growthSubRoutes(AdminModule m) => switch (m) {
  AdminModule.growth => [
    GoRoute(
      path: ':id',
      pageBuilder: (context, state) => NoTransitionPage(
        child: PlanPage(teacherId: state.pathParameters['id']!),
      ),
    ),
  ],
  AdminModule.promotion => [
    GoRoute(
      path: ':id',
      pageBuilder: (context, state) => NoTransitionPage(
        child: ApplicationPage(applicationId: state.pathParameters['id']!),
      ),
    ),
  ],
  AdminModule.discipline => [
    GoRoute(
      path: ':id',
      pageBuilder: (context, state) => NoTransitionPage(
        child: CasePage(caseId: state.pathParameters['id']!),
      ),
    ),
  ],
  _ => const [],
};
