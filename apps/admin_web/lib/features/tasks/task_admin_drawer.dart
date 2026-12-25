import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../quality/quality_common.dart';

/// Vazifa tafsiloti: talablar, topshirilgan fayllar, tarix va tekshirish.
/// Amal bajarilsa `true` qaytadi — ro'yxat yangilanadi.
Future<bool?> showTaskAdminDrawer(BuildContext context, TaskRow row) =>
    showAmsDrawer<bool>(
      context,
      title: row.task.title,
      subtitle: row.assigneeName,
      width: 520,
      builder: (_) => BlocProvider.value(
        value: context.read<SessionCubit>(),
        child: _TaskDrawerBody(row: row),
      ),
    );

class _TaskDrawerBody extends StatefulWidget {
  const _TaskDrawerBody({required this.row});
  final TaskRow row;

  @override
  State<_TaskDrawerBody> createState() => _TaskDrawerBodyState();
}

class _TaskDrawerBodyState extends State<_TaskDrawerBody> {
  late Future<Result<TaskDetail>> _detail = _load();
  bool _busy = false;

  Future<Result<TaskDetail>> _load() =>
      GetIt.I<GetTaskDetail>()(widget.row.task.id);

  // Bir marta olinadi: chiqishda drawer yopilguncha ham xato bermaydi.
  late final AppUser _user = context.read<SessionCubit>().user!;
  DateTime get _now => GetIt.I<Clock>().now();

  void _done(String message) {
    Navigator.of(context).pop(true);
    showAmsToast(context, message);
  }

