import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

export '../onboarding/onboarding_widgets.dart'
    show
        CriteriaScores,
        DateTimeFields,
        KeyValueRow,
        OnbPanel,
        formErrors,
        unitSuffix;

/// Sarlavha: h1, izoh va o'ngda tugmalar (Vazifalar, Sifat nazorati, KPI).
class ModuleHeader extends StatelessWidget {
  const ModuleHeader({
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
      Wrap(spacing: AmsSpace.s12, runSpacing: AmsSpace.s8, children: actions),
    ],
  );
}

/// Jadval uchun chegarali oq panel.
class TablePanel extends StatelessWidget {
  const TablePanel({super.key, required this.child});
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
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Filtr qatoridagi qidiruv maydoni.
class SearchBox extends StatefulWidget {
  const SearchBox({
    super.key,
    required this.hint,
    required this.value,
    required this.onChanged,
    this.width = 280,
  });

  final String hint;
  final String value;
  final ValueChanged<String> onChanged;
  final double width;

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
    return SizedBox(
      width: widget.width,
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
          enabledBorder: OutlineInputBorder(
            borderRadius: AmsRadius.all(AmsRadius.control),
            borderSide: BorderSide(color: c.borderStrong),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: AmsRadius.all(AmsRadius.control),
            borderSide: BorderSide(color: c.brandPrimary, width: 2),
          ),
        ),
      ),
    );
  }
}

/// Avatar + ism + izoh (jadval katakchasi).
class PersonCell extends StatelessWidget {
  const PersonCell({super.key, required this.name, this.caption});

  final String name;
  final String? caption;

  static String initials(String name) => name
      .split(' ')
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p[0].toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      AmsAvatar(initials(name), size: 32),
      const SizedBox(width: AmsSpace.s12),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.style(AmsText.label),
            ),
            if (caption != null)
              Text(
                caption!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.style(
                  AmsText.caption,
                  color: context.ams.textSecondary,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

/// Ikki qatorli katakcha: asosiy matn va kulrang izoh.
class TwoLineCell extends StatelessWidget {
  const TwoLineCell(this.title, this.caption, {super.key, this.captionColor});

  final String title;
  final String? caption;
  final Color? captionColor;

  @override
  Widget build(BuildContext context) => Column(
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
          style: context.style(
            AmsText.caption,
            color: captionColor ?? context.ams.textSecondary,
          ),
        ),
    ],
  );
}

/// Ro'yxat sahifasi skeleti: kartalar va qatorlar.
class ListPageSkeleton extends StatelessWidget {
  const ListPageSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      cardRowSkeleton(),
      const SizedBox(height: AmsSpace.s20),
      for (var i = 0; i < 6; i++) ...[
        const AmsSkeleton(height: 48),
        const SizedBox(height: AmsSpace.s8),
      ],
    ],
  );

  static Widget cardRowSkeleton() => const Row(
    children: [
      Expanded(child: AmsSkeleton(height: 120)),
      SizedBox(width: AmsSpace.s16),
      Expanded(child: AmsSkeleton(height: 120)),
      SizedBox(width: AmsSpace.s16),
      Expanded(child: AmsSkeleton(height: 120)),
      SizedBox(width: AmsSpace.s16),
      Expanded(child: AmsSkeleton(height: 120)),
    ],
  );
}

/// Xato holati: "Ma'lumot yuklanmadi" + "Qayta urinish".
Widget failureView(Failure f, VoidCallback retry) => AmsStateView(
  kind: f is NetworkFailure ? AmsStateKind.offline : AmsStateKind.error,
  title: "Ma'lumot yuklanmadi",
  message: f.message,
  actionLabel: 'Qayta urinish',
  onAction: retry,
);

/// Modal pastidagi "Bekor qilish" + asosiy tugma.
class FormActions extends StatelessWidget {
  const FormActions({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.danger = false,
    this.buttonKey,
  });

  final String label;
  final VoidCallback onPressed;
  final bool busy;
  final bool danger;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      AmsButton(
        label: 'Bekor qilish',
        variant: AmsButtonVariant.secondary,
        onPressed: () => Navigator.of(context).pop(),
      ),
      const SizedBox(width: AmsSpace.s12),
      AmsButton(
        key: buttonKey,
        label: label,
        loading: busy,
        variant: danger ? AmsButtonVariant.danger : AmsButtonVariant.primary,
        onPressed: busy ? null : onPressed,
      ),
    ],
  );
}

/// Tarix qatori: rangli ikon, sarlavha, muallif va vaqt, izoh.
class TimelineItem extends StatelessWidget {
  const TimelineItem({
    super.key,
    required this.icon,
    required this.tone,
    required this.title,
    required this.meta,
    this.body,
    this.last = false,
  });

  final IconData icon;
  final AmsTone tone;
  final String title;
  final String meta;
  final String? body;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final t = c.tone(tone);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: t.bg, shape: BoxShape.circle),
                child: Icon(icon, size: 14, color: t.fg),
              ),
              if (!last)
                Expanded(child: Container(width: 1, color: c.borderDefault)),
            ],
          ),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AmsSpace.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.style(AmsText.label)),
                  Text(
                    meta,
                    style: context.style(
                      AmsText.caption,
                      color: c.textSecondary,
                    ),
                  ),
                  if (body != null) ...[
                    const SizedBox(height: AmsSpace.s4),
                    Text(body!, style: context.style(AmsText.bodySmall)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Drawer bo'limi sarlavhasi.
class DrawerSection extends StatelessWidget {
  const DrawerSection(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AmsSpace.s20, bottom: AmsSpace.s8),
    child: Text(title, style: context.style(AmsText.h3)),
  );
}

/// Kuzatuv mezonlari — onbordingdagi mezon ko'rinishi bilan bir xil.
List<Criterion> get observationCriteria => [
  for (final c in ObservationCriterion.values)
    Criterion(id: c.name, name: c.label, weight: c.weight),
];

Map<String, int> marksToScores(Map<ObservationCriterion, int> m) => {
  for (final e in m.entries) e.key.name: e.value,
};

Map<ObservationCriterion, int> scoresToMarks(Map<String, int> s) => {
  for (final c in ObservationCriterion.values)
    if (s[c.name] != null) c: s[c.name]!,
};

/// Filial nomi: ShellState'dagi ro'yxatdan.
String branchName(List<Branch> branches, String id) =>
    branches.where((b) => b.id == id).firstOrNull?.name ?? id;
