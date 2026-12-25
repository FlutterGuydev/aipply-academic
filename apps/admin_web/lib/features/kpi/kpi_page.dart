import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../quality/quality_common.dart';
import '../shell/shell_cubit.dart';
import 'kpi_cubit.dart';
import 'kpi_dialogs.dart';

/// KPI: ball, izoh, tarix.
class KpiPage extends StatelessWidget {
  const KpiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branchId = context.read<ShellCubit>().state.branchId;
    return BlocProvider(
      create: (_) =>
          KpiCubit(GetIt.I(), GetIt.I(), GetIt.I(), branchId: branchId)..load(),
      child: BlocListener<ShellCubit, ShellState>(
        listenWhen: (a, b) => a.branchId != b.branchId,
        listener: (context, s) =>
            context.read<KpiCubit>().setBranch(s.branchId),
        child: const _View(),
      ),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) => BlocBuilder<KpiCubit, KpiState>(
    builder: (context, s) {
      final o = s.overview;
      return ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          ModuleHeader(
            title: 'KPI',
            subtitle: o == null
                ? 'Ball, izoh, tarix'
                : '${kpiMonthLabel(o.selected.month)} natijalari, '
                      '${o.selected.inBranch(s.branchId).length} ustoz',
            actions: [if (o != null) _MonthSwitcher(state: s)],
          ),
          const SizedBox(height: AmsSpace.s20),
          if (s.loading && o == null)
            const ListPageSkeleton()
          else if (s.failure != null && o == null)
            failureView(s.failure!, context.read<KpiCubit>().load)
          else if (o != null) ...[
            _Cards(month: o.selected, branchId: s.branchId),
            const SizedBox(height: AmsSpace.s20),
            AmsTabBar(
              tabs: ['Natijalar', 'Vaznlar', "E'tirozlar · ${s.openAppeals}"],
              index: s.tab.index,
              onChanged: (i) =>
                  context.read<KpiCubit>().setTab(KpiTab.values[i]),
            ),
            const SizedBox(height: AmsSpace.s16),
            switch (s.tab) {
              KpiTab.results => _Results(state: s),
              KpiTab.weights => _Weights(settings: s.settings!),
              KpiTab.appeals => _Appeals(appeals: s.appeals),
            },
          ],
        ],
      );
    },
  );
}

