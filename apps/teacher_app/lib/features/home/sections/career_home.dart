import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes/career_routes.dart';
import '../../career/career_widgets.dart';
import '../../shared/load_cubit.dart';

/// Bosh sahifadagi bo'limlar (etap dasturi): "Bugungi reja" — etapdagi
/// bugungi (haftalik) bandlar va progress.
/// Har bir vidjet o'z yuqori oralig'ini o'zi qo'yadi.
List<Widget> careerHomeSections(BuildContext context) => const [
  _TodayPlan(key: ValueKey('home-career')),
];

class _TodayPlan extends StatelessWidget {
  const _TodayPlan({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return BlocProvider(
      create: (_) =>
          LoadCubit<StageAgenda>(() => GetIt.I<GetMyAgenda>()(me))..load(),
      child: BlocBuilder<LoadCubit<StageAgenda>, Load<StageAgenda>>(
        builder: (context, state) => switch (state) {
          Loaded<StageAgenda>(:final value) => _Plan(agenda: value),
          // Reja yuklanmasa bosh sahifa baribir ishlaydi — bo'lim chiqmaydi.
          LoadFailed<StageAgenda>() => const SizedBox.shrink(),
          // Animatsiyali indikator: reja kelguncha kadrlar davom etadi.
          Loading<StageAgenda>() => const Padding(
            padding: EdgeInsets.only(top: AmsSpace.s24),
            child: AmsCard(child: LinearProgressIndicator()),
          ),
        },
      ),
    );
  }
}

class _Plan extends StatelessWidget {
  const _Plan({required this.agenda});
  final StageAgenda agenda;

  @override
  Widget build(BuildContext context) {
    final a = agenda;
    final c = context.ams;
    final cubit = context.read<LoadCubit<StageAgenda>>();
    void reload() => cubit.load(silent: true);
    Future<void> openAll() async {
      await context.push(CareerRoutes.career);
      reload();
    }

    // Avval bajarilmaganlar, ko'pi bilan 4 ta.
    final shown = [
      ...a.items.where((i) => !i.isDone),
      ...a.items.where((i) => i.isDone),
    ].take(4).toList();
    return Padding(
      padding: const EdgeInsets.only(top: AmsSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsSectionHeader(
            title: a.periodTitle,
            actionLabel: 'Etap dasturi',
            onAction: openAll,
          ),
          const SizedBox(height: AmsSpace.s12),
          AmsCard(
            padding: const EdgeInsets.all(AmsSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${a.level.title} · ${a.positionLabel}',
                          style: context.style(
                            AmsText.bodySmall,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                      Text(
                        '${a.doneCount}/${a.items.length}',
                        key: const ValueKey('home-career-progress'),
                        style: context.style(AmsText.bodySmallMedium),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: AmsProgressBar(
                    value: a.progress,
                    tone: a.progress >= 1 ? AmsTone.success : AmsTone.brand,
                  ),
                ),
                if (a.warnings.firstOrNull case final w?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: AmsAlert(tone: w.tone, title: w.text),
                  ),
                if (a.event case final e?)
                  AmsListRow(
                    key: const ValueKey('home-career-event'),
                    icon: LucideIcons.calendarClock,
                    iconTone: AmsTone.accent,
                    title: 'Bugungi tadbir',
                    subtitle: e,
                    dense: true,
                  ),
                for (final i in shown)
                  AgendaRow(
                    item: i,
                    onTap: () =>
                        openAgendaItem(context, a, i, onChanged: reload),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
