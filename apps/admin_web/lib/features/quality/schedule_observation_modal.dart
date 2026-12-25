import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../shell/shell_cubit.dart';
import 'quality_common.dart';

/// "+ Kuzatuv belgilash": ustoz, guruh, baholovchi va dars vaqti.
Future<Observation?> showScheduleObservationModal(
  BuildContext context, {
  String? teacherId,
}) {
  final user = context.read<SessionCubit>().user!;
  final branchId = context.read<ShellCubit>().state.branchId;
  return showAmsModal<Observation>(
    context,
    title: 'Kuzatuv belgilash',
    subtitle: "Baholovchi darsda qatnashib, mezonlar bo'yicha baholaydi",
    width: 560,
    barrierDismissible: false,
    builder: (_) => _Form(user: user, branchId: branchId, teacherId: teacherId),
  );
}

class _Form extends StatefulWidget {
  const _Form({required this.user, this.branchId, this.teacherId});
  final AppUser user;
  final String? branchId;

  /// Ustoz profilidan ochilganda oldindan tanlanadi.
  final String? teacherId;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final Future<Result<ObservationOptions>> _options =
      GetIt.I<GetObservationOptions>()().then((r) {
        final id = widget.teacherId;
        final t = r.valueOrNull?.teachers.where((t) => t.id == id).firstOrNull;
        if (t != null) {
          _teacher = t;
          _group = t.groups.keys.firstOrNull;
        }
        return r;
      });
  final _now = GetIt.I<Clock>().now();
  ObservableTeacher? _teacher;
  String? _group;
  Evaluator? _evaluator;
  late DateTime? _at = _now.dateOnly.add(const Duration(days: 1, hours: 14));
  Map<String, String> _errors = const {};
  String? _general;
  bool _busy = false;

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<ScheduleObservation>()(
      NewObservation(
        teacher: _teacher,
        groupCode: _group,
        evaluator: _evaluator,
        scheduledAt: _at,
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
    }, (o) => Navigator.of(context).pop(o));
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Result<ObservationOptions>>(
        future: _options,
        builder: (context, snap) {
          final r = snap.data;
          if (r == null) return const AmsSkeleton(height: 240);
          final opts = r.valueOrNull;
          if (opts == null) {
            return AmsAlert(
              tone: AmsTone.danger,
              title: r.failureOrNull!.message,
            );
          }
          final teachers = [
            for (final t in opts.teachers)
              if (widget.branchId == null ||
                  t.branchId == widget.branchId ||
                  t.id == widget.teacherId)
                t,
          ]..sort((a, b) => a.name.compareTo(b.name));
          final groups = _teacher?.groups.keys.toList() ?? const <String>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AmsSelectField<ObservableTeacher>(
                key: const ValueKey('obs-teacher'),
                label: 'Ustoz',
                value: _teacher,
                options: teachers,
                optionLabel: (t) => t.name,
                error: _errors[ScheduleObservation.teacherField],
                onChanged: (t) => setState(() {
                  _teacher = t;
                  _group = t.groups.keys.firstOrNull;
                  _errors = {};
                  _general = null;
                }),
              ),
              gap,
              AmsSelectField<String>(
                key: const ValueKey('obs-group'),
                label: 'Guruh',
                value: _group,
                options: groups,
                optionLabel: (g) => '$g, ${_teacher!.groups[g]}-dars',
                hint: _teacher == null ? 'Avval ustozni tanlang' : 'Tanlang',
                enabled: _teacher != null,
                error: _errors[ScheduleObservation.groupField],
                onChanged: (g) => setState(() => _group = g),
              ),
              gap,
              AmsSelectField<Evaluator>(
                key: const ValueKey('obs-evaluator'),
                label: 'Baholovchi',
                value: _evaluator,
                options: opts.evaluators,
                optionLabel: (e) => '${e.name}, ${e.role.label}',
                error: _errors[ScheduleObservation.evaluatorField],
                onChanged: (e) => setState(() {
                  _evaluator = e;
                  _general = null;
                }),
              ),
              gap,
              DateTimeFields(
                label: 'Dars sanasi',
                value: _at,
                firstDate: _now.dateOnly,
                error: _errors[ScheduleObservation.dateField],
                onChanged: (d) => setState(() => _at = d),
              ),
              gap,
              const AmsAlert(
                tone: AmsTone.info,
                title: 'Ustoz va baholovchiga xabar boradi',
                body: "Dars o'tgach, kuzatuv baholash navbatiga tushadi.",
              ),
              if (_general != null) ...[
                gap,
                AmsAlert(tone: AmsTone.danger, title: _general!),
              ],
              const SizedBox(height: AmsSpace.s20),
              FormActions(
                buttonKey: const ValueKey('obs-schedule-save'),
                label: 'Belgilash',
                busy: _busy,
                onPressed: _submit,
              ),
            ],
          );
        },
      );
}
