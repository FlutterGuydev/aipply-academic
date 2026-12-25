import 'dart:math' as math;

import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../groups/academic_ui.dart';
import '../lessons/calendar_lesson_drawer.dart';
import '../shell/shell_cubit.dart';

final class ScheduleState {
  const ScheduleState({
    required this.anchor,
    required this.today,
    this.week,
    this.loading = true,
    this.failure,
    this.teacherId,
    this.room,
    this.branchId,
  });

  /// Tanlangan haftadagi istalgan kun.
  final DateTime anchor;
  final DateTime today;
  final ScheduleWeekView? week;
  final bool loading;
  final Failure? failure;
  final String? teacherId;
  final String? room;
  final String? branchId;

  bool get isThisWeek => weekStart(anchor) == weekStart(today);

  bool shows(CalendarLesson l) =>
      (teacherId == null || l.lesson.teacherId == teacherId) &&
      (room == null || l.lesson.room == room);

  ScheduleState copyWith({
    DateTime? anchor,
    ScheduleWeekView? Function()? week,
    bool? loading,
    Failure? Function()? failure,
    String? Function()? teacherId,
    String? Function()? room,
    String? Function()? branchId,
  }) => ScheduleState(
    anchor: anchor ?? this.anchor,
    today: today,
    week: week != null ? week() : this.week,
    loading: loading ?? this.loading,
    failure: failure != null ? failure() : this.failure,
    teacherId: teacherId != null ? teacherId() : this.teacherId,
    room: room != null ? room() : this.room,
    branchId: branchId != null ? branchId() : this.branchId,
  );
}

class ScheduleCubit extends Cubit<ScheduleState> {
  ScheduleCubit(this._get, Clock clock, {String? branchId})
    : super(
        ScheduleState(
          anchor: clock.now().dateOnly,
          today: clock.now().dateOnly,
          branchId: branchId,
        ),
      );

  final GetScheduleWeek _get;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(loading: true, failure: () => null));
    final anchor = state.anchor;
    final r = await _get(anchor, branchId: state.branchId);
    if (isClosed || anchor != state.anchor) return;
    emit(
      r.fold(
        (f) => state.copyWith(loading: false, failure: () => f),
        (w) => state.copyWith(loading: false, week: () => w),
      ),
    );
  }

  void shiftWeeks(int n) => _go(
    DateTime(state.anchor.year, state.anchor.month, state.anchor.day + 7 * n),
  );

  void thisWeek() => _go(state.today);

  void _go(DateTime d) {
    emit(state.copyWith(anchor: d, week: () => null));
    load();
  }

  void setTeacher(String? id) => emit(state.copyWith(teacherId: () => id));
  void setRoom(String? r) => emit(state.copyWith(room: () => r));

  void setBranch(String? id) {
    emit(state.copyWith(branchId: () => id, room: () => null));
    load();
  }
}

/// Dars jadvali: hafta, to'qnashuvlar, ko'chirish.
class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ScheduleCubit(
      GetIt.I(),
      GetIt.I(),
      branchId: context.read<ShellCubit>().state.branchId,
    )..load(),
    child: BlocListener<ShellCubit, ShellState>(
      listenWhen: (a, b) => a.branchId != b.branchId,
      listener: (context, s) =>
          context.read<ScheduleCubit>().setBranch(s.branchId),
      child: const _View(),
    ),
  );
}

