import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../growth/growth_widgets.dart';
import '../shell/shell_cubit.dart';
import 'exam_modals.dart';

typedef ExamBoardCubit = SectionCubit<ExamBoard>;

enum _Tab { exams, attempts, projects }

/// "Imtihon va loyiha" (TZ 3-bo'lim): har 2 oyda imtihon, 6 oyda 3 urinish,
/// O'qituvchi → Master va Master → Diktator uchun loyiha.
class ExamsPage extends StatelessWidget {
  const ExamsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ExamBoardCubit(() => GetIt.I<GetExamBoard>()())..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  _Tab _tab = _Tab.exams;

  ExamBoardCubit get _cubit => context.read<ExamBoardCubit>();

  Future<void> _schedule(ExamBoard b, {String? teacherId}) async {
    final e = await showScheduleExamModal(context, b, teacherId: teacherId);
    if (e == null || !mounted) return;
    showAmsToast(
      context,
      'Imtihon ${UzFormat.dateTime(e.scheduledAt)} ga belgilandi',
    );
    await _cubit.load(silent: true);
  }

  Future<void> _record(StageExam exam) async {
    final e = await showRecordResultModal(context, exam);
    if (e == null || !mounted) return;
    final a = e.attempt!;
    showAmsToast(
      context,
      '${e.teacherName}: ${a.scoreLabel}, ${a.verdict.toLowerCase()}',
      success: a.passed,
    );
    await _cubit.load(silent: true);
  }

  Future<void> _cancel(StageExam exam) async {
    final r = await runGrowthAction(
      context,
      () => GetIt.I<CancelStageExam>()(exam, by: currentUser(context)),
      success: 'Imtihon bekor qilindi',
    );
    if (r != null && mounted) await _cubit.load(silent: true);
  }

  Future<void> _assign(ExamBoard b) async {
    final p = await showAssignProjectModal(context, b);
    if (p == null || !mounted) return;
    showAmsToast(context, 'Loyiha berildi');
    await _cubit.load(silent: true);
  }

