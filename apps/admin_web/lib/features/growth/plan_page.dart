import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../teachers/teachers_list_page.dart' show teacherPath;
import 'growth_widgets.dart';

typedef PlanCubit = SectionCubit<PlanOverview>;

/// Ustozning choraklik rivojlanish rejasi: maqsadlar va mentor izohi.
class PlanPage extends StatelessWidget {
  const PlanPage({super.key, required this.teacherId});

  final String teacherId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(teacherId),
    create: (_) =>
        PlanCubit(() => GetIt.I<GetTeacherPlan>()(teacherId))..load(),
    child: BlocBuilder<PlanCubit, SectionState<PlanOverview>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          GrowthBreadcrumb(
            section: 'Rivojlanish',
            path: GrowthPaths.growth,
            trail: switch (s) {
              SectionLoaded(:final value) => value.teacherName,
              _ => null,
            },
          ),
          const SizedBox(height: AmsSpace.s8),
          sectionBody(
            context,
            s,
            notFoundTitle: 'Reja topilmadi',
            notFoundMessage: "Ustoz ro'yxatda yo'q yoki havola noto'g'ri.",
            onBack: () => context.go(GrowthPaths.growth),
            builder: (p) => _Content(plan: p),
          ),
        ],
      ),
    ),
  );
}

Future<void> _refresh(BuildContext context) =>
    context.read<PlanCubit>().load(silent: true);

class _Content extends StatelessWidget {
  const _Content({required this.plan});
  final PlanOverview plan;

  @override
  Widget build(BuildContext context) {
    final role = context.read<SessionCubit>().user?.role;
    if (role == null) return const SizedBox.shrink();
    final now = GetIt.I<Clock>().now();
    final p = plan;
    final overdue = p.overdueGoals(now).length;
    final health = p.health(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: p.teacherName,
          subtitle:
              'Rivojlanish rejasi, ${p.plan.year}-yil ${p.plan.quarter}-chorak',
          actions: [
            AmsButton(
              label: 'Profilni ochish',
              icon: LucideIcons.user,
              variant: AmsButtonVariant.secondary,
              onPressed: () =>
                  context.go(teacherPath(p.teacherId, tab: 'rivojlanish')),
            ),
            if (role.canPlanGrowth)
              AmsButton(
                key: const ValueKey('goal-add'),
                label: "Maqsad qo'shish",
                icon: LucideIcons.plus,
                onPressed: () => _addGoal(context, p),
              ),
          ],
        ),
        const SizedBox(height: AmsSpace.s20),
        cardRow([
          AmsKpiCard(
            label: 'Maqsadlar',
            value: '${p.done}/${p.total}',
            caption: p.total == 0
                ? "Hali maqsad qo'yilmagan"
                : '${(p.progress * 100).round()}% tasdiqlangan',
            icon: LucideIcons.target,
          ),
          AmsKpiCard(
            label: "Muddati o'tgan",
            value: '$overdue',
            caption: overdue == 0 ? "Kechikish yo'q" : 'Tasdiqlanmagan maqsad',
            icon: LucideIcons.clockAlert,
            tone: overdue == 0 ? AmsTone.neutral : AmsTone.danger,
          ),
          AmsKpiCard(
            label: 'Keyingi suhbat',
            value: p.plan.nextMeeting == null
                ? '—'
                : UzFormat.dayMonth(p.plan.nextMeeting!),
            caption: p.plan.mentorName == null
                ? 'Mentor biriktirilmagan'
                : 'Mentor: ${p.plan.mentorName}',
            icon: LucideIcons.messagesSquare,
            tone: AmsTone.accent,
          ),
          AmsKpiCard(
            label: 'Holat',
            value: health.label,
            caption: switch (health) {
              PlanHealth.behind => 'Muddatni yoki rejani qayta ko\'ring',
              PlanHealth.noGoals => "Chorak uchun maqsad qo'ying",
              PlanHealth.onTrack => 'Maqsadlar muddatida',
              PlanHealth.completed => 'Barcha maqsadlar tasdiqlangan',
            },
            icon: LucideIcons.activity,
            tone: health.tone,
          ),
        ]),
        gap,
        pairLayout(
          _GoalsPanel(plan: p, role: role, now: now),
          _MentorPanel(plan: p, role: role),
          flexA: 5,
          flexB: 2,
        ),
      ],
    );
  }
}

