import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../../widgets/section_loader.dart';
import '../shell/shell_cubit.dart';
import 'academic_ui.dart';
import 'group_forms.dart';

String groupPath(String id) => '${AdminModule.groups.path}/$id';

final class GroupsListState {
  const GroupsListState({
    required this.now,
    this.loading = true,
    this.failure,
    this.overview = const GroupsOverview(groups: []),
    this.filter = const GroupFilter(),
  });

  final DateTime now;
  final bool loading;
  final Failure? failure;
  final GroupsOverview overview;
  final GroupFilter filter;

  /// Tanlangan filialdagi guruhlar (kartalardagi sonlar shulardan).
  List<AcademicGroup> get inBranch =>
      GroupFilter(branchId: filter.branchId).apply(overview.groups, now);

  List<AcademicGroup> get filtered => filter.apply(overview.groups, now);

  GroupsListState copyWith({
    bool? loading,
    Failure? Function()? failure,
    GroupsOverview? overview,
    GroupFilter? filter,
  }) => GroupsListState(
    now: now,
    loading: loading ?? this.loading,
    failure: failure != null ? failure() : this.failure,
    overview: overview ?? this.overview,
    filter: filter ?? this.filter,
  );
}

class GroupsListCubit extends Cubit<GroupsListState> {
  GroupsListCubit(this._get, Clock clock, {String? branchId})
    : super(
        GroupsListState(
          now: clock.now(),
          filter: GroupFilter(branchId: branchId),
        ),
      );

  final GetGroups _get;

  Future<void> load() async {
    emit(state.copyWith(loading: true, failure: () => null));
    final r = await _get();
    if (isClosed) return;
    emit(
      r.fold(
        (f) => state.copyWith(loading: false, failure: () => f),
        (o) => state.copyWith(loading: false, overview: o),
      ),
    );
  }

  void setFilter(GroupFilter f) => emit(state.copyWith(filter: f));

  void setBranch(String? id) =>
      setFilter(state.filter.copyWith(branchId: () => id));
}

/// Guruhlar ro'yxati: ustoz, jadval, dastur va xavf.
class GroupsPage extends StatelessWidget {
  const GroupsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => GroupsListCubit(
      GetIt.I(),
      GetIt.I(),
      branchId: context.read<ShellCubit>().state.branchId,
    )..load(),
    child: BlocListener<ShellCubit, ShellState>(
      listenWhen: (a, b) => a.branchId != b.branchId,
      listener: (context, s) =>
          context.read<GroupsListCubit>().setBranch(s.branchId),
      child: const _View(),
    ),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final canManage = context.read<SessionCubit>().user!.role.canManageGroups;
    return BlocBuilder<GroupsListCubit, GroupsListState>(
      builder: (context, s) {
        final cubit = context.read<GroupsListCubit>();
        final groups = s.inBranch;
        final high = groups
            .where((g) => g.assess(s.now).risk == GroupRisk.high)
            .length;
        return ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            PageHeader(
              title: 'Guruhlar',
              subtitle: s.loading && s.overview.groups.isEmpty
                  ? 'Yuklanmoqda…'
                  : groups.isEmpty
                  ? "Guruhlar yo'q"
                  : '${groups.length} faol guruh, $high tasida yuqori xavf',
              actions: [
                if (canManage)
                  AmsButton(
                    key: const ValueKey('group-create'),
                    label: 'Guruh yaratish',
                    icon: LucideIcons.plus,
                    onPressed: () => _create(context),
                  ),
              ],
            ),
            const SizedBox(height: AmsSpace.s20),
            if (s.loading && s.overview.groups.isEmpty)
              const ListSkeletonBlock()
            else if (s.failure != null)
              failureView(s.failure!, onRetry: cubit.load)
            else if (groups.isEmpty)
              AmsStateView(
                kind: AmsStateKind.empty,
                title: "Bu filialda hali guruh yo'q",
                message: canManage
                    ? 'Guruh yarating va unga ustoz biriktiring.'
                    : "Guruhlar yaratilgach, ro'yxat shu yerda chiqadi.",
                actionLabel: canManage ? 'Guruh yaratish' : null,
                onAction: canManage ? () => _create(context) : null,
              )
            else ...[
              _Cards(state: s),
              const SizedBox(height: AmsSpace.s20),
              _Filters(state: s),
              const SizedBox(height: AmsSpace.s16),
              if (s.filtered.isEmpty)
                AmsStateView(
                  kind: AmsStateKind.empty,
                  title: 'Guruh topilmadi',
                  message:
                      'Kod yoki ismni tekshiring yoki filtrlarni tozalang.',
                  actionLabel: 'Filtrlarni tozalash',
                  onAction: () => cubit.setFilter(s.filter.cleared()),
                )
              else
                _Table(state: s),
            ],
          ],
        );
      },
    );
  }
}

