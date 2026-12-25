import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import 'engagement_widgets.dart';

/// Xonalar grafigi (faqat ko'rish) va ertangi darslar eslatmasi.
class RoomsPage extends StatefulWidget {
  const RoomsPage({super.key});

  @override
  State<RoomsPage> createState() => _RoomsPageState();
}

class _RoomsPageState extends State<RoomsPage> {
  /// 0 — bugun, 1 — ertaga.
  var _day = 0;

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    final now = GetIt.I<Clock>().now();
    final day = DateTime(now.year, now.month, now.day + _day);
    final branchId = me.branchIds.isEmpty ? 'b1' : me.branchIds.first;
    return EngagementScaffold(
      title: 'Xonalar grafigi',
      body: ListView(
        padding: const EdgeInsets.all(AmsSpace.s16),
        children: [
          const AmsSectionHeader(title: 'Ertangi darslarim'),
          const SizedBox(height: AmsSpace.s8),
          EngagementLoader<List<LessonReminder>>(
            load: () => GetIt.I<GetLessonReminders>()(me.id),
            skeletonHeight: 80,
            builder: (context, list, _) => list.isEmpty
                ? const AmsStateView(
                    kind: AmsStateKind.empty,
                    title: "Ertaga darsingiz yo'q",
                    message: 'Dam oling yoki qo\'shimcha darslarni rejalang.',
                  )
                : AmsCard(
                    padding: const EdgeInsets.all(AmsSpace.s4),
                    child: Column(
                      children: [
                        for (final r in list)
                          AmsListRow(
                            icon: LucideIcons.bellRing,
                            iconTone: AmsTone.info,
                            title: r.message,
                            subtitle: r.lesson.lesson.topic,
                            dense: true,
                          ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: AmsSpace.s24),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${UzFormat.dayHeader(day)} — xonalar',
                  style: context.style(AmsText.h3),
                ),
              ),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 0, label: Text('Bugun')),
                  ButtonSegment(value: 1, label: Text('Ertaga')),
                ],
                selected: {_day},
                onSelectionChanged: (s) => setState(() => _day = s.first),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          EngagementLoader<RoomBoard>(
            key: ValueKey('rooms-$_day'),
            load: () => GetIt.I<GetRoomBoard>()(day, branchId: branchId),
            builder: (context, b, _) => _RoomGrid(board: b, me: me.id),
          ),
        ],
      ),
    );
  }
}

/// Qatorlar — xonalar, ustunlar — soatlar; darslar bloklar ko'rinishida.
class _RoomGrid extends StatelessWidget {
  const _RoomGrid({required this.board, required this.me});

  final RoomBoard board;
  final String me;

  static const _hourWidth = 72.0;
  static const _rowHeight = 56.0;
  static const _labelWidth = 84.0;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    if (board.rows.isEmpty) {
      return const AmsStateView(
        kind: AmsStateKind.empty,
        title: "Filialda xona yo'q",
        message: "Xonalar sozlamalarda qo'shiladi.",
      );
    }
    final hours = board.endHour - board.startHour;
    final width = hours * _hourWidth;
    return AmsCard(
      padding: const EdgeInsets.all(AmsSpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _labelWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                for (final r in board.rows)
                  SizedBox(
                    height: _rowHeight,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.style(AmsText.label),
                          ),
                          if (r.capacity != null)
                            Text(
                              "${r.capacity} o'rin",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.style(
                                AmsText.caption,
                                color: c.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: width,
                child: Column(
                  children: [
                    SizedBox(
                      height: 20,
                      child: Row(
                        children: [
                          for (var h = board.startHour; h < board.endHour; h++)
                            SizedBox(
                              width: _hourWidth,
                              child: Text(
                                '${h.toString().padLeft(2, '0')}:00',
                                style: context.style(
                                  AmsText.caption,
                                  color: c.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    for (final r in board.rows)
                      Container(
                        height: _rowHeight,
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: c.borderDefault),
                          ),
                        ),
                        child: Stack(
                          children: [
                            for (final l in r.lessons)
                              Positioned(
                                left:
                                    (l.startMinute - board.startHour * 60) /
                                    60 *
                                    _hourWidth,
                                width:
                                    (l.endMinute - l.startMinute) /
                                        60 *
                                        _hourWidth -
                                    2,
                                top: 4,
                                bottom: 4,
                                child: _Block(
                                  lesson: l,
                                  mine: l.lesson.teacherId == me,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.lesson, required this.mine});
  final CalendarLesson lesson;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final l = lesson.lesson;
    return Tooltip(
      message:
          '${l.groupCode} · ${UzFormat.timeRange(l.startsAt, l.endsAt)} · '
          '${l.teacherName}',
      child: Container(
        key: ValueKey('room-lesson-${l.id}'),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: mine ? c.accentSubtle : c.brandSubtle,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: mine ? c.accentDefault : c.brandPrimary),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              l.groupCode,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.style(AmsText.captionStrong),
            ),
            Text(
              UzFormat.time(l.startsAt),
              maxLines: 1,
              style: context.style(AmsText.caption),
            ),
          ],
        ),
      ),
    );
  }
}
