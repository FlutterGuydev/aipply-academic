import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import 'career_widgets.dart';

/// Kandidatning 14 kunlik rejasi: ikki haftalik kun panjarasi va tanlangan
/// kun tafsiloti (A video, B dars, C metodika, D test, tadbir).
class CandidatePlanCard extends StatefulWidget {
  const CandidatePlanCard({
    super.key,
    required this.agenda,
    required this.onChanged,
  });

  final StageAgenda agenda;
  final VoidCallback onChanged;

  @override
  State<CandidatePlanCard> createState() => _CandidatePlanCardState();
}

class _CandidatePlanCardState extends State<CandidatePlanCard> {
  late int _selected = widget.agenda.dayIndex.clamp(
    1,
    widget.agenda.plan.length,
  );

  @override
  Widget build(BuildContext context) {
    final a = widget.agenda;
    final plan = a.plan;
    final day = plan[_selected - 1];
    final c = context.ams;
    final done = plan.where((d) => d.state == PlanDayState.done).length;
    return AmsCard(
      key: const ValueKey('candidate-plan'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('14 kunlik reja', style: context.style(AmsText.h3)),
              ),
              Text(
                '$done/${plan.length} kun yopildi',
                style: context.style(AmsText.bodySmall, color: c.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s12),
          for (final (w, from) in [(1, 0), (2, 7)]) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: AmsSpace.s4),
              child: Text(
                '$w-hafta',
                style: context.style(AmsText.label, color: c.textSecondary),
              ),
            ),
            Row(
              children: [
                for (var i = from; i < from + 7 && i < plan.length; i++) ...[
                  if (i > from) const SizedBox(width: AmsSpace.s4),
                  Expanded(
                    child: _DayCell(
                      day: plan[i],
                      selected: plan[i].day == _selected,
                      onTap: () => setState(() => _selected = plan[i].day),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AmsSpace.s8),
          ],
          const _Legend(),
          const SizedBox(height: AmsSpace.s12),
          const Divider(height: 1),
          const SizedBox(height: AmsSpace.s12),
          _DayDetail(
            key: ValueKey('plan-detail-${day.day}'),
            agenda: a,
            day: day,
            onChanged: widget.onChanged,
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final CandidatePlanDay day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final tone = day.state.tone;
    final colors = c.tone(tone);
    final upcoming = day.state == PlanDayState.upcoming;
    return InkWell(
      key: ValueKey('plan-day-${day.day}'),
      onTap: onTap,
      borderRadius: AmsRadius.all(AmsRadius.control),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AmsSpace.s8),
        decoration: BoxDecoration(
          color: upcoming ? c.bgSurface : colors.bg,
          borderRadius: AmsRadius.all(AmsRadius.control),
          border: Border.all(
            color: selected ? c.brandPrimary : c.borderDefault,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              '${day.day}',
              style: context.style(
                AmsText.bodySmallMedium,
                color: upcoming ? c.textSecondary : colors.fg,
              ),
            ),
            const SizedBox(height: AmsSpace.s4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: AmsSegmentedProgress(
                done: day.doneCount,
                total: day.items.length,
                color: c.strong(
                  day.state == PlanDayState.past ? AmsTone.danger : tone,
                ),
                trackColor: c.borderDefault,
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 6,
              child: day.spec.event == null
                  ? null
                  : Icon(Icons.circle, size: 5, color: c.accentDefault),
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    Widget dot(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AmsSpace.s4),
        Text(
          label,
          style: context.style(AmsText.caption, color: c.textSecondary),
        ),
      ],
    );
    return Wrap(
      spacing: AmsSpace.s12,
      runSpacing: AmsSpace.s4,
      children: [
        dot(c.strong(AmsTone.success), 'Bajarildi'),
        dot(c.strong(AmsTone.brand), 'Bugun'),
        dot(c.strong(AmsTone.danger), 'Qolgan'),
        dot(c.accentDefault, 'Tadbir'),
      ],
    );
  }
}

class _DayDetail extends StatelessWidget {
  const _DayDetail({
    super.key,
    required this.agenda,
    required this.day,
    required this.onChanged,
  });

  final StageAgenda agenda;
  final CandidatePlanDay day;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final s = day.spec;
    final openable = day.state != PlanDayState.upcoming;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${s.day}-kun · ${_date(day.date)}',
                style: context.style(AmsText.bodySmallMedium),
              ),
            ),
            AmsBadge(day.state.label, tone: day.state.tone),
          ],
        ),
        const SizedBox(height: AmsSpace.s4),
        Text(
          'KS videolari shu kun oxirida: ${s.day}/${StageCatalog.ksParts} · '
          '${s.ksPercent}%',
          style: context.style(AmsText.caption, color: c.textSecondary),
        ),
        const SizedBox(height: AmsSpace.s8),
        for (final i in day.items)
          AmsListRow(
            key: ValueKey('plan-item-${i.id}'),
            icon: i.isDone ? LucideIcons.circleCheck : i.kind.icon,
            iconTone: i.isDone
                ? AmsTone.success
                : openable
                ? AmsTone.brand
                : AmsTone.neutral,
            title: i.title,
            subtitle: i.detail,
            dense: true,
            badge: openable ? AmsBadge(i.statusLabel, tone: i.tone) : null,
            onTap: openable
                ? () => openAgendaItem(context, agenda, i, onChanged: onChanged)
                : null,
          ),
        if (s.event case final e?)
          AmsListRow(
            key: ValueKey('plan-event-${s.day}'),
            icon: LucideIcons.calendarClock,
            iconTone: AmsTone.accent,
            title: 'Tadbir',
            subtitle: e,
            dense: true,
          ),
      ],
    );
  }

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.'
      '${d.month.toString().padLeft(2, '0')}.${d.year}';
}

/// Kandidatlikdan o'tish mezonlari: KS 100%, test o'rtachasi, 28 soat,
/// mini-dars bahosi va rahbar qarori.
class CandidateCriteriaCard extends StatelessWidget {
  const CandidateCriteriaCard({super.key, required this.criteria});
  final List<CandidateCriterion> criteria;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final met = criteria.where((x) => x.met).length;
    return AmsCard(
      key: const ValueKey('career-criteria'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AmsRing(
                value: criteria.isEmpty ? 0 : met / criteria.length,
                size: 56,
                stroke: 6,
                label: '$met/${criteria.length}',
                tone: met == criteria.length ? AmsTone.success : AmsTone.brand,
              ),
              const SizedBox(width: AmsSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("O'tish mezonlari", style: context.style(AmsText.h3)),
                    const SizedBox(height: 2),
                    Text(
                      'Assistent etapiga o\'tish uchun barchasi bajarilishi '
                      'kerak',
                      style: context.style(
                        AmsText.bodySmall,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          for (final x in criteria) ...[
            const SizedBox(height: AmsSpace.s12),
            Row(
              key: ValueKey('criterion-${x.kind.name}'),
              children: [
                Icon(
                  x.met ? LucideIcons.circleCheck : LucideIcons.circle,
                  size: 16,
                  color: x.met ? c.successText : c.borderStrong,
                ),
                const SizedBox(width: AmsSpace.s8),
                Expanded(
                  child: Text(
                    x.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.style(AmsText.body),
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
            if (x.kind != CandidateCriterionKind.leadDecision) ...[
              const SizedBox(height: AmsSpace.s4),
              AmsProgressBar(value: x.ratio, tone: x.tone),
            ],
          ],
        ],
      ),
    );
  }
}
