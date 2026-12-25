import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes/career_routes.dart';
import '../shared/load_cubit.dart';
import 'candidate_charts.dart';
import 'candidate_plan.dart';
import 'career_widgets.dart';

/// "Etap dasturi": etap, kun/hafta, oylik, bugungi (haftalik) reja,
/// kechikkan bandlar, videolar va test (TZ 1–2-bo'lim).
class CareerPage extends StatelessWidget {
  const CareerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return BlocProvider(
      create: (_) =>
          LoadCubit<StageAgenda>(() => GetIt.I<GetMyAgenda>()(me))..load(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Etap dasturi')),
        body: LoadBuilder<StageAgenda>(
          builder: (context, a) => RefreshIndicator(
            onRefresh: () =>
                context.read<LoadCubit<StageAgenda>>().load(silent: true),
            child: _CareerView(agenda: a),
          ),
        ),
      ),
    );
  }
}

class _CareerView extends StatelessWidget {
  const _CareerView({required this.agenda});
  final StageAgenda agenda;

  static const _gap = SizedBox(height: AmsSpace.s16);
  static const _small = SizedBox(height: AmsSpace.s8);

  @override
  Widget build(BuildContext context) {
    final a = agenda;
    void reload() => context.read<LoadCubit<StageAgenda>>().load(silent: true);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _StageHeader(agenda: a),
        _gap,
        if (a.warnings.isNotEmpty) CareerWarnings(warnings: a.warnings),
        if (a.event case final e?) ...[
          AmsAlert(
            key: const ValueKey('career-event'),
            tone: AmsTone.info,
            title: 'Bugungi tadbir',
            body: e,
          ),
          _gap,
        ],
        AmsSectionHeader(title: a.periodTitle),
        _small,
        AmsCard(
          padding: const EdgeInsets.all(AmsSpace.s4),
          child: Column(
            children: [
              for (final i in a.items)
                AgendaRow(
                  item: i,
                  onTap: () => openAgendaItem(context, a, i, onChanged: reload),
                ),
            ],
          ),
        ),
        if (a.criteria.isNotEmpty) ...[
          _gap,
          CandidateCriteriaCard(criteria: a.criteria),
        ],
        if (a.plan.isNotEmpty) ...[
          _gap,
          KsVideoChart(agenda: a),
          _gap,
          TestScoreChart(agenda: a),
          _gap,
          CandidatePlanCard(agenda: a, onChanged: reload),
        ],
        if (a.overdue.isNotEmpty) ...[
          _gap,
          const AmsSectionHeader(title: 'Kechikkan bandlar'),
          _small,
          AmsCard(
            padding: const EdgeInsets.all(AmsSpace.s4),
            child: Column(
              children: [
                for (final i in a.overdue)
                  AgendaRow(
                    item: i,
                    onTap: () =>
                        openAgendaItem(context, a, i, onChanged: reload),
                  ),
              ],
            ),
          ),
        ],
        if (a.standing.isNotEmpty) ...[
          _gap,
          const AmsSectionHeader(title: 'Doimiy vazifalar'),
          _small,
          AmsCard(
            padding: const EdgeInsets.all(AmsSpace.s4),
            child: Column(
              children: [
                for (final d in a.standing)
                  AmsListRow(
                    icon: d.kind.icon,
                    title: d.title,
                    subtitle: d.detail,
                    badge: d.agreed ? null : const AmsBadge('Kelishilmoqda'),
                  ),
              ],
            ),
          ),
        ],
        _gap,
        _VideoProgress(agenda: a),
        _gap,
        AmsButton(
          key: const ValueKey('career-open-test'),
          label: a.testPassed
              ? 'Test natijasi'
              : a.isDaily
              ? 'Kunlik testni boshlash'
              : 'Haftalik testni boshlash',
          icon: LucideIcons.listChecks,
          variant: a.testPassed
              ? AmsButtonVariant.secondary
              : AmsButtonVariant.primary,
          density: AmsDensity.mobile,
          expand: true,
          onPressed: () async {
            await context.push(CareerRoutes.test);
            reload();
          },
        ),
        _gap,
        _StageRules(spec: a.spec),
      ],
    );
  }
}