Future<void> _create(BuildContext context) async {
  final g = await showCreateGroupModal(context);
  if (g == null || !context.mounted) return;
  showAmsToast(context, '${g.code} guruhi yaratildi');
  context.go(groupPath(g.id));
}

class _Cards extends StatelessWidget {
  const _Cards({required this.state});
  final GroupsListState state;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final cubit = context.read<GroupsListCubit>();
    final groups = s.inBranch;
    final risks = [for (final g in groups) g.assess(s.now).risk];
    final high = risks.where((r) => r == GroupRisk.high).length;
    final medium = risks.where((r) => r == GroupRisk.medium).length;
    final students = groups.fold(0, (n, g) => n + g.studentCount);
    final avg = students == 0
        ? 0.0
        : groups.fold(0.0, (n, g) => n + g.attendance * g.studentCount) /
              students;
    final waiting = groups
        .where((g) => s.overview.awaitingSubstitute.contains(g.id))
        .toList();
    return cardRow([
      AmsKpiCard(
        label: 'Faol guruhlar',
        value: '${groups.length}',
        caption: "$students nafar o'quvchi",
        icon: LucideIcons.boxes,
      ),
      AmsKpiCard(
        label: 'Yuqori xavf',
        value: '$high',
        caption: "O'rta xavf: $medium ta",
        icon: LucideIcons.triangleAlert,
        tone: high > 0 ? AmsTone.danger : AmsTone.success,
        actionLabel: high > 0 ? "Ko'rsatish" : null,
        onAction: () =>
            cubit.setFilter(s.filter.copyWith(risk: () => GroupRisk.high)),
      ),
      AmsKpiCard(
        label: "O'rtacha davomat",
        value: '${(avg * 100).round()}%',
        caption: 'Oxirgi 4 hafta',
        icon: LucideIcons.userCheck,
        tone: avg < GroupAssessment.mediumAttendance
            ? AmsTone.warning
            : AmsTone.success,
      ),
      AmsKpiCard(
        label: "O'rinbosar kerak",
        value: '${waiting.length}',
        caption: waiting.isEmpty
            ? 'Bugun barcha darslarda ustoz bor'
            : 'Bugun: ${waiting.map((g) => g.code).join(', ')}',
        icon: LucideIcons.userX,
        tone: waiting.isEmpty ? AmsTone.neutral : AmsTone.danger,
        actionLabel: 'Darslarni ochish',
        onAction: () => context.go(AdminModule.lessons.path),
      ),
    ]);
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.state});
  final GroupsListState state;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final cubit = context.read<GroupsListCubit>();
    final f = state.filter;
    final groups = state.inBranch;
    final courses = <String, String>{
      for (final g in groups) g.courseId: g.courseName,
    };
    final teachers = <String, String>{
      for (final g in groups) g.teacherId: g.teacherName,
    };
    final teacherIds = teachers.keys.toList()
      ..sort((a, b) => teachers[a]!.compareTo(teachers[b]!));
    return Wrap(
      spacing: AmsSpace.s12,
      runSpacing: AmsSpace.s12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SearchBox(
          hint: 'Guruh kodi yoki ustoz',
          value: f.query,
          onChanged: (q) => cubit.setFilter(f.copyWith(query: q)),
        ),
        AmsMenuButton<String>(
          label: 'Kurs',
          value: f.courseId,
          options: courses.keys.toList(),
          optionLabel: (id) => courses[id] ?? id,
          onChanged: (v) => cubit.setFilter(f.copyWith(courseId: () => v)),
        ),
        AmsMenuButton<GroupRisk>(
          label: 'Xavf',
          value: f.risk,
          options: GroupRisk.values,
          optionLabel: (r) => r.label,
          onChanged: (v) => cubit.setFilter(f.copyWith(risk: () => v)),
        ),
        AmsMenuButton<String>(
          label: 'Ustoz',
          value: f.teacherId,
          options: teacherIds,
          optionLabel: (id) => teachers[id] ?? id,
          onChanged: (v) => cubit.setFilter(f.copyWith(teacherId: () => v)),
        ),
        if (!f.isEmpty)
          TextButton(
            onPressed: () => cubit.setFilter(f.cleared()),
            child: Text(
              'Tozalash',
              style: context.style(AmsText.label, color: c.brandText),
            ),
          ),
      ],
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.state});
  final GroupsListState state;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final items = state.filtered
      ..sort((a, b) {
        final ra = a.assess(state.now).risk.index;
        final rb = b.assess(state.now).risk.index;
        return rb != ra ? rb.compareTo(ra) : a.code.compareTo(b.code);
      });
    final branches = context.read<ShellCubit>().state.branches;
    String branchName(String id) =>
        branches.where((b) => b.id == id).firstOrNull?.name ?? id;
    Widget twoLine(String a, String b) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          a,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.style(AmsText.label),
        ),
        Text(
          b,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.style(AmsText.caption, color: c.textSecondary),
        ),
      ],
    );
    return TableCard(
      footer: Text(
        '${state.inBranch.length} tadan ${items.length} ta ko\'rsatilmoqda',
        style: context.style(AmsText.bodySmall, color: c.textSecondary),
      ),
      child: AmsTable(
        minWidth: 1000,
        columns: const [
          AmsColumn('Guruh', flex: 3),
          AmsColumn('Ustoz', flex: 3),
          AmsColumn('Jadval', flex: 3),
          AmsColumn('Dars', flex: 2),
          AmsColumn("O'quvchilar", width: 100),
          AmsColumn('Davomat', width: 90),
          AmsColumn('Xavf', width: 100),
          AmsColumn('', width: 70, end: true),
        ],
        rowKeys: [for (final g in items) ValueKey('group-${g.id}')],
        onRowTap: (i) => context.go(groupPath(items[i].id)),
        rows: [
          for (final g in items)
            [
              twoLine(g.code, g.courseName),
              Row(
                children: [
                  AmsAvatar(
                    g.teacherName
                        .split(' ')
                        .where((p) => p.isNotEmpty)
                        .map((p) => p[0])
                        .take(2)
                        .join(),
                    size: 28,
                  ),
                  const SizedBox(width: AmsSpace.s8),
                  Flexible(
                    child: Text(
                      g.teacherName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.style(AmsText.bodySmall),
                    ),
                  ),
                ],
              ),
              twoLine(g.slot.label, '${g.room} · ${branchName(g.branchId)}'),
              Row(
                children: [
                  Flexible(
                    child: SizedBox(
                      width: 60,
                      child: AmsProgressBar(value: g.progress),
                    ),
                  ),
                  const SizedBox(width: AmsSpace.s8),
                  Text(
                    '${g.lessonsDone}/${g.lessonsTotal}',
                    style: context.style(AmsText.bodySmallMedium),
                  ),
                ],
              ),
              Text('${g.studentCount}'),
              Text(
                '${(g.attendance * 100).round()}%',
                style: context.style(
                  AmsText.bodySmallMedium,
                  color: g.attendance < GroupAssessment.highAttendance
                      ? c.dangerText
                      : g.attendance < GroupAssessment.mediumAttendance
                      ? c.warningText
                      : null,
                ),
              ),
              Builder(
                builder: (context) {
                  final r = g.assess(state.now).risk;
                  return AmsBadge(r.label, tone: r.tone);
                },
              ),
              Text(
                'Ochish',
                style: context.style(AmsText.label, color: c.brandText),
              ),
            ],
        ],
      ),
    );
  }
}
