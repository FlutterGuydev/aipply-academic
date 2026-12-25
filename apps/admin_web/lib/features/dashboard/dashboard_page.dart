import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../curricula/curricula_page.dart' show coursePath;
import '../groups/groups_page.dart' show groupPath;
import '../growth/growth_widgets.dart' show GrowthPaths;
import '../shell/shell_cubit.dart';
import 'dashboard_cubit.dart';
import 'dashboard_sections.dart';
import 'lesson_drawer.dart';

/// Boshqaruv paneli: rahbar kunni bitta ekranda ko'radi va qaror kutayotgan
/// ishga darhol o'tadi.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branchId = context.read<ShellCubit>().state.branchId;
    return BlocProvider(
      create: (_) =>
          DashboardCubit(GetIt.I(), GetIt.I())..load(branchId: branchId),
      child: BlocListener<ShellCubit, ShellState>(
        listenWhen: (a, b) => a.branchId != b.branchId,
        listener: (context, s) =>
            context.read<DashboardCubit>().load(branchId: s.branchId),
        child: const _DashboardView(),
      ),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    final now = GetIt.I<Clock>().now();
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          _Header(now: state is DashboardLoaded ? state.now : now),
          const SizedBox(height: AmsSpace.s20),
          ...switch (state) {
            DashboardLoading() => [const DashboardSkeleton()],
            DashboardFailed(:final failure) => [
              AmsStateView(
                kind: failure is NetworkFailure
                    ? AmsStateKind.offline
                    : AmsStateKind.error,
                title: "Ma'lumot yuklanmadi",
                message:
                    '${failure.message} Kiritilgan ma\'lumotlar o\'zgarmagan.',
                actionLabel: 'Qayta urinish',
                onAction: context.read<DashboardCubit>().retry,
              ),
            ],
            DashboardLoaded(:final data) when data.isEmpty => [
              AmsStateView(
                kind: AmsStateKind.empty,
                title: "Bu filialda hali dars yo'q",
                message:
                    'Avval guruh yarating va unga ustoz biriktiring. '
                    "Keyin ko'rsatkichlar shu yerda chiqadi.",
                actionLabel: 'Guruh yaratish',
                onAction: () => context.go(AdminModule.groups.path),
              ),
            ],
            DashboardLoaded(:final data, :final now) => [
              _Loaded(data: data, now: now),
            ],
          },
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: AmsSpace.s12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Boshqaruv paneli', style: context.style(AmsText.h1)),
            Text(
              UzFormat.dayHeaderWithTime(now),
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
          ],
        ),
        Wrap(
          spacing: AmsSpace.s12,
          children: [
            AmsButton(
              label: 'Hisobotni yuklash',
              icon: LucideIcons.fileText,
              variant: AmsButtonVariant.secondary,
              onPressed: () => context.go(AdminModule.reports.path),
            ),
            AmsButton(
              label: 'Vazifa yaratish',
              icon: LucideIcons.plus,
              onPressed: () => context.go(AdminModule.tasks.path),
            ),
          ],
        ),
      ],
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.data, required this.now});

  final AdminDashboard data;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    void openLesson(Lesson l) => showLessonDrawer(context, l, now);
    void go(AdminModule m) => context.go(m.path);
    // Har bir yozuvning id'si — ochiladigan obyekt (ariza, nomzod, kurs).
    void openDecision(PendingDecision d) => switch (d.kind) {
      DecisionKind.levelApplication => context.go(
        GrowthPaths.application(d.id),
      ),
      DecisionKind.onboarding => context.go(
        '${AdminModule.teachers.path}/onboarding/${d.id}?tab=qaror',
      ),
      DecisionKind.curriculumVersion => context.go(coursePath(d.id)),
      DecisionKind.appeal => go(AdminModule.quality),
      DecisionKind.kpiSettings => go(AdminModule.kpi),
    };
    void openWarning(AcademicWarning w) => switch (w.kind) {
      WarningKind.roomConflict => go(AdminModule.schedule),
      WarningKind.overload => go(AdminModule.teachers),
      WarningKind.curriculumBehind => context.go(
        groupPath('grp_${w.title.split(' ').first}'),
      ),
    };

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 1100;
        const gap = SizedBox(width: AmsSpace.s16, height: AmsSpace.s16);
        Widget pair(Widget a, Widget b, {int flexA = 2, int flexB = 1}) => wide
            ? IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: flexA, child: a),
                    gap,
                    Expanded(flex: flexB, child: b),
                  ],
                ),
              )
            : Column(children: [a, gap, b]);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final alert in data.urgentAlerts) ...[
              AmsAlert(
                tone: AmsTone.danger,
                title:
                    '${alert.lesson.groupCode} guruhiga o\'rinbosar topilmagan',
                body:
                    'Dars bugun ${UzFormat.time(alert.lesson.startsAt)} da boshlanadi. '
                    '${UzFormat.timeLeft(alert.timeLeft(now))}.',
                actionLabel: "O'rinbosar tanlash",
                onAction: () => openLesson(alert.lesson),
              ),
              gap,
            ],
            KpiGrid(metrics: data.metrics, onOpen: go),
            gap,
            pair(
              TodayLessonsTable(
                lessons: data.todayLessons,
                onOpen: openLesson,
                onAll: () => go(AdminModule.schedule),
              ),
              PendingDecisionsCard(
                decisions: data.pendingDecisions,
                now: now,
                onAll: () => go(AdminModule.promotion),
                onOpen: openDecision,
              ),
            ),
            gap,
            if (wide)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: WorkloadsCard(
                        workloads: data.workloads,
                        onAll: () => go(AdminModule.teachers),
                      ),
                    ),
                    gap,
                    Expanded(
                      child: WarningsCard(
                        warnings: data.warnings,
                        onAll: () => go(AdminModule.reports),
                        onOpen: openWarning,
                      ),
                    ),
                    gap,
                    Expanded(
                      child: ActivityCard(
                        entries: data.recentActivity,
                        onAll: () => go(AdminModule.audit),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              WorkloadsCard(
                workloads: data.workloads,
                onAll: () => go(AdminModule.teachers),
              ),
              gap,
              WarningsCard(
                warnings: data.warnings,
                onAll: () => go(AdminModule.reports),
                onOpen: openWarning,
              ),
              gap,
              ActivityCard(
                entries: data.recentActivity,
                onAll: () => go(AdminModule.audit),
              ),
            ],
          ],
        );
      },
    );
  }
}