Future<void> _open(BuildContext context, CalendarLesson l) async {
  final changed = await showCalendarLessonDrawer(context, l);
  if (changed && context.mounted) {
    await context.read<ScheduleCubit>().load(silent: true);
  }
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ScheduleCubit, ScheduleState>(
        builder: (context, s) {
          final cubit = context.read<ScheduleCubit>();
          final w = s.week;
          final start = weekStart(s.anchor);
          final end = start.add(const Duration(days: 6));
          final active = w?.all
              .where((l) => l.status != LessonStatus.cancelled)
              .length;
          return ListView(
            padding: const EdgeInsets.all(AmsSpace.s24),
            children: [
              PageHeader(
                title: 'Dars jadvali',
                subtitle: [
                  UzFormat.weekRange(start, end),
                  if (active != null) '$active ta dars',
                  if (w != null && w.conflicts.isNotEmpty)
                    '${w.conflicts.length} ta to\'qnashuv',
                ].join(' · '),
                actions: [
                  IconButton(
                    key: const ValueKey('week-prev'),
                    tooltip: 'Oldingi hafta',
                    onPressed: () => cubit.shiftWeeks(-1),
                    icon: Icon(
                      LucideIcons.chevronLeft,
                      color: context.ams.textPrimary,
                    ),
                  ),
                  AmsButton(
                    key: const ValueKey('week-today'),
                    label: 'Bu hafta',
                    variant: AmsButtonVariant.secondary,
                    onPressed: s.isThisWeek ? null : cubit.thisWeek,
                  ),
                  IconButton(
                    key: const ValueKey('week-next'),
                    tooltip: 'Keyingi hafta',
                    onPressed: () => cubit.shiftWeeks(1),
                    icon: Icon(
                      LucideIcons.chevronRight,
                      color: context.ams.textPrimary,
                    ),
                  ),
                  AmsButton(
                    label: "Kun bo'yicha",
                    icon: LucideIcons.list,
                    variant: AmsButtonVariant.secondary,
                    onPressed: () => context.go(AdminModule.lessons.path),
                  ),
                ],
              ),
              const SizedBox(height: AmsSpace.s20),
              if (s.loading && w == null)
                const AmsSkeleton(height: 520)
              else if (s.failure != null)
                failureView(s.failure!, onRetry: cubit.load)
              else if (w == null || w.all.isEmpty)
                AmsStateView(
                  kind: AmsStateKind.empty,
                  title: "Bu haftada dars yo'q",
                  message: 'Boshqa haftani tanlang yoki guruh yarating.',
                  actionLabel: 'Guruhlar',
                  onAction: () => context.go(AdminModule.groups.path),
                )
              else ...[
                if (w.conflicts.isNotEmpty) ...[
                  _Conflicts(week: w),
                  const SizedBox(height: AmsSpace.s16),
                ] else ...[
                  const AmsAlert(
                    tone: AmsTone.success,
                    title: "To'qnashuv yo'q",
                    body:
                        "Bu haftada xona va ustozlar bir vaqtda ikki "
                        'darsga band emas.',
                  ),
                  const SizedBox(height: AmsSpace.s16),
                ],
                _Filters(state: s),
                const SizedBox(height: AmsSpace.s16),
                _WeekGrid(state: s),
              ],
            ],
          );
        },
      );
}

