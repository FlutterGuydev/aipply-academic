import 'package:material_ui/material_ui.dart';

import '../tokens/ams_theme.dart';
import '../tokens/ams_tokens.dart';
import 'ams_glass.dart';

/// Navigation/Bottom Bar — ustoz ilovasi.
class AmsBottomBar extends StatelessWidget {
  const AmsBottomBar({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
  });

  final List<({IconData icon, String label})> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final bar = SafeArea(
      top: false,
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: InkResponse(
                  onTap: () => onTap(i),
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    label: items[i].label,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: i == index
                                ? c.brandSubtle
                                : Colors.transparent,
                            borderRadius: AmsRadius.all(AmsRadius.full),
                            boxShadow: c.glass && i == index
                                ? const [
                                    BoxShadow(
                                      color: Color(0x553AA6EC),
                                      blurRadius: 14,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            items[i].icon,
                            size: 20,
                            color: i == index ? c.brandText : c.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AmsSpace.s4),
                        Text(
                          items[i].label,
                          style: context.style(
                            AmsText.tabLabel,
                            color: i == index ? c.brandText : c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (c.glass) return AmsFrostedPanel(child: bar);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgSurface,
        border: Border(top: BorderSide(color: c.borderDefault)),
      ),
      child: bar,
    );
  }
}

/// Navigation/Sidebar — admin veb-panel.
class AmsNavItem {
  const AmsNavItem({
    required this.id,
    required this.icon,
    required this.label,
    this.badge = 0,
  });

  final String id;
  final IconData icon;
  final String label;
  final int badge;
}

class AmsNavSection {
  const AmsNavSection({this.title, required this.items});

  final String? title;
  final List<AmsNavItem> items;
}

class AmsSidebar extends StatelessWidget {
  const AmsSidebar({
    super.key,
    required this.header,
    required this.sections,
    required this.selectedId,
    required this.onSelect,
    this.width = 240,
  });

  final Widget header;
  final List<AmsNavSection> sections;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Container(
      width: width,
      color: c.bgNav,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: header,
          ),
          // Bandlar kam (~25): hammasi quriladi, ekrandan tashqaridagilar ham
          // topiladi va fokuslanadi.
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AmsSpace.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final section in sections) ...[
                    if (section.title != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                        child: Text(
                          section.title!,
                          style: context.style(
                            AmsText.caption,
                            color: c.textOnNav,
                          ),
                        ),
                      ),
                    for (final item in section.items)
                      _SidebarTile(
                        item: item,
                        selected: item.id == selectedId,
                        onTap: () => onSelect(item.id),
                      ),
                  ],
                  const SizedBox(height: AmsSpace.s16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AmsNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final fg = selected ? c.textOnNavStrong : c.textOnNav;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? c.bgNavSelected : Colors.transparent,
        borderRadius: AmsRadius.all(AmsRadius.control),
        child: InkWell(
          onTap: onTap,
          hoverColor: c.bgNavSelected.withValues(alpha: 0.5),
          borderRadius: AmsRadius.all(AmsRadius.control),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Icon(item.icon, size: 18, color: fg),
                const SizedBox(width: AmsSpace.s12),
                Expanded(
                  child: Text(
                    item.label,
                    style: context.style(
                      selected ? AmsText.label : AmsText.bodySmallMedium,
                      color: fg,
                    ),
                  ),
                ),
                if (item.badge > 0)
                  Container(
                    constraints: const BoxConstraints(minWidth: 20),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: c.chartDanger,
                      borderRadius: AmsRadius.all(AmsRadius.full),
                    ),
                    child: Text(
                      '${item.badge}',
                      textAlign: TextAlign.center,
                      style: context.style(
                        AmsText.captionStrong,
                        color: c.textOnBrand,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
