import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../growth/growth_widgets.dart';
import '../onboarding/onboarding_widgets.dart' show DateTimeFields;

const _gap = SizedBox(height: AmsSpace.s16);

/// Forma natijasi: maydon xatolari yoki umumiy xato matni.
(Map<String, String>, String?) _errorsOf(Failure f) => switch (f) {
  InvalidFormFailure(:final fields) => (formErrors(fields), null),
  _ => (const {}, f.message),
};

// --------------------------------------------------------- imtihon belgilash

Future<StageExam?> showScheduleExamModal(
  BuildContext context,
  ExamBoard board, {
  String? teacherId,
}) {
  final user = currentUser(context);
  return showAmsModal<StageExam>(
    context,
    title: 'Imtihon belgilash',
    subtitle: "Har 2 oyda; 6 oylik davrda 3 ta urinish",
    width: 560,
    barrierDismissible: false,
    builder: (_) =>
        _ScheduleForm(user: user, board: board, teacherId: teacherId),
  );
}

class _ScheduleForm extends StatefulWidget {
  const _ScheduleForm({
    required this.user,
    required this.board,
    this.teacherId,
  });
  final AppUser user;
  final ExamBoard board;
  final String? teacherId;

  @override
  State<_ScheduleForm> createState() => _ScheduleFormState();
}

class _ScheduleFormState extends State<_ScheduleForm> {
  late final List<TeacherExamStatus> _options = [
    for (final s in widget.board.statuses)
      if (s.eligibility.canSchedule && s.upcoming == null) s,
  ];
  late TeacherExamStatus? _teacher = _options
      .where((s) => s.teacherId == widget.teacherId)
      .firstOrNull;
  late DateTime? _at = _defaultDate(_teacher);
  late final _examiner = TextEditingController(text: widget.user.fullName);
  ExamFormat? _format = ExamFormat.mixed;
  Map<String, String> _errors = const {};
  String? _general;
  bool _busy = false;

