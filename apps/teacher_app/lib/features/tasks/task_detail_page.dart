import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/load_cubit.dart';
import 'task_detail_cubit.dart';
import 'tasks_page.dart';

/// Vazifa sahifasi (Jarayon 02, ustoz tomoni): ochish → boshlash →
/// fayl biriktirish → tekshiruvga yuborish; qaytarilsa — izoh bilan qayta.
class TaskDetailPage extends StatelessWidget {
  const TaskDetailPage({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => TaskDetailCubit(
      taskId: taskId,
      user: context.read<SessionCubit>().user!,
      get: GetIt.I(),
      start: GetIt.I(),
      submit: GetIt.I(),
      picker: GetIt.I(),
    )..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text('Vazifa')),
      body: BlocBuilder<TaskDetailCubit, TaskDetailState>(
        builder: (context, state) {
          if (state.loadFailure case final f?) {
            return FailureView(
              failure: f,
              onRetry: () => context.read<TaskDetailCubit>().load(),
            );
          }
          final detail = state.detail;
          if (detail == null) return const ListSkeleton(count: 3);
          return _Content(
            detail: detail,
            state: state,
            now: GetIt.I<Clock>().now(),
          );
        },
      ),
    ),
  );
}

class _Content extends StatelessWidget {
  const _Content({
    required this.detail,
    required this.state,
    required this.now,
  });

  final TaskDetail detail;
  final TaskDetailState state;
  final DateTime now;

  static const _gap = SizedBox(height: AmsSpace.s16);

  @override
  Widget build(BuildContext context) {
    final task = detail.task;
    final status = task.effectiveStatus(now);
    final canStart = task.status == TaskStatus.newTask;
    final canSubmit = !canStart && status.canTransitionTo(TaskStatus.inReview);
    final c = context.ams;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AmsSpace.s16,
        AmsSpace.s8,
        AmsSpace.s16,
        AmsSpace.s32,
      ),
      children: [
        Wrap(
          spacing: AmsSpace.s8,
          runSpacing: AmsSpace.s6,
          children: [
            AmsBadge(
              status.label,
              tone: status.tone,
              key: const ValueKey('task-status'),
            ),
            AmsBadge(
              '${task.priority.label} muhimlik',
              tone: task.priority == TaskPriority.high
                  ? AmsTone.danger
                  : AmsTone.neutral,
            ),
          ],
        ),
        const SizedBox(height: AmsSpace.s12),
        Text(task.title, style: context.style(AmsText.h2)),
        const SizedBox(height: AmsSpace.s8),
        _IconLine(
          icon: LucideIcons.clock,
          text: status == TaskStatus.overdue
              ? "Muddat o'tgan: ${UzFormat.dateTime(task.deadline)}"
              : 'Muddat: ${UzFormat.dateTime(task.deadline)}',
          color: status == TaskStatus.overdue ? c.dangerText : null,
        ),
        const SizedBox(height: AmsSpace.s4),
        _IconLine(
          icon: LucideIcons.user,
          text: '${detail.assignedByName}, ${UzFormat.date(detail.assignedAt)}',
        ),
        if (_statusAlert(detail, status) case final alert?) ...[_gap, alert],
        _gap,
        _Section(
          title: 'Topshiriq',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (task.description case final d?)
                Text(d, style: context.style(AmsText.body)),
              if (detail.requirements.isNotEmpty) ...[
                const SizedBox(height: AmsSpace.s12),
                Text('Talablar', style: context.style(AmsText.label)),
                const SizedBox(height: AmsSpace.s6),
                for (final r in detail.requirements)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AmsSpace.s4),
                    child: _IconLine(icon: LucideIcons.check, text: r),
                  ),
              ],
            ],
          ),
        ),
        if (detail.materials.isNotEmpty) ...[
          _gap,
          _Section(
            title: 'Materiallar',
            child: Column(
              children: [for (final f in detail.materials) _FileRow(file: f)],
            ),
          ),
        ],
        if (canStart) ...[
          _gap,
          AmsButton(
            key: const ValueKey('task-start'),
            label: 'Bajarishni boshlash',
            icon: LucideIcons.play,
            expand: true,
            density: AmsDensity.mobile,
            loading: state.busy,
            onPressed: state.busy ? null : () => _start(context),
          ),
        ],
        if (canSubmit) ...[_gap, _SubmitForm(detail: detail, state: state)],
        _gap,
        _Section(
          title: 'Tarix',
          child: Column(
            children: [
              for (final e in detail.history.reversed) _EventRow(event: e),
            ],
          ),
        ),
      ],
    );
  }

  Widget? _statusAlert(TaskDetail d, TaskStatus status) => switch (status) {
    TaskStatus.rework => AmsAlert(
      tone: AmsTone.warning,
      title: 'Qayta ishlash kerak',
      body: [
        ?d.lastReturn?.comment,
        if (d.lastReturn case final r?) '— ${r.byName}',
      ].join('\n'),
    ),
    TaskStatus.overdue => const AmsAlert(
      tone: AmsTone.danger,
      title: "Muddat o'tdi",
      body:
          'Vazifani hali topshirish mumkin. Kechikish tarixda ko\'rinadi, '
          '24 soatdan keyin menejer xabardor qilinadi.',
    ),
    TaskStatus.inReview => AmsAlert(
      tone: AmsTone.info,
      title: 'Tekshiruvda',
      body: d.lastSubmission == null
          ? null
          : '${UzFormat.dateTime(d.lastSubmission!.at)} da yuborildi. '
                'Natija haqida bildirishnoma keladi.',
    ),
    TaskStatus.approved => const AmsAlert(
      tone: AmsTone.success,
      title: 'Tasdiqlangan',
      body: 'Natija KPI dalillariga qo\'shildi.',
    ),
    _ => null,
  };

  Future<void> _start(BuildContext context) async {
    final cubit = context.read<TaskDetailCubit>();
    final board = context.read<TaskBoardCubit>();
    final r = await cubit.start();
    if (!context.mounted) return;
    if (r.ok) {
      board.load(silent: true);
      showAmsToast(context, 'Vazifa bajarilmoqda');
    } else if (r.message case final m?) {
      showAmsToast(context, m, success: false);
    }
  }
}

