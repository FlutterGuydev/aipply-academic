import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../shell/shell_cubit.dart';
import 'candidate_modal.dart';
import 'teacher_filters_drawer.dart';
import 'teachers_list_cubit.dart';

/// Ustozlar ro'yxati (Qator 2: 1, 2, 3, 14-ekranlar).
class TeachersListPage extends StatelessWidget {
  const TeachersListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branchId = context.read<ShellCubit>().state.branchId;
    return BlocProvider(
      create: (_) => TeachersListCubit(GetIt.I(), branchId: branchId)..load(),
      child: BlocListener<ShellCubit, ShellState>(
        listenWhen: (a, b) => a.branchId != b.branchId,
        listener: (context, s) =>
            context.read<TeachersListCubit>().setBranch(s.branchId),
        child: const _View(),
      ),
    );
  }
}

String teacherPath(String id, {String? tab}) =>
    '${AdminModule.teachers.path}/$id${tab == null ? '' : '?tab=$tab'}';

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final canManage = context.read<SessionCubit>().user!.role.canManageTeachers;
    return BlocBuilder<TeachersListCubit, TeachersListState>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          _Header(state: s, canManage: canManage),
          const SizedBox(height: AmsSpace.s20),
          if (s.loading && s.all.isEmpty)
            const _Skeleton()
          else if (s.failure != null)
            AmsStateView(
              kind: s.failure is NetworkFailure
                  ? AmsStateKind.offline
                  : AmsStateKind.error,
              title: "Ma'lumot yuklanmadi",
              message: s.failure!.message,
              actionLabel: 'Qayta urinish',
              onAction: context.read<TeachersListCubit>().load,
            )
          else if (s.inBranch.isEmpty)
            AmsStateView(
              kind: AmsStateKind.empty,
              title: "Bu filialda hali ustoz yo'q",
              message: canManage
                  ? "Nomzod qo'shing — onbordingdan so'ng u shu ro'yxatda chiqadi."
                  : "Ustozlar qo'shilgach, ro'yxat shu yerda chiqadi.",
              actionLabel: canManage ? "Nomzod qo'shish" : null,
              onAction: canManage ? () => _addCandidate(context) : null,
            )
          else ...[
            _FilterRow(state: s),
            const SizedBox(height: AmsSpace.s16),
            if (s.filtered.isEmpty)
              AmsStateView(
                kind: AmsStateKind.empty,
                title: 'Hech kim topilmadi',
                message: 'Ism yozilishini tekshiring yoki filtrlarni tozalang.',
                actionLabel: 'Filtrlarni tozalash',
                onAction: context.read<TeachersListCubit>().clearFilters,
              )
            else
              _Table(state: s),
          ],
        ],
      ),
    );
  }
}

Future<void> _addCandidate(BuildContext context) async {
  final id = await showCandidateModal(context);
  if (id == null || !context.mounted) return;
  await context.read<TeachersListCubit>().load();
  if (context.mounted) context.go(teacherPath(id));
}

class _Header extends StatelessWidget {
  const _Header({required this.state, required this.canManage});

  final TeachersListState state;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final counts = countByStatus(state.inBranch);
    final summary = [
      for (final st in const [
        TeacherStatus.active,
        TeacherStatus.onboarding,
        TeacherStatus.inactive,
        TeacherStatus.archived,
      ])
        if ((counts[st] ?? 0) > 0) '${counts[st]} ${st.label.toLowerCase()}',
    ].join(', ');
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: AmsSpace.s12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ustozlar', style: context.style(AmsText.h1)),
            Text(
              state.loading && state.all.isEmpty
                  ? 'Yuklanmoqda…'
                  : summary.isEmpty
                  ? "Ustozlar yo'q"
                  : summary,
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
          ],
        ),
        Wrap(
          spacing: AmsSpace.s12,
          children: [
            AmsButton(
              label: 'Onbording',
              icon: LucideIcons.userPlus,
              variant: AmsButtonVariant.secondary,
              onPressed: () =>
                  context.go('${AdminModule.teachers.path}/onboarding'),
            ),
            if (canManage)
              AmsButton(
                label: "Nomzod qo'shish",
                icon: LucideIcons.plus,
                onPressed: () => _addCandidate(context),
              ),
          ],
        ),
      ],
    );
  }
}