class _GoalsPanel extends StatelessWidget {
  const _GoalsPanel({
    required this.plan,
    required this.role,
    required this.now,
  });

  final PlanOverview plan;
  final UserRole role;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final goals = [...plan.plan.goals]
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return GrowthPanel(
      title: 'Maqsadlar',
      trailing: AmsBadge(
        '${plan.total} maqsaddan ${plan.done} tasi',
        tone: AmsTone.brand,
      ),
      padding: EdgeInsets.zero,
      child: goals.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(AmsSpace.s16),
              child: AmsStateView(
                kind: AmsStateKind.empty,
                title: "Maqsad yo'q",
                message:
                    "Chorak uchun ${AddDevelopmentGoal.maxGoals} tagacha maqsad "
                    "qo'yish mumkin. Har biri dalil bilan tasdiqlanadi.",
                actionLabel: role.canPlanGrowth ? "Maqsad qo'shish" : null,
                onAction: role.canPlanGrowth
                    ? () => _addGoal(context, plan)
                    : null,
              ),
            )
          : AmsTable(
              minWidth: 640,
              columns: const [
                AmsColumn('Maqsad', flex: 3),
                AmsColumn('Dalil', flex: 3),
                AmsColumn('Muddat', flex: 2),
                AmsColumn('Holat', flex: 2),
                AmsColumn('', flex: 2, end: true),
              ],
              rowKeys: [for (final g in goals) ValueKey('goal-${g.id}')],
              rows: [
                for (final g in goals)
                  () {
                    final late =
                        g.status != GoalStatus.approved &&
                        g.dueDate.isBefore(now.dateOnly);
                    final action = switch (g.status) {
                      GoalStatus.notStarted when role.canPlanGrowth => (
                        'Boshlash',
                        () => _start(context, plan, g),
                      ),
                      GoalStatus.inProgress when role.canApproveGoals => (
                        'Tasdiqlash',
                        () => _approve(context, plan, g),
                      ),
                      _ => null,
                    };
                    return <Widget>[
                      Text(
                        g.title,
                        style: context.style(AmsText.bodySmallMedium),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(g.evidence),
                          if (g.evidenceNote != null)
                            Text(
                              g.evidenceNote!,
                              style: context.style(
                                AmsText.caption,
                                color: c.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      Text(
                        UzFormat.date(g.dueDate),
                        style: late
                            ? context.style(
                                AmsText.bodySmallMedium,
                                color: c.tone(AmsTone.danger).fg,
                              )
                            : null,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: g.evidenceSubmitted
                            // Ustoz ilovasidan dalil keldi — tasdiq kutadi.
                            ? AmsBadge(
                                'Dalil yuborildi',
                                tone: AmsTone.accent,
                                key: ValueKey('goal-submitted-${g.id}'),
                              )
                            : late
                            ? const AmsBadge(
                                "Muddati o'tgan",
                                tone: AmsTone.danger,
                              )
                            : AmsBadge(g.status.label, tone: g.status.tone),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: action == null
                            ? const SizedBox.shrink()
                            : AmsLinkButton(
                                key: ValueKey('goal-action-${g.id}'),
                                label: action.$1,
                                arrow: false,
                                onPressed: action.$2,
                              ),
                      ),
                    ];
                  }(),
              ],
            ),
    );
  }
}

class _MentorPanel extends StatelessWidget {
  const _MentorPanel({required this.plan, required this.role});

