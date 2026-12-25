import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Sahifa sarlavhasi: nom, izoh va o'ngda tugmalar (tor ekranda pastga tushadi).
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const [],
    this.leading,
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;

  /// Sarlavha ustidagi havola: "← Hisobotlar".
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      runSpacing: AmsSpace.s12,
      spacing: AmsSpace.s12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ?leading,
            Text(title, style: context.style(AmsText.h1)),
            Text(
              subtitle,
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
          ],
        ),
        if (actions.isNotEmpty)
          Wrap(
            spacing: AmsSpace.s12,
            runSpacing: AmsSpace.s8,
            children: actions,
          ),
      ],
    );
  }
}

/// Drawer ichidagi "kalit — qiymat" qatori.
class KvRow extends StatelessWidget {
  const KvRow(this.label, this.value, {super.key, this.keyWidth = 132});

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

/// Karta ichidagi bo'lim: sarlavha + kontent.
class TitledCard extends StatelessWidget {
  const TitledCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(AmsSpace.s20),
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => AmsCard(
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: context.style(AmsText.h3))),
            ?trailing,
          ],
        ),
        const SizedBox(height: AmsSpace.s16),
        child,
      ],
    ),
  );
}

/// Ikki satrli katak: asosiy matn va kichik izoh.
class TwoLine extends StatelessWidget {
  const TwoLine(this.title, this.caption, {super.key});

  final String title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.style(AmsText.bodySmallMedium),
        ),
        if (caption != null)
          Text(
            caption!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
      ],
    );
  }
}

/// "45 tadan 1–20 · Oldingi · Keyingi".
class PagerRow extends StatelessWidget {
  const PagerRow({
    super.key,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.onPage,
  });

  final int total;
  final int page;
  final int pageSize;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final from = total == 0 ? 0 : page * pageSize + 1;
    final to = (page + 1) * pageSize > total ? total : (page + 1) * pageSize;
    final hasNext = to < total;
    return Row(
      children: [
        Expanded(
          child: Text(
            '$total tadan $from–$to',
            style: context.style(AmsText.bodySmall, color: c.textSecondary),
          ),
        ),
        AmsButton(
          label: 'Oldingi',
          variant: AmsButtonVariant.secondary,
          onPressed: page > 0 ? () => onPage(page - 1) : null,
        ),
        const SizedBox(width: AmsSpace.s8),
        AmsButton(
          label: 'Keyingi',
          variant: AmsButtonVariant.secondary,
          onPressed: hasNext ? () => onPage(page + 1) : null,
        ),
      ],
    );
  }
}

/// Modal pastidagi standart tugmalar: "Bekor qilish" va asosiy amal.
class ModalActions extends StatelessWidget {
  const ModalActions({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.danger = false,
    this.saveKey,
  });

  final String label;
  final VoidCallback onPressed;
  final bool busy;
  final bool danger;
  final Key? saveKey;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      AmsButton(
        label: 'Bekor qilish',
        variant: AmsButtonVariant.secondary,
        onPressed: busy ? null : () => Navigator.of(context).pop(),
      ),
      const SizedBox(width: AmsSpace.s12),
      AmsButton(
        key: saveKey,
        label: label,
        loading: busy,
        variant: danger ? AmsButtonVariant.danger : AmsButtonVariant.primary,
        onPressed: onPressed,
      ),
    ],
  );
}

/// Ikki maydon yonma-yon; tor joyda ustma-ust.
Widget fieldPair(Widget a, Widget b) => LayoutBuilder(
  builder: (context, box) => box.maxWidth < 440
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            a,
            const SizedBox(height: AmsSpace.s16),
            b,
          ],
        )
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: AmsSpace.s16),
            Expanded(child: b),
          ],
        ),
);

/// Kun ichidagi vaqt variantlari: 08:00 … 20:00, har 30 daqiqada.
final dayTimeSlots = [for (var m = 8 * 60; m <= 20 * 60; m += 30) m];

DateTime atMinute(DateTime day, int minute) =>
    DateTime(day.year, day.month, day.day, minute ~/ 60, minute % 60);
