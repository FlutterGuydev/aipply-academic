import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../growth/growth_widgets.dart';

/// Daraja arizasidagi "Imtihon va loyiha" kartasi (faqat o'qish uchun):
/// imtihondan o'tganmi, loyiha qabul qilinganmi — keyingi etapga tayyorlik.
class ExamReadinessCard extends StatefulWidget {
  const ExamReadinessCard({super.key, required this.teacherId});

  final String teacherId;

  @override
  State<ExamReadinessCard> createState() => _ExamReadinessCardState();
}

class _ExamReadinessCardState extends State<ExamReadinessCard> {
  late final Future<Result<TeacherExamStatus>> _status =
      GetIt.I<GetTeacherExamStatus>()(widget.teacherId);

  @override
  Widget build(BuildContext context) => GrowthPanel(
    key: const ValueKey('exam-readiness'),
    title: 'Imtihon va loyiha',
    trailing: AmsLinkButton(
      label: 'Batafsil',
      onPressed: () => context.go(AdminModule.exams.path),
    ),
    child: FutureBuilder<Result<TeacherExamStatus>>(
      future: _status,
      builder: (context, snap) {
        final r = snap.data;
        if (r == null) return const AmsSkeleton(height: 72);
        if (r.failureOrNull is NotFoundFailure) {
          return const Text("Bu etapda imtihon va loyiha talab qilinmaydi.");
        }
        final s = r.valueOrNull;
        if (s == null) return Text(r.failureOrNull!.message);
        final last = s.completed.lastOrNull?.attempt;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AmsAlert(
              tone: s.readyForNext ? AmsTone.success : AmsTone.warning,
              title: s.readyForNext
                  ? 'Keyingi etapga tayyor'
                  : 'Keyingi etapga hali tayyor emas',
              body: s.readyForNext
                  ? null
                  : [
                      if (!s.examPassed) 'imtihondan o\'tmagan',
                      if (s.projectRequired && !s.projectAccepted)
                        'loyiha qabul qilinmagan',
                    ].join(', '),
            ),
            const SizedBox(height: AmsSpace.s12),
            FactRow('Imtihon', s.eligibility.state.label),
            FactRow('Keyingi qadam', s.eligibility.summary),
            if (last != null)
              FactRow(
                'Oxirgi urinish',
                '${UzFormat.date(last.takenAt)}, ${last.scoreLabel} — '
                    '${last.verdict.toLowerCase()}',
              ),
            FactRow(
              'Loyiha',
              !s.projectRequired
                  ? 'Talab qilinmaydi'
                  : s.project == null
                  ? "Hali yo'q"
                  : '${s.project!.title} — ${s.project!.status.label}',
            ),
          ],
        );
      },
    ),
  );
}
