import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/load_cubit.dart';
import 'discipline_tab.dart';
import 'evaluations_tab.dart';
import 'kpi_tab.dart';
import 'level_tab.dart';
import 'plan_tab.dart';

enum GrowthTab {
  level('Daraja'),
  kpi('KPI'),
  evaluations('Baholash'),
  plan('Reja'),
  discipline('Intizom');

  const GrowthTab(this.label);
  final String label;
}

/// "Rivojlanish" tabi: daraja, KPI, baholashlar, reja va (ish bo'lsa)
/// intizom. Har bir bo'lim o'z [LoadCubit] i bilan — birinchi ochilganda
/// yuklanadi va tab almashganda saqlanadi.
class GrowthPage extends StatelessWidget {
  const GrowthPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    final sl = GetIt.I;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => LoadCubit<MyLevel>(() => sl<GetMyLevel>()(me))..load(),
        ),
        BlocProvider(
          create: (_) =>
              LoadCubit<KpiReport>(() => sl<GetTeacherKpi>()(me.id))..load(),
        ),
        BlocProvider(
          create: (_) =>
              LoadCubit<List<Observation>>(() => sl<GetMyEvaluations>()(me))
                ..load(),
        ),
        BlocProvider(
          create: (_) =>
              LoadCubit<DevelopmentPlan>(() => sl<GetMyPlan>()(me))..load(),
        ),
        // Darhol: "Intizom" tabi faqat ish bo'lsa ko'rinadi.
        BlocProvider(
          lazy: false,
          create: (_) => LoadCubit<List<DisciplineCase>>(
            () => sl<GetMyDisciplineCases>()(me),
          )..load(),
        ),
      ],
      child: const _GrowthView(),
    );
  }
}

class _GrowthView extends StatefulWidget {
  const _GrowthView();

  @override
  State<_GrowthView> createState() => _GrowthViewState();
}

class _GrowthViewState extends State<_GrowthView> {
  GrowthTab _tab = GrowthTab.level;

  @override
  Widget build(BuildContext context) {
    final cases = context.watch<LoadCubit<List<DisciplineCase>>>().value;
    final tabs = [
      for (final t in GrowthTab.values)
        if (t != GrowthTab.discipline || (cases?.isNotEmpty ?? false)) t,
    ];
    final tab = tabs.contains(_tab) ? _tab : GrowthTab.level;
    return Scaffold(
      appBar: AppBar(title: const Text('Rivojlanish')),
      body: Column(
        children: [
          Padding(
            // O'ngda chekka yo'q: oxirgi tabning o'z oralig'i bor.
            padding: const EdgeInsets.only(left: AmsSpace.s16),
            child: AmsTabBar(
              key: const ValueKey('growth-tabs'),
              tabs: [for (final t in tabs) t.label],
              index: tabs.indexOf(tab),
              onChanged: (i) => setState(() => _tab = tabs[i]),
            ),
          ),
          Expanded(
            child: switch (tab) {
              GrowthTab.level => const LevelTab(),
              GrowthTab.kpi => const KpiTab(),
              GrowthTab.evaluations => const EvaluationsTab(),
              GrowthTab.plan => const PlanTab(),
              GrowthTab.discipline => const DisciplineCasesTab(),
            },
          ),
        ],
      ),
    );
  }
}
