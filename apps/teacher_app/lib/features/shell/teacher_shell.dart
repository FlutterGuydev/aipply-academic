import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../tasks/tasks_page.dart';

/// Pastki menyu: Bosh sahifa · Vazifalar · Jadval · Rivojlanish · Profil.
///
/// Vazifalar ro'yxati shu yerda yaratiladi: u barcha bo'limlarga umumiy
/// (vazifa sahifasidagi amaldan keyin ro'yxat va Bosh sahifa yangilanadi).
class TeacherShell extends StatelessWidget {
  const TeacherShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const items = [
    (icon: LucideIcons.house, label: 'Bosh sahifa'),
    (icon: LucideIcons.listChecks, label: 'Vazifalar'),
    (icon: LucideIcons.calendarDays, label: 'Jadval'),
    (icon: LucideIcons.trendingUp, label: 'Rivojlanish'),
    (icon: LucideIcons.user, label: 'Profil'),
  ];

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final user = context.read<SessionCubit>().user!;
      return TaskBoardCubit(() => GetIt.I<GetTaskBoard>()(user.id))..load();
    },
    child: Scaffold(
      body: shell,
      bottomNavigationBar: AmsBottomBar(
        items: items,
        index: shell.currentIndex,
        onTap: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    ),
  );
}
