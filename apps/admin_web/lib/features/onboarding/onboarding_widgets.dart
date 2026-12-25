import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import 'onboarding_list_page.dart';

/// "Ustozlar / Onbording. 6-kun, 24.12.2026".
class OnboardingBreadcrumb extends StatelessWidget {
  const OnboardingBreadcrumb({
    super.key,
    this.trail,
    this.linkOnboarding = true,
  });

  /// Oxiridagi matn: ". 6-kun, 24.12.2026" yoki " / Dastur".
  final String? trail;
  final bool linkOnboarding;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    Widget link(String text, String path) => InkWell(
      onTap: () => context.go(path),
      child: Text(
        text,
        style: context.style(AmsText.bodySmallMedium, color: c.brandText),
      ),
    );
    return Wrap(
      children: [
        link('Ustozlar', AdminModule.teachers.path),
        Text(
          '  /  ',
          style: context.style(AmsText.bodySmall, color: c.textSecondary),
        ),
        link('Onbording', OnboardingPaths.list),
        if (trail != null)
          Text(
            trail!,
            style: context.style(AmsText.bodySmall, color: c.textSecondary),
          ),
      ],
    );
  }
}

/// Oq panel: sarlavha, o'ngda ixtiyoriy element va kontent.
class OnbPanel extends StatelessWidget {
  const OnbPanel({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 16),
    required this.child,
  });

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: AmsRadius.all(AmsRadius.card),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Expanded(child: Text(title, style: context.style(AmsText.h3))),
                ?trailing,
              ],
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// "Rejadan ........ Kechikish yo'q".
class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AmsSpace.s6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
          ),
          const SizedBox(width: AmsSpace.s12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: context.style(AmsText.bodySmallMedium, color: valueColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Maydon oxiridagi o'lchov birligi: "kun", "%", "soat".
Widget unitSuffix(BuildContext context, String unit) => Padding(
  padding: const EdgeInsets.only(right: AmsSpace.s12),
  child: Center(
    widthFactor: 1,
    child: Text(
      unit,
      style: context.style(AmsText.body, color: context.ams.textSecondary),
    ),
  ),
);

/// Mezonlar bo'yicha 1–5 baho va umumiy ball /100.
class CriteriaScores extends StatelessWidget {
  const CriteriaScores({
    super.key,
    required this.criteria,
    required this.scores,
    this.onChanged,
    this.error,
  });

  final List<Criterion> criteria;
  final Map<String, int> scores;

  /// null — faqat ko'rish.
  final void Function(String criterionId, int score)? onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final total = weightedScore(criteria, scores);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final cr in criteria) ...[
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cr.name, style: context.style(AmsText.label)),
                    Text(
                      'Vazni ${cr.weight}%',
                      style: context.style(
                        AmsText.caption,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AmsSpace.s12),
              SizedBox(
                width: 200,
                child: AmsScoreSelector(
                  key: ValueKey('criterion-${cr.id}'),
                  semanticLabel: cr.name,
                  value: scores[cr.id],
                  onChanged: onChanged == null
                      ? null
                      : (v) => onChanged!(cr.id, v),
                ),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s16),
        ],
        Divider(height: 1, color: c.borderDefault),
        const SizedBox(height: AmsSpace.s12),
        Row(
          children: [
            Expanded(
              child: Text('Umumiy ball', style: context.style(AmsText.label)),
            ),
            Text(
              total == null ? '– / 100' : '$total / 100',
              key: const ValueKey('criteria-total'),
              style: context.style(AmsText.h3),
            ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: AmsSpace.s4),
          Text(
            error!,
            style: context.style(AmsText.caption, color: c.dangerText),
          ),
        ],
      ],
    );
  }
}

/// Sana va soat tanlovi: "27.12.2026, 18:00".
class DateTimeFields extends StatelessWidget {
  const DateTimeFields({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    this.error,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime firstDate;
  final String? error;

  static const hours = [
    9,
    10,
    11,
    12,
    13,
    14,
    15,
    16,
    17,
    18,
    19,
    20,
    21,
    22,
    23,
  ];

  @override
  Widget build(BuildContext context) {
    final v = value;
    final hour = v?.hour ?? 18;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: AmsDateField(
            label: label,
            value: v?.dateOnly,
            firstDate: firstDate,
            lastDate: firstDate.add(const Duration(days: 60)),
            error: error,
            onChanged: (d) => onChanged(d.add(Duration(hours: hour))),
          ),
        ),
        const SizedBox(width: AmsSpace.s12),
        Expanded(
          flex: 2,
          child: AmsSelectField<int>(
            label: 'Soat',
            value: hour,
            options: hours,
            optionLabel: (h) => '${h.toString().padLeft(2, '0')}:00',
            onChanged: (h) =>
                onChanged((v?.dateOnly ?? firstDate).add(Duration(hours: h))),
          ),
        ),
      ],
    );
  }
}

/// InvalidFormFailure → maydon xatolari; boshqa xato — umumiy matn.
({Map<String, String> fields, String? general}) formErrors(Failure f) =>
    switch (f) {
      InvalidFormFailure(:final fields) => (
        fields: {
          for (final e in fields.entries) e.key: fieldErrorText(e.key, e.value),
        },
        general: null,
      ),
      ValidationFailure(:final field, :final reason) => (
        fields: {field: fieldErrorText(field, reason)},
        general: null,
      ),
      _ => (fields: const {}, general: f.message),
    };
