import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/load_cubit.dart';
import 'growth_widgets.dart';

typedef _Cases = LoadCubit<List<DisciplineCase>>;

/// "Intizom": ustozning ishlari. Tushuntirish so'ralganda — muddat ichida
/// yozadi; qarordan keyin 5 ish kuni ichida e'tiroz bildiradi.
class DisciplineCasesTab extends StatelessWidget {
  const DisciplineCasesTab({super.key});

  @override
  Widget build(BuildContext context) => LoadBuilder<List<DisciplineCase>>(
    builder: (context, list) {
      final now = GetIt.I<Clock>().now();
      return GrowthList(
        onRefresh: () => context.read<_Cases>().load(silent: true),
        children: [
          const AmsAlert(
            tone: AmsTone.info,
            title: "Chora KPI ga avtomatik ta'sir qilmaydi",
            body:
                "Har bir ishda tushuntirish yozish va qarorga e'tiroz "
                'bildirish huquqingiz bor.',
          ),
          growthGap,
          if (list.isEmpty)
            const AmsStateView(
              kind: AmsStateKind.success,
              title: "Intizom ishi yo'q",
              message: "Sizga nisbatan ochilgan ish yo'q.",
            ),
          for (final c in list) ...[
            _CaseCard(item: c, now: now),
            const SizedBox(height: AmsSpace.s8),
          ],
        ],
      );
    },
  );
}

/// Ustozdan javob kutilyaptimi: kartada ko'rsatiladigan qisqa izoh.
String? _actionHint(DisciplineCase c, DateTime now) => switch (c.status) {
  DisciplineStatus.explanationRequested when !c.explanationOverdue(now) =>
    c.explanationDue == null
        ? 'Tushuntirish yozing'
        : 'Tushuntirish: ${UzFormat.dateTime(c.explanationDue!)} gacha',
  DisciplineStatus.decided when c.appealOpen(now) =>
    "E'tiroz: ${UzFormat.dateTime(c.appealDue!)} gacha",
  _ => null,
};