class _SubmitForm extends StatefulWidget {
  const _SubmitForm({required this.detail, required this.state});

  final TaskDetail detail;
  final TaskDetailState state;

  @override
  State<_SubmitForm> createState() => _SubmitFormState();
}

class _SubmitFormState extends State<_SubmitForm> {
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cubit = context.read<TaskDetailCubit>();
    final board = context.read<TaskBoardCubit>();
    final r = await cubit.submit(_comment.text);
    if (!mounted) return;
    if (r.ok) {
      _comment.clear();
      board.load(silent: true);
      showAmsToast(context, 'Vazifa tekshiruvga yuborildi');
    } else if (r.message case final m?) {
      showAmsToast(context, m, success: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final rework = widget.detail.task.status == TaskStatus.rework;
    final c = context.ams;
    final fileError = s.errors[SubmitTask.filesField];
    final commentError = s.errors[SubmitTask.commentField];
    final cubit = context.read<TaskDetailCubit>();

    return _Section(
      title: rework
          ? 'Tuzatilgan natija, ${widget.detail.submissionCount + 1}-urinish'
          : 'Natijani topshirish',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, f) in s.files.indexed)
            _FileRow(
              file: f,
              trailing: IconButton(
                key: ValueKey('file-remove-$i'),
                tooltip: "Olib tashlash",
                icon: Icon(LucideIcons.x, size: 18, color: c.textSecondary),
                onPressed: s.busy ? null : () => cubit.remove(f),
              ),
            ),
          if (s.files.isNotEmpty) const SizedBox(height: AmsSpace.s8),
          AmsButton(
            key: const ValueKey('task-attach'),
            label: 'Fayl biriktirish',
            icon: LucideIcons.paperclip,
            variant: AmsButtonVariant.secondary,
            density: AmsDensity.mobile,
            onPressed: s.busy ? null : cubit.attach,
          ),
          if (fileError != null) ...[
            const SizedBox(height: AmsSpace.s6),
            Text(
              fieldErrorText(SubmitTask.filesField, fileError),
              style: context.style(AmsText.caption, color: c.dangerText),
            ),
          ] else ...[
            const SizedBox(height: AmsSpace.s6),
            Text(
              'Har bir fayl ${TaskFile.maxSizeKb ~/ 1024} MB gacha.',
              style: context.style(AmsText.caption, color: c.textSecondary),
            ),
          ],
          const SizedBox(height: AmsSpace.s16),
          AmsTextField(
            key: const ValueKey('task-comment'),
            label: rework ? 'Nimani tuzatdingiz?' : 'Izoh (ixtiyoriy)',
            hint: rework
                ? 'Masalan: 3- va 5-topshiriqlarga namunalar qo\'shildi'
                : 'Tekshiruvchiga qisqa izoh',
            controller: _comment,
            maxLines: 5,
            minLines: 3,
            maxLength: SubmitTask.commentMax,
            density: AmsDensity.mobile,
            enabled: !s.busy,
            onChanged: (_) => cubit.commentChanged(),
            error: commentError == null
                ? null
                : fieldErrorText(SubmitTask.commentField, commentError),
          ),
          const SizedBox(height: AmsSpace.s16),
          AmsButton(
            key: const ValueKey('task-submit'),
            label: 'Tekshiruvga yuborish',
            icon: LucideIcons.send,
            expand: true,
            density: AmsDensity.mobile,
            loading: s.busy,
            onPressed: s.busy ? null : _submit,
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => AmsCard(
    padding: const EdgeInsets.all(AmsSpace.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: context.style(AmsText.h3)),
        const SizedBox(height: AmsSpace.s12),
        child,
      ],
    ),
  );
}