  DateTime _defaultDate(TeacherExamStatus? s) {
    final now = GetIt.I<Clock>().now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 10);
    final next = s?.eligibility.nextAllowedAt;
    if (next == null || next.isBefore(tomorrow)) return tomorrow;
    return DateTime(next.year, next.month, next.day, 10);
  }

  @override
  void dispose() {
    _examiner.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<ScheduleStageExam>()(
      NewStageExam(
        teacherId: _teacher?.teacherId,
        scheduledAt: _at,
        examinerName: _examiner.text,
        format: _format,
      ),
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final (fields, general) = _errorsOf(f);
      setState(() {
        _errors = fields;
        _general = general;
      });
    }, (e) => Navigator.of(context).pop(e));
  }

  @override
  Widget build(BuildContext context) {
    final t = _teacher;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmsSelectField<TeacherExamStatus>(
          key: const ValueKey('exam-teacher'),
          label: 'Ustoz',
          value: t,
          options: _options,
          optionLabel: (s) => '${s.candidate.teacherName} — ${s.level.title}',
          error: _errors[ScheduleStageExam.teacherField],
          onChanged: (s) => setState(() {
            _teacher = s;
            _at = _defaultDate(s);
            _general = null;
          }),
        ),
        if (t != null) ...[
          const SizedBox(height: AmsSpace.s8),
          AmsAlert(
            tone: AmsTone.info,
            title: t.eligibility.summary,
            body: t.eligibility.attemptsLabel,
          ),
        ],
        _gap,
        DateTimeFields(
          label: 'Imtihon sanasi',
          value: _at,
          firstDate: GetIt.I<Clock>().now().dateOnly,
          error: _errors[ScheduleStageExam.dateField],
          onChanged: (d) => setState(() => _at = d),
        ),
        _gap,
        AmsTextField(
          key: const ValueKey('exam-examiner'),
          label: 'Imtihon oluvchi',
          controller: _examiner,
          error: _errors[ScheduleStageExam.examinerField],
        ),
        _gap,
        AmsSelectField<ExamFormat>(
          key: const ValueKey('exam-format'),
          label: 'Shakli',
          value: _format,
          options: ExamFormat.values,
          optionLabel: (f) => f.label,
          error: _errors[ScheduleStageExam.formatField],
          onChanged: (f) => setState(() => _format = f),
        ),
        if (_general != null) ...[
          _gap,
          AmsAlert(tone: AmsTone.danger, title: _general!),
        ],
        ModalActions(
          confirmLabel: 'Belgilash',
          confirmKey: const ValueKey('exam-schedule-save'),
          busy: _busy,
          onConfirm: _submit,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------- natija kiritish

Future<StageExam?> showRecordResultModal(BuildContext context, StageExam exam) {
  final user = currentUser(context);
  return showAmsModal<StageExam>(
    context,
    title: 'Imtihon natijasi',
    subtitle: '${exam.teacherName}, ${exam.level.title}',
    width: 520,
    barrierDismissible: false,
    builder: (_) => _ResultForm(user: user, exam: exam),
  );
}

class _ResultForm extends StatefulWidget {
  const _ResultForm({required this.user, required this.exam});
  final AppUser user;
  final StageExam exam;

  @override
  State<_ResultForm> createState() => _ResultFormState();
}

class _ResultFormState extends State<_ResultForm> {
  final _score = TextEditingController();
  final _comment = TextEditingController();
  Map<String, String> _errors = const {};
  String? _general;
  bool _busy = false;

  @override
  void dispose() {
    _score.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<RecordExamResult>()(
      widget.exam,
      score: int.tryParse(_score.text.trim()),
      comment: _comment.text,
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final (fields, general) = _errorsOf(f);
      setState(() {
        _errors = fields;
        _general = general;
      });
    }, (e) => Navigator.of(context).pop(e));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FactRow('Sana', UzFormat.dateTime(widget.exam.scheduledAt)),
      FactRow('Shakli', widget.exam.format.label),
      FactRow('Imtihon oluvchi', widget.exam.examinerName),
      _gap,
      AmsTextField(
        key: const ValueKey('exam-score'),
        label: 'Ball (100 dan)',
        controller: _score,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        helper: "O'tish bali — ${RecordExamResult.passMark}",
        error: _errors[RecordExamResult.scoreField],
      ),
      _gap,
      AmsTextField(
        key: const ValueKey('exam-comment'),
        label: 'Izoh',
        hint: 'Kuchli va zaif tomonlar, nimaga tayyorlanish kerak',
        controller: _comment,
        minLines: 2,
        maxLines: 5,
        helper: 'Yiqilganda majburiy',
        error: _errors[RecordExamResult.commentField],
      ),
      if (_general != null) ...[
        _gap,
        AmsAlert(tone: AmsTone.danger, title: _general!),
      ],
      ModalActions(
        confirmLabel: 'Saqlash',
        confirmKey: const ValueKey('exam-result-save'),
        busy: _busy,
        onConfirm: _submit,
      ),
    ],
  );
}

// ------------------------------------------------------------ loyiha berish

Future<StageProject?> showAssignProjectModal(
  BuildContext context,
  ExamBoard board,
) {
  final user = currentUser(context);
  return showAmsModal<StageProject>(
    context,
    title: 'Loyiha berish',
    subtitle: "O'qituvchi → Master va Master → Diktator o'tishi uchun",
    width: 600,
    barrierDismissible: false,
    builder: (_) => _AssignForm(user: user, board: board),
  );
}

class _AssignForm extends StatefulWidget {
  const _AssignForm({required this.user, required this.board});
  final AppUser user;
  final ExamBoard board;

  @override
  State<_AssignForm> createState() => _AssignFormState();
}

