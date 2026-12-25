import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../quality/quality_common.dart';
import '../shell/shell_cubit.dart';
import 'create_task_modal.dart';
import 'task_admin_drawer.dart';
import 'tasks_admin_cubit.dart';

/// Vazifalar (admin): berish, topshirish, tekshirish.
class TasksAdminPage extends StatelessWidget {
  const TasksAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branchId = context.read<ShellCubit>().state.branchId;
    return BlocProvider(
      create: (_) => TasksAdminCubit(GetIt.I(), branchId: branchId)..load(),
      child: BlocListener<ShellCubit, ShellState>(
        listenWhen: (a, b) => a.branchId != b.branchId,
        listener: (context, s) =>
            context.read<TasksAdminCubit>().setBranch(s.branchId),
        child: const _View(),
      ),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  Future<void> _create(BuildContext context) async {
    final cubit = context.read<TasksAdminCubit>();
    final n = await showCreateTaskModal(
      context,
      branchId: cubit.state.filter.branchId,
    );
    if (n == null || !context.mounted) return;
    showAmsToast(
      context,
      n == 1 ? 'Vazifa berildi' : 'Vazifa $n ta ustozga berildi',
    );
    await cubit.load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final role = context.read<SessionCubit>().user!.role;
    return BlocBuilder<TasksAdminCubit, TasksAdminState>(
      builder: (context, s) {
        final o = s.overview;
        final b = s.branchOnly;
        return ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            ModuleHeader(
              title: 'Vazifalar',
              subtitle: o == null
                  ? 'Berish, topshirish, tekshirish'
                  : '${o.count(AdminTaskTab.all, b)} ta vazifa, '
                        '${o.count(AdminTaskTab.inReview, b)} tasi tekshiruvda',
              actions: [
                if (role.canAssignTasks)
                  AmsButton(
                    key: const ValueKey('task-create'),
                    label: 'Vazifa yaratish',
                    icon: LucideIcons.plus,
                    onPressed: () => _create(context),
                  ),
              ],
            ),
            const SizedBox(height: AmsSpace.s20),
            if (s.loading && o == null)
              const ListPageSkeleton()
            else if (s.failure != null && o == null)
              failureView(s.failure!, context.read<TasksAdminCubit>().load)
            else if (o != null) ...[
              _Cards(overview: o, filter: b),
              const SizedBox(height: AmsSpace.s20),
              AmsTabBar(
                tabs: [
                  for (final t in AdminTaskTab.values)
                    '${t.label} · ${o.count(t, b)}',
                ],
                index: s.tab.index,
                onChanged: (i) => context.read<TasksAdminCubit>().setTab(
                  AdminTaskTab.values[i],
                ),
              ),
              const SizedBox(height: AmsSpace.s16),
              _Filters(state: s),
              const SizedBox(height: AmsSpace.s16),
              if (o.count(AdminTaskTab.all, b) == 0)
                AmsStateView(
                  kind: AmsStateKind.empty,
                  title: "Bu filialda hali vazifa yo'q",
                  message: role.canAssignTasks
                      ? 'Ustozlarga vazifa bering — ular ilovada darhol ko\'radi.'
                      : "Vazifalar berilgach, shu yerda chiqadi.",
                  actionLabel: role.canAssignTasks ? 'Vazifa yaratish' : null,
                  onAction: role.canAssignTasks ? () => _create(context) : null,
                )
              else if (s.visible.isEmpty)
                AmsStateView(
                  kind: AmsStateKind.empty,
                  title: 'Vazifa topilmadi',
                  message:
                      s.filter.query.isNotEmpty || s.filter.assigneeId != null
                      ? 'Qidiruv yoki ustoz filtrini tozalang.'
                      : "Bu bo'limda hozircha vazifa yo'q.",
                  actionLabel:
                      s.filter.query.isNotEmpty || s.filter.assigneeId != null
                      ? 'Filtrlarni tozalash'
                      : null,
                  onAction: () => context.read<TasksAdminCubit>()
                    ..setQuery('')
                    ..setAssignee(null),
                )
              else
                _Table(rows: s.visible, now: o.now),
            ],
          ],
        );
      },
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards({required this.overview, required this.filter});
  final TaskOverview overview;
  final AdminTaskFilter filter;

  @override
  Widget build(BuildContext context) {
    final o = overview;
    final cubit = context.read<TasksAdminCubit>();
    final overdue = o.count(AdminTaskTab.overdue, filter);
    return cardRow([
      AmsKpiCard(
        label: "Muddati o'tgan",
        value: '$overdue',
        caption: overdue == 0
            ? "Kechikkan vazifa yo'q"
            : '${o.overdueOverDay(filter)} tasi 24 soatdan oshgan',
        icon: LucideIcons.alarmClock,
        tone: overdue == 0 ? AmsTone.success : AmsTone.danger,
        actionLabel: "Ro'yxatni ochish",
        onAction: () => cubit.setTab(AdminTaskTab.overdue),
      ),
      AmsKpiCard(
        label: 'Tekshiruvda',
        value: '${o.count(AdminTaskTab.inReview, filter)}',
        caption: 'Tasdiq yoki izoh kutmoqda',
        icon: LucideIcons.fileSearch,
        tone: AmsTone.warning,
        actionLabel: 'Tekshirish',
        onAction: () => cubit.setTab(AdminTaskTab.inReview),
      ),
      AmsKpiCard(
        label: 'Kutilayotgan vazifalar',
        value: '${o.pending(filter)}',
        caption: '${o.dueToday(filter)} tasi bugun tugaydi',
        icon: LucideIcons.listTodo,
        actionLabel: 'Faollarini ko\'rish',
        onAction: () => cubit.setTab(AdminTaskTab.active),
      ),
      AmsKpiCard(
        label: 'Tasdiqlangan',
        value: '${o.count(AdminTaskTab.approved, filter)}',
        caption: 'Yopilgan vazifalar',
        icon: LucideIcons.circleCheck,
        tone: AmsTone.success,
        actionLabel: "Ro'yxatni ochish",
        onAction: () => cubit.setTab(AdminTaskTab.approved),
      ),
    ]);
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.state});
  final TasksAdminState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TasksAdminCubit>();
    final rows = state.overview!.rows.where(state.branchOnly.matches);
    final people = <String, String>{
      for (final r in rows) r.task.assigneeId: r.assigneeName,
    };
    final ids = people.keys.toList()
      ..sort((a, b) => people[a]!.compareTo(people[b]!));
    return Wrap(
      spacing: AmsSpace.s12,
      runSpacing: AmsSpace.s12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SearchBox(
          hint: 'Vazifa yoki ustoz',
          value: state.filter.query,
          onChanged: cubit.setQuery,
        ),
        AmsMenuButton<String>(
          label: 'Ustoz',
          value: state.filter.assigneeId,
          options: ids,
          optionLabel: (id) => people[id] ?? id,
          onChanged: cubit.setAssignee,
        ),
      ],
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.rows, required this.now});
  final List<TaskRow> rows;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final branches = context.read<ShellCubit>().state.branches;
    return TablePanel(
      child: AmsTable(
        minWidth: 900,
        columns: const [
          AmsColumn('Vazifa', flex: 4),
          AmsColumn('Ustoz', flex: 3),
          AmsColumn('Muddat', flex: 2),
          AmsColumn('Ustuvorlik', width: 100),
          AmsColumn('Holat', width: 140),
          AmsColumn('', width: 70, end: true),
        ],
        rowKeys: [for (final r in rows) ValueKey('admin-task-${r.task.id}')],
        onRowTap: (i) => _open(context, rows[i]),
        rows: [
          for (final r in rows)
            () {
              final status = r.task.effectiveStatus(now);
              final overdue = status == TaskStatus.overdue;
              return [
                TwoLineCell(r.task.title, 'Berdi: ${r.assignedByName}'),
                PersonCell(
                  name: r.assigneeName,
                  caption: branchName(branches, r.branchId),
                ),
                TwoLineCell(
                  UzFormat.dateTime(r.task.deadline),
                  overdue
                      ? lateBy(now, r.task.deadline)
                      : status == TaskStatus.approved
                      ? null
                      : UzFormat.dueBadge(now, r.task.deadline),
                  captionColor: overdue ? c.dangerText : null,
                ),
                Text(r.task.priority.label),
                AmsBadge(status.label, tone: status.tone),
                Text(
                  'Ochish',
                  style: context.style(AmsText.label, color: c.brandText),
                ),
              ];
            }(),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, TaskRow row) async {
    final changed = await showTaskAdminDrawer(context, row);
    if (changed == true && context.mounted) {
      await context.read<TasksAdminCubit>().load(silent: true);
    }
  }
}
