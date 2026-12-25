import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../../widgets/section_loader.dart';
import '../comms_common/comms_widgets.dart';
import '../shell/shell_cubit.dart';

String reportPath(ReportKind kind) =>
    '${AdminModule.reports.path}/${kind.name}';

/// Hisobotlar katalogi.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return ListView(
      padding: const EdgeInsets.all(AmsSpace.s24),
      children: [
        const PageHeader(
          title: 'Hisobotlar',
          subtitle: "Ko'rsatkichlar, ustozlar kesimi va CSV eksport",
        ),
        const SizedBox(height: AmsSpace.s20),
        LayoutBuilder(
          builder: (context, box) {
            final cols = box.maxWidth >= 1000
                ? 3
                : box.maxWidth >= 600
                ? 2
                : 1;
            const spacing = AmsSpace.s16;
            final w = (box.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final k in ReportKind.values)
                  SizedBox(
                    width: w,
                    child: AmsCard(
                      key: ValueKey('report-card-${k.name}'),
                      padding: const EdgeInsets.all(AmsSpace.s20),
                      onTap: () => context.go(reportPath(k)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AmsSpace.s8),
                            decoration: BoxDecoration(
                              color: c.tone(AmsTone.brand).bg,
                              borderRadius: AmsRadius.all(AmsRadius.control),
                            ),
                            child: Icon(k.icon, size: 20, color: c.brandText),
                          ),
                          const SizedBox(height: AmsSpace.s12),
                          Text(k.label, style: context.style(AmsText.h3)),
                          const SizedBox(height: AmsSpace.s4),
                          Text(
                            k.description,
                            style: context.style(
                              AmsText.bodySmall,
                              color: c.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AmsSpace.s12),
                          const AmsLinkButtonInline(label: 'Ochish'),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Bitta hisobot: davr, ko'rsatkichlar, diagramma, jadval va CSV.
class ReportPage extends StatefulWidget {
  const ReportPage({super.key, required this.kind});

  final ReportKind kind;

  /// URL'dagi nom ("workload") → hisobot turi.
  static ReportKind? parse(String? name) =>
      ReportKind.values.where((k) => k.name == name).firstOrNull;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  ReportPeriod _period = ReportPeriod.thisMonth;

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellCubit>().state;
    final kind = widget.kind;
    return ListView(
      padding: const EdgeInsets.all(AmsSpace.s24),
      children: [
        PageHeader(
          leading: Padding(
            padding: const EdgeInsets.only(bottom: AmsSpace.s4),
            child: AmsLinkButton(
              label: '← Hisobotlar',
              onPressed: () => context.go(AdminModule.reports.path),
            ),
          ),
          title: kind.label,
          subtitle: '${kind.description}. ${shell.branchLabel}',
        ),
        const SizedBox(height: AmsSpace.s16),
        AmsTabBar(
          tabs: [for (final p in ReportPeriod.values) p.label],
          index: _period.index,
          onChanged: (i) => setState(() => _period = ReportPeriod.values[i]),
        ),
        const SizedBox(height: AmsSpace.s20),
        SectionLoader<AcademicReport>(
          key: ValueKey('${kind.name}-${_period.name}-${shell.branchId}'),
          load: () =>
              GetIt.I<GetReport>()(kind, _period, branchId: shell.branchId),
          emptyTitle: "Ma'lumot yo'q",
          emptyMessage: 'Bu davr uchun hisobot topilmadi.',
          builder: (context, r) => _ReportBody(report: r),
        ),
      ],
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({required this.report});
  final AcademicReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final c = context.ams;
    if (r.isEmpty) {
      return const AmsStateView(
        kind: AmsStateKind.empty,
        title: "Bu filialda hali ma'lumot yo'q",
        message: "Guruh va ustozlar qo'shilgach, hisobot shu yerda chiqadi.",
      );
    }
    final lastCol = r.columns.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${r.periodLabel} · ${UzFormat.dateTime(r.generatedAt)} '
                'holatiga',
                style: context.style(AmsText.bodySmall, color: c.textSecondary),
              ),
            ),
            AmsButton(
              key: const ValueKey('report-csv'),
              label: 'Yuklab olish (CSV)',
              icon: LucideIcons.download,
              variant: AmsButtonVariant.secondary,
              onPressed: () => showCsvModal(
                context,
                title: '${r.kind.label}, ${r.periodLabel}',
                csv: r.toCsv(),
                rows: r.rows.length,
              ),
            ),
          ],
        ),
        const SizedBox(height: AmsSpace.s16),
        cardRow([
          for (final m in r.metrics)
            AmsKpiCard(
              label: m.label,
              value: m.value,
              caption: m.caption,
              icon: r.kind.icon,
              tone: m.signal.tone,
            ),
        ]),
        if (r.note != null) ...[
          const SizedBox(height: AmsSpace.s16),
          AmsAlert(tone: AmsTone.info, title: r.note!),
        ],
        const SizedBox(height: AmsSpace.s16),
        TitledCard(
          title: r.barsTitle,
          trailing: r.bars.any((b) => b.flagged)
              ? AmsBadge(
                  "${r.bars.where((b) => b.flagged).length} ta e'tibor talab",
                  tone: AmsTone.danger,
                )
              : null,
          child: AmsColumnChart(
            height: 220,
            semanticLabel: r.barsTitle,
            data: [
              for (final b in r.bars)
                AmsBarDatum(
                  label: b.label,
                  value: b.value,
                  valueLabel: b.valueLabel,
                  tooltip: b.flagged
                      ? "${b.label}: ${b.valueLabel} — e'tibor talab"
                      : null,
                ),
            ],
          ),
        ),
        const SizedBox(height: AmsSpace.s16),
        AmsCard(
          padding: EdgeInsets.zero,
          child: AmsTable(
            columns: [
              for (final (i, col) in r.columns.indexed)
                AmsColumn(col, flex: i == 0 ? 3 : 2, end: i > 1 && i < lastCol),
            ],
            rows: [
              for (final (n, row) in r.rows.indexed)
                [
                  for (final (i, cell) in row.indexed)
                    i == lastCol && r.flaggedRows.contains(n)
                        ? AmsBadge(cell, tone: AmsTone.danger)
                        : Text(
                            cell,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: i == 0
                                ? context.style(AmsText.bodySmallMedium)
                                : null,
                          ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

/// CSV ko'rinishi va nusxalash (brauzerda fayl o'rniga buferga).
Future<void> showCsvModal(
  BuildContext context, {
  required String title,
  required String csv,
  required int rows,
}) => showAmsModal<void>(
  context,
  title: 'CSV eksport',
  subtitle: '$title · $rows qator',
  width: 720,
  builder: (context) {
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(maxHeight: 320),
          padding: const EdgeInsets.all(AmsSpace.s12),
          decoration: BoxDecoration(
            color: c.bgSubtle,
            borderRadius: AmsRadius.all(AmsRadius.control),
          ),
          child: SingleChildScrollView(
            child: SelectableText(
              csv,
              style: context
                  .style(AmsText.caption)
                  .copyWith(fontFamily: 'monospace'),
            ),
          ),
        ),
        const SizedBox(height: AmsSpace.s12),
        const AmsAlert(
          tone: AmsTone.info,
          title: 'Excel yoki Google Sheets\'ga joylang',
          body:
              'Nusxalangan matnni jadvalga qo\'ying — ustunlar vergul '
              'bilan ajratilgan.',
        ),
      ],
    );
  },
  footerBuilder: (ctx) => Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      AmsButton(
        label: 'Yopish',
        variant: AmsButtonVariant.secondary,
        onPressed: () => Navigator.of(ctx).pop(),
      ),
      const SizedBox(width: AmsSpace.s12),
      AmsButton(
        key: const ValueKey('csv-copy'),
        label: 'Nusxalash',
        icon: LucideIcons.copy,
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: csv));
          if (ctx.mounted) Navigator.of(ctx).pop();
          if (context.mounted) showAmsToast(context, 'CSV nusxalandi');
        },
      ),
    ],
  ),
);
