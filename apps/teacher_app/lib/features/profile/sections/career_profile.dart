import 'package:design_system/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes/career_routes.dart';

/// Profil kartasidagi qatorlar (etap dasturi).
List<Widget> careerProfileRows(BuildContext context) => [
  AmsListRow(
    key: const ValueKey('profile-career'),
    icon: LucideIcons.route,
    title: 'Etap dasturi',
    subtitle: 'Bugungi reja, videolar va testlar',
    onTap: () => context.push(CareerRoutes.career),
  ),
];