  Future<void> _approve(TaskDetail d) async {
    final ok = await showAmsConfirm(
      context,
      title: 'Vazifa tasdiqlansinmi?',
      message:
          '${widget.row.assigneeName} natijasi qabul qilinadi. '
          'Ustoz ilovada ko\'radi, amal audit jurnaliga yoziladi.',
      confirmLabel: 'Tasdiqlash',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final r = await GetIt.I<ReviewTask>().approve(d.task, by: _user);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold(
      (f) => showAmsToast(context, f.message, success: false),
      (_) => _done('Vazifa tasdiqlandi'),
    );
  }

  Future<void> _return(TaskDetail d) async {
    final ok = await showAmsModal<bool>(
      context,
      title: 'Qayta ishlashga qaytarish',
      subtitle: '${widget.row.assigneeName}, ${d.task.title}',
      width: 520,
      barrierDismissible: false,
      builder: (_) => _ReturnForm(task: d.task, user: _user),
    );
    if (ok == true && mounted) _done('Vazifa qayta ishlashga qaytarildi');
  }

  Future<void> _extend(TaskDetail d) async {
    final at = await showAmsModal<DateTime>(
      context,
      title: 'Muddatni uzaytirish',
      subtitle: d.task.title,
      width: 520,
      barrierDismissible: false,
      builder: (_) => _ExtendForm(task: d.task, user: _user, now: _now),
    );
    if (at != null && mounted) {
      _done('Muddat ${UzFormat.dateTime(at)} gacha uzaytirildi');
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Result<TaskDetail>>(
    future: _detail,
    builder: (context, snap) {
      final r = snap.data;
      if (r == null) {
        return const Padding(
          padding: EdgeInsets.all(AmsSpace.s24),
          child: Column(
            children: [
              AmsSkeleton(height: 80),
              SizedBox(height: AmsSpace.s16),
              AmsSkeleton(height: 160),
            ],
          ),
        );
      }
      return r.fold(
        (f) => Padding(
          padding: const EdgeInsets.all(AmsSpace.s24),
          child: failureView(f, () => setState(() => _detail = _load())),
        ),
        _content,
      );
    },
  );

  Widget _content(TaskDetail d) {
    final c = context.ams;
    final now = _now;
    final role = _user.role;
    final status = d.task.effectiveStatus(now);
    final submission = d.lastSubmission;
    final canReview = role.canReviewTasks && status == TaskStatus.inReview;
    final canExtend =
        role.canAssignTasks &&
        status != TaskStatus.inReview &&
        status != TaskStatus.approved;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: [
              Wrap(
                spacing: AmsSpace.s8,
                runSpacing: AmsSpace.s8,
                children: [
                  AmsBadge(
                    status.label,
                    tone: status.tone,
                    key: const ValueKey('admin-task-status'),
                  ),
                  AmsBadge(
                    'Ustuvorlik: ${d.task.priority.label.toLowerCase()}',
                    tone: d.task.priority == TaskPriority.high
                        ? AmsTone.danger
                        : AmsTone.neutral,
                  ),
                  if (d.submissionCount > 1)
                    AmsBadge(
                      '${d.submissionCount}-urinish',
                      tone: AmsTone.info,
                    ),
                ],
              ),
              const SizedBox(height: AmsSpace.s12),
              if (status == TaskStatus.overdue) ...[
                AmsAlert(
                  tone: AmsTone.danger,
                  title: "Muddat o'tdi: ${lateBy(now, d.task.deadline)}",
                  body: canExtend
                      ? 'Sabab bilan muddatni uzaytirish mumkin.'
                      : null,
                ),
                gap,
              ],
              KeyValueRow('Ustoz', widget.row.assigneeName),
              KeyValueRow('Berdi', d.assignedByName),
              KeyValueRow('Berilgan', UzFormat.dateTime(d.assignedAt)),
              KeyValueRow(
                'Muddat',
                UzFormat.dateTime(d.task.deadline),
                valueColor: status == TaskStatus.overdue ? c.dangerText : null,
              ),
              if ((d.task.description ?? '').isNotEmpty) ...[
                const DrawerSection('Topshiriq'),
                Text(
                  d.task.description!,
                  style: context.style(AmsText.bodySmall),
                ),
              ],
              if (d.requirements.isNotEmpty) ...[
                const DrawerSection('Talablar'),
                for (final req in d.requirements)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AmsSpace.s4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          LucideIcons.check,
                          size: 14,
                          color: c.textSecondary,
                        ),
                        const SizedBox(width: AmsSpace.s8),
                        Expanded(
                          child: Text(
                            req,
                            style: context.style(AmsText.bodySmall),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              if (submission != null) ...[
                const DrawerSection('Topshirilgan natija'),
                Text(
                  '${submission.byName}, ${UzFormat.dateTime(submission.at)}',
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
                const SizedBox(height: AmsSpace.s8),
                for (final f in submission.files)
                  AmsListRow(
                    icon: LucideIcons.fileText,
                    title: f.name,
                    subtitle: UzFormat.fileSize(f.sizeKb),
                    dense: true,
                  ),
                if (submission.comment != null) ...[
                  const SizedBox(height: AmsSpace.s8),
                  Text(
                    '«${submission.comment}»',
                    style: context.style(AmsText.bodySmall),
                  ),
                ],
              ],
              const DrawerSection('Tarix'),
              for (final (i, e) in d.history.reversed.indexed)
                TimelineItem(
                  icon: e.kind.icon,
                  tone: e.kind.tone,
                  title: e.kind.label,
                  meta: '${e.byName}, ${UzFormat.dateTime(e.at)}',
                  body: e.comment,
                  last: i == d.history.length - 1,
                ),
            ],
          ),
        ),
        if (canReview || canExtend)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderDefault)),
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: AmsSpace.s12,
              runSpacing: AmsSpace.s8,
              children: [
                if (canExtend)
                  AmsButton(
                    key: const ValueKey('task-extend'),
                    label: 'Muddatni uzaytirish',
                    icon: LucideIcons.calendarClock,
                    variant: AmsButtonVariant.secondary,
                    onPressed: _busy ? null : () => _extend(d),
                  ),
                if (canReview) ...[
                  AmsButton(
                    key: const ValueKey('task-return'),
                    label: 'Qaytarish',
                    variant: AmsButtonVariant.secondary,
                    onPressed: _busy ? null : () => _return(d),
                  ),
                  AmsButton(
                    key: const ValueKey('task-approve'),
                    label: 'Tasdiqlash',
                    loading: _busy,
                    onPressed: _busy ? null : () => _approve(d),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _ReturnForm extends StatefulWidget {
  const _ReturnForm({required this.task, required this.user});
  final AcademicTask task;
  final AppUser user;

  @override
  State<_ReturnForm> createState() => _ReturnFormState();
}

class _ReturnFormState extends State<_ReturnForm> {
  final _comment = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<ReviewTask>().returnForRework(
      widget.task,
      by: widget.user,
      comment: _comment.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final e = formErrors(f);
      setState(() => _error = e.fields[ReviewTask.commentField] ?? e.general);
    }, (_) => Navigator.of(context).pop(true));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsTextField(
        key: const ValueKey('task-return-comment'),
        label: 'Nimani tuzatish kerak',
        controller: _comment,
        minLines: 3,
        maxLines: 6,
        helper: 'Majburiy, kamida $qualityCommentMin belgi',
        error: _error,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
      ),
      gap,
      const AmsAlert(
        tone: AmsTone.info,
        title: 'Ustozga xabar boradi',
        body: 'Izoh vazifa tarixida saqlanadi, ustoz ilovada ko\'radi.',
      ),
      const SizedBox(height: AmsSpace.s20),
      FormActions(
        buttonKey: const ValueKey('task-return-send'),
        label: 'Qaytarish',
        busy: _busy,
        onPressed: _submit,
      ),
    ],
  );
}

class _ExtendForm extends StatefulWidget {
  const _ExtendForm({
    required this.task,
    required this.user,
    required this.now,
  });
  final AcademicTask task;
  final AppUser user;
  final DateTime now;

  @override
  State<_ExtendForm> createState() => _ExtendFormState();
}

class _ExtendFormState extends State<_ExtendForm> {
  final _reason = TextEditingController();
  late DateTime? _at = () {
    final base = widget.task.deadline.isAfter(widget.now)
        ? widget.task.deadline
        : widget.now;
    return base.dateOnly.add(const Duration(days: 2, hours: 18));
  }();
  Map<String, String> _errors = const {};
  String? _general;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<ExtendTaskDeadline>()(
      widget.task,
      by: widget.user,
      deadline: _at,
      reason: _reason.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final e = formErrors(f);
      setState(() {
        _errors = e.fields;
        _general = e.general;
      });
    }, (_) => Navigator.of(context).pop(_at));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      KeyValueRow('Hozirgi muddat', UzFormat.dateTime(widget.task.deadline)),
      gap,
      DateTimeFields(
        label: 'Yangi muddat',
        value: _at,
        firstDate: widget.now.dateOnly,
        error: _errors[ExtendTaskDeadline.deadlineField],
        onChanged: (d) => setState(() => _at = d),
      ),
      gap,
      AmsTextField(
        key: const ValueKey('task-extend-reason'),
        label: 'Sabab',
        controller: _reason,
        minLines: 2,
        maxLines: 4,
        helper: 'Kamida ${ExtendTaskDeadline.reasonMin} belgi',
        error: _errors[ExtendTaskDeadline.reasonField],
      ),
      if (_general != null) ...[
        gap,
        AmsAlert(tone: AmsTone.danger, title: _general!),
      ],
      const SizedBox(height: AmsSpace.s20),
      FormActions(
        buttonKey: const ValueKey('task-extend-save'),
        label: 'Saqlash',
        busy: _busy,
        onPressed: _submit,
      ),
    ],
  );
}

/// Muddat o'tganini ko'rsatish (sahifa bilan bir xil matn).
String lateBy(DateTime now, DateTime deadline) {
  final d = now.difference(deadline);
  return d.inHours < 24
      ? '${d.inHours < 1 ? 1 : d.inHours} soat kechikdi'
      : '${d.inDays} kun kechikdi';
}
