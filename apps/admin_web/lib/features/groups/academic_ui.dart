import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// O'quv jarayoni sahifalari (guruhlar, dasturlar, darslar, jadval) uchun
/// umumiy kichik bloklar.

/// Sarlavha: h1, izoh va o'ngda tugmalar.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    runSpacing: AmsSpace.s12,
    spacing: AmsSpace.s12,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.style(AmsText.h1)),
          Text(
            subtitle,
            style: context.style(
              AmsText.bodySmall,
              color: context.ams.textSecondary,
            ),
          ),
        ],
      ),
      if (actions.isNotEmpty)
        Wrap(
          spacing: AmsSpace.s12,
          runSpacing: AmsSpace.s8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        ),
    ],
  );
}

/// "Guruhlar  /  PE-11".
class Breadcrumb extends StatelessWidget {
  const Breadcrumb({
    super.key,
    required this.parent,
    required this.path,
    required this.current,
  });

  final String parent;
  final String path;
  final String current;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Row(
      children: [
        InkWell(
          onTap: () => context.go(path),
          child: Text(
            parent,
            style: context.style(AmsText.bodySmallMedium, color: c.brandText),
          ),
        ),
        Flexible(
          child: Text(
            '  /  $current',
            overflow: TextOverflow.ellipsis,
            style: context.style(AmsText.bodySmall, color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Jadval uchun chegarali konteyner.
class TableCard extends StatelessWidget {
  const TableCard({super.key, required this.child, this.footer});

  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: AmsRadius.all(AmsRadius.card),
        border: Border.all(color: c.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          child,
          if (footer != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.borderDefault)),
              ),
              child: footer,
            ),
        ],
      ),
    );
  }
}

/// Sarlavhali karta.
class TitledCard extends StatelessWidget {
  const TitledCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => AmsCard(
    padding: const EdgeInsets.all(AmsSpace.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: context.style(AmsText.h3))),
            ?trailing,
          ],
        ),
        const SizedBox(height: AmsSpace.s12),
        child,
      ],
    ),
  );
}

/// Qidiruv maydoni (280×40), tozalash tugmasi bilan.
class SearchBox extends StatefulWidget {
  const SearchBox({
    super.key,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final String hint;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  late final _c = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(SearchBox old) {
    super.didUpdateWidget(old);
    if (widget.value != _c.text) _c.text = widget.value;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    OutlineInputBorder border(Color color, [double w = 1]) =>
        OutlineInputBorder(
          borderRadius: AmsRadius.all(AmsRadius.control),
          borderSide: BorderSide(color: color, width: w),
        );
    return SizedBox(
      width: 280,
      height: 40,
      child: TextField(
        controller: _c,
        onChanged: widget.onChanged,
        style: context.style(AmsText.bodySmall),
        decoration: InputDecoration(
          isDense: true,
          hintText: widget.hint,
          hintStyle: context.style(AmsText.bodySmall, color: c.textSecondary),
          prefixIcon: Icon(
            LucideIcons.search,
            size: 16,
            color: c.textSecondary,
          ),
          suffixIcon: widget.value.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Tozalash',
                  icon: Icon(LucideIcons.x, size: 16, color: c.textSecondary),
                  onPressed: () => widget.onChanged(''),
                ),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          enabledBorder: border(c.borderStrong),
          focusedBorder: border(c.brandPrimary, 2),
        ),
      ),
    );
  }
}

/// Kalit — qiymat qatori.
class KeyValue extends StatelessWidget {
  const KeyValue(this.label, this.value, {super.key, this.keyWidth = 130});

  final String label;
  final String value;
  final double keyWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AmsSpace.s6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: keyWidth,
            child: Text(
              label,
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
          ),
          Expanded(
            child: Text(value, style: context.style(AmsText.bodySmallMedium)),
          ),
        ],
      ),
    );
  }
}

/// Yuklash xatosi yoki "topilmadi" holati.
Widget failureView(
  Failure failure, {
  required VoidCallback onRetry,
  String notFoundTitle = 'Topilmadi',
  String notFoundMessage = "Yozuv o'chirilgan yoki havola noto'g'ri.",
}) => AmsStateView(
  kind: switch (failure) {
    NotFoundFailure() => AmsStateKind.empty,
    NetworkFailure() => AmsStateKind.offline,
    PermissionDeniedFailure() => AmsStateKind.forbidden,
    _ => AmsStateKind.error,
  },
  title: failure is NotFoundFailure ? notFoundTitle : "Ma'lumot yuklanmadi",
  message: failure is NotFoundFailure ? notFoundMessage : failure.message,
  actionLabel: failure is NotFoundFailure ? null : 'Qayta urinish',
  onAction: failure is NotFoundFailure ? null : onRetry,
);

/// Ro'yxat skeleti.
class ListSkeletonBlock extends StatelessWidget {
  const ListSkeletonBlock({super.key, this.rows = 6});
  final int rows;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < rows; i++) ...[
        const AmsSkeleton(height: 48),
        const SizedBox(height: AmsSpace.s8),
      ],
    ],
  );
}

/// Forma xatosi matni: maydon → xato.
String? errorOf(Map<String, ValidationReason> errors, String field) {
  final r = errors[field];
  return r == null ? null : fieldErrorText(field, r);
}

/// 08:00 dan 20:00 gacha har 30 daqiqa — dars boshlanish vaqtlari.
final lessonStartMinutes = [for (var m = 8 * 60; m <= 20 * 60; m += 30) m];

/// Hafta kunlari tanlovi (Du…Sha).
const weekdayLabels = ['Du', 'Se', 'Cho', 'Pa', 'Ju', 'Sha'];

Set<String> weekdaysToLabels(List<int> days) => {
  for (final d in days)
    if (d >= 1 && d <= 6) weekdayLabels[d - 1],
};

List<int> labelsToWeekdays(Set<String> labels) => [
  for (var i = 0; i < weekdayLabels.length; i++)
    if (labels.contains(weekdayLabels[i])) i + 1,
];
