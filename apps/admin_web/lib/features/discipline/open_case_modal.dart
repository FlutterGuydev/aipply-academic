import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../growth/growth_widgets.dart';

/// "Ish ochish" oynasi. Saqlansa — yangi ish id'si qaytadi.
Future<String?> showOpenCaseModal(BuildContext context) {
  final user = currentUser(context);
  return showAmsModal<String>(
    context,
    title: 'Intizom ishini ochish',
    subtitle: "Ustozdan tushuntirish so'raladi, so'ng qaror qabul qilinadi",
    width: 560,
    barrierDismissible: false,
    builder: (_) => _OpenCaseForm(user: user),
  );
}

class _OpenCaseForm extends StatefulWidget {
  const _OpenCaseForm({required this.user});
  final AppUser user;

  @override
  State<_OpenCaseForm> createState() => _OpenCaseFormState();
}

class _OpenCaseFormState extends State<_OpenCaseForm> {
  late final _teachers = GetIt.I<GetTeachers>()();
  final _description = TextEditingController();
  String? _teacherId;
  DisciplineType? _type;
  late DateTime? _date = GetIt.I<Clock>().now().dateOnly;
  Map<String, String> _errors = const {};
  String? _failure;
  bool _busy = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  NewDisciplineCase get _value => NewDisciplineCase(
    teacherId: _teacherId,
    type: _type,
    incidentDate: _date,
    description: _description.text,
  );

  Future<void> _submit() async {
    final use = GetIt.I<OpenDisciplineCase>();
    final errors = use.validate(_value);
    setState(() {
      _errors = formErrors(errors);
      _failure = null;
    });
    if (errors.isNotEmpty) return;
    setState(() => _busy = true);
    final r = await use(_value, by: widget.user);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold(
      (f) => setState(
        () => f is InvalidFormFailure
            ? _errors = formErrors(f.fields)
            : _failure = f.message,
      ),
      (c) => Navigator.of(context).pop(c.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = GetIt.I<Clock>().now().dateOnly;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_failure != null) ...[
          AmsAlert(tone: AmsTone.danger, title: 'Saqlanmadi', body: _failure),
          gap,
        ],
        FutureBuilder(
          future: _teachers,
          builder: (context, snap) {
            final list = snap.data?.valueOrNull
                ?.where((t) => t.status == TeacherStatus.active)
                .toList();
            if (list == null) return const AmsSkeleton(height: 68);
            return AmsSelectField<String>(
              label: 'Ustoz',
              value: _teacherId,
              options: [for (final t in list) t.id],
              optionLabel: (id) => list.firstWhere((t) => t.id == id).fullName,
              error: _errors[OpenDisciplineCase.teacherField],
              onChanged: (id) => setState(() => _teacherId = id),
            );
          },
        ),
        gap,
        LayoutBuilder(
          builder: (context, c) {
            final type = AmsSelectField<DisciplineType>(
              label: 'Turi',
              value: _type,
              options: DisciplineType.values,
              optionLabel: (t) => t.label,
              error: _errors[OpenDisciplineCase.typeField],
              onChanged: (t) => setState(() => _type = t),
            );
            final date = AmsDateField(
              label: 'Voqea sanasi',
              value: _date,
              firstDate: today.subtract(const Duration(days: 60)),
              lastDate: today,
              error: _errors[OpenDisciplineCase.dateField],
              onChanged: (d) => setState(() => _date = d),
            );
            return c.maxWidth >= 440
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: type),
                      gap,
                      Expanded(child: date),
                    ],
                  )
                : Column(children: [type, gap, date]);
          },
        ),
        gap,
        AmsTextField(
          key: const ValueKey('case-description'),
          label: "Nima bo'ldi",
          controller: _description,
          minLines: 3,
          maxLines: 5,
          maxLength: 500,
          helper:
              'Kamida ${OpenDisciplineCase.descriptionMin} belgi: guruh, dars, '
              'fakt',
          error: _errors[OpenDisciplineCase.descriptionField],
        ),
        gap,
        const AmsAlert(
          tone: AmsTone.info,
          title: 'Ustozdan tushuntirish so\'raladi',
          body:
              'Muddat — ${DisciplineCase.explanationWorkDays} ish kuni. Qaror '
              'tushuntirish olingandan yoki muddat o\'tgandan keyin qabul '
              'qilinadi.',
        ),
        ModalActions(
          confirmKey: const ValueKey('case-open-save'),
          confirmLabel: 'Ish ochish',
          busy: _busy,
          onConfirm: _submit,
        ),
      ],
    );
  }
}
