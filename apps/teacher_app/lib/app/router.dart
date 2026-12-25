import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/growth/growth_page.dart';
import '../features/home/home_page.dart';
import '../features/lessons/lesson_prep_page.dart';
import '../features/lessons/lesson_report_page.dart';
import '../features/notifications/notifications_page.dart';
import '../features/profile/profile_page.dart';
import '../features/schedule/schedule_page.dart';
import '../features/shell/teacher_shell.dart';
import '../features/tasks/task_detail_page.dart';
import '../features/tasks/tasks_page.dart';
import 'routes/career_routes.dart';
import 'routes/exams_routes.dart';
import 'routes/content_routes.dart';
import 'routes/engagement_routes.dart';

abstract final class Routes {
  static const login = '/login';
  static const home = '/home';
  static const tasks = '/tasks';
  static const schedule = '/schedule';
  static const growth = '/growth';
  static const profile = '/profile';
  static const notifications = '/notifications';

  static String task(String id) => '$tasks/$id';

  /// Darsga tayyorgarlik va hisobot (Jarayon 03) — jadval bo'limi ostida.
  static String lessonPrep(String id) => '$schedule/lesson/$id/prep';
  static String lessonReport(String id) => '$schedule/lesson/$id/report';
}

/// Ilovaning asosiy navigatori: dars sahifalari pastki menyusiz, to'liq
/// ekranda ochiladi va qaysi bo'limdan ochilgan bo'lsa, o'shanga qaytadi.
final _rootNavigator = GlobalKey<NavigatorState>(debugLabel: 'root');

abstract final class _LessonRoutes {
  static List<RouteBase> get all => [
    GoRoute(
      path: 'lesson/:id/prep',
      parentNavigatorKey: _rootNavigator,
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return LessonPrepPage(
          lessonId: id,
          reportPath: Routes.lessonReport(id),
        );
      },
    ),
    GoRoute(
      path: 'lesson/:id/report',
      parentNavigatorKey: _rootNavigator,
      builder: (context, state) =>
          LessonReportPage(lessonId: state.pathParameters['id']!),
    ),
  ];
}

GoRouter buildTeacherRouter(SessionCubit session) => GoRouter(
  navigatorKey: _rootNavigator,
  initialLocation: Routes.home,
  refreshListenable: CubitListenable(session.stream),
  redirect: (context, state) {
    final loggedIn = session.state is SessionAuthenticated;
    final atLogin = state.matchedLocation == Routes.login;
    if (!loggedIn) return atLogin ? null : Routes.login;
    if (atLogin) return Routes.home;
    return null;
  },
  routes: [
    GoRoute(
      path: Routes.login,
      builder: (context, state) => LoginPage(
        productName: 'Ustoz ilovasi',
        tagline:
            'Telefon raqamingizni kiriting — kirish kodi Telegram\'ga keladi.',
        demoHint: GetIt.I<Backend>().isDemoAuth
            ? 'Ustoz: +998 90 123 45 67 · Kandidat: +998 90 111 00 08, '
                  'kod: ${DemoStore.loginCode}'
            : null,
      ),
    ),
    GoRoute(
      path: Routes.notifications,
      builder: (context, state) => const NotificationsPage(),
    ),
    ...careerTeacherRoutes(),
    ...examsTeacherRoutes(),
    ...contentTeacherRoutes(),
    ...engagementTeacherRoutes(),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => TeacherShell(shell: shell),
      branches: [
        _branch(Routes.home, const HomePage()),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.tasks,
              builder: (context, state) => const TasksPage(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (context, state) =>
                      TaskDetailPage(taskId: state.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.schedule,
              builder: (context, state) => const SchedulePage(),
              routes: _LessonRoutes.all,
            ),
          ],
        ),
        _branch(Routes.growth, const GrowthPage()),
        _branch(Routes.profile, const ProfilePage()),
      ],
    ),
  ],
);

StatefulShellBranch _branch(String path, Widget page) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (context, state) => page)],
);
