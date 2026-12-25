import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../../widgets/section_loader.dart';
import '../groups/academic_ui.dart';
import '../shell/shell_cubit.dart';
import 'calendar_lesson_drawer.dart';

/// Holat bo'yicha tablar.
enum LessonTab {
  all('Hammasi', {}),
  upcoming('Rejada', {LessonStatus.planned, LessonStatus.preparing}),
  live('Ketmoqda', {LessonStatus.inProgress}),
  report('Hisobot kutilmoqda', {LessonStatus.awaitingReport}),
  substitute("O'rinbosar kerak", {LessonStatus.substituteNeeded}),
  finished('Tugadi', {LessonStatus.finished}),
  cancelled('Bekor qilingan', {LessonStatus.cancelled});

  const LessonTab(this.label, this.statuses);
  final String label;
  final Set<LessonStatus> statuses;

  bool matches(CalendarLesson l) =>
      statuses.isEmpty || statuses.contains(l.status);
}

final class LessonsDayState {
  const LessonsDayState({
    required this.date,
    required this.today,
    this.day,
    this.loading = true,
    this.failure,
    this.tab = LessonTab.all,
    this.teacherId,
    this.branchId,
  });

  final DateTime date;
  final DateTime today;
  final LessonDay? day;
  final bool loading;
  final Failure? failure;
  final LessonTab tab;
  final String? teacherId;
  final String? branchId;

  List<CalendarLesson> get byTeacher => [
    for (final l in day?.lessons ?? const <CalendarLesson>[])
      if (teacherId == null || l.lesson.teacherId == teacherId) l,
  ];

  List<CalendarLesson> get visible => byTeacher.where(tab.matches).toList();

  LessonsDayState copyWith({
    DateTime? date,
    LessonDay? Function()? day,
    bool? loading,
    Failure? Function()? failure,
    LessonTab? tab,
    String? Function()? teacherId,
    String? Function()? branchId,
  }) => LessonsDayState(
    date: date ?? this.date,
    today: today,
    day: day != null ? day() : this.day,
    loading: loading ?? this.loading,
    failure: failure != null ? failure() : this.failure,
    tab: tab ?? this.tab,
    teacherId: teacherId != null ? teacherId() : this.teacherId,
    branchId: branchId != null ? branchId() : this.branchId,
  );
}

class LessonsDayCubit extends Cubit<LessonsDayState> {
  LessonsDayCubit(this._get, Clock clock, {String? branchId})
    : super(
        LessonsDayState(
          date: clock.now().dateOnly,
          today: clock.now().dateOnly,
          branchId: branchId,
        ),
      );

  final GetLessonDay _get;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(loading: true, failure: () => null));
    final date = state.date;
    final r = await _get(date, branchId: state.branchId);
    if (isClosed || date != state.date) return;
    emit(
      r.fold(
        (f) => state.copyWith(loading: false, failure: () => f),
        (d) => state.copyWith(loading: false, day: () => d),
      ),
    );
  }

  void go(DateTime date) {
    emit(state.copyWith(date: date.dateOnly, day: () => null));
    load();
  }

  void shift(int days) =>
      go(DateTime(state.date.year, state.date.month, state.date.day + days));

  void setTab(LessonTab t) => emit(state.copyWith(tab: t));

  void setTeacher(String? id) => emit(state.copyWith(teacherId: () => id));

  void setBranch(String? id) {
    emit(state.copyWith(branchId: () => id));
    load();
  }
}

