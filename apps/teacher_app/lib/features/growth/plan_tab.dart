import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/load_cubit.dart';
import 'growth_widgets.dart';

typedef _Plan = LoadCubit<DevelopmentPlan>;

/// "Reja": choraklik maqsadlar. Ustoz maqsadni boshlaydi va dalilni
/// tekshiruvga yuboradi; tasdiqlash — mentor yoki metodist (admin panel).
class PlanTab extends StatelessWidget {
  const PlanTab({super.key});

  @override
  Widget build(BuildContext context) => LoadBuilder<DevelopmentPlan>(
    builder: (context, plan) {
      final now = GetIt.I<Clock>().now();
      return GrowthList(
        onRefresh: () => context.read<_Plan>().load(silent: true),
        children: [
          _Header(plan: plan),
          if (plan.mentorName != null || plan.mentorNote != null) ...[
            growthGap,
            _Mentor(plan: plan),
          ],
          growthGap,
          if (plan.goals.isEmpty)
            const AmsStateView(
              kind: AmsStateKind.empty,
              title: "Maqsad hali qo'yilmagan",
              message:
                  "Mentoringiz bilan suhbatda chorak maqsadlari qo'shiladi.",
            ),
          for (final g in plan.goals) ...[
            _GoalCard(goal: g, now: now),
            const SizedBox(height: AmsSpace.s8),
          ],
        ],
      );
    },
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.plan});
  final DevelopmentPlan plan;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final total = plan.goals.length;
    return AmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${plan.year}-yil ${plan.quarter}-chorak',
            style: context.style(AmsText.bodySmall, color: c.textSecondary),
          ),
          const SizedBox(height: AmsSpace.s4),
          Text(
            total == 0
                ? "Maqsad yo'q"
                : '$total maqsaddan ${plan.approvedCount} tasi tasdiqlangan',
            key: const ValueKey('plan-progress'),
            style: context.style(AmsText.h3),
          ),
          if (total > 0) ...[
            const SizedBox(height: AmsSpace.s8),
            AmsProgressBar(
              value: plan.approvedCount / total,
              tone: AmsTone.success,
            ),
          ],
        ],
      ),
    );
  }
}

class _Mentor extends StatelessWidget {
  const _Mentor({required this.plan});
  final DevelopmentPlan plan;

  @override
  Widget build(BuildContext context) => GrowthSection(
    title: 'Mentor izohi',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (plan.mentorNote case final n?)
          Text(n, style: context.style(AmsText.body)),
        const SizedBox(height: AmsSpace.s8),
        if (plan.mentorName case final m?)
          GrowthIconLine(icon: LucideIcons.user, text: m),
        if (plan.nextMeeting case final d?) ...[
          const SizedBox(height: AmsSpace.s4),
          GrowthIconLine(
            icon: LucideIcons.calendarClock,
            text: 'Keyingi suhbat: ${UzFormat.date(d)}',
          ),
        ],
      ],
    ),
  );
}

class _GoalCard extends StatefulWidget {
  const _GoalCard({required this.goal, required this.now});
  final DevelopmentGoal goal;
  final DateTime now;

  @override
  State<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends State<_GoalCard> {
  bool _busy = false;

  Future<void> _start() async {
    final plan = context.read<_Plan>();
    setState(() => _busy = true);
    final r = await GetIt.I<StartOwnGoal>()(
      widget.goal.id,
      by: context.read<SessionCubit>().user!,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) => showAmsToast(context, f.message, success: false), (_) {
      plan.load(silent: true);
      showAmsToast(context, 'Maqsad bajarilmoqda');
    });
  }

  Future<void> _sendEvidence() async {
    final plan = context.read<_Plan>();
    final user = context.read<SessionCubit>().user!;
    final g = widget.goal;
    final sent = await showGrowthSheet<bool>(
      context,
      (sheet) => GrowthSheetBody(
        title: 'Dalil yuborish',
        subtitle: g.title,
        children: [
          GrowthIconLine(
            icon: LucideIcons.fileCheck,
            text: 'Kerakli dalil: ${g.evidence}',
          ),
          const SizedBox(height: AmsSpace.s16),
          GrowthTextForm<PlanOverview>(
            fieldKey: 'goal-evidence-text',
            submitKey: 'goal-evidence-send',
            field: SubmitGoalEvidence.noteField,
            label: 'Dalil',
            hint: 'Masalan: Sertifikat №112, 20.12.2026',
            helper:
                'Kamida ${SubmitGoalEvidence.noteMin} belgi. Mentor yoki '
                'metodist tasdiqlaydi.',
            submitLabel: 'Tekshiruvga yuborish',
            submit: (text) =>
                GetIt.I<SubmitGoalEvidence>()(g.id, text, by: user),
            onDone: (_) => Navigator.of(sheet).pop(true),
          ),
        ],
      ),
    );
    if (sent != true || !mounted) return;
    plan.load(silent: true);
    showAmsToast(context, 'Dalil tekshiruvga yuborildi');
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.goal;
    final c = context.ams;
    final overdue =
        g.status != GoalStatus.approved &&
        g.dueDate.isBefore(widget.now.dateOnly);
    final submitted = g.evidenceSubmitted;
    return AmsCard(
      key: ValueKey('goal-${g.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(g.title, style: context.style(AmsText.label)),
              ),
              const SizedBox(width: AmsSpace.s8),
              AmsBadge(
                submitted ? 'Tasdiq kutmoqda' : g.status.label,
                tone: submitted ? AmsTone.accent : g.status.tone,
                key: ValueKey('goal-status-${g.id}'),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          GrowthIconLine(
            icon: LucideIcons.fileCheck,
            text: 'Dalil: ${g.evidence}',
          ),
          const SizedBox(height: AmsSpace.s4),
          GrowthIconLine(
            icon: LucideIcons.clock,
            color: overdue ? c.dangerText : null,
            text: overdue
                ? "Muddat o'tgan: ${UzFormat.date(g.dueDate)}"
                : 'Muddat: ${UzFormat.date(g.dueDate)}',
          ),
          if (g.evidenceNote case final note?) ...[
            const SizedBox(height: AmsSpace.s4),
            GrowthIconLine(
              icon: g.status == GoalStatus.approved
                  ? LucideIcons.circleCheck
                  : LucideIcons.send,
              color: g.status == GoalStatus.approved ? c.successText : null,
              text: g.status == GoalStatus.approved
                  ? 'Tasdiqlangan dalil: $note'
                  : 'Yuborilgan dalil: $note',
            ),
          ],
          if (g.status == GoalStatus.notStarted) ...[
            const SizedBox(height: AmsSpace.s12),
            AmsButton(
              key: ValueKey('goal-start-${g.id}'),
              label: 'Boshlash',
              icon: LucideIcons.play,
              variant: AmsButtonVariant.secondary,
              density: AmsDensity.mobile,
              expand: true,
              loading: _busy,
              onPressed: _busy ? null : _start,
            ),
          ] else if (g.status == GoalStatus.inProgress && !submitted) ...[
            const SizedBox(height: AmsSpace.s12),
            AmsButton(
              key: ValueKey('goal-evidence-${g.id}'),
              label: 'Dalil yuborish',
              icon: LucideIcons.send,
              density: AmsDensity.mobile,
              expand: true,
              onPressed: _sendEvidence,
            ),
          ],
        ],
      ),
    );
  }
}