  final PlanOverview plan;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final p = plan.plan;
    return GrowthPanel(
      title: 'Mentor izohi',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            p.mentorNote ?? "Izoh hali yozilmagan.",
            style: context.style(
              AmsText.body,
              color: p.mentorNote == null ? c.textSecondary : null,
            ),
          ),
          const SizedBox(height: AmsSpace.s12),
          FactRow('Mentor', p.mentorName ?? 'Biriktirilmagan'),
          FactRow(
            'Keyingi suhbat',
            p.nextMeeting == null
                ? 'Belgilanmagan'
                : UzFormat.date(p.nextMeeting!),
          ),
          if (role.canPlanGrowth) ...[
            const SizedBox(height: AmsSpace.s12),
            AmsButton(
              key: const ValueKey('mentor-note-edit'),
              label: p.mentorNote == null ? 'Izoh yozish' : 'Izohni tahrirlash',
              icon: LucideIcons.pencil,
              variant: AmsButtonVariant.secondary,
              onPressed: () => _editNote(context, plan),
            ),
          ],
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------- amallar

Future<void> _start(
  BuildContext context,
  PlanOverview plan,
  DevelopmentGoal g,
) async {
  final user = currentUser(context);
  final r = await runGrowthAction(
    context,
    () => GetIt.I<ChangeGoalStatus>()(
      plan.teacherId,
      g.id,
      GoalStatus.inProgress,
      by: user,
    ),
    success: 'Maqsad bajarilmoqda',
  );
  if (r != null && context.mounted) await _refresh(context);
}

Future<void> _approve(
  BuildContext context,
  PlanOverview plan,
  DevelopmentGoal g,
) async {
  final use = GetIt.I<ChangeGoalStatus>();
  final note = await showTextActionModal(
    context,
    title: 'Maqsadni tasdiqlash',
    subtitle: '${plan.teacherName}: ${g.title}',
    label: 'Dalil',
    helper: 'Kutilgan dalil: ${g.evidence}. Hujjat, ball yoki havolani yozing',
    confirmLabel: 'Tasdiqlash',
    field: ChangeGoalStatus.noteField,
    validate: (t) => use.validate(GoalStatus.approved, t),
    // Ustoz yuborgan dalil oldindan yoziladi.
    initial: g.evidenceNote ?? '',
    fieldKey: const ValueKey('goal-evidence-note'),
    confirmKey: const ValueKey('goal-approve-confirm'),
  );
  if (note == null || !context.mounted) return;
  final user = currentUser(context);
  final r = await runGrowthAction(
    context,
    () => use(
      plan.teacherId,
      g.id,
      GoalStatus.approved,
      evidenceNote: note,
      by: user,
    ),
    success: 'Maqsad tasdiqlandi',
  );
  if (r != null && context.mounted) await _refresh(context);
}

Future<void> _addGoal(BuildContext context, PlanOverview plan) async {
  final user = currentUser(context);
  final ok = await showAmsModal<bool>(
    context,
    title: "Maqsad qo'shish",
    subtitle:
        '${plan.teacherName}, ${plan.total}/${AddDevelopmentGoal.maxGoals}',
    width: 520,
    barrierDismissible: false,
    builder: (_) => _GoalForm(plan: plan, user: user),
  );
  if (ok == true && context.mounted) {
    showAmsToast(context, "Maqsad qo'shildi");
    await _refresh(context);
  }
}

class _GoalForm extends StatefulWidget {
  const _GoalForm({required this.plan, required this.user});
  final PlanOverview plan;
  final AppUser user;

  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  final _title = TextEditingController();
  final _evidence = TextEditingController();
  DateTime? _due;
  Map<String, String> _errors = const {};
  String? _failure;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _evidence.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final today = GetIt.I<Clock>().now().dateOnly;
    final goal = NewGoal(
      title: _title.text,
      evidence: _evidence.text,
      dueDate: _due ?? today.subtract(const Duration(days: 1)),
    );
    final use = GetIt.I<AddDevelopmentGoal>();
    final errors = use.validate(goal);
    if (_due == null) errors.remove(AddDevelopmentGoal.dueField);
    setState(() {
      _errors = {
        ...formErrors(errors),
        if (_due == null) AddDevelopmentGoal.dueField: 'Muddatni tanlang.',
      };
      _failure = null;
    });
    if (_errors.isNotEmpty) return;
    setState(() => _busy = true);
    final r = await use(widget.plan.teacherId, goal, by: widget.user);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold(
      (f) => setState(
        () => f is InvalidFormFailure
            ? _errors = formErrors(f.fields)
            : _failure = f.message,
      ),
      (_) => Navigator.of(context).pop(true),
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
        AmsTextField(
          key: const ValueKey('goal-title'),
          label: 'Maqsad',
          hint: 'Masalan: Vaqtni rejalash treningi',
          controller: _title,
          autofocus: true,
          error: _errors[AddDevelopmentGoal.titleField],
        ),
        gap,
        AmsTextField(
          key: const ValueKey('goal-evidence'),
          label: 'Dalil',
          hint: 'Masalan: Sertifikat',
          helper: 'Maqsad nima bilan tasdiqlanadi',
          controller: _evidence,
          error: _errors[AddDevelopmentGoal.evidenceField],
        ),
        gap,
        AmsDateField(
          label: 'Muddat',
          value: _due,
          firstDate: today,
          lastDate: today.add(const Duration(days: 365)),
          error: _errors[AddDevelopmentGoal.dueField],
          onChanged: (d) => setState(() => _due = d),
        ),
        ModalActions(
          confirmKey: const ValueKey('goal-save'),
          confirmLabel: 'Saqlash',
          busy: _busy,
          onConfirm: _submit,
        ),
      ],
    );
  }
}

