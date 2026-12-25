import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../shared/load_cubit.dart';

/// Vazifalar ro'yxati. Pastki menyu ustida yaratiladi, shuning uchun vazifa
/// sahifasidagi amaldan keyin ro'yxat ham yangilanadi.
typedef TaskBoardCubit = LoadCubit<TaskBoard>;

/// Vazifalar: Faol · Tekshiruvda · Yakunlangan.
class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  var _bucket = TaskBucket.active;

  static const _titles = {
    TaskBucket.active: 'Faol',
    TaskBucket.inReview: 'Tekshiruvda',
    TaskBucket.done: 'Yakunlangan',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Vazifalar')),
    body: LoadBuilder<TaskBoard>(
      builder: (context, board) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AmsSpace.s16),
            child: AmsTabBar(
              tabs: [
                for (final b in TaskBucket.values)
                  '${_titles[b]} · ${board.of(b).length}',
              ],
              index: _bucket.index,
              onChanged: (i) => setState(() => _bucket = TaskBucket.values[i]),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  context.read<TaskBoardCubit>().load(silent: true),
              child: _TaskList(board: board, bucket: _bucket),
            ),
          ),
        ],
      ),
    ),
  );
}

class _TaskList extends StatelessWidget {
  const _TaskList({required this.board, required this.bucket});

  final TaskBoard board;
  final TaskBucket bucket;

  @override
  Widget build(BuildContext context) {
    final tasks = board.of(bucket);
    final now = board.now;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AmsSpace.s16,
        AmsSpace.s16,
        AmsSpace.s16,
        AmsSpace.s32,
      ),
      children: [
        if (bucket == TaskBucket.active && board.overdueCount > 0) ...[
          AmsAlert(
            tone: AmsTone.danger,
            title: "${board.overdueCount} ta vazifa muddati o'tgan",
            body:
                'Imkon qadar tezroq topshiring. 24 soatdan keyin menejer '
                'xabardor qilinadi.',
          ),
          const SizedBox(height: AmsSpace.s12),
        ],
        if (tasks.isEmpty)
          AmsStateView(
            kind: AmsStateKind.empty,
            title: switch (bucket) {
              TaskBucket.active => "Faol vazifa yo'q",
              TaskBucket.inReview => "Tekshiruvda vazifa yo'q",
              TaskBucket.done => "Hali tasdiqlangan vazifa yo'q",
            },
            message: switch (bucket) {
              TaskBucket.active => "Yangi vazifa kelsa, shu yerda ko'rinadi.",
              TaskBucket.inReview =>
                "Topshirgan vazifalaringiz tekshirilguncha shu yerda turadi.",
              TaskBucket.done => "Tasdiqlangan vazifalar tarixi shu yerda.",
            },
          )
        else
          for (final t in tasks) ...[
            TaskTile(task: t, now: now),
            const SizedBox(height: AmsSpace.s8),
          ],
      ],
    );
  }
}

/// Ro'yxatdagi vazifa kartasi (Bosh sahifada ham ishlatiladi).
class TaskTile extends StatelessWidget {
  const TaskTile({super.key, required this.task, required this.now});

  final AcademicTask task;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final status = task.effectiveStatus(now);
    return KeyedSubtree(
      key: ValueKey('task-${task.id}'),
      child: AmsTaskCard(
        statusLabel: status.label,
        statusTone: status.tone,
        priorityLabel: task.priority.label,
        title: task.title,
        deadlineLabel: switch (status) {
          TaskStatus.overdue =>
            "Muddat o'tgan: ${UzFormat.dateTime(task.deadline)}",
          TaskStatus.approved ||
          TaskStatus.inReview => 'Muddat: ${UzFormat.dateTime(task.deadline)}',
          _ => UzFormat.until(now, task.deadline),
        },
        overdue: status == TaskStatus.overdue,
        onTap: () => context.go(Routes.task(task.id)),
      ),
    );
  }
}
