import 'package:go_router/go_router.dart';

import '../../features/content/content_page.dart';
import '../../features/content/courses_page.dart';
import '../../features/content/trainings_page.dart';

/// Dars materiallari va video darsliklar (mavzu taqsimoti, master
/// tekshiruvi), treninglar, kurs takliflari.
/// Ustoz ilovasining yuqori darajadagi sahifalari (pastki menyusiz, to'liq
/// ekran).
abstract final class ContentRoutes {
  static const content = '/content';
  static const trainings = '/trainings';
  static const courses = '/courses';
}

List<RouteBase> contentTeacherRoutes() => [
  GoRoute(
    path: ContentRoutes.content,
    builder: (context, state) => const ContentPage(),
  ),
  GoRoute(
    path: ContentRoutes.trainings,
    builder: (context, state) => const TrainingsPage(),
  ),
  GoRoute(
    path: ContentRoutes.courses,
    builder: (context, state) => const CoursesPage(),
  ),
];
