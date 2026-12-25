import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../shell/shell_cubit.dart';
import 'observation_drawer.dart';
import 'quality_common.dart';
import 'quality_cubit.dart';
import 'schedule_observation_modal.dart';

/// Sifat nazorati: kuzatuv, mezonlar, e'tiroz.
class QualityPage extends StatelessWidget {
  const QualityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branchId = context.read<ShellCubit>().state.branchId;
    return BlocProvider(
      create: (_) => QualityCubit(GetIt.I(), branchId: branchId)..load(),
      child: BlocListener<ShellCubit, ShellState>(
        listenWhen: (a, b) => a.branchId != b.branchId,
        listener: (context, s) =>
            context.read<QualityCubit>().setBranch(s.branchId),
        child: const _View(),
      ),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  Future<void> _schedule(BuildContext context) async {
    final o = await showScheduleObservationModal(context);
    if (o == null || !context.mounted) return;
    showAmsToast(
      context,
      'Kuzatuv ${UzFormat.dateTime(o.scheduledAt)} ga belgilandi',
    );
    await context.read<QualityCubit>().load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final role = context.read<SessionCubit>().user!.role;
    return BlocBuilder<QualityCubit, QualityState>(
      builder: (context, s) {
        final b = s.board;
        final br = s.branchId;
        return ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            ModuleHeader(
              title: 'Sifat nazorati',
              subtitle: b == null
                  ? "Kuzatuv, mezonlar, e'tiroz"
                  : '${b.awaiting(br).length} ta dars baho kutmoqda, '
                        "${b.openAppeals(br)} ta ochiq e'tiroz",
              actions: [
                if (role.canScheduleObservations)
                  AmsButton(
                    key: const ValueKey('obs-schedule'),
                    label: 'Kuzatuv belgilash',
                    icon: LucideIcons.plus,
                    onPressed: () => _schedule(context),
                  ),
              ],
            ),
            const SizedBox(height: AmsSpace.s20),
            if (s.loading && b == null)
              const ListPageSkeleton()
            else if (s.failure != null && b == null)
              failureView(s.failure!, context.read<QualityCubit>().load)
            else if (b != null) ...[
              _Cards(board: b, branchId: br),
              const SizedBox(height: AmsSpace.s20),
              AmsTabBar(
                tabs: [
                  'Navbat · ${b.queue(br).length}',
                  'Natijalar · ${b.results(br).length}',
                  "E'tirozlar · ${b.appeals(br).length}",
                ],
                index: s.tab.index,
                onChanged: (i) =>
                    context.read<QualityCubit>().setTab(QualityTab.values[i]),
              ),
              const SizedBox(height: AmsSpace.s16),
              switch (s.tab) {
                QualityTab.queue => _QueueTable(board: b, branchId: br),
                QualityTab.results => _ResultsTable(board: b, branchId: br),
                QualityTab.appeals => _AppealsTable(board: b, branchId: br),
              },
            ],
          ],
        );
      },
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards({required this.board, required this.branchId});
  final ObservationBoard board;
  final String? branchId;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<QualityCubit>();
    final awaiting = board.awaiting(branchId).length;
    final upcoming = board.queue(branchId).length - awaiting;
    final avg = board.averageScore(branchId);
    final oldest = board.oldestWaitingDays(branchId);
    final appeals = board.openAppeals(branchId);
    return cardRow([
      AmsKpiCard(
        label: 'Baholash navbati',
        value: '$awaiting',
        caption: awaiting == 0
            ? "Navbat bo'sh"
            : oldest == 0
            ? 'Hammasi bugungi darslar'
            : 'Eng eskisi $oldest kun kutmoqda',
        icon: LucideIcons.hourglass,
        tone: AmsTone.warning,
        actionLabel: 'Navbatni ochish',
        onAction: () => cubit.setTab(QualityTab.queue),
      ),
      AmsKpiCard(
        label: 'Rejalashtirilgan kuzatuvlar',
        value: '$upcoming',
        caption: 'Hali o\'tmagan darslar',
        icon: LucideIcons.calendarClock,
        actionLabel: "Ro'yxatni ochish",
        onAction: () => cubit.setTab(QualityTab.queue),
      ),
      AmsKpiCard(
        label: "O'rtacha ball",
        value: avg == null ? '–' : UzFormat.fixed1(avg),
        caption: 'Oxirgi 30 kun natijalari',
        icon: LucideIcons.chartColumn,
        tone: AmsTone.success,
        actionLabel: 'Natijalarni ochish',
        onAction: () => cubit.setTab(QualityTab.results),
      ),
      AmsKpiCard(
        label: "Ochiq e'tirozlar",
        value: '$appeals',
        caption: appeals == 0 ? "E'tiroz yo'q" : 'Qaror kutmoqda',
        icon: LucideIcons.messageSquareWarning,
        tone: appeals == 0 ? AmsTone.neutral : AmsTone.danger,
        actionLabel: "E'tirozlarni ochish",
        onAction: () => cubit.setTab(QualityTab.appeals),
      ),
    ]);
  }
}

Future<void> _open(BuildContext context, Observation o) async {
  final changed = await showObservationDrawer(context, o);
  if (changed == true && context.mounted) {
    await context.read<QualityCubit>().load(silent: true);
  }
}

