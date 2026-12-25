import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../quality/quality_common.dart';

/// "+ Vazifa yaratish": har bir tanlangan ustozga alohida vazifa.
/// Natija — yaratilgan vazifalar soni (bekor qilinsa null).
Future<int?> showCreateTaskModal(
  BuildContext context, {
  String? branchId,
  String? teacherId,
}) {
  final user = context.read<SessionCubit>().user!;
  return showAmsModal<int>(
    context,
    title: 'Vazifa yaratish',
    subtitle: 'Ustoz vazifani ilovada darhol ko\'radi',
    width: 640,
    barrierDismissible: false,
    builder: (_) =>
        _CreateTaskForm(user: user, branchId: branchId, teacherId: teacherId),
  );
}

class _CreateTaskForm extends StatefulWidget {
  const _CreateTaskForm({required this.user, this.branchId, this.teacherId});
  final AppUser user;
  final String? branchId;

  /// Ustoz profilidan ochilganda oldindan tanlanadi.
  final String? teacherId;

  @override
  State<_CreateTaskForm> createState() => _CreateTaskFormState();
}

class _CreateTaskFormState extends State<_CreateTaskForm> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _requirements = TextEditingController();
  late final Future<Result<List<TeacherSummary>>> _teachers =
      GetIt.I<GetTeachers>()();
  final _now = GetIt.I<Clock>().now();
  late DateTime? _deadline = _now.dateOnly.add(
    const Duration(days: 3, hours: 18),
  );
  var _priority = TaskPriority.medium;
  late final _selected = <String>{?widget.teacherId};
  Map<String, String> _errors = const {};
  String? _general;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _requirements.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<CreateTasks>()(
      NewTask(
        title: _title.text,
        description: _description.text,
        requirements: _requirements.text.split('\n'),
        assigneeIds: _selected.toList(),
        deadline: _deadline,
        priority: _priority,
      ),
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final e = formErrors(f);
      setState(() {
        _errors = e.fields;
        _general = e.general;
      });
    }, (list) => Navigator.of(context).pop(list.length));
  }

  void _clear(String field) {
    if (_errors.containsKey(field)) {
      setState(() => _errors = {..._errors}..remove(field));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsTextField(
        key: const ValueKey('new-task-title'),
        label: 'Vazifa nomi',
        hint: 'Masalan: Haftalik bilim testi',
        controller: _title,
        error: _errors[CreateTasks.titleField],
        onChanged: (_) => _clear(CreateTasks.titleField),
      ),
      gap,
      AmsTextField(
        label: 'Tavsif',
        hint: 'Nima qilish kerak va natija qanday topshiriladi',
        controller: _description,
        minLines: 2,
        maxLines: 5,
        error: _errors[CreateTasks.descriptionField],
      ),
      gap,
      AmsTextField(
        label: 'Talablar',
        hint: 'Har bir talab yangi qatorda',
        controller: _requirements,
        minLines: 2,
        maxLines: 5,
        helper: 'Ixtiyoriy. Ustoz har birini alohida band sifatida ko\'radi',
      ),
      gap,
      FutureBuilder<Result<List<TeacherSummary>>>(
        future: _teachers,
        builder: (context, snap) {
          final list = snap.data?.valueOrNull;
          if (list == null) return const AmsSkeleton(height: 96);
          final active = [
            for (final t in list)
              if (t.status == TeacherStatus.active &&
                  (widget.branchId == null ||
                      t.branchId == widget.branchId ||
                      t.id == widget.teacherId))
                t,
          ]..sort((a, b) => a.fullName.compareTo(b.fullName));
          final byName = {for (final t in active) t.fullName: t.id};
          final all =
              active.isNotEmpty &&
              active.every((t) => _selected.contains(t.id));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AmsCheckbox(
                key: const ValueKey('new-task-all'),
                label: 'Barcha faol ustozlar (${active.length})',
                value: all,
                onChanged: (v) {
                  setState(() {
                    _selected.clear();
                    if (v) _selected.addAll(active.map((t) => t.id));
                  });
                  _clear(CreateTasks.assigneesField);
                },
              ),
              const SizedBox(height: AmsSpace.s8),
              AmsChipSelect(
                label: 'Ustozlar',
                options: byName.keys.toList(),
                selected: {
                  for (final t in active)
                    if (_selected.contains(t.id)) t.fullName,
                },
                helper: _selected.isEmpty
                    ? null
                    : '${_selected.length} ta ustoz tanlandi',
                error: _errors[CreateTasks.assigneesField],
                onChanged: (names) {
                  setState(() {
                    _selected
                      ..clear()
                      ..addAll(names.map((n) => byName[n]!));
                  });
                  _clear(CreateTasks.assigneesField);
                },
              ),
            ],
          );
        },
      ),
      gap,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: DateTimeFields(
              label: 'Muddat',
              value: _deadline,
              firstDate: _now.dateOnly,
              error: _errors[CreateTasks.deadlineField],
              onChanged: (d) {
                setState(() => _deadline = d);
                _clear(CreateTasks.deadlineField);
              },
            ),
          ),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            flex: 2,
            child: AmsSelectField<TaskPriority>(
              label: 'Ustuvorlik',
              value: _priority,
              options: TaskPriority.values,
              optionLabel: (p) => p.label,
              onChanged: (p) => setState(() => _priority = p),
            ),
          ),
        ],
      ),
      if (_general != null) ...[
        gap,
        AmsAlert(tone: AmsTone.danger, title: _general!),
      ],
      if (_errors.isNotEmpty) ...[
        gap,
        AmsAlert(
          tone: AmsTone.danger,
          title: 'Vazifa saqlanmadi',
          body: '${_errors.length} ta maydonni to\'g\'rilang.',
        ),
      ],
      const SizedBox(height: AmsSpace.s20),
      FormActions(
        buttonKey: const ValueKey('new-task-save'),
        label: 'Vazifa berish',
        busy: _busy,
        onPressed: _submit,
      ),
    ],
  );
}
