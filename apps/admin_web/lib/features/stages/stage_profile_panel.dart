import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../dashboard/dashboard_sections.dart' show DashboardPanel;
import 'stages_page.dart';

/// Ustoz profilidagi "Etap dasturi" paneli: etap, kun/hafta, reja va
/// birinchi ogohlantirish.
class StageProfilePanel extends StatelessWidget {
  const StageProfilePanel({super.key, required this.teacherId});
  final String teacherId;

  @override
  Widget build(BuildContext context) => SectionLoader<StageAgenda>(
    load: () => GetIt.I<GetTeacherAgenda>()(teacherId),
    emptyTitle: "Etap ma'lumoti yo'q",
    emptyMessage: 'Ustoz faol yoki onbordingda emas.',
    builder: (context, a) => DashboardPanel(
      key: const ValueKey('profile-stage'),
      title: 'Etap dasturi',
      actionLabel: 'Batafsil',
      onAction: () => context.go(StagePaths.person(teacherId)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${a.level.rank}-etap: ${a.level.title}',
                    style: context.style(AmsText.h3),
                  ),
                ),
                AmsBadge(salaryText(a.level), tone: AmsTone.brand),
              ],
            ),
            const SizedBox(height: AmsSpace.s4),
            Text(
              '${a.positionLabel} · ${a.periodTitle.toLowerCase()} '
              '${a.doneCount}/${a.items.length}',
              style: context.style(
                AmsText.bodySmall,
                color: context.ams.textSecondary,
              ),
            ),
            const SizedBox(height: AmsSpace.s8),
            AmsProgressBar(value: a.progress),
            if (a.warnings.firstOrNull case final w?) ...[
              const SizedBox(height: AmsSpace.s12),
              AmsAlert(tone: w.tone, title: w.text),
            ],
          ],
        ),
      ),
    ),
  );
}