class _Conflicts extends StatelessWidget {
  const _Conflicts({required this.week});
  final ScheduleWeekView week;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return AmsCard(
      key: const ValueKey('schedule-conflicts'),
      color: c.dangerSubtle,
      borderColor: c.dangerText.withValues(alpha: .3),
      padding: const EdgeInsets.all(AmsSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.siren, size: 18, color: c.dangerText),
              const SizedBox(width: AmsSpace.s8),
              Expanded(
                child: Text(
                  "${week.conflicts.length} ta to'qnashuv",
                  style: context.style(AmsText.h3, color: c.dangerText),
                ),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s4),
          Text(
            "Darsni ochib, boshqa vaqt yoki xonaga ko'chiring.",
            style: context.style(AmsText.bodySmall, color: c.textSecondary),
          ),
          const SizedBox(height: AmsSpace.s8),
          for (final k in week.conflicts)
            AmsListRow(
              dense: true,
              icon: k.kind == ConflictKind.room
                  ? LucideIcons.doorOpen
                  : LucideIcons.userX,
              iconTone: AmsTone.danger,
              title: conflictText(k),
              subtitle:
                  '${k.first.lesson.groupCode}: ${UzFormat.timeRange(k.first.lesson.startsAt, k.first.lesson.endsAt)} · '
                  '${k.second.lesson.groupCode}: ${UzFormat.timeRange(k.second.lesson.startsAt, k.second.lesson.endsAt)}',
              badge: AmsBadge(k.kind.label, tone: AmsTone.danger),
              onTap: () => _open(context, k.second),
            ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.state});
  final ScheduleState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ScheduleCubit>();
    final all = state.week!.all;
    final teachers = <String, String>{
      for (final l in all) l.lesson.teacherId: l.lesson.teacherName,
    };
    final tIds = teachers.keys.toList()
      ..sort((a, b) => teachers[a]!.compareTo(teachers[b]!));
    final rooms = {for (final l in all) l.lesson.room}.toList()..sort();
    return Wrap(
      spacing: AmsSpace.s12,
      runSpacing: AmsSpace.s12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AmsMenuButton<String>(
          label: 'Ustoz',
          value: state.teacherId,
          options: tIds,
          optionLabel: (id) => teachers[id] ?? id,
          onChanged: cubit.setTeacher,
        ),
        AmsMenuButton<String>(
          label: 'Xona',
          value: state.room,
          options: rooms,
          optionLabel: (r) => r,
          onChanged: cubit.setRoom,
        ),
        _Legend(),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    Widget item(Color color, String label, {bool outline = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: outline ? null : color,
            border: outline ? Border.all(color: color, width: 2) : null,
            borderRadius: AmsRadius.all(3),
          ),
        ),
        const SizedBox(width: AmsSpace.s6),
        Text(
          label,
          style: context.style(AmsText.caption, color: c.textSecondary),
        ),
      ],
    );
    return Wrap(
      spacing: AmsSpace.s16,
      children: [
        item(c.strong(AmsTone.brand), 'Rejada'),
        item(c.strong(AmsTone.success), 'Tugadi'),
        item(c.strong(AmsTone.warning), 'Hisobot / tayyorgarlik'),
        item(c.dangerText, "To'qnashuv", outline: true),
      ],
    );
  }
}

/// Haftalik to'r: ustunlar — kunlar, qatorlar — soatlar.
class _WeekGrid extends StatelessWidget {
  const _WeekGrid({required this.state});
  final ScheduleState state;

  static const _firstHour = 8;
  static const _lastHour = 22;
  static const _hourHeight = 60.0;
  static const _timeCol = 52.0;
  static const _laneMin = 92.0;
  static const _headerH = 44.0;

