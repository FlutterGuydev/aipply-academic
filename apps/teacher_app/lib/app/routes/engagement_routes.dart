import 'package:go_router/go_router.dart';

import '../../features/engagement/coins_page.dart';
import '../../features/engagement/culture_page.dart';
import '../../features/engagement/rooms_page.dart';

/// Gamifikatsiya (tanga, reyting, oy ustozi), o'quvchi bahosi, madaniyat
/// (qadriyatlar, odob-axloq, networking), xonalar grafigi va eslatmalar.
/// Ustoz ilovasining yuqori darajadagi sahifalari (pastki menyusiz, to'liq
/// ekran).
abstract final class EngagementRoutes {
  static const rating = '/rating';
  static const culture = '/culture';
  static const rooms = '/rooms';

  /// Hujjat tabi bilan: `/culture?tab=ethics`.
  static String cultureDoc(String kind) => '$culture?tab=$kind';
}

List<RouteBase> engagementTeacherRoutes() => [
  GoRoute(
    path: EngagementRoutes.rating,
    builder: (context, state) => const CoinsPage(),
  ),
  GoRoute(
    path: EngagementRoutes.culture,
    builder: (context, state) => CulturePage(
      initialTab: CulturePage.tabOf(state.uri.queryParameters['tab']),
    ),
  ),
  GoRoute(
    path: EngagementRoutes.rooms,
    builder: (context, state) => const RoomsPage(),
  ),
];
