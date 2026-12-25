import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/load_cubit.dart';
import 'lesson_sheet.dart';
import 'schedule_cubit.dart';

/// Jadval: hafta (dushanbadan), kunlar qatori va tanlangan kun darslari.
class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ScheduleCubit(GetIt.I(), context.read<SessionCubit>().user!.id)..load(),
    child: const _ScheduleView(),
  );
}

class _ScheduleView extends StatelessWidget {
  const _ScheduleView();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Jadval'),
      actions: [
        BlocBuilder<ScheduleCubit, ScheduleState>(
          buildWhen: (a, b) => a.offset != b.offset,
          builder: (context, s) => s.offset == 0
              ? const SizedBox.shrink()
              : TextButton(
                  key: const ValueKey('week-today'),
                  onPressed: context.read<ScheduleCubit>().thisWeek,
                  child: const Text('Bugun'),
                ),
        ),
      ],
    ),
    body: BlocBuilder<ScheduleCubit, ScheduleState>(
      builder: (context, s) {
        final cubit = context.read<ScheduleCubit>();
        if (s.failure case final f?) {
          return FailureView(failure: f, onRetry: cubit.load);
        }
        final week = s.week;
        if (week == null) return const ListSkeleton();
        final day = s.selected!;
        final now = GetIt.I<Clock>().now();
        return RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AmsSpace.s16,
              AmsSpace.s4,
              AmsSpace.s16,
              AmsSpace.s32,
            ),
            children: [
              _WeekHeader(week: week, state: s),
              const SizedBox(height: AmsSpace.s12),
              _DayStrip(week: week, selected: s.day, onSelect: cubit.select),
              const SizedBox(height: AmsSpace.s20),
              Text(
                UzFormat.dayHeader(day.date),
                style: context.style(AmsText.h3),
              ),
              const SizedBox(height: AmsSpace.s12),
              if (day.lessons.isEmpty)
                AmsStateView(
                  kind: AmsStateKind.empty,
                  title: "Bu kuni dars yo'q",
                  message: day.date.weekday == DateTime.sunday
                      ? 'Yakshanba — dam olish kuni.'
                      : "Boshqa kunni tanlang yoki keyingi haftani ko'ring.",
                )
              else
                for (final l in day.lessons) ...[
                  LessonTile(lesson: l, now: now),
                  const SizedBox(height: AmsSpace.s8),
                ],
            ],
          ),
        );
      },
    ),
  );
}

class _WeekHeader extends StatelessWidget {
  const _WeekHeader({required this.week, required this.state});

  final TeacherWeek week;
  final ScheduleState state;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final cubit = context.read<ScheduleCubit>();
    final summary = [
      '${week.lessonCount} ta dars',
      '${UzFormat.hours(week.hours)} soat',
      if (week.pendingReports > 0)
        '${week.pendingReports} ta hisobot kutilmoqda',
    ].join(' · ');
    return Row(
      children: [
        IconButton(
          key: const ValueKey('week-prev'),
          tooltip: 'Oldingi hafta',
          onPressed: state.offset > -ScheduleCubit.maxOffset
              ? cubit.previous
              : null,
          icon: const Icon(LucideIcons.chevronLeft),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                UzFormat.weekRange(week.start, week.end),
                key: const ValueKey('week-title'),
                style: context.style(AmsText.label.copyWith(fontSize: 16)),
              ),
              const SizedBox(height: AmsSpace.s2),
              state.loading
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      summary,
                      key: const ValueKey('week-summary'),
                      textAlign: TextAlign.center,
                      style: context.style(
                        AmsText.caption,
                        color: c.textSecondary,
                      ),
                    ),
            ],
          ),
        ),
        IconButton(
          key: const ValueKey('week-next'),
          tooltip: 'Keyingi hafta',
          onPressed: state.offset < ScheduleCubit.maxOffset ? cubit.next : null,
          icon: const Icon(LucideIcons.chevronRight),
        ),
      ],
    );
  }
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({
    required this.week,
    required this.selected,
    required this.onSelect,
  });

  final TeacherWeek week;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, d) in week.days.indexed)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: _DayCell(
              key: ValueKey('day-$i'),
              day: d,
              selected: i == selected,
              today: d.date == week.today,
              onTap: () => onSelect(i),
            ),
          ),
        ),
    ],
  );
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.selected,
    required this.today,
    required this.onTap,
  });

  final ScheduleDay day;
  final bool selected;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final fg = selected ? c.textOnBrand : c.textPrimary;
    final count = day.counted.length;
    return Semantics(
      selected: selected,
      button: true,
      label:
          '${UzFormat.weekdays[day.date.weekday - 1]}, ${day.date.day}, '
          '$count ta dars',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AmsRadius.all(AmsRadius.control),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AmsSpace.s8),
          decoration: BoxDecoration(
            color: selected ? c.brandPrimary : c.bgSurface,
            borderRadius: AmsRadius.all(AmsRadius.control),
            border: Border.all(
              color: selected
                  ? c.brandPrimary
                  : today
                  ? c.brandText
                  : c.borderDefault,
              width: today && !selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                UzFormat.weekdaysShort[day.date.weekday - 1],
                style: context.style(
                  AmsText.caption,
                  color: selected ? fg : c.textSecondary,
                ),
              ),
              const SizedBox(height: AmsSpace.s2),
              Text(
                '${day.date.day}',
                style: context.style(AmsText.label, color: fg),
              ),
              const SizedBox(height: AmsSpace.s4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < count.clamp(0, 3); i++)
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: selected ? fg : c.brandPrimary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  if (count == 0) const SizedBox(height: 4),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
