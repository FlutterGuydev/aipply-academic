import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../tokens/ams_theme.dart';
import '../tokens/ams_tokens.dart';

/// Jadval ustuni: [width] berilsa — qat'iy kenglik, aks holda [flex].
class AmsColumn {
  const AmsColumn(this.label, {this.flex = 1, this.width, this.end = false});

  final String label;
  final int flex;
  final double? width;

  /// Qiymat o'ngga tekislanadi (raqamlar uchun).
  final bool end;
}

/// Data/Table Cell — sarlavha qatori va bosiladigan qatorlar. Tor ekranda
/// [minWidth] dan kichik bo'lsa, gorizontal aylantiriladi.
class AmsTable extends StatelessWidget {
  const AmsTable({
    super.key,
    required this.columns,
    required this.rows,
    this.onRowTap,
    this.minWidth = 720,
    this.rowKeys,
  });

  final List<AmsColumn> columns;
  final List<List<Widget>> rows;
  final ValueChanged<int>? onRowTap;
  final double minWidth;

  /// Testlar va kirish imkoniyati uchun qator kalitlari.
  final List<Key>? rowKeys;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    Widget line(List<Widget> cells) => Row(
      children: [
        for (var i = 0; i < columns.length; i++)
          _cell(
            columns[i],
            Padding(
              padding: const EdgeInsets.only(right: AmsSpace.s12),
              child: Align(
                alignment: columns[i].end
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: cells[i],
              ),
            ),
          ),
      ],
    );

    final head = context.style(AmsText.caption, color: c.textSecondary);
    final table = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: c.bgSubtle,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: line([
            for (final col in columns)
              Text(col.label, style: head, maxLines: 1),
          ]),
        ),
        for (var r = 0; r < rows.length; r++)
          Material(
            key: rowKeys?[r],
            color: Colors.transparent,
            child: InkWell(
              onTap: onRowTap == null ? null : () => onRowTap!(r),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.borderDefault)),
                ),
                child: DefaultTextStyle.merge(
                  style: context.style(AmsText.bodySmall),
                  child: line(rows[r]),
                ),
              ),
            ),
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, box) => box.maxWidth >= minWidth
          ? table
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: minWidth, child: table),
            ),
    );
  }

  static Widget _cell(AmsColumn col, Widget child) => col.width != null
      ? SizedBox(width: col.width, child: child)
      : Expanded(flex: col.flex, child: child);
}

/// Navigation/Tab — pastki chiziqli tablar (profil bo'limlari).
class AmsTabBar extends StatelessWidget {
  const AmsTabBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
  });

  final List<String> tabs;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDefault)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Semantics(
                selected: i == index,
                button: true,
                child: InkWell(
                  onTap: () => onChanged(i),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
                    margin: const EdgeInsets.only(right: AmsSpace.s20),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: i == index
                              ? c.brandPrimary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      tabs[i],
                      style: context.style(
                        i == index ? AmsText.label : AmsText.bodySmallMedium,
                        color: i == index ? c.brandText : c.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bitta ustun: belgi, qiymat va tooltip matni.
class AmsBarDatum {
  const AmsBarDatum({
    required this.label,
    required this.value,
    required this.valueLabel,
    this.tooltip,
  });

  final String label;
  final double value;

  /// Ustun ustida ko'rsatiladigan qiymat: "85,9".
  final String valueLabel;
  final String? tooltip;
}

/// Data/Column chart — bitta seriya, `chart/primary` rangida. Raqam doim
/// ustun yonida; sichqoncha bilan ustunga kelinsa — tooltip.
class AmsColumnChart extends StatelessWidget {
  const AmsColumnChart({
    super.key,
    required this.data,
    this.height = 200,
    this.minValue,
    this.semanticLabel,
  });

  final List<AmsBarDatum> data;
  final double height;

  /// Y o'qi boshi. null — 0. KPI uchun pastroq boshlash farqni ko'rsatadi.
  final double? minValue;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    if (data.isEmpty) return SizedBox(height: height);
    final maxV = data.map((d) => d.value).reduce(math.max);
    final minV = minValue ?? 0;
    final span = (maxV - minV) <= 0 ? 1 : maxV - minV;
    const labelH = 18.0;
    const axisH = 22.0;
    final plotH = height - labelH - axisH;

    return Semantics(
      label: semanticLabel,
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  // Tayanch chiziq.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(height: 1, color: c.borderDefault),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final d in data)
                        Expanded(
                          child: Tooltip(
                            message: d.tooltip ?? '${d.label}: ${d.valueLabel}',
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  d.valueLabel,
                                  style: context.style(AmsText.captionStrong),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: 28,
                                  height: math.max(
                                    2,
                                    (plotH - 4) *
                                            ((d.value - minV) / span).clamp(
                                              0,
                                              1,
                                            ) *
                                            0.9 +
                                        (plotH - 4) * 0.1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.chartPrimary,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(
              height: axisH,
              child: Row(
                children: [
                  for (final d in data)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          d.label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.style(
                            AmsText.caption,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
