import 'package:design_system/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes/content_routes.dart';

/// Profil kartasidagi qatorlar: materiallar va videolar, treninglar,
/// kurslar.
List<Widget> contentProfileRows(BuildContext context) {
  return [
    AmsListRow(
      key: const ValueKey('profile-content'),
      icon: LucideIcons.clapperboard,
      title: 'Material va videolar',
      subtitle: 'Haftalik mavzular, norma va kutubxona',
      onTap: () => context.push(ContentRoutes.content),
    ),
    AmsListRow(
      key: const ValueKey('profile-trainings'),
      icon: LucideIcons.presentation,
      title: 'Treninglar',
      subtitle: 'KS va AI treninglari, davomat',
      onTap: () => context.push(ContentRoutes.trainings),
    ),
    AmsListRow(
      key: const ValueKey('profile-courses'),
      icon: LucideIcons.graduationCap,
      title: 'Kurslarim',
      subtitle: 'Kurs taklif qilish va progress',
      onTap: () => context.push(ContentRoutes.courses),
    ),
  ];
}
