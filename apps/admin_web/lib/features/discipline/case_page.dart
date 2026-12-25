import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../growth/growth_widgets.dart';
import '../teachers/teachers_list_page.dart' show teacherPath;

typedef CaseCubit = SectionCubit<DisciplineCase>;

/// Intizom ishi: holat, tarix va keyingi qadam.
class CasePage extends StatelessWidget {
  const CasePage({super.key, required this.caseId});

  final String caseId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(caseId),
    create: (_) =>
        CaseCubit(() => GetIt.I<GetDisciplineCase>()(caseId))..load(),
    child: BlocBuilder<CaseCubit, SectionState<DisciplineCase>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          GrowthBreadcrumb(
            section: 'Intizom',
            path: GrowthPaths.discipline,
            trail: switch (s) {
              SectionLoaded(:final value) => value.teacherName,
              _ => null,
            },
          ),
          const SizedBox(height: AmsSpace.s8),
          sectionBody(
            context,
            s,
            notFoundTitle: 'Ish topilmadi',
            notFoundMessage: "Ish o'chirilgan yoki havola noto'g'ri.",
            onBack: () => context.go(GrowthPaths.discipline),
            builder: (c) => _Content(item: c),
          ),
        ],
      ),
    ),
  );
}

Future<void> _refresh(BuildContext context) =>
    context.read<CaseCubit>().load(silent: true);

class _Content extends StatelessWidget {
  const _Content({required this.item});
  final DisciplineCase item;

  @override
  Widget build(BuildContext context) {
    final user = context.read<SessionCubit>().user;
    if (user == null) return const SizedBox.shrink();
    final now = GetIt.I<Clock>().now();
    final x = item;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: x.teacherName,
          subtitle:
              '${x.type.label}, ${UzFormat.date(x.incidentDate)}. Ochilgan '
              '${UzFormat.dateTime(x.openedAt)}',
          actions: [
            AmsButton(
              label: 'Profilni ochish',
              icon: LucideIcons.user,
              variant: AmsButtonVariant.secondary,
              onPressed: () =>
                  context.go(teacherPath(x.teacherId, tab: 'faoliyat')),
            ),
          ],
        ),
        const SizedBox(height: AmsSpace.s20),
        pairLayout(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DetailsPanel(item: x, now: now),
              gap,
              _HistoryPanel(item: x),
            ],
          ),
          _NextStepPanel(item: x, user: user, now: now),
          flexA: 3,
          flexB: 2,
        ),
      ],
    );
  }
}

class _DetailsPanel extends StatelessWidget {
  const _DetailsPanel({required this.item, required this.now});
  final DisciplineCase item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final x = item;
    final measure = x.measure;
    return GrowthPanel(
      title: 'Ish tafsiloti',
      trailing: AmsBadge(
        x.status.label,
        key: const ValueKey('case-status'),
        tone: x.status.tone,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(x.description, style: context.style(AmsText.body)),
          const SizedBox(height: AmsSpace.s12),
          FactRow('Turi', x.type.label),
          FactRow('Voqea sanasi', UzFormat.date(x.incidentDate)),
          if (x.explanationDue != null)
            FactRow(
              'Tushuntirish muddati',
              '${UzFormat.dateTime(x.explanationDue!)}'
                  '${x.explanationOverdue(now) ? " — muddat o'tgan" : ''}',
            ),
          if (x.explanation != null) FactRow('Tushuntirish', x.explanation!),
          if (measure != null)
            FactRow(
              'Chora',
              x.measureCancelled
                  ? "${measure.label} — e'tiroz bilan bekor qilingan"
                  : measure.label,
            ),
          if (x.decisionNote != null) FactRow('Qaror asosi', x.decisionNote!),
          if (x.appealDue != null && measure != DisciplineMeasure.none)
            FactRow("E'tiroz muddati", UzFormat.dateTime(x.appealDue!)),
          if (x.appealNote != null) FactRow("E'tiroz", x.appealNote!),
        ],
      ),
    );
  }
}

