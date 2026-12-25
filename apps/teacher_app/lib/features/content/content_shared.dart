import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// Material, trening va kurs bo'limlarining umumiy bo'laklari.

/// Oynadagi formaning holati: band, maydon xatolari va umumiy xato.
class SheetForm extends ChangeNotifier {
  bool busy = false;
  Map<String, ValidationReason> errors = const {};
  String? failure;

  String? errorOf(String field) => switch (errors[field]) {
    final r? => fieldErrorText(field, r),
    null => null,
  };

  void clear(String field) {
    if (!errors.containsKey(field)) return;
    errors = {...errors}..remove(field);
    notifyListeners();
  }

  /// Muvaffaqiyatda qiymat, aks holda null (xato formada ko'rinadi).
  Future<T?> submit<T>(Future<Result<T>> Function() run) async {
    if (busy) return null;
    busy = true;
    failure = null;
    notifyListeners();
    final r = await run();
    busy = false;
    T? value;
    switch (r.failureOrNull) {
      case null:
        errors = const {};
        value = r.valueOrNull;
      case InvalidFormFailure(:final fields):
        errors = fields;
      case ValidationFailure(:final field, :final reason):
        errors = {field: reason};
      case final f:
        errors = const {};
        failure = f.message;
    }
    notifyListeners();
    return value;
  }
}

/// Forma ostidagi umumiy xato.
class SheetFailure extends StatelessWidget {
  const SheetFailure(this.text, {super.key});
  final String? text;

  @override
  Widget build(BuildContext context) => switch (text) {
    final t? => Padding(
      padding: const EdgeInsets.only(top: AmsSpace.s12),
      child: AmsAlert(tone: AmsTone.danger, title: t),
    ),
    null => const SizedBox.shrink(),
  };
}

/// "Kalit — qiymat" qatori.
class InfoLine extends StatelessWidget {
  const InfoLine(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AmsSpace.s4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
          child: Text(
            label,
            style: context.style(
              AmsText.bodySmall,
              color: context.ams.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: SelectableText(
            value,
            style: context.style(AmsText.bodySmallMedium),
          ),
        ),
      ],
    ),
  );
}

/// Haftalik norma: "Materiallar 2/3" va chiziq.
class QuotaRow extends StatelessWidget {
  const QuotaRow(this.quota, {super.key, this.keyPrefix = 'quota'});
  final ContentQuota quota;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AmsSpace.s6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(quota.kind.icon, size: 16, color: context.ams.textSecondary),
            const SizedBox(width: AmsSpace.s8),
            Expanded(
              child: Text(
                quota.kind.plural,
                style: context.style(AmsText.bodySmall),
              ),
            ),
            Text(
              '${quota.done}/${quota.required}',
              key: ValueKey('$keyPrefix-${quota.kind.name}'),
              style: context.style(AmsText.bodySmallMedium),
            ),
          ],
        ),
        const SizedBox(height: AmsSpace.s6),
        AmsProgressBar(
          value: quota.progress,
          tone: quota.met ? AmsTone.success : AmsTone.brand,
        ),
      ],
    ),
  );
}

/// Gorizontal filtr chiplari: "Hammasi" + variantlar.
class ChipFilter<T extends Enum> extends StatelessWidget {
  const ChipFilter({
    super.key,
    required this.keyPrefix,
    required this.options,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String keyPrefix;
  final List<T> options;
  final String Function(T) label;
  final T? value;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(String key, String text, T? v) => Padding(
      padding: const EdgeInsets.only(right: AmsSpace.s8),
      child: ChoiceChip(
        key: ValueKey(key),
        label: Text(text),
        selected: value == v,
        onSelected: (_) => onChanged(v),
      ),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('$keyPrefix-all', 'Hammasi', null),
          for (final o in options) chip('$keyPrefix-${o.name}', label(o), o),
        ],
      ),
    );
  }
}

/// Ro'yxatdagi karta: sarlavha, holat belgisi va qo'shimcha qatorlar.
class ContentCard extends StatelessWidget {
  const ContentCard({
    super.key,
    required this.title,
    required this.lines,
    this.badge,
    this.onTap,
    this.footer,
  });

  final String title;
  final List<String> lines;
  final Widget? badge;
  final VoidCallback? onTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AmsSpace.s8),
    child: AmsCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(title, style: context.style(AmsText.label))),
              if (badge case final b?) ...[
                const SizedBox(width: AmsSpace.s8),
                b,
              ],
            ],
          ),
          for (final l in lines) ...[
            const SizedBox(height: AmsSpace.s4),
            Text(
              l,
              style: context.style(
                AmsText.bodySmall,
                color: context.ams.textSecondary,
              ),
            ),
          ],
          ?footer,
        ],
      ),
    ),
  );
}

const sheetGap = SizedBox(height: AmsSpace.s12);
