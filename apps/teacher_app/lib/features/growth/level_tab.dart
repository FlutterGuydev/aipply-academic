import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/load_cubit.dart';
import 'growth_widgets.dart';

/// "Daraja": hozirgi daraja, ariza holati (tavsiyalar, talablar) va daraja
/// yo'li. Ustoz faqat ko'radi — qaror admin panelda.
class LevelTab extends StatelessWidget {
  const LevelTab({super.key});

  @override
  Widget build(BuildContext context) => LoadBuilder<MyLevel>(
    builder: (context, level) => GrowthList(
      onRefresh: () => context.read<LoadCubit<MyLevel>>().load(silent: true),
      children: [
        _CurrentLevel(level: level),
        if (level.application case final a?) ...[
          growthGap,
          _ApplicationCard(application: a),
        ],
        growthGap,
        _LevelPath(steps: level.steps),
      ],
    ),
  );
}

class _CurrentLevel extends StatelessWidget {
  const _CurrentLevel({required this.level});
  final MyLevel level;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final next = level.next;
    return AmsCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: c.brandSubtle,
              borderRadius: AmsRadius.all(AmsRadius.card),
            ),
            child: Icon(LucideIcons.award, color: c.brandText),
          ),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${level.current.rank}-daraja',
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
                Text(
                  level.current.label,
                  key: const ValueKey('growth-level'),
                  style: context.style(AmsText.h2),
                ),
                Text(
                  [
                    '${UzFormat.date(level.since)} dan',
                    if (next != null) 'keyingisi: ${next.level.label}',
                  ].join(' · '),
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
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.application});
  final PromotionApplication application;

  @override
  Widget build(BuildContext context) {
    final a = application;
    final c = context.ams;
    return GrowthSection(
      title: 'Ariza: ${a.target.label}',
      trailing: AmsBadge(
        a.stage.label,
        tone: a.stage.tone,
        key: const ValueKey('application-stage'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GrowthIconLine(
            icon: LucideIcons.calendar,
            text: 'Yuborilgan: ${UzFormat.dateTime(a.submittedAt)}',
          ),
          const SizedBox(height: AmsSpace.s12),
          if (_alert(a) case final alert?) ...[
            alert,
            const SizedBox(height: AmsSpace.s12),
          ],
          Text(
            'Tavsiyalar · ${a.positive}/'
            '${PromotionApplication.requiredRecommendations}',
            key: const ValueKey('application-recommendations'),
            style: context.style(AmsText.label),
          ),
          const SizedBox(height: AmsSpace.s6),
          if (a.evaluators.isEmpty)
            Text(
              'Baholovchi hali biriktirilmagan.',
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
          for (final e in a.evaluators)
            Padding(
              padding: const EdgeInsets.only(bottom: AmsSpace.s8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.name,
                          style: context.style(AmsText.bodySmallMedium),
                        ),
                        Text(
                          e.position,
                          style: context.style(
                            AmsText.caption,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AmsSpace.s8),
                  AmsBadge(e.verdict.label, tone: e.verdict.tone),
                ],
              ),
            ),
          const SizedBox(height: AmsSpace.s8),
          Text(
            'Talablar · ${a.requirementsMet}/${a.requirements.length} bajarildi',
            style: context.style(AmsText.label),
          ),
          const SizedBox(height: AmsSpace.s8),
          for (final r in a.requirements) _Requirement(requirement: r),
        ],
      ),
    );
  }

  Widget? _alert(PromotionApplication a) => switch (a.stage) {
    PromotionStage.approved => AmsAlert(
      tone: AmsTone.success,
      title: '${a.target.label} darajasi tasdiqlandi',
      body: [
        ?a.decidedByName,
        if (a.decidedAt case final d?) UzFormat.date(d),
      ].join(', '),
    ),
    PromotionStage.rejected => AmsAlert(
      tone: AmsTone.danger,
      title: 'Ariza rad etildi',
      body: [
        ?a.decisionNote,
        if (a.reapplyFrom case final d?)
          'Qayta ariza: ${UzFormat.date(d)} dan.',
      ].join('\n'),
    ),
    PromotionStage.awaitingDecision => const AmsAlert(
      tone: AmsTone.info,
      title: 'Akademik rahbar qarori kutilmoqda',
      body: 'Kerakli tavsiyalar olindi. Qaror haqida bildirishnoma keladi.',
    ),
    PromotionStage.review => null,
  };
}

class _Requirement extends StatelessWidget {
  const _Requirement({required this.requirement});
  final PromotionRequirement requirement;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final r = requirement;
    return Padding(
      padding: const EdgeInsets.only(bottom: AmsSpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              r.met ? LucideIcons.circleCheck : LucideIcons.circle,
              size: 16,
              color: r.met ? c.successText : c.textSecondary,
            ),
          ),
          const SizedBox(width: AmsSpace.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title, style: context.style(AmsText.bodySmallMedium)),
                Text(
                  r.evidence,
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelPath extends StatelessWidget {
  const _LevelPath({required this.steps});
  final List<LevelStep> steps;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return GrowthSection(
      title: "Daraja yo'li",
      child: Column(
        children: [
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.only(bottom: AmsSpace.s12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: c.tone(s.state.tone).bg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      switch (s.state) {
                        LevelStepState.completed => LucideIcons.check,
                        LevelStepState.current => LucideIcons.star,
                        LevelStepState.next => LucideIcons.arrowUp,
                        LevelStepState.locked => LucideIcons.lock,
                      },
                      size: 14,
                      color: c.tone(s.state.tone).fg,
                    ),
                  ),
                  const SizedBox(width: AmsSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.level.rank}. ${s.level.label}',
                          style: context.style(
                            s.state == LevelStepState.current
                                ? AmsText.label
                                : AmsText.bodySmallMedium,
                          ),
                        ),
                        if (_details(s) case final d?)
                          Text(
                            d,
                            style: context.style(
                              AmsText.caption,
                              color: c.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AmsSpace.s8),
                  AmsBadge(s.state.label, tone: s.state.tone),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String? _details(LevelStep s) {
    final m = s.milestone;
    final parts = [
      if (m != null)
        m.to == null
            ? '${UzFormat.date(m.from)} dan'
            : '${UzFormat.date(m.from)} – ${UzFormat.date(m.to!)}',
      ?m?.note,
      if (s.application case final a?)
        'Ariza: ${a.recommendations}/${LevelApplication.requiredRecommendations} '
            'tavsiya',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
