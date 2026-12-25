import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../shell/shell_cubit.dart';
import 'growth_widgets.dart';

typedef GrowthOverviewCubit = SectionCubit<GrowthOverview>;

/// "Rivojlanish": joriy chorakdagi barcha rivojlanish rejalari.
class GrowthPage extends StatelessWidget {
  const GrowthPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        GrowthOverviewCubit(() => GetIt.I<GetGrowthOverview>()())..load(),
    child: const _View(),
  );
}

enum _Filter { all, behind, noGoals, completed }

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final branchId = context.select((ShellCubit c) => c.state.branchId);
    return BlocBuilder<GrowthOverviewCubit, SectionState<GrowthOverview>>(
      builder: (context, s) {
        final now = GetIt.I<Clock>().now();
        final quarter = (now.month - 1) ~/ 3 + 1;
        return ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            PageHeader(
              title: 'Rivojlanish',
              subtitle:
                  '${now.year}-yil $quarter-chorak: maqsadlar, dalillar va '
                  'mentor suhbatlari',
            ),
            const SizedBox(height: AmsSpace.s20),
            sectionBody(
              context,
              s,
              builder: (all) {
                final o = all.forBranch(branchId);
                if (o.plans.isEmpty) {
                  return const AmsStateView(
                    kind: AmsStateKind.empty,
                    title: "Bu filialda hali reja yo'q",
                    message:
                        'Ustozlar qo\'shilgach, ularning choraklik rejalari '
                        'shu yerda chiqadi.',
                  );
                }
                return _Content(
                  overview: o,
                  filter: _filter,
                  onFilter: (f) => setState(() => _filter = f),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.overview,
    required this.filter,
    required this.onFilter,
  });

  final GrowthOverview overview;
  final _Filter filter;
  final ValueChanged<_Filter> onFilter;

  @override
  Widget build(BuildContext context) {
    final o = overview;
    final now = o.now;
    final noPlan = o.plans.length - o.withPlan;
    final shown = [
      for (final p in o.plans)
        if (switch (filter) {
          _Filter.all => true,
          _Filter.behind => p.health(now) == PlanHealth.behind,
          _Filter.noGoals => p.health(now) == PlanHealth.noGoals,
          _Filter.completed => p.health(now) == PlanHealth.completed,
        })
          p,
    ];
    int count(PlanHealth h) => o.plans.where((p) => p.health(now) == h).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cardRow([
          AmsKpiCard(
            label: 'Rejasi bor',
            value: '${o.withPlan}',
            caption: noPlan == 0
                ? '${o.plans.length} ustozning hammasida'
                : '$noPlan nafarida hali maqsad yo\'q',
            icon: LucideIcons.clipboardList,
            actionLabel: noPlan == 0 ? null : "Rejasizlarni ko'rish",
            onAction: noPlan == 0 ? null : () => onFilter(_Filter.noGoals),
          ),
          AmsKpiCard(
            label: 'Maqsadlar bajarilishi',
            value: '${(o.completion * 100).round()}%',
            caption: '${o.goalsTotal} tadan ${o.goalsDone} tasi tasdiqlangan',
            icon: LucideIcons.target,
            tone: AmsTone.success,
          ),
          AmsKpiCard(
            label: "Muddati o'tgan maqsadlar",
            value: '${o.overdueGoals}',
            caption: o.overdueGoals == 0
                ? 'Hammasi rejada'
                : '${count(PlanHealth.behind)} ustoz rejadan orqada',
            icon: LucideIcons.clockAlert,
            tone: o.overdueGoals == 0 ? AmsTone.neutral : AmsTone.danger,
            actionLabel: o.overdueGoals == 0 ? null : "Orqadagilarni ko'rish",
            onAction: o.overdueGoals == 0
                ? null
                : () => onFilter(_Filter.behind),
          ),
          AmsKpiCard(
            label: 'Shu hafta suhbatlar',
            value: '${o.meetingsThisWeek}',
            caption: 'Mentor bilan rejali suhbat',
            icon: LucideIcons.messagesSquare,
            tone: AmsTone.accent,
          ),
        ]),
        gap,
        GrowthPanel(
          title: 'Rivojlanish rejalari',
          trailing: AmsMenuButton<_Filter>(
            label: 'Holat',
            value: filter == _Filter.all ? null : filter,
            options: const [_Filter.behind, _Filter.noGoals, _Filter.completed],
            optionLabel: (f) => switch (f) {
              _Filter.all => 'Hammasi',
              _Filter.behind => 'Orqada',
              _Filter.noGoals => "Maqsad yo'q",
              _Filter.completed => 'Bajarildi',
            },
            onChanged: (f) => onFilter(f ?? _Filter.all),
          ),
          padding: EdgeInsets.zero,
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(AmsSpace.s16),
                  child: AmsStateView(
                    kind: AmsStateKind.empty,
                    title: 'Mos reja topilmadi',
                    message: 'Boshqa holatni tanlang yoki filtrni tozalang.',
                    actionLabel: 'Filtrni tozalash',
                    onAction: () => onFilter(_Filter.all),
                  ),
                )
              : AmsTable(
                  columns: const [
                    AmsColumn('Ustoz', flex: 3),
                    AmsColumn('Mentor', flex: 2),
                    AmsColumn('Maqsadlar', flex: 2),
                    AmsColumn('Keyingi suhbat', flex: 2),
                    AmsColumn('Holat', flex: 2),
                    AmsColumn('', width: 70, end: true),
                  ],
                  rowKeys: [
                    for (final p in shown) ValueKey('plan-${p.teacherId}'),
                  ],
                  onRowTap: (i) =>
                      context.go(GrowthPaths.plan(shown[i].teacherId)),
                  rows: [
                    for (final p in shown)
                      [
                        PersonCell(initials: p.initials, name: p.teacherName),
                        Text(
                          p.plan.mentorName ?? '—',
                          overflow: TextOverflow.ellipsis,
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: AmsProgressBar(
                                value: p.progress,
                                tone: p.health(now) == PlanHealth.behind
                                    ? AmsTone.danger
                                    : AmsTone.brand,
                              ),
                            ),
                            const SizedBox(width: AmsSpace.s8),
                            Text('${p.done}/${p.total}'),
                          ],
                        ),
                        Text(
                          p.plan.nextMeeting == null
                              ? 'Belgilanmagan'
                              : UzFormat.date(p.plan.nextMeeting!),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: AmsBadge(
                            p.health(now).label,
                            tone: p.health(now).tone,
                          ),
                        ),
                        Text(
                          'Ochish',
                          style: context.style(
                            AmsText.bodySmallMedium,
                            color: context.ams.brandText,
                          ),
                        ),
                      ],
                  ],
                ),
        ),
        gap,
        const AmsAlert(
          tone: AmsTone.info,
          title: 'Maqsad dalil bilan tasdiqlanadi',
          body:
              "Ustoz o'z maqsadini o'zi tasdiqlay olmaydi. Tasdiqni mentor, "
              'metodist yoki akademik rahbar dalil izohi bilan beradi.',
        ),
      ],
    );
  }
}
