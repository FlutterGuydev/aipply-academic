import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../growth/growth_widgets.dart';
import 'stages_page.dart';

typedef CareerDetailCubit = SectionCubit<CareerDetail>;

/// Bitta ustozning etap rejasi: joriy bandlar, kechikkanlar, videolar va
/// testlar tarixi.
class StagePersonPage extends StatelessWidget {
  const StagePersonPage({super.key, required this.teacherId});
  final String teacherId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        CareerDetailCubit(() => GetIt.I<GetCareerDetail>()(teacherId))..load(),
    child: BlocBuilder<CareerDetailCubit, SectionState<CareerDetail>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          GrowthBreadcrumb(
            section: 'Etap dasturlari',
            path: StagePaths.stages,
            trail: switch (s) {
              SectionLoaded(:final value) => value.agenda.enrollment.fullName,
              _ => null,
            },
          ),
          const SizedBox(height: AmsSpace.s12),
          sectionBody(
            context,
            s,
            notFoundTitle: 'Ustoz topilmadi',
            onBack: () => context.go(StagePaths.stages),
            builder: (d) => _Detail(detail: d),
          ),
        ],
      ),
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.detail});
  final CareerDetail detail;

  @override
  Widget build(BuildContext context) {
    final a = detail.agenda;
    final next = a.level.next;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: a.enrollment.fullName,
          subtitle:
              '${a.level.rank}-etap: ${a.level.title} · ${a.positionLabel} · '
              '${salaryText(a.level)}',
        ),
        const SizedBox(height: AmsSpace.s20),
        cardRow([
          AmsKpiCard(
            label: a.periodTitle,
            value: '${a.doneCount}/${a.items.length}',
            caption: a.isDaily ? '4 ta band: A, B, C, D' : 'Haftalik kvotalar',
            icon: LucideIcons.listChecks,
          ),
          AmsKpiCard(
            label: 'Kechikkan',
            value: '${a.overdue.length}',
            caption: a.overdue.isEmpty ? 'Hammasi rejada' : "O'tgan davrdan",
            icon: LucideIcons.clockAlert,
            tone: a.overdue.isEmpty ? AmsTone.neutral : AmsTone.danger,
          ),
          AmsKpiCard(
            label: 'KS videolari',
            value: '${a.ksDone}/${StageCatalog.ksParts}',
            caption: a.level == TeacherLevel.candidate
                ? '14-kungacha 100%'
                : 'AI kursi: ${a.aiDone}/${StageCatalog.aiParts}',
            icon: LucideIcons.circlePlay,
            tone: a.ksDone >= StageCatalog.ksParts
                ? AmsTone.success
                : AmsTone.warning,
          ),
          AmsKpiCard(
            label: 'Keyingi etap',
            value: next?.title ?? '—',
            caption: switch (a.daysLeft) {
              null => 'Oxirgi etap',
              0 => 'Muddat tugadi',
              final d => '$d kun qoldi',
            },
            icon: LucideIcons.arrowUpRight,
            tone: AmsTone.accent,
          ),
        ]),
        if (a.warnings.isNotEmpty) ...[
          gap,
          for (final w in a.warnings) ...[
            AmsAlert(tone: w.tone, title: w.text),
            const SizedBox(height: AmsSpace.s8),
          ],
        ],
        gap,
        pairLayout(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Items(title: a.periodTitle, items: a.items),
              if (a.overdue.isNotEmpty) ...[
                gap,
                _Items(title: 'Kechikkan bandlar', items: a.overdue),
              ],
            ],
          ),
          _Tests(detail: detail),
        ),
        if (a.plan.isNotEmpty) ...[
          gap,
          pairLayout(
            _PlanTable(detail: detail),
            _Criteria(criteria: a.criteria),
            flexA: 5,
            flexB: 2,
          ),
        ],
      ],
    );
  }
}

/// Kandidatning 14 kunlik rejasi: qaysi darsga kirdi, bandlar, kuzatuv.
class _PlanTable extends StatelessWidget {
  const _PlanTable({required this.detail});
  final CareerDetail detail;