/// Darslar: kun bo'yicha barcha darslar, holatlar va hisobotlar.
class LessonsPage extends StatelessWidget {
  const LessonsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LessonsDayCubit(
      GetIt.I(),
      GetIt.I(),
      branchId: context.read<ShellCubit>().state.branchId,
    )..load(),
    child: BlocListener<ShellCubit, ShellState>(
      listenWhen: (a, b) => a.branchId != b.branchId,
      listener: (context, s) =>
          context.read<LessonsDayCubit>().setBranch(s.branchId),
      child: const _View(),
    ),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LessonsDayCubit, LessonsDayState>(
        builder: (context, s) {
          final cubit = context.read<LessonsDayCubit>();
          final day = s.day;
          return ListView(
            padding: const EdgeInsets.all(AmsSpace.s24),
            children: [
              PageHeader(
                title: 'Darslar',
                subtitle: UzFormat.dayHeader(s.date),
                actions: [
                  _DayNav(state: s),
                  AmsButton(
                    label: 'Haftalik jadval',
                    icon: LucideIcons.calendarDays,
                    variant: AmsButtonVariant.secondary,
                    onPressed: () => context.go(AdminModule.schedule.path),
                  ),
                ],
              ),
              const SizedBox(height: AmsSpace.s20),
              if (s.loading && day == null)
                const ListSkeletonBlock()
              else if (s.failure != null)
                failureView(s.failure!, onRetry: cubit.load)
              else if (day == null || day.lessons.isEmpty)
                AmsStateView(
                  kind: AmsStateKind.empty,
                  title: s.date.weekday == DateTime.sunday
                      ? 'Yakshanba — dam olish kuni'
                      : "Bu kunda dars yo'q",
                  message:
                      'Boshqa kunni tanlang yoki haftalik jadvalni oching.',
                  actionLabel: s.date == s.today ? null : 'Bugunga qaytish',
                  onAction: s.date == s.today ? null : () => cubit.go(s.today),
                )
              else ...[
                _Cards(state: s),
                const SizedBox(height: AmsSpace.s20),
                AmsTabBar(
                  tabs: [
                    for (final t in LessonTab.values)
                      '${t.label} · ${s.byTeacher.where(t.matches).length}',
                  ],
                  index: s.tab.index,
                  onChanged: (i) => cubit.setTab(LessonTab.values[i]),
                ),
                const SizedBox(height: AmsSpace.s16),
                _TeacherFilter(state: s),
                const SizedBox(height: AmsSpace.s16),
                if (s.visible.isEmpty)
                  AmsStateView(
                    kind: AmsStateKind.empty,
                    title: "Bu holatda dars yo'q",
                    message: 'Boshqa tabni tanlang yoki filtrni tozalang.',
                    actionLabel: 'Hammasini ko\'rsatish',
                    onAction: () {
                      cubit.setTab(LessonTab.all);
                      cubit.setTeacher(null);
                    },
                  )
                else
                  _Table(state: s),
              ],
            ],
          );
        },
      );
}

class _DayNav extends StatelessWidget {
  const _DayNav({required this.state});
  final LessonsDayState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LessonsDayCubit>();
    final c = context.ams;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const ValueKey('day-prev'),
          tooltip: 'Oldingi kun',
          onPressed: () => cubit.shift(-1),
          icon: Icon(LucideIcons.chevronLeft, color: c.textPrimary),
        ),
        AmsButton(
          key: const ValueKey('day-today'),
          label: 'Bugun',
          variant: AmsButtonVariant.secondary,
          onPressed: state.date == state.today
              ? null
              : () => cubit.go(state.today),
        ),
        IconButton(
          key: const ValueKey('day-next'),
          tooltip: 'Keyingi kun',
          onPressed: () => cubit.shift(1),
          icon: Icon(LucideIcons.chevronRight, color: c.textPrimary),
        ),
      ],
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards({required this.state});
  final LessonsDayState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LessonsDayCubit>();
    final d = state.day!;
    final isToday = state.date == state.today;
    final finished = d.count(LessonStatus.finished);
    final live = d.count(LessonStatus.inProgress);
    final reports = d.count(LessonStatus.awaitingReport);
    final subs = d.count(LessonStatus.substituteNeeded);
    final cancelled = d.count(LessonStatus.cancelled);
    final pending = d.lessons
        .where((l) => l.report != null && !l.report!.accepted)
        .length;
    return cardRow([
      AmsKpiCard(
        label: isToday ? 'Bugungi darslar' : 'Darslar',
        value: '${d.active}',
        caption:
            '$finished tasi tugadi, $live tasi ketmoqda'
            '${cancelled > 0 ? ', $cancelled tasi bekor' : ''}',
        icon: LucideIcons.presentation,
      ),
      AmsKpiCard(
        label: 'Hisobot kutilmoqda',
        value: '$reports',
        caption: 'Muddat — dars kuni 23:00',
        icon: LucideIcons.fileClock,
        tone: reports > 0 ? AmsTone.warning : AmsTone.success,
        actionLabel: reports > 0 ? "Ko'rsatish" : null,
        onAction: () => cubit.setTab(LessonTab.report),
      ),
      AmsKpiCard(
        label: 'Tekshirilmagan hisobot',
        value: '$pending',
        caption: 'Topshirilgan, qabul qilinmagan',
        icon: LucideIcons.fileCheck,
        tone: pending > 0 ? AmsTone.info : AmsTone.success,
        actionLabel: pending > 0 ? "Ko'rsatish" : null,
        onAction: () => cubit.setTab(LessonTab.finished),
      ),
      AmsKpiCard(
        label: "O'rinbosar kerak",
        value: '$subs',
        caption: subs == 0
            ? 'Barcha darslarda ustoz bor'
            : 'Ustoz kela olmaydi',
        icon: LucideIcons.userX,
        tone: subs > 0 ? AmsTone.danger : AmsTone.neutral,
        actionLabel: subs > 0 ? "Ko'rsatish" : null,
        onAction: () => cubit.setTab(LessonTab.substitute),
      ),
    ]);
  }
}