class _HistoryPanel extends StatelessWidget {
  const _HistoryPanel({required this.item});
  final DisciplineCase item;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final events = item.history.reversed.toList();
    return GrowthPanel(
      title: 'Tarix',
      child: Column(
        children: [
          for (final e in events)
            Padding(
              padding: const EdgeInsets.only(bottom: AmsSpace.s12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: c.tone(e.kind.tone).bg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      e.kind.icon,
                      size: 16,
                      color: c.tone(e.kind.tone).fg,
                    ),
                  ),
                  const SizedBox(width: AmsSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.kind.label,
                          style: context.style(AmsText.bodySmallMedium),
                        ),
                        Text(
                          '${e.byName}, ${UzFormat.dateTime(e.at)}',
                          style: context.style(
                            AmsText.caption,
                            color: c.textSecondary,
                          ),
                        ),
                        if (e.comment != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AmsSpace.s4),
                            child: Text(
                              e.comment!,
                              style: context.style(AmsText.bodySmall),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _NextStepPanel extends StatelessWidget {
  const _NextStepPanel({
    required this.item,
    required this.user,
    required this.now,
  });

  final DisciplineCase item;
  final AppUser user;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final x = item;
    final role = user.role;
    final children = <Widget>[];
    void button(
      String label,
      String key,
      VoidCallback onTap, {
      AmsButtonVariant variant = AmsButtonVariant.primary,
    }) {
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: AmsSpace.s8));
      }
      children.add(
        AmsButton(
          key: ValueKey(key),
          label: label,
          expand: true,
          variant: variant,
          onPressed: onTap,
        ),
      );
    }

    final Widget info;
    if (!role.canHandleDiscipline) {
      info = const AmsAlert(
        tone: AmsTone.info,
        title: 'Faqat ko\'rish',
        body: 'Intizom ishlarini menejer va akademik rahbar yuritadi.',
      );
    } else {
      switch (x.status) {
        case DisciplineStatus.opened:
          info = const AmsAlert(
            tone: AmsTone.info,
            title: "Avval ustozdan tushuntirish so'raladi",
            body:
                'Muddat — ${DisciplineCase.explanationWorkDays} ish kuni, '
                'kun oxirigacha.',
          );
          button(
            "Tushuntirish so'rash",
            'case-request',
            () => _request(context, x),
          );
        case DisciplineStatus.explanationRequested:
          final overdue = x.explanationOverdue(now);
          info = AmsAlert(
            tone: overdue ? AmsTone.danger : AmsTone.warning,
            title: overdue
                ? "Tushuntirish muddati o'tdi"
                : 'Tushuntirish kutilmoqda',
            body: overdue
                ? "Tushuntirishsiz qaror qabul qilish mumkin."
                : '${UzFormat.dateTime(x.explanationDue!)} gacha. Qaror '
                      'tushuntirishdan keyin yoki muddat o\'tgach.',
          );
          button(
            'Tushuntirishni qayd etish',
            'case-explanation',
            () => _explain(context, x),
            variant: overdue
                ? AmsButtonVariant.secondary
                : AmsButtonVariant.primary,
          );
          if (overdue) {
            button(
              'Qaror qabul qilish',
              'case-decide',
              () => _decide(context, x),
            );
          }
        case DisciplineStatus.explanationReceived:
          info = const AmsAlert(
            tone: AmsTone.info,
            title: 'Tushuntirish olindi',
            body: 'Tushuntirishni o\'qib, qaror qabul qiling.',
          );
          button(
            'Qaror qabul qilish',
            'case-decide',
            () => _decide(context, x),
          );
        case DisciplineStatus.decided:
          final open = x.appealOpen(now);
          info = AmsAlert(
            tone: AmsTone.info,
            title: x.measure!.label,
            body: open
                ? "Ustoz ${UzFormat.dateTime(x.appealDue!)} gacha e'tiroz "
                      'bildirishi mumkin.'
                : x.measure == DisciplineMeasure.none
                ? 'Chora qo\'llanmadi. Ishni yopish mumkin.'
                : "E'tiroz muddati o'tgan. Ishni yopish mumkin.",
          );
          if (open) {
            button(
              "E'tirozni qayd etish",
              'case-appeal',
              () => _appeal(context, x),
              variant: AmsButtonVariant.secondary,
            );
          }
          button('Ishni yopish', 'case-close', () => _close(context, x));
        case DisciplineStatus.appealed:
          info = AmsAlert(
            tone: AmsTone.warning,
            title: "E'tiroz ko'rib chiqilmoqda",
            body: role.canResolveDisciplineAppeals
                ? 'Chorani kuchda qoldiring yoki bekor qiling.'
                : "E'tirozni akademik rahbar ko'rib chiqadi.",
          );
          if (role.canResolveDisciplineAppeals) {
            button(
              "E'tirozni ko'rib chiqish",
              'case-resolve',
              () => _resolve(context, x),
            );
          }
        case DisciplineStatus.closed:
          info = AmsAlert(
            tone: AmsTone.success,
            title: 'Ish yopilgan',
            body: 'Amaldagi chora: ${x.effectiveMeasure!.label}.',
          );
      }
    }
    return GrowthPanel(
      title: 'Keyingi qadam',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          info,
          if (children.isNotEmpty) const SizedBox(height: AmsSpace.s12),
          ...children,
          const SizedBox(height: AmsSpace.s16),
          Text(
            "Intizom chorasi KPI ga avtomatik ta'sir qilmaydi; qaror yozma "
            'asos bilan saqlanadi.',
            style: context.style(
              AmsText.caption,
              color: context.ams.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------- amallar

Future<void> _act(
  BuildContext context,
  Future<Result<DisciplineCase>> Function(AppUser by) action,
  String success,
) async {
  final user = currentUser(context);
  final r = await runGrowthAction(
    context,
    () => action(user),
    success: success,
  );
  if (r != null && context.mounted) await _refresh(context);
}

Future<void> _request(BuildContext context, DisciplineCase x) async {
  final ok = await showAmsConfirm(
    context,
    title: "${x.teacherName}dan tushuntirish so'raysizmi?",
    message:
        'Muddat — ${DisciplineCase.explanationWorkDays} ish kuni, kun '
        'oxirigacha. Ustozga xabar boradi.',
    confirmLabel: "So'rash",
  );
  if (!ok || !context.mounted) return;
  await _act(
    context,
    (by) => GetIt.I<RequestExplanation>()(x.id, by: by),
    "Tushuntirish so'raldi",
  );
}

Future<void> _explain(BuildContext context, DisciplineCase x) async {
  final use = GetIt.I<RecordExplanation>();
  final text = await showTextActionModal(
    context,
    title: 'Tushuntirishni qayd etish',
    subtitle: x.teacherName,
    label: 'Ustoz tushuntirishi',
    helper: 'Ustoz yozgan yoki aytgan matn',
    confirmLabel: 'Saqlash',
    field: RecordExplanation.field,
    validate: use.validate,
    fieldKey: const ValueKey('case-explanation-text'),
    confirmKey: const ValueKey('case-explanation-save'),
  );
  if (text == null || !context.mounted) return;
  await _act(context, (by) => use(x.id, text, by: by), 'Tushuntirish saqlandi');
}

Future<void> _appeal(BuildContext context, DisciplineCase x) async {
  final use = GetIt.I<RegisterDisciplineAppeal>();
  final text = await showTextActionModal(
    context,
    title: "E'tirozni qayd etish",
    subtitle: '${x.teacherName}, ${x.measure!.label}',
    label: "E'tiroz mazmuni",
    helper: "Ustoz e'tirozi va dalillari",
    confirmLabel: 'Saqlash',
    field: RegisterDisciplineAppeal.field,
    validate: use.validate,
    fieldKey: const ValueKey('case-appeal-text'),
    confirmKey: const ValueKey('case-appeal-save'),
  );
  if (text == null || !context.mounted) return;
  await _act(context, (by) => use(x.id, text, by: by), "E'tiroz qayd etildi");
}

Future<void> _close(BuildContext context, DisciplineCase x) async {
  final ok = await showAmsConfirm(
    context,
    title: 'Ishni yopasizmi?',
    message:
        "${x.measure!.label} kuchda qoladi. Yopilgan ishga e'tiroz qabul "
        'qilinmaydi.',
    confirmLabel: 'Yopish',
  );
  if (!ok || !context.mounted) return;
  await _act(
    context,
    (by) => GetIt.I<CloseDisciplineCase>()(x.id, by: by),
    'Ish yopildi',
  );
}

Future<void> _decide(BuildContext context, DisciplineCase x) async {
  final user = currentUser(context);
  final ok = await showAmsModal<bool>(
    context,
    title: 'Qaror qabul qilish',
    subtitle: '${x.teacherName}, ${x.type.label}',
    width: 520,
    barrierDismissible: false,
    builder: (_) => _DecisionForm(item: x, user: user),
  );
  if (ok == true && context.mounted) {
    showAmsToast(context, 'Qaror saqlandi');
    await _refresh(context);
  }
}

class _DecisionForm extends StatefulWidget {
  const _DecisionForm({required this.item, required this.user});
  final DisciplineCase item;
  final AppUser user;

  @override
  State<_DecisionForm> createState() => _DecisionFormState();
}

class _DecisionFormState extends State<_DecisionForm> {
  final _note = TextEditingController();
  DisciplineMeasure? _measure;
  Map<String, String> _errors = const {};
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final use = GetIt.I<DecideDisciplineCase>();
    final errors = use.validate(_measure, _note.text);
    setState(() => _errors = formErrors(errors));
    if (errors.isNotEmpty) return;
    setState(() => _busy = true);
    final r = await use(widget.item.id, _measure, _note.text, by: widget.user);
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
    final lead = widget.user.role == UserRole.academicLead;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.item.explanation != null) ...[
          AmsAlert(
            tone: AmsTone.info,
            title: 'Ustoz tushuntirishi',
            body: widget.item.explanation,
          ),
          gap,
        ],
        AmsSelectField<DisciplineMeasure>(
          label: 'Chora',
          value: _measure,
          options: [
            DisciplineMeasure.none,
            DisciplineMeasure.verbalWarning,
            if (lead) DisciplineMeasure.writtenWarning,
          ],
          optionLabel: (m) => m.label,
          helper: lead
              ? null
              : 'Yozma ogohlantirishni faqat akademik rahbar beradi',
          error: _errors[DecideDisciplineCase.measureField],
          onChanged: (m) => setState(() => _measure = m),
        ),
        gap,
        AmsTextField(
          key: const ValueKey('case-decision-note'),
          label: 'Qaror asosi',
          controller: _note,
          minLines: 3,
          maxLines: 5,
          maxLength: 500,
          helper:
              'Kamida ${DecideDisciplineCase.noteMin} belgi. Ustozga '
              "ko'rinadi",
          error: _errors[DecideDisciplineCase.noteField],
        ),
        ModalActions(
          confirmKey: const ValueKey('case-decision-save'),
          confirmLabel: 'Saqlash',
          busy: _busy,
          onConfirm: _submit,
        ),
      ],
    );
  }
}

Future<void> _resolve(BuildContext context, DisciplineCase x) async {
  final user = currentUser(context);
  final ok = await showAmsModal<bool>(
    context,
    title: "E'tirozni ko'rib chiqish",
    subtitle: '${x.teacherName}, ${x.measure!.label}',
    width: 520,
    barrierDismissible: false,
    builder: (_) => _ResolveForm(item: x, user: user),
  );
  if (ok == true && context.mounted) {
    showAmsToast(context, "E'tiroz ko'rib chiqildi");
    await _refresh(context);
  }
}

class _ResolveForm extends StatefulWidget {
  const _ResolveForm({required this.item, required this.user});
  final DisciplineCase item;
  final AppUser user;

  @override
  State<_ResolveForm> createState() => _ResolveFormState();
}

class _ResolveFormState extends State<_ResolveForm> {
  final _note = TextEditingController();
  bool _keep = true;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final use = GetIt.I<ResolveDisciplineAppeal>();
    final reason = use.validate(_note.text)[ResolveDisciplineAppeal.field];
    setState(
      () => _error = reason == null
          ? null
          : fieldErrorText(ResolveDisciplineAppeal.field, reason),
    );
    if (reason != null) return;
    setState(() => _busy = true);
    final r = await use(
      widget.item.id,
      keep: _keep,
      note: _note.text,
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold(
      (f) => showAmsToast(context, f.message, success: false),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsAlert(
        tone: AmsTone.warning,
        title: "Ustoz e'tirozi",
        body: widget.item.appealNote,
      ),
      gap,
      AmsRadioGroup<bool>(
        value: _keep,
        options: const [true, false],
        optionLabel: (k) => k ? 'Chora kuchda qoladi' : 'Chora bekor qilinadi',
        onChanged: (k) => setState(() => _keep = k),
      ),
      gap,
      AmsTextField(
        key: const ValueKey('case-resolve-note'),
        label: 'Qaror asosi',
        controller: _note,
        minLines: 3,
        maxLines: 5,
        maxLength: 500,
        error: _error,
      ),
      ModalActions(
        confirmKey: const ValueKey('case-resolve-save'),
        confirmLabel: 'Saqlash',
        busy: _busy,
        onConfirm: _submit,
      ),
    ],
  );
}