  /// Bir kundagi darslarni yo'laklarga bo'ladi (kesishganlar yonma-yon).
  static (Map<String, int>, int) _lanes(List<CalendarLesson> day) {
    final ends = <DateTime>[];
    final lane = <String, int>{};
    for (final l in day) {
      var i = ends.indexWhere((e) => !e.isAfter(l.lesson.startsAt));
      if (i < 0) {
        ends.add(l.lesson.endsAt);
        i = ends.length - 1;
      } else {
        ends[i] = l.lesson.endsAt;
      }
      lane[l.id] = i;
    }
    return (lane, math.max(1, ends.length));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final w = state.week!;
    final start = w.start;
    final days = [for (final d in w.days) d.where(state.shows).toList()];
    final count = days[6].isEmpty ? 6 : 7;
    final lanes = [for (var i = 0; i < count; i++) _lanes(days[i])];
    const bodyH = (_lastHour - _firstHour) * _hourHeight;

    return LayoutBuilder(
      builder: (context, box) {
        final avail = box.maxWidth - _timeCol;
        final base = avail / count;
        final widths = [
          for (final (_, n) in lanes) math.max(base, n * _laneMin),
        ];
        final total = _timeCol + widths.fold(0.0, (a, b) => a + b);
        final grid = SizedBox(
          width: total,
          height: _headerH + bodyH,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: _timeCol,
                child: Column(
                  children: [
                    const SizedBox(height: _headerH),
                    for (var h = _firstHour; h < _lastHour; h++)
                      SizedBox(
                        height: _hourHeight,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Text(
                            '${h.toString().padLeft(2, '0')}:00',
                            style: context.style(
                              AmsText.caption,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (var i = 0; i < count; i++)
                _DayColumn(
                  width: widths[i],
                  date: DateTime(start.year, start.month, start.day + i),
                  isToday: DateTime(
                    start.year,
                    start.month,
                    start.day + i,
                  ).isSameDay(state.today),
                  lessons: days[i],
                  lanes: lanes[i].$1,
                  laneCount: lanes[i].$2,
                  conflicted: {
                    for (final k in w.conflicts) ...[k.first.id, k.second.id],
                  },
                ),
            ],
          ),
        );
        return TableCard(
          child: total <= box.maxWidth + 0.5
              ? grid
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: grid,
                ),
        );
      },
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.width,
    required this.date,
    required this.isToday,
    required this.lessons,
    required this.lanes,
    required this.laneCount,
    required this.conflicted,
  });

  final double width;
  final DateTime date;
  final bool isToday;
  final List<CalendarLesson> lessons;
  final Map<String, int> lanes;
  final int laneCount;
  final Set<String> conflicted;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    const hourH = _WeekGrid._hourHeight;
    const first = _WeekGrid._firstHour;
    const hours = _WeekGrid._lastHour - _WeekGrid._firstHour;
    final laneW = (width - 8) / laneCount;
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: isToday ? c.brandSubtle.withValues(alpha: .35) : null,
        border: Border(left: BorderSide(color: c.borderDefault)),
      ),
      child: Column(
        children: [
          Container(
            height: _WeekGrid._headerH,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.borderDefault)),
            ),
            child: Text(
              '${UzFormat.weekdaysShort[date.weekday - 1]}, '
              '${UzFormat.dayMonth(date)}',
              style: context.style(
                AmsText.label,
                color: isToday ? c.brandText : c.textPrimary,
              ),
            ),
          ),
          SizedBox(
            height: hours * hourH,
            child: Stack(
              children: [
                for (var h = 0; h < hours; h++)
                  Positioned(
                    top: h * hourH,
                    left: 0,
                    right: 0,
                    child: Container(height: 1, color: c.borderDefault),
                  ),
                for (final l in lessons)
                  Positioned(
                    top: math.max(0, (l.startMinute / 60 - first) * hourH),
                    left: 4 + (lanes[l.id] ?? 0) * laneW,
                    width: laneW - 2,
                    height: math.max(
                      28,
                      l.lesson.duration().inMinutes / 60 * hourH - 2,
                    ),
                    child: _Block(
                      lesson: l,
                      conflict: conflicted.contains(l.id),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.lesson, required this.conflict});
  final CalendarLesson lesson;
  final bool conflict;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final l = lesson.lesson;
    final cancelled = l.status == LessonStatus.cancelled;
    final tone = l.status.tone;
    final t = c.tone(tone);
    return Tooltip(
      message:
          '${l.groupCode}, ${l.lessonNumber}-dars · ${l.topic}\n'
          '${UzFormat.timeRange(l.startsAt, l.endsAt)} · ${l.room} · '
          '${l.teacherName}\n${l.status.label}',
      child: Material(
        color: t.bg,
        borderRadius: AmsRadius.all(AmsRadius.chip),
        child: InkWell(
          key: ValueKey('cal-${lesson.id}'),
          borderRadius: AmsRadius.all(AmsRadius.chip),
          onTap: () => _open(context, lesson),
          child: Container(
            padding: const EdgeInsets.fromLTRB(6, 4, 4, 4),
            decoration: BoxDecoration(
              borderRadius: AmsRadius.all(AmsRadius.chip),
              border: conflict
                  ? Border.all(color: c.dangerText, width: 2)
                  : Border(left: BorderSide(color: c.strong(tone), width: 3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${UzFormat.time(l.startsAt)} ${l.groupCode}',
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: context
                      .style(AmsText.captionStrong, color: c.textPrimary)
                      .copyWith(
                        decoration: cancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                ),
                Text(
                  l.room,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: context.style(AmsText.caption, color: t.fg),
                ),
                Flexible(
                  child: Text(
                    l.teacherName,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: context.style(
                      AmsText.caption,
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