  @override
  Widget build(BuildContext context) {
    final plan = detail.agenda.plan;
    final notes = detail.progress.observations;
    return GrowthPanel(
      title: '14 kunlik reja',
      padding: EdgeInsets.zero,
      child: AmsTable(
        key: const ValueKey('candidate-plan-table'),
        columns: const [
          AmsColumn('Kun', width: 96),
          AmsColumn('B. Dars', flex: 4),
          AmsColumn('Bandlar', width: 88),
          AmsColumn('Kuzatuv', flex: 3),
          AmsColumn('Holat', width: 150),
        ],
        rowKeys: [for (final d in plan) ValueKey('plan-row-${d.day}')],
        rows: [
          for (final d in plan)
            [
              Text('${d.day}-kun · ${UzFormat.date(d.date).substring(0, 5)}'),
              Text(d.lesson?.summary ?? '—', overflow: TextOverflow.ellipsis),
              Text('${d.doneCount}/${d.items.length}'),
              Text(switch (notes['${ProgramEngine.dayKey(d.day)}.lesson']) {
                final o? =>
                  '${o.covered.length}/'
                      '${StageCatalog.observationChecklist.length}'
                      '${o.note.isEmpty ? '' : ' · ${o.note}'}',
                null => d.spec.event ?? '—',
              }, overflow: TextOverflow.ellipsis),
              Align(
                alignment: Alignment.centerLeft,
                child: AmsBadge(d.state.label, tone: d.state.tone),
              ),
            ],
        ],
      ),
    );
  }
}

class _Criteria extends StatelessWidget {
  const _Criteria({required this.criteria});
  final List<CandidateCriterion> criteria;

  @override
  Widget build(BuildContext context) {
    final met = criteria.where((x) => x.met).length;
    return GrowthPanel(
      key: const ValueKey('stage-criteria'),
      title: "O'tish mezonlari · $met/${criteria.length}",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final x in criteria) ...[
            Row(
              children: [
                Icon(
                  x.met ? LucideIcons.circleCheck : LucideIcons.circle,
                  size: 16,
                  color: x.met
                      ? context.ams.successText
                      : context.ams.borderStrong,
                ),
                const SizedBox(width: AmsSpace.s8),
                Expanded(
                  child: Text(
                    x.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AmsSpace.s8),
                Flexible(
                  child: Text(
                    '${x.valueLabel} / ${x.targetLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: context.style(AmsText.bodySmallMedium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AmsSpace.s4),
            AmsProgressBar(value: x.ratio, tone: x.tone),
            const SizedBox(height: AmsSpace.s12),
          ],
        ],
      ),
    );
  }
}

class _Items extends StatelessWidget {
  const _Items({required this.title, required this.items});
  final String title;
  final List<AgendaItem> items;

  @override
  Widget build(BuildContext context) => GrowthPanel(
    title: title,
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Column(
      children: [
        for (final i in items)
          AmsListRow(
            key: ValueKey('stage-item-${i.id}'),
            icon: i.isDone ? LucideIcons.circleCheck : i.kind.icon,
            iconTone: i.isDone ? AmsTone.success : AmsTone.brand,
            title: i.title,
            subtitle: i.detail,
            badge: AmsBadge(i.statusLabel, tone: i.tone),
          ),
      ],
    ),
  );
}

class _Tests extends StatelessWidget {
  const _Tests({required this.detail});
  final CareerDetail detail;

  @override
  Widget build(BuildContext context) {
    final history = detail.testHistory;
    return GrowthPanel(
      title: 'Testlar',
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: history.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(AmsSpace.s16),
              child: Text("Hali test yechilmagan"),
            )
          : Column(
              children: [
                for (final t in history.take(10))
                  AmsListRow(
                    icon: t.passed
                        ? LucideIcons.circleCheck
                        : LucideIcons.circleX,
                    iconTone: t.passed ? AmsTone.success : AmsTone.danger,
                    title: _periodName(t.periodKey),
                    subtitle:
                        '${UzFormat.dateTime(t.takenAt)} · ${t.attempt}-urinish',
                    badge: AmsBadge(
                      '${t.score}%',
                      tone: t.passed ? AmsTone.success : AmsTone.danger,
                    ),
                  ),
              ],
            ),
    );
  }

  static String _periodName(String key) {
    final n = key.split('.').last.substring(1);
    if (!key.startsWith('candidate.')) return '$n-hafta testi';
    final d = int.tryParse(n) ?? 0;
    return d >= 1 && d <= StageCatalog.candidateDays.length
        ? '$n-kun: ${StageCatalog.candidateDays[d - 1].testTitle}'
        : '$n-kun testi';
  }
}