class _MonthSwitcher extends StatelessWidget {
  const _MonthSwitcher({required this.state});
  final KpiState state;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final o = state.overview!;
    final i = o.months.indexOf(o.selected.month);
    final cubit = context.read<KpiCubit>();
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: c.bgSurface,
        border: Border.all(color: c.borderStrong),
        borderRadius: AmsRadius.all(AmsRadius.control),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const ValueKey('kpi-prev'),
            tooltip: 'Oldingi oy',
            icon: const Icon(LucideIcons.chevronLeft, size: 18),
            onPressed: i > 0 && !state.monthLoading
                ? () => cubit.shiftMonth(-1)
                : null,
          ),
          SizedBox(
            width: 120,
            child: Text(
              kpiMonthLabel(o.selected.month),
              key: const ValueKey('kpi-month'),
              textAlign: TextAlign.center,
              style: context.style(AmsText.label),
            ),
          ),
          IconButton(
            key: const ValueKey('kpi-next'),
            tooltip: 'Keyingi oy',
            icon: const Icon(LucideIcons.chevronRight, size: 18),
            onPressed: i < o.months.length - 1 && !state.monthLoading
                ? () => cubit.shiftMonth(1)
                : null,
          ),
        ],
      ),
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards({required this.month, required this.branchId});
  final KpiMonth month;
  final String? branchId;

  @override
  Widget build(BuildContext context) {
    final rows = month.inBranch(branchId);
    final avg = month.average(branchId);
    final prev = [
      for (final r in rows)
        if (r.total != null && r.previousTotal != null) r.previousTotal!,
    ];
    final prevAvg = prev.isEmpty
        ? null
        : prev.reduce((a, b) => a + b) / prev.length;
    return cardRow([
      AmsKpiCard(
        label: "O'rtacha KPI",
        value: avg == null ? '–' : UzFormat.fixed1(avg),
        caption: avg == null || prevAvg == null
            ? "Ma'lumot yetarli emas"
            : "O'tgan oyga nisbatan ${UzFormat.signed(((avg - prevAvg) * 10).roundToDouble() / 10)}",
        icon: LucideIcons.gauge,
      ),
      AmsKpiCard(
        label: "A'lo natija",
        value: '${month.count(KpiBand.excellent, branchId)}',
        caption: '${UzFormat.decimal(KpiBand.excellentFrom)} va undan yuqori',
        icon: LucideIcons.trophy,
        tone: AmsTone.success,
      ),
      AmsKpiCard(
        label: 'Xavf ostida',
        value: '${month.count(KpiBand.risk, branchId)}',
        caption:
            '${UzFormat.decimal(KpiBand.riskBelow)} dan past — suhbat kerak',
        icon: LucideIcons.triangleAlert,
        tone: AmsTone.danger,
      ),
      AmsKpiCard(
        label: "Kam ma'lumot",
        value: '${month.count(KpiBand.insufficient, branchId)}',
        caption: 'Ball hisoblanmaydi',
        icon: LucideIcons.circleHelp,
        tone: AmsTone.neutral,
      ),
    ]);
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.state});
  final KpiState state;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final month = state.overview!.selected;
    final rows = month.inBranch(state.branchId);
    if (rows.isEmpty) {
      return const AmsStateView(
        kind: AmsStateKind.empty,
        title: "Bu filialda KPI natijasi yo'q",
        message: 'Oy yakunlangach, ustozlar natijasi shu yerda chiqadi.',
      );
    }
    String score(TeacherKpiRow r, KpiComponent comp) {
      final v = r.scores[comp];
      return v == null ? '–' : UzFormat.decimal(v);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AmsAlert(
          tone: AmsTone.info,
          title: 'KPI o\'zi qaror qilmaydi',
          body:
              'Ball suhbat va rivojlanish rejasi uchun asos bo\'ladi. Daraja '
              'yoki chora bo\'yicha qarorni rahbar qabul qiladi.',
        ),
        const SizedBox(height: AmsSpace.s16),
        Opacity(
          opacity: state.monthLoading ? 0.5 : 1,
          child: TablePanel(
            child: AmsTable(
              minWidth: 1080,
              columns: [
                const AmsColumn('Ustoz', flex: 3),
                for (final comp in KpiComponent.values)
                  AmsColumn(
                    '${comp.shortLabel} ${month.weights.of(comp)}%',
                    width: 104,
                    end: true,
                  ),
                const AmsColumn('KPI', width: 90, end: true),
                const AmsColumn("O'zgarish", width: 84, end: true),
                const AmsColumn('Baho', width: 120),
              ],
              rowKeys: [for (final r in rows) ValueKey('kpi-${r.teacherId}')],
              onRowTap: (i) => showKpiTeacherDrawer(context, rows[i], month),
              rows: [
                for (final r in rows)
                  [
                    PersonCell(name: r.name, caption: r.level.label),
                    for (final comp in KpiComponent.values)
                      Text(score(r, comp)),
                    Text(
                      kpiScoreLabel(r.total),
                      style: r.total == null
                          ? context.style(
                              AmsText.caption,
                              color: c.textSecondary,
                            )
                          : context.style(AmsText.label),
                    ),
                    Text(
                      r.delta == null ? '–' : UzFormat.signed(r.delta!),
                      style: context.style(
                        AmsText.bodySmallMedium,
                        color: r.delta == null
                            ? c.textSecondary
                            : r.delta! >= 0
                            ? c.successText
                            : c.dangerText,
                      ),
                    ),
                    Wrap(
                      spacing: 4,
                      children: [
                        AmsBadge(r.band.label, tone: r.band.tone),
                        if (r.openAppeals > 0)
                          const AmsBadge("E'tiroz", tone: AmsTone.warning),
                      ],
                    ),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Weights extends StatelessWidget {
  const _Weights({required this.settings});
  final KpiSettings settings;

  Future<void> _after(
    BuildContext context,
    Future<bool?> action,
    String message,
  ) async {
    final ok = await action;
    if (ok != true || !context.mounted) return;
    showAmsToast(context, message);
    await context.read<KpiCubit>().load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final user = context.read<SessionCubit>().user!;
    final s = settings;
    final pending = s.pending;
    final upcoming = s.upcoming;

    final current = OnbPanel(
      title: 'Amaldagi vaznlar',
      trailing: user.role.canProposeKpiWeights
          ? AmsButton(
              key: const ValueKey('kpi-propose'),
              label: 'Yangi taklif',
              icon: LucideIcons.slidersHorizontal,
              variant: AmsButtonVariant.secondary,
              onPressed: pending != null
                  ? null
                  : () => _after(
                      context,
                      showProposeWeightsModal(
                        context,
                        base: upcoming?.weights ?? s.current,
                        effectiveFrom: s.nextMonth,
                      ),
                      'Taklif akademik rahbarga yuborildi',
                    ),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final comp in KpiComponent.values)
            KeyValueRow(comp.label, '${s.current.of(comp)}%'),
          const Divider(),
          Text(
            'Hissa = Ball × Vazn. KPI — hissalar yig\'indisi. Ball yetishmasa '
            '"Kam ma\'lumot" deb ko\'rsatiladi.',
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
          if (pending != null && user.role.canProposeKpiWeights) ...[
            gap,
            Text(
              "Ko'rib chiqilayotgan taklif bor — yangisi undan keyin kiritiladi.",
              style: context.style(AmsText.caption, color: c.warningText),
            ),
          ],
        ],
      ),
    );

    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (upcoming != null) ...[
          AmsAlert(
            tone: AmsTone.success,
            title:
                '${kpiMonthLabel(upcoming.effectiveFrom)} dan yangi vaznlar amal qiladi',
            body: [
              for (final comp in KpiComponent.values)
                '${comp.label} ${upcoming.weights.of(comp)}%',
            ].join(', '),
          ),
          gap,
        ],
        if (pending != null) ...[
          OnbPanel(
            key: const ValueKey('kpi-pending'),
            title: '${kpiMonthLabel(pending.effectiveFrom)} uchun taklif',
            trailing: AmsBadge(pending.status.label, tone: pending.status.tone),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AmsTable(
                  minWidth: 320,
                  columns: const [
                    AmsColumn("Yo'nalish", flex: 3),
                    AmsColumn('Hozir', width: 64, end: true),
                    AmsColumn('Taklif', width: 64, end: true),
                  ],
                  rows: [
                    for (final comp in KpiComponent.values)
                      [
                        Text(comp.label),
                        Text('${s.current.of(comp)}%'),
                        Text(
                          '${pending.weights.of(comp)}%',
                          style: context.style(
                            AmsText.label,
                            color:
                                pending.weights.of(comp) != s.current.of(comp)
                                ? c.brandText
                                : null,
                          ),
                        ),
                      ],
                  ],
                ),
                gap,
                Text(
                  '${pending.proposedByName}, ${UzFormat.dateTime(pending.proposedAt)}',
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
                if (pending.note != null) ...[
                  const SizedBox(height: AmsSpace.s4),
                  Text(
                    '«${pending.note}»',
                    style: context.style(AmsText.bodySmall),
                  ),
                ],
                gap,
                if (user.role.canDecideKpiWeights)
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: AmsSpace.s12,
                    runSpacing: AmsSpace.s8,
                    children: [
                      AmsButton(
                        key: const ValueKey('kpi-reject'),
                        label: 'Rad etish',
                        variant: AmsButtonVariant.secondary,
                        onPressed: () => _after(
                          context,
                          showRejectWeightsModal(context, pending),
                          'Taklif rad etildi',
                        ),
                      ),
                      AmsButton(
                        key: const ValueKey('kpi-approve'),
                        label: 'Tasdiqlash',
                        onPressed: () => _after(
                          context,
                          approveWeights(context, pending),
                          '${kpiMonthLabel(pending.effectiveFrom)} dan yangi vaznlar amal qiladi',
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    'Akademik rahbar tasdiqlaydi.',
                    style: context.style(
                      AmsText.caption,
                      color: c.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          gap,
        ],
        OnbPanel(
          title: 'Takliflar tarixi',
          child: s.history.isEmpty
              ? Text(
                  "Hali taklif bo'lmagan.",
                  style: context.style(AmsText.bodySmall),
                )
              : Column(
                  children: [
                    for (final p in s.history)
                      AmsListRow(
                        icon: p.status == KpiProposalStatus.approved
                            ? LucideIcons.circleCheck
                            : LucideIcons.circleX,
                        iconTone: p.status.tone,
                        dense: true,
                        title:
                            '${kpiMonthLabel(p.effectiveFrom)} dan: ${[for (final comp in KpiComponent.values) p.weights.of(comp)].join('/')}',
                        subtitle: [
                          p.proposedByName,
                          if (p.decidedByName != null)
                            '${p.status.label.toLowerCase()}: ${p.decidedByName}',
                          ?p.decisionComment,
                        ].join(' · '),
                        badge: AmsBadge(p.status.label, tone: p.status.tone),
                      ),
                  ],
                ),
        ),
      ],
    );

    return pairLayout(current, side, flexA: 2, flexB: 3);
  }
}

class _Appeals extends StatelessWidget {
  const _Appeals({required this.appeals});
  final List<KpiAppeal> appeals;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final branchId = context.read<KpiCubit>().state.branchId;
    final branchOf = {
      for (final r in context.read<KpiCubit>().state.overview!.selected.rows)
        r.teacherId: r.branchId,
    };
    final rows = [
      for (final a in appeals)
        if (branchId == null || (branchOf[a.teacherId] ?? branchId) == branchId)
          a,
    ];
    if (rows.isEmpty) {
      return const AmsStateView(
        kind: AmsStateKind.empty,
        title: "E'tiroz yo'q",
        message: "Ustozlar KPI bo'yicha e'tiroz bildirsa, shu yerda chiqadi.",
      );
    }
    return TablePanel(
      child: AmsTable(
        minWidth: 900,
        columns: const [
          AmsColumn('Ustoz', flex: 3),
          AmsColumn('Oy', width: 130),
          AmsColumn("Yo'nalish", flex: 2),
          AmsColumn('Ball', width: 90),
          AmsColumn('Topshirilgan', width: 120),
          AmsColumn('Holat', width: 140),
          AmsColumn('', width: 100, end: true),
        ],
        rowKeys: [for (final a in rows) ValueKey('kpi-appeal-${a.id}')],
        onRowTap: (i) async {
          final ok = await showKpiAppealDrawer(context, rows[i]);
          if (ok == true && context.mounted) {
            showAmsToast(context, "E'tiroz ko'rib chiqildi");
            await context.read<KpiCubit>().load(silent: true);
          }
        },
        rows: [
          for (final a in rows)
            [
              PersonCell(name: a.teacherName),
              Text(kpiMonthLabel(a.month)),
              Text(a.component.label),
              Text(
                a.newScore == null
                    ? UzFormat.decimal(a.currentScore)
                    : '${UzFormat.decimal(a.currentScore)} → ${UzFormat.decimal(a.newScore!)}',
              ),
              Text(UzFormat.date(a.filedAt)),
              AmsBadge(a.status.label, tone: a.status.tone),
              Text(
                a.isOpen ? "Ko'rib chiqish" : 'Ochish',
                style: context.style(AmsText.label, color: c.brandText),
              ),
            ],
        ],
      ),
    );
  }
}
