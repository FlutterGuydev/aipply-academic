import 'package:design_system/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes/engagement_routes.dart';

/// Profil kartasidagi qatorlar: reyting, jamoa va qadriyatlar, xonalar.
List<Widget> engagementProfileRows(BuildContext context) {
  Widget row(
    String key,
    IconData icon,
    String title,
    String sub,
    String path,
  ) => AmsListRow(
    key: ValueKey(key),
    icon: icon,
    title: title,
    subtitle: sub,
    onTap: () => context.push(path),
  );
  return [
    row(
      'profile-rating',
      LucideIcons.trophy,
      'Reyting va tangalar',
      "Tanga, o'rin, o'quvchilar bahosi",
      EngagementRoutes.rating,
    ),
    row(
      'profile-culture',
      LucideIcons.heartHandshake,
      'Jamoa va qadriyatlar',
      'Qadriyatlar, odob-axloq, networking',
      EngagementRoutes.culture,
    ),
    row(
      'profile-rooms',
      LucideIcons.doorOpen,
      'Xonalar grafigi',
      'Bo\'sh xonalar va ertangi darslar',
      EngagementRoutes.rooms,
    ),
  ];
}
