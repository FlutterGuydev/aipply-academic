import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../features/dashboard/dashboard_page.dart';
import '../features/shell/admin_shell.dart';
import '../features/shell/module_placeholder_page.dart';
import '../features/onboarding/candidate_page.dart';
import '../features/onboarding/candidate_tab.dart';
import '../features/onboarding/onboarding_list_page.dart';
import '../features/onboarding/program_page.dart';
import '../features/teachers/teacher_profile_page.dart';
import '../features/teachers/teachers_list_page.dart';
import 'admin_modules.dart';
import 'routes/academic_routes.dart';
import 'routes/comms_routes.dart';
import 'routes/career_routes.dart';
import 'routes/exams_routes.dart';
import 'routes/content_routes.dart';
import 'routes/engagement_routes.dart';
import 'routes/growth_routes.dart';
import 'routes/quality_routes.dart';

const loginPath = '/login';

GoRouter buildAdminRouter(SessionCubit session) => GoRouter(
  initialLocation: AdminModule.dashboard.path,
  refreshListenable: CubitListenable(session.stream),
  redirect: (context, state) {
    final loggedIn = session.state is SessionAuthenticated;
    final atLogin = state.matchedLocation == loginPath;
    if (!loggedIn) return atLogin ? null : loginPath;
    if (atLogin) return AdminModule.dashboard.path;
    return null;
  },
  routes: [
    GoRoute(
      path: loginPath,
      builder: (context, state) => LoginPage(
        productName: 'Admin veb-panel: menejer, akademik rahbar, metodist.',
        tagline:
            'Telefon raqamingizni kiriting — kirish kodi Telegram\'ga keladi.',
        demoHint: GetIt.I<Backend>().isDemoAuth
            ? 'Menejer: +998 90 765 43 21\n'
                  'Metodist: +998 93 555 00 11\n'
                  'Akademik rahbar: +998 90 999 00 11\n'
                  'Kod: ${DemoStore.loginCode}'
            : null,
      ),
    ),
    ShellRoute(
      builder: (context, state, child) => AdminShell(
        module: AdminModule.fromLocation(state.matchedLocation),
        child: child,
      ),
      routes: [
        for (final m in AdminModule.values)
          GoRoute(
            path: m.path,
            pageBuilder: (context, state) => NoTransitionPage(
              child: switch (m) {
                AdminModule.dashboard => const DashboardPage(),
                AdminModule.teachers => const TeachersListPage(),
                _ =>
                  academicPage(m) ??
                      qualityPage(m) ??
                      growthPage(m) ??
                      commsPage(m) ??
                      careerPage(m) ??
                      examsPage(m) ??
                      contentPage(m) ??
                      engagementPage(m) ??
                      ModulePlaceholderPage(module: m),
              },
            ),
            routes: [
              ...academicSubRoutes(m),
              ...qualitySubRoutes(m),
              ...growthSubRoutes(m),
              ...commsSubRoutes(m),
              ...careerSubRoutes(m),
              ...examsSubRoutes(m),
              ...contentSubRoutes(m),
              ...engagementSubRoutes(m),
              if (m == AdminModule.teachers) ...[
                GoRoute(
                  path: 'onboarding',
                  pageBuilder: (context, state) =>
                      const NoTransitionPage(child: OnboardingListPage()),
                  routes: [
                    GoRoute(
                      path: 'program',
                      pageBuilder: (context, state) =>
                          const NoTransitionPage(child: ProgramPage()),
                    ),
                    GoRoute(
                      path: ':cid',
                      pageBuilder: (context, state) => NoTransitionPage(
                        child: CandidatePage(
                          candidateId: state.pathParameters['cid']!,
                          tab: CandidateTab.parse(
                            state.uri.queryParameters['tab'],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: ':id',
                  pageBuilder: (context, state) => NoTransitionPage(
                    child: TeacherProfilePage(
                      teacherId: state.pathParameters['id']!,
                      tab: ProfileTab.parse(state.uri.queryParameters['tab']),
                    ),
                  ),
                ),
              ],
            ],
          ),
      ],
    ),
  ],
);