class _FilterRow extends StatefulWidget {
  const _FilterRow({required this.state});
  final TeachersListState state;

  @override
  State<_FilterRow> createState() => _FilterRowState();
}

class _FilterRowState extends State<_FilterRow> {
  late final _search = TextEditingController(text: widget.state.filter.query);

  @override
  void didUpdateWidget(_FilterRow old) {
    super.didUpdateWidget(old);
    // "Filtrlarni tozalash" qidiruvni ham tozalaydi.
    if (widget.state.filter.query != _search.text) {
      _search.text = widget.state.filter.query;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static T? _single<T>(Set<T> s) => s.length == 1 ? s.first : null;
  static String? _many<T>(Set<T> s) => s.length > 1 ? '${s.length} ta' : null;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final cubit = context.read<TeachersListCubit>();
    final f = widget.state.filter;
    final directions = {
      for (final t in widget.state.all) ...t.directions,
    }.toList()..sort();
    return Wrap(
      spacing: AmsSpace.s12,
      runSpacing: AmsSpace.s12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 280,
          height: 40,
          child: TextField(
            controller: _search,
            onChanged: cubit.setQuery,
            style: context.style(AmsText.bodySmall),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Ism yoki telefon',
              hintStyle: context.style(
                AmsText.bodySmall,
                color: c.textSecondary,
              ),
              prefixIcon: Icon(
                LucideIcons.search,
                size: 16,
                color: c.textSecondary,
              ),
              suffixIcon: f.query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Tozalash',
                      icon: Icon(
                        LucideIcons.x,
                        size: 16,
                        color: c.textSecondary,
                      ),
                      onPressed: () => cubit.setQuery(''),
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
        ),
        AmsMenuButton<TeacherStatus>(
          label: 'Holat',
          value: _single(f.statuses),
          summary: _many(f.statuses),
          options: TeacherStatus.values,
          optionLabel: (s) => s.label,
          onChanged: (v) => cubit.setFilter(f.copyWith(statuses: {?v})),
        ),
        AmsMenuButton<TeacherLevel>(
          label: 'Daraja',
          value: _single(f.levels),
          summary: _many(f.levels),
          options: TeacherLevel.values,
          optionLabel: (l) => l.label,
          onChanged: (v) => cubit.setFilter(f.copyWith(levels: {?v})),
        ),
        AmsMenuButton<String>(
          label: "Yo'nalish",
          value: _single(f.directions),
          summary: _many(f.directions),
          options: directions,
          optionLabel: (d) => d,
          onChanged: (v) => cubit.setFilter(f.copyWith(directions: {?v})),
        ),
        TextButton.icon(
          onPressed: () async {
            final next = await showTeacherFiltersDrawer(
              context,
              all: widget.state.inBranch,
              initial: f,
            );
            if (next != null) cubit.setFilter(next);
          },
          icon: Icon(LucideIcons.funnel, size: 16, color: c.brandText),
          label: Text(
            f.activeCount == 0 ? 'Filtrlar' : 'Filtrlar (${f.activeCount})',
            style: context.style(AmsText.label, color: c.brandText),
          ),
        ),
      ],
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.state});
  final TeachersListState state;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final branches = context.read<ShellCubit>().state.branches;
    String branchName(String id) =>
        branches.where((b) => b.id == id).firstOrNull?.name ?? id;
    final kpiMonth = state.all
        .map((t) => t.kpi?.month)
        .whereType<DateTime>()
        .firstOrNull;
    final items = state.pageItems;
    final from = state.page * TeachersListState.pageSize + 1;
    final to = from + items.length - 1;

    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: AmsRadius.all(AmsRadius.card),
        border: Border.all(color: c.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsTable(
            minWidth: 900,
            columns: [
              const AmsColumn('Ustoz', flex: 3),
              const AmsColumn('Daraja', flex: 2),
              const AmsColumn('Guruhlar', width: 90),
              const AmsColumn('Yuklama', flex: 2),
              AmsColumn(
                kpiMonth == null
                    ? 'KPI'
                    : 'KPI, ${UzFormat.monthName(kpiMonth)}',
                width: 130,
              ),
              const AmsColumn('Holat', flex: 2),
              const AmsColumn('', width: 70, end: true),
            ],
            rowKeys: [for (final t in items) ValueKey('teacher-${t.id}')],
            onRowTap: (i) => context.go(teacherPath(items[i].id)),
            rows: [
              for (final t in items)
                [
                  Row(
                    children: [
                      AmsAvatar(t.initials, size: 32),
                      const SizedBox(width: AmsSpace.s12),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.style(AmsText.label),
                            ),
                            Text(
                              branchName(t.branchId),
                              style: context.style(
                                AmsText.caption,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Text(t.level.label),
                  Text(t.groupCount == null ? '–' : '${t.groupCount}'),
                  WorkloadCell(workload: t.workload),
                  _KpiCell(kpi: t.kpi),
                  AmsBadge(t.status.label, tone: t.status.tone),
                  Text(
                    'Ochish',
                    style: context.style(AmsText.label, color: c.brandText),
                  ),
                ],
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderDefault)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${state.filtered.length} tadan $from–$to',
                    style: context.style(
                      AmsText.bodySmall,
                      color: c.textSecondary,
                    ),
                  ),
                ),
                AmsButton(
                  label: 'Oldingi',
                  variant: AmsButtonVariant.secondary,
                  onPressed: state.hasPrev
                      ? context.read<TeachersListCubit>().prevPage
                      : null,
                ),
                const SizedBox(width: AmsSpace.s8),
                AmsButton(
                  label: 'Keyingi',
                  variant: AmsButtonVariant.secondary,
                  onPressed: state.hasNext
                      ? context.read<TeachersListCubit>().nextPage
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Yuklama: progress bar + foiz. null — "–".
class WorkloadCell extends StatelessWidget {
  const WorkloadCell({super.key, required this.workload});
  final Workload? workload;

  @override
  Widget build(BuildContext context) {
    final w = workload;
    if (w == null) return const Text('–');
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: AmsProgressBar(value: w.ratio.clamp(0, 1), tone: w.tone),
        ),
        const SizedBox(width: AmsSpace.s8),
        Text(
          '${(w.ratio * 100).round()}%',
          style: context.style(
            AmsText.bodySmallMedium,
            color: context.ams.tone(w.tone).fg,
          ),
        ),
      ],
    );
  }
}

class _KpiCell extends StatelessWidget {
  const _KpiCell({required this.kpi});
  final MonthlyKpi? kpi;

  @override
  Widget build(BuildContext context) {
    final k = kpi;
    if (k == null) return const Text('–');
    final score = k.score;
    return score == null
        ? Text(
            "Kam ma'lumot",
            style: context.style(
              AmsText.caption,
              color: context.ams.textSecondary,
            ),
          )
        : Text(
            UzFormat.decimal(score),
            style: context.style(AmsText.bodySmallMedium),
          );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Row(
        children: [
          AmsSkeleton(width: 280, height: 40),
          SizedBox(width: AmsSpace.s12),
          AmsSkeleton(width: 140, height: 40),
          SizedBox(width: AmsSpace.s12),
          AmsSkeleton(width: 140, height: 40),
        ],
      ),
      const SizedBox(height: AmsSpace.s16),
      for (var i = 0; i < 6; i++) ...[
        const AmsSkeleton(height: 48),
        const SizedBox(height: AmsSpace.s8),
      ],
    ],
  );
}
