import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/load_cubit.dart';
import 'growth_widgets.dart';

typedef _Evaluations = LoadCubit<List<Observation>>;

/// "Baholashlar": sifat nazorati natijalari. "Yangi natija"ni ustoz qabul
/// qiladi yoki muddat ichida e'tiroz bildiradi (admin › E'tirozlar).
class EvaluationsTab extends StatelessWidget {
  const EvaluationsTab({super.key});

  @override
  Widget build(BuildContext context) => LoadBuilder<List<Observation>>(
    builder: (context, list) => GrowthList(
      onRefresh: () => context.read<_Evaluations>().load(silent: true),
      children: [
        if (list.isEmpty)
          const AmsStateView(
            kind: AmsStateKind.empty,
            title: "Baholash yo'q",
            message: 'Dars kuzatuvi natijalari shu yerda chiqadi.',
          ),
        for (final o in list) ...[
          _EvaluationCard(observation: o),
          const SizedBox(height: AmsSpace.s8),
        ],
      ],
    ),
  );
}

class _EvaluationCard extends StatelessWidget {
  const _EvaluationCard({required this.observation});
  final Observation observation;

  @override
  Widget build(BuildContext context) {
    final o = observation;
    final c = context.ams;
    return AmsCard(
      key: ValueKey('evaluation-${o.id}'),
      onTap: () => _open(context),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Column(
              children: [
                Text(
                  o.score?.toString() ?? '—',
                  style: context.style(AmsText.h2, color: c.brandText),
                ),
                Text(
                  'ball',
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${o.groupCode}, ${o.lessonNumber}-dars',
                  style: context.style(AmsText.label),
                ),
                Text(
                  '${UzFormat.date(o.scheduledAt)} · ${o.evaluatorName}',
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
                const SizedBox(height: AmsSpace.s6),
                AmsBadge(
                  o.status.label,
                  tone: o.status.tone,
                  key: ValueKey('evaluation-status-${o.id}'),
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, size: 18, color: c.textSecondary),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final list = context.read<_Evaluations>();
    final message = await showGrowthSheet<String>(
      context,
      (_) => _EvaluationSheet(
        observation: observation,
        user: context.read<SessionCubit>().user!,
      ),
    );
    if (message == null || !context.mounted) return;
    list.load(silent: true);
    showAmsToast(context, message);
  }
}

/// Natija tafsiloti. Amal bajarilsa — toast matnini qaytaradi.
class _EvaluationSheet extends StatefulWidget {
  const _EvaluationSheet({required this.observation, required this.user});

  final Observation observation;
  final AppUser user;

  @override
  State<_EvaluationSheet> createState() => _EvaluationSheetState();
}

class _EvaluationSheetState extends State<_EvaluationSheet> {
  bool _appealing = false;
  bool _busy = false;
  String? _error;

  Future<void> _accept() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await GetIt.I<AcceptEvaluation>()(
      widget.observation,
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold(
      (f) => setState(() => _error = f.message),
      (_) => Navigator.of(context).pop('Natija qabul qilindi'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.observation;
    final c = context.ams;
    final now = GetIt.I<Clock>().now();
    final due = o.appealDue;
    return GrowthSheetBody(
      title: '${o.groupCode}, ${o.lessonNumber}-dars',
      subtitle: '${UzFormat.date(o.scheduledAt)} · ${o.evaluatorName}',
      children: [
        Wrap(
          spacing: AmsSpace.s12,
          runSpacing: AmsSpace.s6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              o.score == null ? '—' : '${o.score} / 100',
              style: context.style(AmsText.h1),
            ),
            AmsBadge(
              o.status.label,
              tone: o.status.tone,
              key: const ValueKey('evaluation-sheet-status'),
            ),
          ],
        ),
        if (o.marks.isNotEmpty) ...[
          const SizedBox(height: AmsSpace.s16),
          Text('Mezonlar', style: context.style(AmsText.label)),
          const SizedBox(height: AmsSpace.s8),
          for (final cr in ObservationCriterion.values)
            Padding(
              padding: const EdgeInsets.only(bottom: AmsSpace.s8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${cr.label} (${cr.weight}%)',
                      style: context.style(AmsText.bodySmall),
                    ),
                  ),
                  const SizedBox(width: AmsSpace.s8),
                  Text(
                    '${o.marks[cr] ?? '—'} / ${ObservationCriterion.maxMark}',
                    style: context.style(AmsText.bodySmallMedium),
                  ),
                ],
              ),
            ),
        ],
        if (o.comment case final comment?) ...[
          const SizedBox(height: AmsSpace.s8),
          Text('Baholovchi izohi', style: context.style(AmsText.label)),
          const SizedBox(height: AmsSpace.s4),
          Text(comment, style: context.style(AmsText.body)),
        ],
        if (o.appeal case final a?) ...[
          const SizedBox(height: AmsSpace.s16),
          AmsAlert(
            tone: a.isOpen ? AmsTone.warning : AmsTone.neutral,
            title: a.isOpen
                ? "E'tiroz ko'rib chiqilmoqda"
                : "E'tiroz: ${a.decision!.label.toLowerCase()}",
            body: [
              'Sabab: ${a.reason}',
              if (a.comment case final cm?) '${a.resolvedByName ?? ''}: $cm',
              if (a.previousScore case final p?) 'Avvalgi ball: $p',
            ].join('\n'),
          ),
        ],
        if (o.awaitsResponse) ...[
          const SizedBox(height: AmsSpace.s16),
          if (due != null)
            GrowthIconLine(
              icon: LucideIcons.clock,
              color: o.appealOpen(now) ? null : c.dangerText,
              text: o.appealOpen(now)
                  ? "E'tiroz muddati: ${UzFormat.dateTime(due)} gacha"
                  : "E'tiroz muddati o'tgan (${UzFormat.date(due)})",
            ),
          if (_error case final e?) ...[
            const SizedBox(height: AmsSpace.s12),
            AmsAlert(tone: AmsTone.danger, title: e),
          ],
          const SizedBox(height: AmsSpace.s16),
          if (_appealing)
            GrowthTextForm<Observation>(
              fieldKey: 'evaluation-appeal-text',
              submitKey: 'evaluation-appeal-send',
              field: AppealEvaluation.reasonField,
              label: "E'tiroz sababi",
              hint: "Qaysi mezon bo'yicha va nima uchun qayta ko'rishni so'raysiz",
              helper: 'Kamida $qualityCommentMin belgi',
              submitLabel: "E'tirozni yuborish",
              submit: (text) =>
                  GetIt.I<AppealEvaluation>()(o, text, by: widget.user),
              onDone: (_) => Navigator.of(context).pop("E'tiroz yuborildi"),
            )
          else ...[
            AmsButton(
              key: const ValueKey('evaluation-accept'),
              label: 'Qabul qilish',
              icon: LucideIcons.check,
              expand: true,
              density: AmsDensity.mobile,
              loading: _busy,
              onPressed: _busy ? null : _accept,
            ),
            if (o.appealOpen(now)) ...[
              const SizedBox(height: AmsSpace.s8),
              AmsButton(
                key: const ValueKey('evaluation-appeal'),
                label: "E'tiroz bildirish",
                icon: LucideIcons.messageSquareWarning,
                variant: AmsButtonVariant.secondary,
                expand: true,
                density: AmsDensity.mobile,
                onPressed: _busy
                    ? null
                    : () => setState(() => _appealing = true),
              ),
            ],
          ],
        ],
      ],
    );
  }
}
