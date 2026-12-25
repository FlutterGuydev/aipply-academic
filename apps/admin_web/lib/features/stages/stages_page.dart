import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../../widgets/section_loader.dart';
import '../growth/growth_widgets.dart';
import '../shell/shell_cubit.dart';
import 'stage_program_view.dart';

typedef StageOverviewCubit = SectionCubit<StageOverview>;

abstract final class StagePaths {
  static String get stages => AdminModule.stages.path;
  static String person(String teacherId) => '$stages/$teacherId';
}

/// "Etap dasturlari": etaplar bo'yicha sonlar, har bir ustozning kunlik
/// (haftalik) rejasi va etap dasturlari (docs/tz-etaplar.md).
class StagesPage extends StatelessWidget {
  const StagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branchId = context.select((ShellCubit c) => c.state.branchId);
    return BlocProvider(
      key: ValueKey(branchId),
      create: (_) => StageOverviewCubit(
        () => GetIt.I<GetStageOverview>()(branchId: branchId),
      )..load(),
      child: const _View(),
    );
  }
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  int _tab = 0;
  TeacherLevel? _level;
  TeacherLevel _program = TeacherLevel.candidate;
  bool _attention = false;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<StageOverviewCubit, SectionState<StageOverview>>(
        builder: (context, s) => ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            const PageHeader(
              title: 'Etap dasturlari',
              subtitle:
                  'Kandidatdan Diktator Level 2 gacha: kunlik reja, testlar '
                  'va muddatlar',
            ),
            const SizedBox(height: AmsSpace.s20),
            sectionBody(
              context,
              s,
              builder: (o) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _StageCards(
                    overview: o,
                    onOpen: (l) => setState(() {
                      _tab = 1;
                      _program = l;
                    }),
                  ),
                  gap,
                  AmsTabBar(
                    tabs: ['Ustozlar · ${o.agendas.length}', 'Etap dasturi'],
                    index: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                  gap,
                  if (_tab == 0)
                    _People(
                      overview: o,
                      level: _level,
                      attention: _attention,
                      onLevel: (l) => setState(() => _level = l),
                      onAttention: (v) => setState(() => _attention = v),
                    )
                  else
                    StageProgramView(
                      level: _program,
                      onLevel: (l) => setState(() => _program = l),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _StageCards extends StatelessWidget {
  const _StageCards({required this.overview, required this.onOpen});
  final StageOverview overview;
  final ValueChanged<TeacherLevel> onOpen;

  @override
  Widget build(BuildContext context) => cardRow([
    for (final l in TeacherLevel.values)
      AmsKpiCard(
        key: ValueKey('stage-card-${l.name}'),
        label: '${l.rank}. ${l.title}',
        value: '${overview.countOf(l)}',
        caption: '${l.durationLabel} · ${salaryText(l)}',
        icon: switch (l) {
          TeacherLevel.candidate => LucideIcons.userPlus,
          TeacherLevel.assistant => LucideIcons.handshake,
          TeacherLevel.teacher => LucideIcons.presentation,
          TeacherLevel.master => LucideIcons.award,
          TeacherLevel.dictator => LucideIcons.sparkles,
          TeacherLevel.dictatorPro => LucideIcons.crown,
        },
        tone: overview.countOf(l) == 0 ? AmsTone.neutral : AmsTone.brand,
        actionLabel: 'Dastur',
        onAction: () => onOpen(l),
      ),
  ]);
}

class _People extends StatelessWidget {
  const _People({
    required this.overview,
    required this.level,
    required this.attention,
    required this.onLevel,
    required this.onAttention,
  });

  final StageOverview overview;
  final TeacherLevel? level;
  final bool attention;
  final ValueChanged<TeacherLevel?> onLevel;
  final ValueChanged<bool> onAttention;

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final a in overview.agendas)
        if ((level == null || a.level == level) &&
            (!attention || a.warnings.isNotEmpty))
          a,
    ];
    final c = context.ams;
    return GrowthPanel(
      title: 'Ustozlar rejasi',
      trailing: Wrap(
        spacing: AmsSpace.s8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AmsMenuButton<TeacherLevel>(
            label: 'Etap',
            value: level,
            options: TeacherLevel.values,
            optionLabel: (l) => l.title,
            onChanged: onLevel,
          ),
          FilterChip(
            key: const ValueKey('stages-attention'),
            label: Text('Diqqat talab · ${overview.attention.length}'),
            selected: attention,
            onSelected: onAttention,
          ),
        ],
      ),
      padding: EdgeInsets.zero,
      child: shown.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(AmsSpace.s16),
              child: AmsStateView(
                kind: AmsStateKind.empty,
                title: 'Mos ustoz topilmadi',
                message: 'Boshqa etapni tanlang yoki filtrni tozalang.',
                actionLabel: 'Filtrni tozalash',
                onAction: () {
                  onLevel(null);
                  onAttention(false);
                },
              ),
            )
          : AmsTable(
              columns: const [
                AmsColumn('Ustoz', flex: 3),
                AmsColumn('Etap', flex: 2),
                AmsColumn('Kun / hafta', flex: 2),
                AmsColumn('Reja', flex: 2),
                AmsColumn('KS video', flex: 1),
                AmsColumn('Holat', flex: 3),
                AmsColumn('', width: 70, end: true),
              ],
              rowKeys: [
                for (final a in shown) ValueKey('stage-${a.teacherId}'),
              ],
              onRowTap: (i) =>
                  context.go(StagePaths.person(shown[i].teacherId)),
              rows: [
                for (final a in shown)
                  [
                    PersonCell(
                      initials: _initials(a.enrollment.fullName),
                      name: a.enrollment.fullName,
                    ),
                    Text(a.level.title, overflow: TextOverflow.ellipsis),
                    Text(a.positionLabel, overflow: TextOverflow.ellipsis),
                    Row(
                      children: [
                        Expanded(child: AmsProgressBar(value: a.progress)),
                        const SizedBox(width: AmsSpace.s8),
                        Text('${a.doneCount}/${a.items.length}'),
                      ],
                    ),
                    Text('${a.ksDone}/${StageCatalog.ksParts}'),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: switch (a.warnings.firstOrNull) {
                        final w? => AmsBadge(w.text, tone: w.tone),
                        null => const AmsBadge('Rejada', tone: AmsTone.success),
                      },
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
    );
  }

  static String _initials(String name) => name
      .split(' ')
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p[0])
      .join();
}