class _AssignFormState extends State<_AssignForm> {
  late final List<TeacherExamStatus> _options = [
    for (final s in widget.board.statuses)
      if (s.projectRequired && s.project == null) s,
  ];
  final _now = GetIt.I<Clock>().now().dateOnly;
  TeacherExamStatus? _teacher;
  final _title = TextEditingController();
  final _brief = TextEditingController();
  final _milestones = TextEditingController();
  late DateTime? _deadline = _now.add(
    const Duration(days: StageProject.typicalDays),
  );
  Map<String, String> _errors = const {};
  String? _general;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _brief.dispose();
    _milestones.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<CreateStageProject>()(
      NewStageProject(
        teacherId: _teacher?.teacherId,
        title: _title.text,
        brief: _brief.text,
        deadline: _deadline,
        milestones: _milestones.text.split('\n'),
      ),
      proposal: false,
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final (fields, general) = _errorsOf(f);
      setState(() {
        _errors = fields;
        _general = general;
      });
    }, (p) => Navigator.of(context).pop(p));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsSelectField<TeacherExamStatus>(
        key: const ValueKey('project-teacher'),
        label: 'Ustoz',
        value: _teacher,
        options: _options,
        optionLabel: (s) => '${s.candidate.teacherName} — ${s.level.title}',
        helper: _options.isEmpty
            ? "Loyihasiz O'qituvchi yoki Master yo'q"
            : null,
        error: _errors[CreateStageProject.teacherField],
        onChanged: (s) => setState(() => _teacher = s),
      ),
      _gap,
      AmsTextField(
        key: const ValueKey('project-title'),
        label: 'Mavzu',
        controller: _title,
        error: _errors[CreateStageProject.titleField],
      ),
      _gap,
      AmsTextField(
        key: const ValueKey('project-brief'),
        label: 'Tavsif',
        hint: 'Nima qilinadi, natija qanday baholanadi',
        controller: _brief,
        minLines: 3,
        maxLines: 6,
        error: _errors[CreateStageProject.briefField],
      ),
      _gap,
      AmsDateField(
        label: 'Muddat',
        value: _deadline,
        firstDate: _now,
        lastDate: _now.add(const Duration(days: CreateStageProject.maxDays)),
        helper: 'Odatda 1 oy',
        error: _errors[CreateStageProject.deadlineField],
        onChanged: (d) => setState(() => _deadline = d),
      ),
      _gap,
      AmsTextField(
        key: const ValueKey('project-milestones'),
        label: 'Bosqichlar',
        hint: 'Har bir bosqich yangi qatorda',
        controller: _milestones,
        minLines: 2,
        maxLines: 5,
        helper: "Ixtiyoriy. Muddatlar teng taqsimlanadi",
      ),
      if (_general != null) ...[
        _gap,
        AmsAlert(tone: AmsTone.danger, title: _general!),
      ],
      ModalActions(
        confirmLabel: 'Loyiha berish',
        confirmKey: const ValueKey('project-assign-save'),
        busy: _busy,
        onConfirm: _submit,
      ),
    ],
  );
}

// ------------------------------------------------------------ loyiha oynasi

/// Loyiha tafsiloti va amallar. O'zgarsa — true.
Future<bool?> showProjectDrawer(BuildContext context, StageProject p) =>
    showAmsDrawer<bool>(
      context,
      title: p.title,
      subtitle: '${p.teacherName}, ${p.level.title}',
      width: 520,
      builder: (_) => _ProjectView(project: p, user: currentUser(context)),
    );

class _ProjectView extends StatefulWidget {
  const _ProjectView({required this.project, required this.user});
  final StageProject project;
  final AppUser user;

  @override
  State<_ProjectView> createState() => _ProjectViewState();
}

class _ProjectViewState extends State<_ProjectView> {
  final _now = GetIt.I<Clock>().now().dateOnly;
  late DateTime? _deadline = _now.add(
    const Duration(days: StageProject.typicalDays),
  );
  bool _busy = false;

  StageProject get _p => widget.project;

