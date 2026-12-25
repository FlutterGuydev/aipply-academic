import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/culture/culture_page.dart';
import '../../features/rating/rating_page.dart';
import '../admin_modules.dart';

/// Gamifikatsiya (tanga, reyting, oy ustozi), o'quvchi bahosi, madaniyat
/// (qadriyatlar, odob-axloq, networking).
/// Modul sahifasi. [m] shu guruhga tegishli bo'lmasa — null.
Widget? engagementPage(AdminModule m) => switch (m) {
  AdminModule.rating => const RatingPage(),
  AdminModule.culture => const CulturePage(),
  _ => null,
};

/// Modulning ichki sahifalari (masalan, `:id`), [m] yo'li ostida.
List<RouteBase> engagementSubRoutes(AdminModule m) => const [];