  Future<void> _openProject(StageProject p) async {
    final changed = await showProjectDrawer(context, p);
    if (changed == true && mounted) await _cubit.load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final role = context.read<SessionCubit>().user?.role;
    if (role == null) return const SizedBox.shrink();
    final branchId = context.select((ShellCubit c) => c.state.branchId);
    return BlocBuilder<ExamBoardCubit, SectionState<ExamBoard>>(
      builder: (context, s) {
        final loaded = switch (s) {
          SectionLoaded(:final value) => value.forBranch(branchId),
          _ => null,
        };
        return ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            PageHeader(
              title: 'Imtihon va loyiha',
              subtitle:
                  "Har 2 oyda imtihon, 6 oyda 3 urinish; Master va Diktator "
                  "uchun loyiha",
              actions: [
                if (role.canAssignProjects && loaded != null)
                  AmsButton(
                    key: const ValueKey('project-assign'),
                    label: 'Loyiha berish',
                    icon: LucideIcons.briefcase,
                    variant: AmsButtonVariant.secondary,
                    onPressed: () => _assign(loaded),
                  ),
                if (role.canManageExams && loaded != null)
                  AmsButton(
                    key: const ValueKey('exam-schedule'),
                    label: 'Imtihon belgilash',
                    icon: LucideIcons.plus,
                    onPressed: () => _schedule(loaded),
                  ),
              ],
            ),
            const SizedBox(height: AmsSpace.s20),
            sectionBody(
              context,
              s,
              builder: (all) =>
                  _content(context, all.forBranch(branchId), role),
            ),
          ],
        );
      },
    );
  }

  Widget _content(BuildContext context, ExamBoard b, UserRole role) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      cardRow([
        AmsKpiCard(
          label: 'Belgilangan imtihonlar',
          value: '${b.scheduled.length}',
          caption: 'Natija kiritilishi kerak',
          icon: LucideIcons.calendarClock,
          actionLabel: "Ro'yxatni ko'rish",
          onAction: () => setState(() => _tab = _Tab.exams),
        ),
        AmsKpiCard(
          label: 'Topshirish mumkin',
          value: '${b.count(ExamState.allowed)}',
          caption: 'Imtihon belgilanmagan bo\'lishi mumkin',
          icon: LucideIcons.fileCheck,
          tone: AmsTone.accent,
          actionLabel: 'Urinishlar',
          onAction: () => setState(() => _tab = _Tab.attempts),
        ),
        AmsKpiCard(
          label: 'Qulflangan',
          value: '${b.count(ExamState.locked)}',
          caption: '3 urinish ishlatilgan',
          icon: LucideIcons.lock,
          tone: b.count(ExamState.locked) == 0
              ? AmsTone.neutral
              : AmsTone.danger,
        ),
        AmsKpiCard(
          label: 'Loyiha tekshiruvda',
          value: '${b.projectsInReview}',
          caption: 'Keyingi etapga tayyor: ${b.ready}',
          icon: LucideIcons.briefcase,
          tone: b.projectsInReview == 0 ? AmsTone.neutral : AmsTone.warning,
          actionLabel: 'Loyihalar',
          onAction: () => setState(() => _tab = _Tab.projects),
        ),
      ]),
      gap,
      AmsTabBar(
        tabs: [
          'Imtihonlar · ${b.scheduled.length}',
          'Urinishlar · ${b.statuses.length}',
          'Loyihalar · ${b.projects.length}',
        ],
        index: _tab.index,
        onChanged: (i) => setState(() => _tab = _Tab.values[i]),
      ),
      const SizedBox(height: AmsSpace.s16),
      switch (_tab) {
        _Tab.exams => _examsTab(context, b, role),
        _Tab.attempts => _attemptsTab(context, b, role),
        _Tab.projects => _projectsTab(context, b),
      },
    ],
  );

  Widget _examsTab(BuildContext context, ExamBoard b, UserRole role) {
    final scheduled = b.scheduled;
    final results = b.results.take(10).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GrowthPanel(
          title: 'Belgilangan',
          padding: EdgeInsets.zero,
          child: scheduled.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(AmsSpace.s16),
                  child: Text("Belgilangan imtihon yo'q."),
                )
              : AmsTable(
                  columns: const [
                    AmsColumn('Sana', flex: 2),
                    AmsColumn('Ustoz', flex: 3),
                    AmsColumn('Etap', flex: 2),
                    AmsColumn('Shakli', flex: 2),
                    AmsColumn('Imtihon oluvchi', flex: 2),
                    AmsColumn('', width: 240, end: true),
                  ],
                  rowKeys: [
                    for (final e in scheduled) ValueKey('exam-${e.id}'),
                  ],
                  rows: [
                    for (final e in scheduled)
                      [
                        Text(UzFormat.dateTime(e.scheduledAt)),
                        PersonCell(initials: e.initials, name: e.teacherName),
                        Text('${e.level.title} → ${e.level.next?.title ?? ''}'),
                        Text(e.format.label, overflow: TextOverflow.ellipsis),
                        Text(e.examinerName, overflow: TextOverflow.ellipsis),
                        if (role.canManageExams)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              AmsButton(
                                key: ValueKey('exam-cancel-${e.id}'),
                                label: 'Bekor',
                                variant: AmsButtonVariant.ghost,
                                onPressed: () => _cancel(e),
                              ),
                              const SizedBox(width: AmsSpace.s8),
                              AmsButton(
                                key: ValueKey('exam-record-${e.id}'),
                                label: 'Natija',
                                variant: AmsButtonVariant.secondary,
                                onPressed: () => _record(e),
                              ),
                            ],
                          )
                        else
                          const SizedBox.shrink(),
                      ],
                  ],
                ),
        ),
        gap,
        GrowthPanel(
          title: 'Oxirgi natijalar',
          padding: EdgeInsets.zero,
          child: results.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(AmsSpace.s16),
                  child: Text("Hali natija yo'q."),
                )
              : AmsTable(
                  columns: const [
                    AmsColumn('Sana', flex: 2),
                    AmsColumn('Ustoz', flex: 3),
                    AmsColumn('Ball', flex: 1),
                    AmsColumn('Natija', flex: 1),
                    AmsColumn('Izoh', flex: 4),
                  ],
                  rows: [
                    for (final e in results)
                      [
                        Text(UzFormat.date(e.attempt!.takenAt)),
                        PersonCell(initials: e.initials, name: e.teacherName),
                        Text(e.attempt!.scoreLabel),
                        AmsBadge(e.attempt!.verdict, tone: e.attempt!.tone),
                        Text(
                          e.attempt!.comment ?? '—',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _attemptsTab(
    BuildContext context,
    ExamBoard b,
    UserRole role,
  ) => AmsCard(
    padding: EdgeInsets.zero,
    child: AmsTable(
      minWidth: 960,
      columns: const [
        AmsColumn('Ustoz', flex: 3),
        AmsColumn('Etap', flex: 2),
        AmsColumn('Urinish', flex: 1),
        AmsColumn('Holat', flex: 2),
        AmsColumn('Keyingi qadam', flex: 4),
        AmsColumn('Loyiha', flex: 2),
        AmsColumn('', width: 120, end: true),
      ],
      rowKeys: [
        for (final s in b.statuses) ValueKey('exam-status-${s.teacherId}'),
      ],
      rows: [
        for (final s in b.statuses)
          [
            PersonCell(
              initials: s.candidate.initials,
              name: s.candidate.teacherName,
              caption: 'Etap boshi: ${UzFormat.date(s.candidate.stageStart)}',
            ),
            Text('${s.level.title} → ${s.level.next?.title ?? ''}'),
            Text(
              '${s.eligibility.attemptsUsed}/${ExamPolicy.attemptsPerWindow}',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: s.readyForNext
                  ? const AmsBadge('Tayyor', tone: AmsTone.success)
                  : AmsBadge(
                      s.eligibility.state.label,
                      tone: s.eligibility.state.tone,
                    ),
            ),
            Text(
              s.upcoming == null
                  ? s.eligibility.summary
                  : 'Belgilangan: ${UzFormat.dateTime(s.upcoming!.scheduledAt)}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            s.projectRequired
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: s.project == null
                        ? const AmsBadge("Yo'q")
                        : AmsBadge(
                            s.project!.status.label,
                            tone: s.project!.status.tone,
                          ),
                  )
                : const Text('Kerak emas'),
            if (role.canManageExams &&
                s.eligibility.canSchedule &&
                s.upcoming == null)
              AmsButton(
                key: ValueKey('exam-plan-${s.teacherId}'),
                label: 'Belgilash',
                variant: AmsButtonVariant.ghost,
                onPressed: () => _schedule(b, teacherId: s.teacherId),
              )
            else
              const SizedBox.shrink(),
          ],
      ],
    ),
  );

  Widget _projectsTab(BuildContext context, ExamBoard b) {
    if (b.projects.isEmpty) {
      return const AmsStateView(
        kind: AmsStateKind.empty,
        title: "Loyiha yo'q",
        message: 'Ustoz taklif qilsa yoki "Loyiha berish" bosilsa, shu yerda.',
      );
    }
    return AmsCard(
      padding: EdgeInsets.zero,
      child: AmsTable(
        columns: const [
          AmsColumn('Ustoz', flex: 3),
          AmsColumn('Mavzu', flex: 4),
          AmsColumn('Muddat', flex: 2),
          AmsColumn('Bosqichlar', flex: 1),
          AmsColumn('Holat', flex: 2),
        ],
        rowKeys: [for (final p in b.projects) ValueKey('project-${p.id}')],
        onRowTap: (i) => _openProject(b.projects[i]),
        rows: [
          for (final p in b.projects)
            [
              PersonCell(
                initials: p.initials,
                name: p.teacherName,
                caption: p.level.title,
              ),
              Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis),
              Text(
                p.deadline == null ? '—' : UzFormat.date(p.deadline!),
                style: p.overdue(b.now)
                    ? context.style(
                        AmsText.bodySmallMedium,
                        color: context.ams.tone(AmsTone.danger).fg,
                      )
                    : null,
              ),
              Text(
                p.milestones.isEmpty
                    ? '—'
                    : '${p.milestonesDone}/${p.milestones.length}',
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: AmsBadge(p.status.label, tone: p.status.tone),
              ),
            ],
        ],
      ),
    );
  }
}