  Future<void> _run(
    Future<Result<StageProject>> Function() action,
    String success,
  ) async {
    setState(() => _busy = true);
    final r = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) => showAmsToast(context, f.message, success: false), (_) {
      showAmsToast(context, success);
      Navigator.of(context).pop(true);
    });
  }

  Future<void> _return() async {
    final text = await showTextActionModal(
      context,
      title: 'Loyihani qaytarish',
      subtitle: _p.title,
      label: 'Nimani tuzatish kerak',
      confirmLabel: 'Qaytarish',
      field: ReviewStageProject.commentField,
      validate: (t) => GetIt.I<ReviewStageProject>().validate(t, accept: false),
      fieldKey: const ValueKey('project-return-comment'),
      confirmKey: const ValueKey('project-return-send'),
    );
    if (text == null || !mounted) return;
    await _run(
      () => GetIt.I<ReviewStageProject>()(
        _p.id,
        accept: false,
        comment: text,
        by: widget.user,
      ),
      'Loyiha qayta ishlashga qaytarildi',
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final role = widget.user.role;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AmsBadge(_p.status.label, tone: _p.status.tone),
        ),
        const SizedBox(height: AmsSpace.s12),
        Text(_p.brief, style: context.style(AmsText.body)),
        const SizedBox(height: AmsSpace.s12),
        if (_p.deadline case final d?) FactRow('Muddat', UzFormat.date(d)),
        FactRow(
          'Mavzu',
          _p.proposedByTeacher ? "Ustoz taklif qilgan" : 'Rahbariyat bergan',
        ),
        if (_p.milestones.isNotEmpty) ...[
          const SizedBox(height: AmsSpace.s12),
          Text(
            'Bosqichlar: ${_p.milestones.length} tadan ${_p.milestonesDone} tasi',
            style: context.style(AmsText.label),
          ),
          for (final m in _p.milestones)
            Padding(
              padding: const EdgeInsets.only(top: AmsSpace.s6),
              child: Row(
                children: [
                  Icon(
                    m.done ? LucideIcons.circleCheck : LucideIcons.circle,
                    size: 16,
                    color: m.done
                        ? c.tone(AmsTone.success).fg
                        : c.textSecondary,
                  ),
                  const SizedBox(width: AmsSpace.s8),
                  Expanded(child: Text(m.title)),
                  Text(
                    UzFormat.date(m.due),
                    style: context.style(
                      AmsText.caption,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (_p.resultLink != null) ...[
          const SizedBox(height: AmsSpace.s16),
          AmsAlert(
            tone: AmsTone.accent,
            title: _p.resultLink!,
            body: _p.resultNote,
          ),
        ],
        if (_p.reviewComment case final text?) ...[
          const SizedBox(height: AmsSpace.s12),
          AmsAlert(
            tone: _p.status == ProjectStatus.returned
                ? AmsTone.danger
                : AmsTone.neutral,
            title: 'Hay\'at izohi',
            body: text,
          ),
        ],
        const SizedBox(height: AmsSpace.s16),
        Text('Tarix', style: context.style(AmsText.h3)),
        for (final e in _p.history.reversed)
          Padding(
            padding: const EdgeInsets.only(top: AmsSpace.s6),
            child: Text(
              '${UzFormat.dateTime(e.at)} · ${e.kind.label} · ${e.byName}'
              '${e.comment == null ? '' : '\n${e.comment}'}',
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
          ),
        if (_p.status == ProjectStatus.proposed && role.canAssignProjects) ...[
          const SizedBox(height: AmsSpace.s20),
          AmsDateField(
            label: 'Muddat',
            value: _deadline,
            firstDate: _now,
            lastDate: _now.add(
              const Duration(days: CreateStageProject.maxDays),
            ),
            onChanged: (d) => setState(() => _deadline = d),
          ),
          const SizedBox(height: AmsSpace.s12),
          AmsButton(
            key: const ValueKey('project-approve'),
            label: 'Mavzuni tasdiqlash',
            icon: LucideIcons.check,
            loading: _busy,
            onPressed: _busy
                ? null
                : () => _run(
                    () => GetIt.I<ApproveStageProject>()(
                      _p.id,
                      _deadline,
                      by: widget.user,
                    ),
                    'Mavzu tasdiqlandi',
                  ),
          ),
        ],
        if (_p.status == ProjectStatus.submitted && role.canReviewProjects) ...[
          const SizedBox(height: AmsSpace.s20),
          Row(
            children: [
              Expanded(
                child: AmsButton(
                  key: const ValueKey('project-return'),
                  label: 'Qaytarish',
                  variant: AmsButtonVariant.secondary,
                  onPressed: _busy ? null : _return,
                ),
              ),
              const SizedBox(width: AmsSpace.s12),
              Expanded(
                child: AmsButton(
                  key: const ValueKey('project-accept'),
                  label: 'Qabul qilish',
                  icon: LucideIcons.check,
                  loading: _busy,
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => GetIt.I<ReviewStageProject>()(
                            _p.id,
                            accept: true,
                            comment: '',
                            by: widget.user,
                          ),
                          'Loyiha qabul qilindi',
                        ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
