import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// "Filtrlar" drawer'i (Qator 2, 2-ekran). Mos ustozlar soni darhol yangilanadi;
/// natija faqat "Natijani ko'rish" bosilganda qo'llanadi.
Future<TeacherFilter?> showTeacherFiltersDrawer(
  BuildContext context, {
  required List<TeacherSummary> all,
  required TeacherFilter initial,
}) {
  final draft = ValueNotifier(initial);
  return showAmsDrawer<TeacherFilter>(
    context,
    title: 'Filtrlar',
    width: 400,
    builder: (context) => ValueListenableBuilder(
      valueListenable: draft,
      builder: (context, f, _) =>
          _Body(all: all, filter: f, onChanged: (v) => draft.value = v),
    ),
    footerBuilder: (context) => Row(
      children: [
        Expanded(
          child: AmsButton(
            label: 'Tozalash',
            variant: AmsButtonVariant.secondary,
            onPressed: () => draft.value = draft.value.cleared().copyWith(
              query: draft.value.query,
            ),
          ),
        ),
        const SizedBox(width: AmsSpace.s12),
        Expanded(
          child: AmsButton(
            label: "Natijani ko'rish",
            onPressed: () => Navigator.of(context).pop(draft.value),
          ),
        ),
      ],
    ),
  ).whenComplete(draft.dispose);
}

class _Body extends StatelessWidget {
  const _Body({
    required this.all,
    required this.filter,
    required this.onChanged,
  });

  final List<TeacherSummary> all;
  final TeacherFilter filter;
  final ValueChanged<TeacherFilter> onChanged;

  static Set<T> _toggle<T>(Set<T> s, T v, bool on) =>
      on ? {...s, v} : ({...s}..remove(v));

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final f = filter;
    Widget title(String t) => Padding(
      padding: const EdgeInsets.only(top: AmsSpace.s20, bottom: AmsSpace.s4),
      child: Text(t, style: context.style(AmsText.h3)),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Text(
          '${all.length} ustozdan ${f.apply(all).length} tasi mos',
          style: context.style(AmsText.bodySmall, color: c.textSecondary),
        ),
        title('Holat'),
        for (final s in TeacherStatus.values)
          AmsCheckbox(
            label: s.label,
            value: f.statuses.contains(s),
            onChanged: (on) =>
                onChanged(f.copyWith(statuses: _toggle(f.statuses, s, on))),
          ),
        title('Daraja'),
        for (final l in TeacherLevel.values)
          AmsCheckbox(
            label: l.label,
            value: f.levels.contains(l),
            onChanged: (on) =>
                onChanged(f.copyWith(levels: _toggle(f.levels, l, on))),
          ),
        title('Yuklama'),
        AmsRadioGroup<WorkloadFilter>(
          value: f.workload,
          options: WorkloadFilter.values,
          optionLabel: (w) => switch (w) {
            WorkloadFilter.all => 'Hammasi',
            WorkloadFilter.above90 => '90% dan yuqori',
          },
          onChanged: (w) => onChanged(f.copyWith(workload: w)),
        ),
      ],
    );
  }
}
