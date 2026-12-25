import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../growth/growth_widgets.dart';
import '../shell/shell_cubit.dart';
import 'open_case_modal.dart';

typedef DisciplineBoardCubit = SectionCubit<DisciplineBoard>;

/// "Intizom": holat, tushuntirish, qaror, e'tiroz.
class DisciplinePage extends StatelessWidget {
  const DisciplinePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        DisciplineBoardCubit(() => GetIt.I<GetDisciplineBoard>()())..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  DisciplineTab _tab = DisciplineTab.active;
  DisciplineType? _type;

  Future<void> _open() async {
    final id = await showOpenCaseModal(context);
    if (id == null || !mounted) return;
    showAmsToast(context, 'Intizom ishi ochildi');
    context.go(GrowthPaths.disciplineCase(id));
  }

  @override
  Widget build(BuildContext context) {
    final role = context.read<SessionCubit>().user?.role;
    if (role == null) return const SizedBox.shrink();
    final branchId = context.select((ShellCubit c) => c.state.branchId);
    return BlocBuilder<DisciplineBoardCubit, SectionState<DisciplineBoard>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          PageHeader(
            title: 'Intizom',
            subtitle: "Holat, tushuntirish, qaror va e'tiroz",
            actions: [
              if (role.canHandleDiscipline)
                AmsButton(
                  key: const ValueKey('discipline-open'),
                  label: 'Ish ochish',
                  icon: LucideIcons.plus,
                  onPressed: _open,
                ),
            ],
          ),
          const SizedBox(height: AmsSpace.s20),
          sectionBody(
            context,
            s,
            builder: (all) => _content(context, all.forBranch(branchId)),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, DisciplineBoard b) {
    final c = context.ams;
    final shown = [
      for (final x in b.of(_tab))
        if (_type == null || x.type == _type) x,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cardRow([
          AmsKpiCard(
            label: 'Ochiq ishlar',
            value: '${b.openCount}',
            caption: 'Qaror hali qabul qilinmagan',
            icon: LucideIcons.folderOpen,
            actionLabel: "Ro'yxatni ko'rish",
            onAction: () => setState(() => _tab = DisciplineTab.active),
          ),
          AmsKpiCard(
            label: "Tushuntirish muddati o'tgan",
            value: '${b.overdueExplanations}',
            caption: 'Qaror qabul qilish mumkin',
            icon: LucideIcons.clockAlert,
            tone: b.overdueExplanations == 0 ? AmsTone.neutral : AmsTone.danger,
          ),
          AmsKpiCard(
            label: "E'tirozlar",
            value: '${b.appeals}',
            caption: "Akademik rahbar ko'rib chiqadi",
            icon: LucideIcons.undo2,
            tone: b.appeals == 0 ? AmsTone.neutral : AmsTone.warning,
            actionLabel: b.appeals == 0 ? null : "E'tirozlarni ko'rish",
            onAction: b.appeals == 0
                ? null
                : () => setState(() => _tab = DisciplineTab.decided),
          ),
          AmsKpiCard(
            label: 'Shu oy qarorlar',
            value: '${b.decidedThisMonth}',
            caption: 'Yozma asos bilan saqlangan',
            icon: LucideIcons.gavel,
            tone: AmsTone.accent,
          ),
        ]),
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: AmsTabBar(
                tabs: [
                  'Faol · ${b.of(DisciplineTab.active).length}',
                  'Qaror va e\'tiroz · ${b.of(DisciplineTab.decided).length}',
                  'Yopilgan · ${b.of(DisciplineTab.closed).length}',
                ],
                index: _tab.index,
                onChanged: (i) =>
                    setState(() => _tab = DisciplineTab.values[i]),
              ),
            ),
            const SizedBox(width: AmsSpace.s12),
            AmsMenuButton<DisciplineType>(
              label: 'Tur',
              value: _type,
              options: DisciplineType.values,
              optionLabel: (t) => t.label,
              onChanged: (t) => setState(() => _type = t),
            ),
          ],
        ),
        const SizedBox(height: AmsSpace.s16),
        if (shown.isEmpty)
          AmsStateView(
            kind: AmsStateKind.empty,
            title: "Bu bo'limda ish yo'q",
            message: _type == null
                ? 'Yangi holat bo\'lsa, "Ish ochish" tugmasi bilan kiriting.'
                : 'Boshqa turni tanlang yoki filtrni tozalang.',
            actionLabel: _type == null ? null : 'Filtrni tozalash',
            onAction: _type == null ? null : () => setState(() => _type = null),
          )
        else
          AmsCard(
            padding: EdgeInsets.zero,
            child: AmsTable(
              columns: const [
                AmsColumn('Ustoz', flex: 3),
                AmsColumn('Tur', flex: 2),
                AmsColumn('Voqea', flex: 2),
                AmsColumn('Keyingi qadam', flex: 3),
                AmsColumn('Holat', flex: 2),
                AmsColumn('', width: 70, end: true),
              ],
              rowKeys: [for (final x in shown) ValueKey('case-${x.id}')],
              onRowTap: (i) =>
                  context.go(GrowthPaths.disciplineCase(shown[i].id)),
              rows: [
                for (final x in shown)
                  [
                    PersonCell(initials: x.initials, name: x.teacherName),
                    Row(
                      children: [
                        Icon(x.type.icon, size: 16, color: c.textSecondary),
                        const SizedBox(width: AmsSpace.s6),
                        Expanded(
                          child: Text(
                            x.type.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Text(UzFormat.date(x.incidentDate)),
                    Text(
                      _nextStep(x, b.now),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                      style: x.explanationOverdue(b.now)
                          ? context.style(
                              AmsText.bodySmallMedium,
                              color: c.tone(AmsTone.danger).fg,
                            )
                          : null,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AmsBadge(x.status.label, tone: x.status.tone),
                    ),
                    Text(
                      'Ochish',
                      style: context.style(
                        AmsText.bodySmallMedium,
                        color: c.brandText,
                      ),
                    ),
                  ],
              ],
            ),
          ),
        gap,
        const AmsAlert(
          tone: AmsTone.info,
          title: "Intizom chorasi KPI ga avtomatik ta'sir qilmaydi",
          body:
              "Qaror yozma asos bilan saqlanadi. Ustoz qarordan keyin "
              "${DisciplineCase.appealWorkDays} ish kuni ichida e'tiroz "
              'bildirishi mumkin.',
        ),
      ],
    );
  }

  static String _nextStep(DisciplineCase x, DateTime now) => switch (x.status) {
    DisciplineStatus.opened => "Tushuntirish so'rash",
    DisciplineStatus.explanationRequested when x.explanationOverdue(now) =>
      "Muddat o'tdi — qaror qabul qilish mumkin",
    DisciplineStatus.explanationRequested =>
      'Tushuntirish ${UzFormat.dateTime(x.explanationDue!)} gacha',
    DisciplineStatus.explanationReceived => 'Qaror qabul qilish',
    DisciplineStatus.decided when x.appealOpen(now) =>
      "${x.measure!.label}. E'tiroz ${UzFormat.date(x.appealDue!)} gacha",
    DisciplineStatus.decided => '${x.measure!.label}. Ishni yopish',
    DisciplineStatus.appealed => "E'tirozni akademik rahbar ko'rib chiqadi",
    DisciplineStatus.closed => x.effectiveMeasure!.label,
  };
}