class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.ams.textSecondary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: fg),
        ),
        const SizedBox(width: AmsSpace.s8),
        Expanded(
          child: Text(text, style: context.style(AmsText.bodySmall, color: fg)),
        ),
      ],
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({required this.file, this.trailing});

  final TaskFile file;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AmsSpace.s4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: c.bgSubtle,
              borderRadius: AmsRadius.all(AmsRadius.control),
            ),
            child: Icon(LucideIcons.fileText, size: 18, color: c.brandText),
          ),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.style(AmsText.bodySmallMedium),
                ),
                Text(
                  UzFormat.fileSize(file.sizeKb),
                  style: context.style(
                    AmsText.caption,
                    color: file.tooLarge ? c.dangerText : c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final TaskEvent event;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final t = c.tone(event.kind.tone);
    return Padding(
      padding: const EdgeInsets.only(bottom: AmsSpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(color: t.bg, shape: BoxShape.circle),
            child: Icon(event.kind.icon, size: 14, color: t.fg),
          ),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.kind.label, style: context.style(AmsText.label)),
                Text(
                  '${event.byName}, ${UzFormat.dateTime(event.at)}',
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
                if (event.comment case final comment?) ...[
                  const SizedBox(height: AmsSpace.s4),
                  Text(comment, style: context.style(AmsText.bodySmall)),
                ],
                for (final f in event.files) ...[
                  const SizedBox(height: AmsSpace.s4),
                  Row(
                    children: [
                      Icon(
                        LucideIcons.paperclip,
                        size: 13,
                        color: c.textSecondary,
                      ),
                      const SizedBox(width: AmsSpace.s4),
                      Flexible(
                        child: Text(
                          '${f.name} · ${UzFormat.fileSize(f.sizeKb)}',
                          style: context.style(
                            AmsText.caption,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
