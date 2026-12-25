import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/ams_theme.dart';
import '../tokens/ams_tokens.dart';

/// Maydon tashqi ko'rinishi: yorliq, ramka, yordamchi yoki xato matni.
/// Select va Date picker shu asosda — AmsTextField bilan bir xil ko'rinadi.
class _FieldFrame extends StatelessWidget {
  const _FieldFrame({
    required this.label,
    required this.child,
    this.helper,
    this.error,
    this.enabled = true,
    this.onTap,
    this.trailing,
  });

  final String label;
  final Widget child;
  final String? helper;
  final String? error;
  final bool enabled;

  /// [box] — maydon ramkasining konteksti (menyu shu ramka ostida ochiladi).
  final void Function(BuildContext box)? onTap;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final hasError = error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: context.style(AmsText.label)),
        const SizedBox(height: AmsSpace.s6),
        Builder(
          builder: (box) => Material(
            color: enabled ? c.bgSurface : c.bgSubtle,
            shape: RoundedRectangleBorder(
              borderRadius: AmsRadius.all(AmsRadius.control),
              side: BorderSide(
                color: hasError
                    ? c.dangerText
                    : enabled
                    ? c.borderStrong
                    : c.borderDefault,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled && onTap != null ? () => onTap!(box) : null,
              child: Container(
                constraints: BoxConstraints(
                  minHeight: AmsDensity.web.controlHeight,
                ),
                padding: const EdgeInsets.symmetric(horizontal: AmsSpace.s12),
                child: Row(
                  children: [
                    Expanded(child: child),
                    if (hasError)
                      Icon(LucideIcons.circleX, color: c.dangerText, size: 20)
                    else if (trailing != null)
                      Icon(trailing, size: 18, color: c.textSecondary),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (error != null || helper != null) ...[
          const SizedBox(height: AmsSpace.s4),
          Text(
            error ?? helper!,
            style: context.style(
              AmsText.caption,
              color: hasError ? c.dangerText : c.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// Input/Select — ro'yxatdan bitta qiymat.
class AmsSelectField<T> extends StatelessWidget {
  const AmsSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
    this.hint = 'Tanlang',
    this.helper,
    this.error,
    this.enabled = true,
  });

  final String label;
  final T? value;
  final List<T> options;
  final String Function(T) optionLabel;
  final ValueChanged<T>? onChanged;
  final String hint;
  final String? helper;
  final String? error;
  final bool enabled;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    // Menyu maydonning pastki chetidan, uning kengligida ochiladi.
    final topLeft = box.localToGlobal(
      Offset(0, box.size.height),
      ancestor: overlay,
    );
    final picked = await showMenu<_Choice<T>>(
      context: context,
      position: RelativeRect.fromLTRB(
        topLeft.dx,
        topLeft.dy,
        overlay.size.width - topLeft.dx - box.size.width,
        0,
      ),
      constraints: BoxConstraints(
        minWidth: box.size.width,
        maxWidth: box.size.width,
        maxHeight: 320,
      ),
      items: [
        for (final o in options)
          CheckedPopupMenuItem(
            value: _Choice(o),
            checked: o == value,
            child: Text(optionLabel(o)),
          ),
      ],
    );
    // Menyu yopilsa — null; null variant ("Biriktirilmagan") esa _Choice(null).
    if (picked != null) onChanged?.call(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final v = value;
    final enabledNow = enabled && onChanged != null;
    return Semantics(
      button: true,
      enabled: enabledNow,
      label: label,
      child: _FieldFrame(
        label: label,
        helper: helper,
        error: error,
        enabled: enabledNow,
        onTap: _open,
        trailing: LucideIcons.chevronDown,
        child: Text(
          v == null ? hint : optionLabel(v),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.style(
            AmsText.body,
            color: v == null ? c.textSecondary : c.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Input/Date picker — DD.MM.YYYY, hafta dushanbadan.
class AmsDateField extends StatelessWidget {
  const AmsDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.helper,
    this.error,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;
  final String? helper;
  final String? error;

  static String format(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.'
      '${d.month.toString().padLeft(2, '0')}.${d.year}';

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final v = value;
    return _FieldFrame(
      label: label,
      helper: helper,
      error: error,
      trailing: LucideIcons.calendarDays,
      onTap: (_) async {
        final picked = await showDatePicker(
          context: context,
          initialDate: v ?? firstDate,
          firstDate: firstDate,
          lastDate: lastDate,
          helpText: label,
          cancelText: 'Bekor qilish',
          confirmText: 'Tanlash',
        );
        if (picked != null) onChanged(picked);
      },
      child: Text(
        v == null ? 'DD.MM.YYYY' : format(v),
        style: context.style(
          AmsText.body,
          color: v == null ? c.textSecondary : c.textPrimary,
        ),
      ),
    );
  }
}

/// Input/Checkbox — belgi va matn, butun qator bosiladi.
class AmsCheckbox extends StatelessWidget {
  const AmsCheckbox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: AmsRadius.all(AmsRadius.control),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Checkbox(
              value: value,
              onChanged: (v) => onChanged(v ?? false),
              activeColor: c.brandPrimary,
              side: BorderSide(color: c.borderStrong, width: 1.5),
            ),
            Expanded(child: Text(label, style: context.style(AmsText.body))),
          ],
        ),
      ),
    );
  }
}

/// Input/Radio — guruhdan bitta variant.
class AmsRadioGroup<T> extends StatelessWidget {
  const AmsRadioGroup({
    super.key,
    required this.value,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
  });

  final T value;
  final List<T> options;
  final String Function(T) optionLabel;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final o in options)
          InkWell(
            onTap: () => onChanged(o),
            borderRadius: AmsRadius.all(AmsRadius.control),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: Row(
                children: [
                  Icon(
                    o == value ? LucideIcons.circleDot : LucideIcons.circle,
                    size: 20,
                    color: o == value ? c.brandPrimary : c.borderStrong,
                  ),
                  const SizedBox(width: AmsSpace.s12),
                  Text(optionLabel(o), style: context.style(AmsText.body)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Bir nechta qiymat tanlash: chiplar (masalan, yo'nalishlar).
class AmsChipSelect extends StatelessWidget {
  const AmsChipSelect({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.error,
    this.helper,
  });

  final String label;
  final List<String> options;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;
  final String? error;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.style(AmsText.label)),
        const SizedBox(height: AmsSpace.s6),
        Wrap(
          spacing: AmsSpace.s8,
          runSpacing: AmsSpace.s8,
          children: [
            for (final o in options)
              FilterChip(
                label: Text(o),
                selected: selected.contains(o),
                showCheckmark: true,
                checkmarkColor: c.brandText,
                selectedColor: c.brandSubtle,
                backgroundColor: c.bgSurface,
                labelStyle: context.style(
                  AmsText.bodySmallMedium,
                  color: selected.contains(o) ? c.brandText : c.textPrimary,
                ),
                side: BorderSide(
                  color: selected.contains(o)
                      ? c.brandPrimary
                      : error != null
                      ? c.dangerText
                      : c.borderStrong,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AmsRadius.all(AmsRadius.full),
                ),
                onSelected: (on) => onChanged(
                  on ? {...selected, o} : ({...selected}..remove(o)),
                ),
              ),
          ],
        ),
        if (error != null || helper != null) ...[
          const SizedBox(height: AmsSpace.s4),
          Text(
            error ?? helper!,
            style: context.style(
              AmsText.caption,
              color: error != null ? c.dangerText : c.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// Filtr qatoridagi ixcham tanlov: "Holat: hammasi ▾".
class AmsMenuButton<T> extends StatelessWidget {
  const AmsMenuButton({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
    this.allLabel = 'hammasi',
    this.summary,
  });

  final String label;

  /// null — "hammasi".
  final T? value;

  /// Bir nechta qiymat tanlangan bo'lsa (masalan, "2 ta") — shu matn chiqadi.
  final String? summary;
  final List<T> options;
  final String Function(T) optionLabel;
  final ValueChanged<T?> onChanged;
  final String allLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final v = value;
    final active = v != null || summary != null;
    final text = summary ?? (v == null ? allLabel : optionLabel(v));
    return PopupMenuButton<Object>(
      tooltip: label,
      position: PopupMenuPosition.under,
      onSelected: (o) => onChanged(o is _All ? null : o as T),
      itemBuilder: (_) => [
        CheckedPopupMenuItem<Object>(
          value: const _All(),
          checked: v == null,
          child: Text(allLabel[0].toUpperCase() + allLabel.substring(1)),
        ),
        for (final o in options)
          CheckedPopupMenuItem<Object>(
            value: o as Object,
            checked: o == v,
            child: Text(optionLabel(o)),
          ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: AmsSpace.s12),
        decoration: BoxDecoration(
          color: active ? c.brandSubtle : c.bgSurface,
          border: Border.all(color: active ? c.brandPrimary : c.borderStrong),
          borderRadius: AmsRadius.all(AmsRadius.control),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$label: $text',
              style: context.style(
                AmsText.bodySmallMedium,
                color: active ? c.brandText : c.textPrimary,
              ),
            ),
            const SizedBox(width: AmsSpace.s4),
            Icon(LucideIcons.chevronDown, size: 16, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Menyu natijasi: tanlangan qiymat null bo'lishi ham mumkin.
final class _Choice<T> {
  const _Choice(this.value);
  final T value;
}

final class _All {
  const _All();
}

/// Baho tanlovi: 1–5 segment, tanlangani ko'k ("Dars tuzilishi — 2").
class AmsScoreSelector extends StatelessWidget {
  const AmsScoreSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.max = 5,
    this.semanticLabel,
  });

  final int? value;

  /// null — faqat ko'rish.
  final ValueChanged<int>? onChanged;
  final int max;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final radius = AmsRadius.all(AmsRadius.control);
    return Semantics(
      label: semanticLabel,
      value: value?.toString(),
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: c.borderStrong),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Row(
            children: [
              for (var i = 1; i <= max; i++) ...[
                if (i > 1) Container(width: 1, color: c.borderStrong),
                Expanded(
                  child: Material(
                    color: value == i ? c.brandPrimary : c.bgSurface,
                    child: InkWell(
                      key: ValueKey('score-$i'),
                      onTap: onChanged == null ? null : () => onChanged!(i),
                      child: Center(
                        child: Text(
                          '$i',
                          style: context.style(
                            AmsText.label,
                            color: value == i
                                ? c.textOnBrand
                                : onChanged == null
                                ? c.textSecondary
                                : c.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
