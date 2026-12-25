import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../growth/growth_widgets.dart';

/// Etap dasturi: maqsad, qoidalar, vazifalar (kvota, kelishilganmi) va
/// kandidat uchun 14 kunlik, assistent uchun haftalik jadval.
class StageProgramView extends StatelessWidget {
  const StageProgramView({
    super.key,
    required this.level,
    required this.onLevel,
  });

  final TeacherLevel level;
  final ValueChanged<TeacherLevel> onLevel;

  @override
  Widget build(BuildContext context) {
    final spec = StageCatalog.of(level);
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AmsSpace.s8,
          runSpacing: AmsSpace.s8,
          children: [
            for (final l in TeacherLevel.values)
              ChoiceChip(
                key: ValueKey('program-${l.name}'),
                label: Text('${l.rank}. ${l.title}'),
                selected: l == level,
                onSelected: (_) => onLevel(l),
              ),
          ],
        ),
        gap,
        GrowthPanel(
          title: '${level.rank}-etap: ${level.title}',
          trailing: AmsBadge(salaryText(level), tone: AmsTone.brand),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(spec.purpose, style: context.style(AmsText.body)),
              const SizedBox(height: AmsSpace.s8),
              Text(
                '${level.durationLabel} · ${level.testCadenceLabel} · '
                "ko'pi bilan ${level.maxGroups} guruh",
                style: context.style(AmsText.bodySmall, color: c.textSecondary),
              ),
              const SizedBox(height: AmsSpace.s8),
              for (final n in spec.notes)
                Padding(
                  padding: const EdgeInsets.only(top: AmsSpace.s4),
                  child: Text('• $n', style: context.style(AmsText.bodySmall)),
                ),
            ],
          ),
        ),
        gap,
        GrowthPanel(
          title: 'Vazifalar',
          padding: EdgeInsets.zero,
          child: AmsTable(
            columns: const [
              AmsColumn('Vazifa', flex: 3),
              AmsColumn('Mazmuni', flex: 5),
              AmsColumn('Kvota', flex: 2),
              AmsColumn('Holat', flex: 2),
            ],
            rows: [
              for (final d in spec.duties)
                [
                  Row(
                    children: [
                      Icon(d.kind.icon, size: 18, color: c.brandPrimary),
                      const SizedBox(width: AmsSpace.s8),
                      Expanded(
                        child: Text(d.title, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  Text(d.detail, maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(
                    d.perWeek != null
                        ? 'Haftasiga ${d.perWeek}'
                        : level == TeacherLevel.candidate
                        ? 'Har kuni'
                        : 'Doimiy',
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: d.agreed
                        ? AmsBadge(
                            d.completedElsewhere ? "O'z bo'limida" : 'Rejada',
                            tone: AmsTone.success,
                          )
                        : const AmsBadge('Kelishilmoqda'),
                  ),
                ],
            ],
          ),
        ),
        if (level == TeacherLevel.candidate) ...[
          gap,
          GrowthPanel(
            title: '14 kunlik reja',
            padding: EdgeInsets.zero,
            child: AmsTable(
              key: const ValueKey('candidate-days'),
              columns: const [
                AmsColumn('Kun', width: 64),
                AmsColumn('A. KS video', flex: 3),
                AmsColumn('B. Darsga kirish', flex: 2),
                AmsColumn('C. Metodika', flex: 3),
                AmsColumn('D. Test', flex: 2),
                AmsColumn('Tadbir', flex: 3),
              ],
              rows: [
                for (final d in StageCatalog.candidateDays)
                  [
                    Text('${d.day}-kun'),
                    Text(
                      '${d.videoTopic} · ${d.ksPercent}%',
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(d.miniLesson ? 'Mini-dars, 15 daq' : '2 soat'),
                    Text(d.methodologyTopic, overflow: TextOverflow.ellipsis),
                    Text(
                      '${d.testTitle}, ${d.questionCount} savol',
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(d.event ?? '—', overflow: TextOverflow.ellipsis),
                  ],
              ],
            ),
          ),
          gap,
          const AmsAlert(
            tone: AmsTone.info,
            title: 'Namuna reja',
            body:
                "Kunlar mazmuni metodist bilan kelishiladi. O'tish: KS "
                "videolari 100%, test o'rtachasi ≥70%, darslarda 28 soat, "
                "mini-dars ≥70 ball, akademik rahbar qarori.",
          ),
        ],
        if (level == TeacherLevel.assistant) ...[
          gap,
          GrowthPanel(
            title: 'Haftalar (2 oy)',
            padding: EdgeInsets.zero,
            child: AmsTable(
              key: const ValueKey('assistant-weeks'),
              columns: const [
                AmsColumn('Hafta', width: 72),
                AmsColumn("Qo'shimcha dars", flex: 3),
                AmsColumn('Yordam', flex: 2),
                AmsColumn('AI kursi', flex: 2),
                AmsColumn('Test', flex: 2),
              ],
              rows: [
                for (var w = 1; w <= spec.totalWeeks; w++)
                  [
                    Text('$w-hafta'),
                    Text(
                      '2 ta: ${StageCatalog.extraRotation[(w - 1) % StageCatalog.extraRotation.length].label}',
                    ),
                    const Text('3 ta dars'),
                    const Text('2 video + 1 dars'),
                    const Text('Haftalik'),
                  ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