Future<void> _editNote(BuildContext context, PlanOverview plan) async {
  final user = currentUser(context);
  final ok = await showAmsModal<bool>(
    context,
    title: 'Mentor izohi',
    subtitle: plan.teacherName,
    width: 520,
    barrierDismissible: false,
    builder: (_) => _NoteForm(plan: plan, user: user),
  );
  if (ok == true && context.mounted) {
    showAmsToast(context, 'Izoh saqlandi');
    await _refresh(context);
  }
}

class _NoteForm extends StatefulWidget {
  const _NoteForm({required this.plan, required this.user});
  final PlanOverview plan;
  final AppUser user;

  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  late final _note = TextEditingController(text: widget.plan.plan.mentorNote);
  late DateTime? _meeting = widget.plan.plan.nextMeeting;
  Map<String, String> _errors = const {};
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final use = GetIt.I<UpdateMentorNote>();
    final errors = use.validate(_note.text, _meeting);
    setState(() => _errors = formErrors(errors));
    if (errors.isNotEmpty) return;
    setState(() => _busy = true);
    final r = await use(
      widget.plan.teacherId,
      note: _note.text,
      nextMeeting: _meeting,
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      if (f is InvalidFormFailure) {
        setState(() => _errors = formErrors(f.fields));
      } else {
        showAmsToast(context, f.message, success: false);
      }
    }, (_) => Navigator.of(context).pop(true));
  }

  @override
  Widget build(BuildContext context) {
    final today = GetIt.I<Clock>().now().dateOnly;
    final m = _meeting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmsTextField(
          key: const ValueKey('mentor-note'),
          label: 'Izoh',
          controller: _note,
          minLines: 3,
          maxLines: 6,
          maxLength: UpdateMentorNote.noteMax,
          autofocus: true,
          error: _errors[UpdateMentorNote.noteField],
        ),
        gap,
        AmsDateField(
          label: 'Keyingi suhbat',
          value: m != null && m.isBefore(today) ? null : m,
          firstDate: today,
          lastDate: today.add(const Duration(days: 120)),
          helper: 'Ixtiyoriy',
          error: _errors[UpdateMentorNote.meetingField],
          onChanged: (d) => setState(() => _meeting = d),
        ),
        ModalActions(
          confirmKey: const ValueKey('mentor-note-save'),
          confirmLabel: 'Saqlash',
          busy: _busy,
          onConfirm: _submit,
        ),
      ],
    );
  }
}