class _StageHeader extends StatelessWidget {
  const _StageHeader({required this.agenda});
  final StageAgenda agenda;

  @override
  Widget build(BuildContext context) {
    final a = agenda;
    final c = context.ams;
    final next = a.level.next;
    final total = a.isDaily ? (a.totalDays ?? 1) : a.totalWeeks;
    final position = a.isDaily ? a.dayIndex : a.weekIndex;
    return AmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${a.level.rank}-etap: ${a.level.title}',
                  key: const ValueKey('career-stage-title'),
                  style: context.style(AmsText.h2),
                ),
              ),
              AmsBadge(salaryText(a.level), tone: AmsTone.brand),
            ],
          ),
          const SizedBox(height: AmsSpace.s4),
          Text(
            a.positionLabel,
            key: const ValueKey('career-position'),
            style: context.style(AmsText.body, color: c.textSecondary),
          ),
          if (total > 0) ...[
            const SizedBox(height: AmsSpace.s12),
            AmsProgressBar(value: (position / total).clamp(0, 1).toDouble()),
          ],
          const SizedBox(height: AmsSpace.s12),
          Text(
            a.spec.purpose,
            style: context.style(AmsText.bodySmall, color: c.textSecondary),
          ),
          if (next != null) ...[
            const SizedBox(height: AmsSpace.s12),
            AmsListRow(
              icon: LucideIcons.arrowUpRight,
              title: 'Keyingi etap: ${next.title} (${salaryText(next)})',
              subtitle: _nextNeeds(a),
              dense: true,
              onTap: a.level.examEveryDays == null
                  ? null
                  : () => context.push('/exams'),
            ),
          ],
        ],
      ),
    );
  }

  static String _nextNeeds(StageAgenda a) {
    final left = a.daysLeft;
    final parts = [
      if (left != null && left > 0) '$left kun qoldi',
      if (left == 0) 'muddat tugadi',
      if (a.level.examEveryDays != null) 'imtihon har 2 oyda',
      if (a.level.requiresProject) 'loyiha (Project)',
      if (a.level == TeacherLevel.candidate) 'KS videolari 100%',
    ];
    return parts.join(', ');
  }
}

class _VideoProgress extends StatelessWidget {
  const _VideoProgress({required this.agenda});
  final StageAgenda agenda;

  @override
  Widget build(BuildContext context) {
    final a = agenda;
    final showAi = a.level != TeacherLevel.candidate;
    return AmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Video darsliklar', style: context.style(AmsText.h3)),
          const SizedBox(height: AmsSpace.s12),
          _Bar(
            label: 'KS videolari',
            done: a.ksDone,
            total: StageCatalog.ksParts,
          ),
          if (showAi) ...[
            const SizedBox(height: AmsSpace.s12),
            _Bar(
              label: 'AI kursi videolari',
              done: a.aiDone,
              total: StageCatalog.aiParts,
            ),
          ],
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.label, required this.done, required this.total});
  final String label;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: Text(label, style: context.style(AmsText.body))),
          Text('$done/$total', style: context.style(AmsText.bodySmallMedium)),
        ],
      ),
      const SizedBox(height: AmsSpace.s4),
      AmsProgressBar(
        value: total == 0 ? 0 : done / total,
        tone: done >= total ? AmsTone.success : AmsTone.brand,
      ),
    ],
  );
}

class _StageRules extends StatelessWidget {
  const _StageRules({required this.spec});
  final StageProgramSpec spec;

  @override
  Widget build(BuildContext context) => AmsCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Etap qoidalari', style: context.style(AmsText.h3)),
        const SizedBox(height: AmsSpace.s8),
        for (final n in [
          '${spec.level.durationLabel}, ${spec.level.testCadenceLabel.toLowerCase()}',
          ...spec.notes,
        ])
          Padding(
            padding: const EdgeInsets.only(top: AmsSpace.s4),
            child: Text('• $n', style: context.style(AmsText.bodySmall)),
          ),
      ],
    ),
  );
}
