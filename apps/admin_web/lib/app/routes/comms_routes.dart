import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/announcements/announcements_page.dart';
import '../../features/audit/audit_page.dart';
import '../../features/meetings/meetings_page.dart';
import '../../features/reports/reports_page.dart';
import '../../features/settings/settings_page.dart';
import '../admin_modules.dart';

/// Modul sahifasi. [m] shu guruhga tegishli bo'lmasa — null.
Widget? commsPage(AdminModule m) => switch (m) {
  AdminModule.meetings => const MeetingsPage(),
  AdminModule.announcements => const AnnouncementsPage(),
  AdminModule.reports => const ReportsPage(),
  AdminModule.audit => const AuditPage(),
  AdminModule.settings => const SettingsPage(),
  _ => null,
};

/// Modulning ichki sahifalari (masalan, `:id`), [m] yo'li ostida.
List<RouteBase> commsSubRoutes(AdminModule m) => [
  if (m == AdminModule.reports)
    GoRoute(
      path: ':kind',
      redirect: (context, state) =>
          ReportPage.parse(state.pathParameters['kind']) == null
          ? AdminModule.reports.path
          : null,
      pageBuilder: (context, state) => NoTransitionPage(
        child: ReportPage(
          kind: ReportPage.parse(state.pathParameters['kind'])!,
        ),
      ),
    ),
];