class _CaseCard extends StatelessWidget {
  const _CaseCard({required this.item, required this.now});
  final DisciplineCase item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final hint = _actionHint(item, now);
    return AmsCard(
      key: ValueKey('case-${item.id}'),
      onTap: () => _open(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(item.type.icon, size: 18, color: c.brandText),
              const SizedBox(width: AmsSpace.s8),
              Expanded(
                child: Text(
                  item.type.label,
                  style: context.style(AmsText.label),
                ),
              ),
              AmsBadge(
                item.status.label,
                tone: item.status.tone,
                key: ValueKey('case-status-${item.id}'),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s6),
          Text(
            item.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.style(AmsText.bodySmall, color: c.textSecondary),
          ),
          if (item.measure case final m?) ...[
            const SizedBox(height: AmsSpace.s6),
            Align(
              alignment: Alignment.centerLeft,
              child: AmsBadge(m.label, tone: m.tone),
            ),
          ],
          if (hint != null) ...[
            const SizedBox(height: AmsSpace.s8),
            GrowthIconLine(
              icon: LucideIcons.clock,
              color: c.warningText,
              text: hint,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final cases = context.read<_Cases>();
    final message = await showGrowthSheet<String>(
      context,
      (_) => _CaseSheet(item: item, user: context.read<SessionCubit>().user!),
    );
    if (message == null || !context.mounted) return;
    cases.load(silent: true);
    showAmsToast(context, message);
  }
}

class _CaseSheet extends StatelessWidget {
  const _CaseSheet({required this.item, required this.user});
  final DisciplineCase item;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final d = item;
    final now = GetIt.I<Clock>().now();
    return GrowthSheetBody(
      title: d.type.label,
      subtitle: 'Hodisa: ${UzFormat.date(d.incidentDate)}',
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AmsBadge(
            d.status.label,
            tone: d.status.tone,
            key: const ValueKey('case-sheet-status'),
          ),
        ),
        const SizedBox(height: AmsSpace.s12),
        Text(d.description, style: context.style(AmsText.body)),
        if (d.explanation case final e?) ...[
          const SizedBox(height: AmsSpace.s16),
          Text('Tushuntirish', style: context.style(AmsText.label)),
          const SizedBox(height: AmsSpace.s4),
          Text(e, style: context.style(AmsText.bodySmall)),
        ],
        if (d.measure case final m?) ...[
          const SizedBox(height: AmsSpace.s16),
          Text('Qaror', style: context.style(AmsText.label)),
          const SizedBox(height: AmsSpace.s6),
          Align(
            alignment: Alignment.centerLeft,
            child: AmsBadge(
              d.measureCancelled ? "${m.label} — bekor qilingan" : m.label,
              tone: d.measureCancelled ? AmsTone.neutral : m.tone,
            ),
          ),
          if (d.decisionNote case final n?) ...[
            const SizedBox(height: AmsSpace.s6),
            Text(n, style: context.style(AmsText.bodySmall)),
          ],
        ],
        const SizedBox(height: AmsSpace.s16),
        ..._action(context, d, now),
        const SizedBox(height: AmsSpace.s16),
        Text('Tarix', style: context.style(AmsText.label)),
        const SizedBox(height: AmsSpace.s8),
        for (final e in d.history.reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: AmsSpace.s8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(e.kind.icon, size: 16, color: c.tone(e.kind.tone).fg),
                const SizedBox(width: AmsSpace.s8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.kind.label,
                        style: context.style(AmsText.bodySmallMedium),
                      ),
                      Text(
                        '${UzFormat.dateTime(e.at)} · ${e.byName}',
                        style: context.style(
                          AmsText.caption,
                          color: c.textSecondary,
                        ),
                      ),
                      if (e.comment case final cm?)
                        Text(cm, style: context.style(AmsText.bodySmall)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _action(BuildContext context, DisciplineCase d, DateTime now) {
    switch (d.status) {
      case DisciplineStatus.explanationRequested:
        if (d.explanationOverdue(now)) {
          return const [
            AmsAlert(
              tone: AmsTone.danger,
              title: "Tushuntirish muddati o'tdi",
              body:
                  'Qaror menejer tomonidan mavjud dalillar asosida qabul '
                  'qilinadi.',
            ),
          ];
        }
        return [
          if (d.explanationDue case final due?)
            GrowthIconLine(
              icon: LucideIcons.clock,
              color: context.ams.warningText,
              text: 'Muddat: ${UzFormat.dateTime(due)} gacha',
            ),
          const SizedBox(height: AmsSpace.s12),
          GrowthTextForm<DisciplineCase>(
            fieldKey: 'case-explanation-text',
            submitKey: 'case-explanation-send',
            field: SubmitOwnExplanation.field,
            label: 'Tushuntirishingiz',
            hint: "Nima bo'lganini va sababini yozing",
            helper: 'Kamida ${SubmitOwnExplanation.min} belgi',
            submitLabel: 'Tushuntirishni yuborish',
            submit: (text) =>
                GetIt.I<SubmitOwnExplanation>()(d.id, text, by: user),
            onDone: (_) => Navigator.of(context).pop('Tushuntirish yuborildi'),
          ),
        ];
      case DisciplineStatus.decided when d.measure == DisciplineMeasure.none:
        return const [
          AmsAlert(
            tone: AmsTone.success,
            title: "Chora qo'llanmadi",
            body: "\"Chora yo'q\" qaroriga e'tiroz bildirilmaydi.",
          ),
        ];
      case DisciplineStatus.decided when d.appealOpen(now):
        return [
          GrowthIconLine(
            icon: LucideIcons.clock,
            color: context.ams.warningText,
            text: "E'tiroz muddati: ${UzFormat.dateTime(d.appealDue!)} gacha",
          ),
          const SizedBox(height: AmsSpace.s12),
          GrowthTextForm<DisciplineCase>(
            fieldKey: 'case-appeal-text',
            submitKey: 'case-appeal-send',
            field: AppealOwnDecision.field,
            label: "E'tiroz",
            hint: 'Qarorga nima uchun qarshi ekaningizni yozing',
            helper:
                'Kamida ${AppealOwnDecision.min} belgi. Akademik rahbar '
                "ko'rib chiqadi.",
            submitLabel: "E'tirozni yuborish",
            submit: (text) =>
                GetIt.I<AppealOwnDecision>()(d.id, text, by: user),
            onDone: (_) => Navigator.of(context).pop("E'tiroz yuborildi"),
          ),
        ];
      case DisciplineStatus.decided:
        return const [
          AmsAlert(
            tone: AmsTone.neutral,
            title: "E'tiroz muddati o'tgan",
            body:
                "Qarordan keyin ${DisciplineCase.appealWorkDays} ish kuni "
                "ichida e'tiroz bildiriladi.",
          ),
        ];
      case DisciplineStatus.appealed:
        return [
          AmsAlert(
            tone: AmsTone.warning,
            title: "E'tiroz ko'rib chiqilmoqda",
            body: d.appealNote,
          ),
        ];
      case DisciplineStatus.opened:
        return const [
          AmsAlert(
            tone: AmsTone.info,
            title: "Ish ochildi",
            body: "Tushuntirish so'ralsa, bildirishnoma keladi.",
          ),
        ];
      case DisciplineStatus.explanationReceived:
        return const [
          AmsAlert(
            tone: AmsTone.info,
            title: 'Tushuntirish olindi',
            body: 'Qaror haqida bildirishnoma keladi.',
          ),
        ];
      case DisciplineStatus.closed:
        return const [];
    }
  }
}
