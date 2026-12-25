import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// Material, trening va kurs formalari uchun umumiy holat: maydon xatolari,
/// saqlash jarayoni, umumiy xato matni.
class ContentFormState extends ChangeNotifier {
  bool busy = false;
  Map<String, ValidationReason> errors = const {};
  String? failure;

  String? errorOf(String field) {
    final r = errors[field];
    return r == null ? null : fieldErrorText(field, r);
  }

  void set(VoidCallback change) {
    change();
    notifyListeners();
  }

  /// [run] natijasi: muvaffaqiyat — qiymat, aks holda null (xatolar
  /// formada ko'rinadi).
  Future<T?> submit<T>(Future<Result<T>> Function() run) async {
    if (busy) return null;
    set(() {
      busy = true;
      failure = null;
    });
    final r = await run();
    busy = false;
    switch (r) {
      case Ok(:final value):
        errors = const {};
        notifyListeners();
        return value;
      case Err(failure: InvalidFormFailure(:final fields)):
        errors = fields;
      case Err(failure: ValidationFailure(:final field, :final reason)):
        errors = {field: reason};
      case Err(:final failure):
        errors = const {};
        this.failure = failure.message;
    }
    notifyListeners();
    return null;
  }
}

/// Forma ostidagi umumiy xato.
Widget formFailure(String? text) => text == null
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.only(top: AmsSpace.s16),
        child: AmsAlert(tone: AmsTone.danger, title: text),
      );

/// Tanlov tugmalari qatori (filtr): "Hammasi", "Excel", …
class FilterChips<T> extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.label,
    required this.onChanged,
    this.allLabel = 'Hammasi',
    this.keyPrefix = 'filter',
  });

  final List<T> options;
  final T? selected;
  final String Function(T) label;
  final ValueChanged<T?> onChanged;
  final String allLabel;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AmsSpace.s8,
    runSpacing: AmsSpace.s8,
    children: [
      ChoiceChip(
        key: ValueKey('$keyPrefix-all'),
        label: Text(allLabel),
        selected: selected == null,
        onSelected: (_) => onChanged(null),
      ),
      for (final o in options)
        ChoiceChip(
          key: ValueKey('$keyPrefix-${o is Enum ? o.name : o}'),
          label: Text(label(o)),
          selected: selected == o,
          onSelected: (_) => onChanged(o),
        ),
    ],
  );
}

/// "2/3" norma ko'rsatkichi: son va chiziq.
class QuotaCell extends StatelessWidget {
  const QuotaCell(this.quota, {super.key});
  final ContentQuota quota;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 56,
        child: AmsProgressBar(
          value: quota.progress,
          tone: quota.met ? AmsTone.success : AmsTone.warning,
        ),
      ),
      const SizedBox(width: AmsSpace.s8),
      Text(
        '${quota.done}/${quota.required}',
        style: context.style(AmsText.bodySmallMedium),
      ),
    ],
  );
}
