import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../comms_common/comms_widgets.dart';
import 'meeting_drawer.dart';
import 'meeting_forms.dart';

typedef MeetingsCubit = SectionCubit<MeetingBoard>;

/// Uchrashuvlar: kun tartibi, ishtirokchilar, natija va topshiriqlar.
class MeetingsPage extends StatelessWidget {
  const MeetingsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MeetingsCubit(() => GetIt.I<GetMeetingBoard>()())..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  MeetingTab _tab = MeetingTab.upcoming;

  Future<void> _create(MeetingBoard board) async {
    final created = await showCreateMeetingModal(context, board);
    if (created == null || !mounted) return;
    showAmsToast(
      context,
      'Uchrashuv belgilandi. Ishtirokchilarga xabar boradi',
    );
    setState(() => _tab = MeetingTab.upcoming);
    await context.read<MeetingsCubit>().load(silent: true);
  }

  Future<void> _open(Meeting m, MeetingBoard board) async {
    final changed = await showMeetingDrawer(context, m, board);
    if (changed == true && mounted) {
      await context.read<MeetingsCubit>().load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MeetingsCubit, SectionState<MeetingBoard>>(
        builder: (context, s) => ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            PageHeader(
              title: 'Uchrashuvlar',
              subtitle: switch (s) {
                SectionLoaded(:final value) =>
                  'Kelgusi 7 kunda ${value.thisWeek} ta, '
                      'natija kutilmoqda: ${value.awaitingOutcome} ta',
                _ => 'Kun tartibi va natija',
              },
              actions: [
                if (s case SectionLoaded(:final value))
                  AmsButton(
                    key: const ValueKey('meeting-new'),
                    label: 'Uchrashuv belgilash',
                    icon: LucideIcons.plus,
                    onPressed: () => _create(value),
                  ),
              ],
            ),
            const SizedBox(height: AmsSpace.s20),
            switch (s) {
              SectionLoading() => const AmsSkeleton(height: 320),
              SectionFailed(:final failure) => AmsStateView(
                kind: AmsStateKind.error,
                title: "Ma'lumot yuklanmadi",
                message: failure.message,
                actionLabel: 'Qayta urinish',
                onAction: () => context.read<MeetingsCubit>().load(),
              ),
              SectionLoaded(:final value) => _Content(
                board: value,
                tab: _tab,
                onTab: (t) => setState(() => _tab = t),
                onOpen: (m) => _open(m, value),
              ),
            },
          ],
        ),
      );
}

class _Content extends StatelessWidget {
  const _Content({
    required this.board,
    required this.tab,
    required this.onTab,
    required this.onOpen,
  });

  final MeetingBoard board;
  final MeetingTab tab;
  final ValueChanged<MeetingTab> onTab;
  final ValueChanged<Meeting> onOpen;

  @override
  Widget build(BuildContext context) {
    final now = board.now;
    final openItems = [
      for (final m in board.past)
        ...?m.outcome?.actionItems.where(
          (a) => !a.dueDate.isBefore(now.dateOnly),
        ),
    ];
    final list = board.of(tab);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cardRow([
          AmsKpiCard(
            label: 'Kelgusi 7 kun',
            value: '${board.thisWeek}',
            caption: board.upcoming.isEmpty
                ? "Rejalashtirilgan uchrashuv yo'q"
                : 'Eng yaqini: ${UzFormat.dateTime(board.upcoming.first.startsAt)}',
            icon: LucideIcons.calendarDays,
          ),
          AmsKpiCard(
            label: 'Natija kutilmoqda',
            value: '${board.awaitingOutcome}',
            caption: "O'tgan, lekin natija yozilmagan",
            icon: LucideIcons.clipboardPen,
            tone: board.awaitingOutcome > 0 ? AmsTone.warning : AmsTone.success,
            actionLabel: board.awaitingOutcome > 0 ? "Ko'rish" : null,
            onAction: board.awaitingOutcome > 0
                ? () => onTab(MeetingTab.past)
                : null,
          ),
          AmsKpiCard(
            label: 'Ochiq topshiriqlar',
            value: '${openItems.length}',
            caption: 'Uchrashuv qarorlaridan',
            icon: LucideIcons.listTodo,
            tone: AmsTone.info,
          ),
          AmsKpiCard(
            label: 'Bekor qilingan',
            value: '${board.cancelled.length}',
            caption: 'Sabab bilan saqlanadi',
            icon: LucideIcons.calendarX,
            tone: AmsTone.neutral,
          ),
        ]),
        const SizedBox(height: AmsSpace.s20),
        AmsTabBar(
          tabs: [
            for (final t in MeetingTab.values)
              '${t.label} · ${board.of(t).length}',
          ],
          index: tab.index,
          onChanged: (i) => onTab(MeetingTab.values[i]),
        ),
        const SizedBox(height: AmsSpace.s16),
        if (list.isEmpty)
          AmsStateView(
            kind: AmsStateKind.empty,
            title: switch (tab) {
              MeetingTab.upcoming => "Kelgusi uchrashuv yo'q",
              MeetingTab.past => "O'tgan uchrashuv yo'q",
              MeetingTab.cancelled => "Bekor qilingan uchrashuv yo'q",
            },
            message:
                'Yangi uchrashuv "Uchrashuv belgilash" tugmasi bilan '
                "qo'shiladi.",
          )
        else
          AmsCard(
            padding: EdgeInsets.zero,
            child: AmsTable(
              columns: const [
                AmsColumn('Sana va vaqt', flex: 2),
                AmsColumn('Uchrashuv', flex: 4),
                AmsColumn('Turi', flex: 2),
                AmsColumn('Tashkilotchi', flex: 2),
                AmsColumn('Ishtirokchilar', flex: 2),
                AmsColumn('Holat', flex: 2),
              ],
              rowKeys: [for (final m in list) ValueKey('meeting-${m.id}')],
              onRowTap: (i) => onOpen(list[i]),
              rows: [
                for (final m in list)
                  [
                    TwoLine(
                      UzFormat.date(m.startsAt),
                      UzFormat.timeRange(m.startsAt, m.endsAt),
                    ),
                    TwoLine(m.title, m.place),
                    Text(m.kind.label),
                    Text(m.organizerName),
                    Text(
                      '${m.countOf(Rsvp.accepted)}/${m.participants.length} '
                      'qatnashadi',
                    ),
                    () {
                      final (label, tone) = m.stateAt(now);
                      return AmsBadge(label, tone: tone);
                    }(),
                  ],
              ],
            ),
          ),
      ],
    );
  }
}