Widget _empty(String title, String message) =>
    AmsStateView(kind: AmsStateKind.empty, title: title, message: message);

class _QueueTable extends StatelessWidget {
  const _QueueTable({required this.board, required this.branchId});
  final ObservationBoard board;
  final String? branchId;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final user = context.read<SessionCubit>().user!;
    final rows = board.queue(branchId);
    if (rows.isEmpty) {
      return _empty(
        "Navbat bo'sh",
        "Kuzatuv belgilang — dars o'tgach, shu yerda baholanadi.",
      );
    }
    final now = board.now;
    return TablePanel(
      child: AmsTable(
        minWidth: 860,
        columns: const [
          AmsColumn('Dars vaqti', flex: 2),
          AmsColumn('Ustoz', flex: 3),
          AmsColumn('Guruh va dars', flex: 2),
          AmsColumn('Baholovchi', flex: 2),
          AmsColumn('Holat', width: 150),
          AmsColumn('', width: 80, end: true),
        ],
        rowKeys: [for (final o in rows) ValueKey('obs-${o.id}')],
        onRowTap: (i) => _open(context, rows[i]),
        rows: [
          for (final o in rows)
            () {
              final held = o.isHeld(now);
              final days = o.waitingDays(now);
              final mine = EvaluateLesson.canEvaluate(o, user) && held;
              return [
                Text(UzFormat.dateTime(o.scheduledAt)),
                PersonCell(name: o.teacherName),
                Text('${o.groupCode}, ${o.lessonNumber}-dars'),
                Text(o.evaluatorName),
                held
                    ? AmsBadge(
                        days == 0 ? 'Bugun o\'tdi' : '$days kun kutmoqda',
                        tone: days >= 2 ? AmsTone.danger : AmsTone.warning,
                      )
                    : const AmsBadge('Rejalashtirilgan', tone: AmsTone.info),
                Text(
                  mine ? 'Baholash' : 'Ochish',
                  style: context.style(AmsText.label, color: c.brandText),
                ),
              ];
            }(),
        ],
      ),
    );
  }
}

class _ResultsTable extends StatelessWidget {
  const _ResultsTable({required this.board, required this.branchId});
  final ObservationBoard board;
  final String? branchId;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final rows = board.results(branchId);
    if (rows.isEmpty) {
      return _empty("Natija yo'q", 'Baholangan darslar shu yerda chiqadi.');
    }
    return TablePanel(
      child: AmsTable(
        minWidth: 860,
        columns: const [
          AmsColumn('Sana', width: 110),
          AmsColumn('Ustoz', flex: 3),
          AmsColumn('Guruh va dars', flex: 2),
          AmsColumn('Baholovchi', flex: 2),
          AmsColumn('Ball', width: 70),
          AmsColumn('Holat', width: 130),
          AmsColumn('', width: 70, end: true),
        ],
        rowKeys: [for (final o in rows) ValueKey('obs-${o.id}')],
        onRowTap: (i) => _open(context, rows[i]),
        rows: [
          for (final o in rows)
            [
              Text(UzFormat.date(o.scheduledAt)),
              PersonCell(name: o.teacherName),
              Text('${o.groupCode}, ${o.lessonNumber}-dars'),
              Text(o.evaluatorName),
              Text('${o.score ?? '–'}', style: context.style(AmsText.label)),
              AmsBadge(o.status.label, tone: o.status.tone),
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

class _AppealsTable extends StatelessWidget {
  const _AppealsTable({required this.board, required this.branchId});
  final ObservationBoard board;
  final String? branchId;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final rows = board.appeals(branchId);
    if (rows.isEmpty) {
      return _empty(
        "E'tiroz yo'q",
        "Ustozlar e'tiroz bildirsa, shu yerda chiqadi.",
      );
    }
    return TablePanel(
      child: AmsTable(
        minWidth: 860,
        columns: const [
          AmsColumn('Topshirilgan', width: 120),
          AmsColumn('Ustoz', flex: 3),
          AmsColumn('Baholash', flex: 3),
          AmsColumn('Ball', width: 80),
          AmsColumn('Holat', width: 150),
          AmsColumn('', width: 90, end: true),
        ],
        rowKeys: [for (final o in rows) ValueKey('appeal-${o.id}')],
        onRowTap: (i) => _open(context, rows[i]),
        rows: [
          for (final o in rows)
            () {
              final a = o.appeal!;
              return [
                Text(UzFormat.date(a.filedAt)),
                PersonCell(name: o.teacherName),
                TwoLineCell(
                  '${o.groupCode}, ${o.lessonNumber}-dars',
                  o.evaluatorName,
                ),
                Text(
                  a.previousScore == null
                      ? '${o.score}'
                      : '${a.previousScore} → ${o.score}',
                  style: context.style(AmsText.label),
                ),
                a.isOpen
                    ? const AmsBadge('Qaror kutmoqda', tone: AmsTone.warning)
                    : AmsBadge(
                        a.decision == AppealDecision.revised
                            ? 'Ball o\'zgardi'
                            : "O'z kuchida",
                        tone: AmsTone.success,
                      ),
                Text(
                  a.isOpen ? "Ko'rib chiqish" : 'Ochish',
                  style: context.style(AmsText.label, color: c.brandText),
                ),
              ];
            }(),
        ],
      ),
    );
  }
}
