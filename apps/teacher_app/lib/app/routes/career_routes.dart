import 'package:go_router/go_router.dart';

import '../../features/career/career_page.dart';
import '../../features/career/stage_test_page.dart';

/// Etap dasturlari: kunlik/haftalik reja va testlar.
/// Ustoz ilovasining yuqori darajadagi sahifalari (pastki menyusiz, to'liq
/// ekran).
abstract final class CareerRoutes {
  static const career = '/career';
  static const test = '/career/test';
}

List<RouteBase> careerTeacherRoutes() => [
  GoRoute(
    path: CareerRoutes.career,
    builder: (context, state) => const CareerPage(),
    routes: [
      GoRoute(path: 'test', builder: (context, state) => const StageTestPage()),
    ],
  ),
];
