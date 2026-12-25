import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/load_cubit.dart';
import 'growth_widgets.dart';

/// "KPI": oxirgi oy balli, 6 oylik dinamika va yo'nalishlar ulushi.
class KpiTab extends StatelessWidget {
  const KpiTab({super.key});

  @override
  Widget build(BuildContext context) => LoadBuilder<KpiReport>(
    builder: (context, kpi) => GrowthList(
      onRefresh: () => context.read<LoadCubit<KpiReport>>().load(silent: true),
      children: [
        _Latest(kpi: kpi),
        if (kpi.months.isNotEmpty) ...[
          growthGap,
          GrowthSection(
            title: '6 oylik dinamika',
            child: AmsColumnChart(
              height: 180,
              minValue: 60,
              semanticLabel: 'KPI, oxirgi 6 oy',
              data: [
                for (final m in kpi.months.reversed.take(6).toList().reversed)
                  AmsBarDatum(
                    label: UzFormat.monthTitle(m.month).substring(0, 3),
                    value: m.score ?? 60,
                    valueLabel: m.score == null
                        ? '—'
                        : UzFormat.fixed1(m.score!),
                    tooltip:
                        '${kpiMonthLabel(m.month)}: ${kpiScoreLabel(m.score)}',
                  ),
              ],
            ),
          ),
        ],
        growthGap,
        _Components(kpi: kpi),
        growthGap,
        const AmsAlert(
          tone: AmsTone.info,
          title: "KPI o'zi qaror qilmaydi",
          body:
              "Ball daraja, mukofot yoki intizom bo'yicha qaror uchun faqat "
              "bitta dalil. Qarorni rahbar barcha ma'lumotni ko'rib qabul "
              'qiladi.',
        ),
      ],
    ),
  );
}

class _Latest extends StatelessWidget {
  const _Latest({required this.kpi});
  final KpiReport kpi;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final latest = kpi.latest;
    final score = latest?.score;
    final band = KpiBand.of(score);
    final delta = kpi.delta;
    return AmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            latest == null ? 'KPI' : '${kpiMonthLabel(latest.month)} KPI',
            style: context.style(AmsText.bodySmall, color: c.textSecondary),
          ),
          const SizedBox(height: AmsSpace.s4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  kpiScoreLabel(score),
                  key: const ValueKey('kpi-score'),
                  style: context.style(
                    score == null ? AmsText.h3 : AmsText.display,
                  ),
                ),
              ),
              const SizedBox(width: AmsSpace.s12),
              AmsBadge(band.label, tone: band.tone),
            ],
          ),
          if (delta != null) ...[
            const SizedBox(height: AmsSpace.s4),
            GrowthIconLine(
              icon: delta >= 0
                  ? LucideIcons.trendingUp
                  : LucideIcons.trendingDown,
              color: delta >= 0 ? c.successText : c.dangerText,
              text: "${UzFormat.signed(delta)} o'tgan oyga nisbatan",
            ),
          ],
          if (score == null) ...[
            const SizedBox(height: AmsSpace.s4),
            Text(
              "Ba'zi yo'nalishlar bo'yicha dalil hali yetarli emas.",
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _Components extends StatelessWidget {
  const _Components({required this.kpi});
  final KpiReport kpi;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final head = context.style(AmsText.captionStrong, color: c.textSecondary);
    final cell = context.style(AmsText.bodySmall);
    Widget row(List<Widget> cells, {bool divider = true}) => Container(
      padding: const EdgeInsets.symmetric(vertical: AmsSpace.s8),
      decoration: divider
          ? BoxDecoration(
              border: Border(top: BorderSide(color: c.borderDefault)),
            )
          : null,
      child: Row(
        children: [
          Expanded(flex: 5, child: cells[0]),
          for (final w in cells.skip(1)) Expanded(flex: 2, child: w),
        ],
      ),
    );
    Widget num(String v, TextStyle s) =>
        Text(v, textAlign: TextAlign.right, style: s);
    final total = kpi.total;
    return GrowthSection(
      title: "Yo'nalishlar",
      child: Column(
        children: [
          row(divider: false, [
            Text("Yo'nalish", style: head),
            num('Vazn', head),
            num('Ball', head),
            num('Hissa', head),
          ]),
          for (final comp in KpiComponent.values)
            row([
              Text(comp.label, style: cell),
              num('${comp.weight}%', cell),
              num(
                kpi.scores[comp] == null
                    ? '—'
                    : UzFormat.fixed1(kpi.scores[comp]!),
                cell,
              ),
              num(
                kpi.scores[comp] == null
                    ? '—'
                    : UzFormat.fixed1(comp.contribution(kpi.scores[comp]!)),
                cell,
              ),
            ]),
          row([
            Text('Jami', style: context.style(AmsText.label)),
            num('100%', context.style(AmsText.label)),
            const SizedBox.shrink(),
            num(kpiScoreLabel(total), context.style(AmsText.label)),
          ]),
        ],
      ),
    );
  }
}
