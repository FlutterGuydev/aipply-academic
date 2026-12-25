import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/curricula/course_page.dart';
import '../../features/curricula/curricula_page.dart';
import '../../features/groups/group_page.dart';
import '../../features/groups/groups_page.dart';
import '../../features/lessons/lessons_page.dart';
import '../../features/schedule/schedule_page.dart';
import '../admin_modules.dart';

/// Modul sahifasi. [m] shu guruhga tegishli bo'lmasa — null.
Widget? academicPage(AdminModule m) => switch (m) {
  AdminModule.groups => const GroupsPage(),
  AdminModule.curricula => const CurriculaPage(),
  AdminModule.lessons => const LessonsPage(),
  AdminModule.schedule => const SchedulePage(),
  _ => null,
};

/// Modulning ichki sahifalari: `/groups/:id`, `/curricula/:id`.
List<RouteBase> academicSubRoutes(AdminModule m) => switch (m) {
  AdminModule.groups => [
    GoRoute(
      path: ':id',
      pageBuilder: (context, state) => NoTransitionPage(
        child: GroupPage(groupId: state.pathParameters['id']!),
      ),
    ),
  ],
  AdminModule.curricula => [
    GoRoute(
      path: ':id',
      pageBuilder: (context, state) => NoTransitionPage(
        child: CoursePage(courseId: state.pathParameters['id']!),
      ),
    ),
  ],
  _ => const [],
};