class _TeacherFilter extends StatelessWidget {
  const _TeacherFilter({required this.state});
  final LessonsDayState state;

  @override
  Widget build(BuildContext context) {
    final teachers = <String, String>{
      for (final l in state.day!.lessons)
        l.lesson.teacherId: l.lesson.teacherName,
    };
    final ids = teachers.keys.toList()
      ..sort((a, b) => teachers[a]!.compareTo(teachers[b]!));
    return Align(
      alignment: Alignment.centerLeft,
      child: AmsMenuButton<String>(
        label: 'Ustoz',
        value: state.teacherId,
        options: ids,
        optionLabel: (id) => teachers[id] ?? id,
        onChanged: context.read<LessonsDayCubit>().setTeacher,
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.state});
  final LessonsDayState state;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final items = state.visible;
    Future<void> open(CalendarLesson l) async {
      final changed = await showCalendarLessonDrawer(context, l);
      if (changed && context.mounted) {
        await context.read<LessonsDayCubit>().load(silent: true);
      }
    }

    return TableCard(
      child: AmsTable(
        minWidth: 960,
        columns: const [
          AmsColumn('Vaqt', width: 110),
          AmsColumn('Guruh va mavzu', flex: 4),
          AmsColumn('Ustoz', flex: 3),
          AmsColumn('Xona', width: 100),
          AmsColumn('Hisobot', flex: 2),
          AmsColumn('Holat', width: 170),
          AmsColumn('', width: 70, end: true),
        ],
        rowKeys: [for (final l in items) ValueKey('lesson-${l.id}')],
        onRowTap: (i) => open(items[i]),
        rows: [
          for (final l in items)
            [
              Text(
                UzFormat.timeRange(l.lesson.startsAt, l.lesson.endsAt),
                style: context.style(AmsText.bodySmallMedium),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${l.lesson.groupCode}, ${l.lesson.lessonNumber}-dars',
                    style: context.style(AmsText.label),
                  ),
                  Text(
                    l.lesson.topic,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.style(
                      AmsText.caption,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
              Text(
                l.lesson.teacherName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.style(AmsText.bodySmall),
              ),
              Text(l.lesson.room, style: context.style(AmsText.bodySmall)),
              _ReportCell(lesson: l),
              AmsBadge(l.status.label, tone: l.status.tone),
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

class _ReportCell extends StatelessWidget {
  const _ReportCell({required this.lesson});
  final CalendarLesson lesson;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final r = lesson.report;
    if (r == null) {
      return Text(
        lesson.status == LessonStatus.awaitingReport ? 'Kutilmoqda' : '–',
        style: context.style(
          AmsText.caption,
          color: lesson.status == LessonStatus.awaitingReport
              ? c.warningText
              : c.textSecondary,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${r.attended}/${r.total} keldi',
          style: context.style(AmsText.bodySmallMedium),
        ),
        Text(
          r.accepted ? 'Qabul qilingan' : 'Tekshiruv kutmoqda',
          style: context.style(
            AmsText.caption,
            color: r.accepted ? c.successText : c.infoText,
          ),
        ),
      ],
    );
  }
}
