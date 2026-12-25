import 'package:go_router/go_router.dart';

import '../../features/exams/exams_page.dart';

/// Imtihon (har 2 oyda, 3 urinish), loyiha (Project), dars intizomi
/// (kirish-chiqish). Ustoz ilovasining yuqori darajadagi sahifalari
/// (pastki menyusiz, to'liq ekran).
abstract final class ExamsRoutes {
  static const exams = '/exams';
}

List<RouteBase> examsTeacherRoutes() => [
  GoRoute(
    path: ExamsRoutes.exams,
    builder: (context, state) => const ExamsPage(),
  ),
];
