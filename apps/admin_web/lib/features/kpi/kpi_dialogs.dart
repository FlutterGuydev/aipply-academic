import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../quality/quality_common.dart';
import 'kpi_cubit.dart';

// ------------------------------------------------------------ ustoz drawer

/// Ustozning oy KPI'si: yo'nalishlar bo'yicha hissa va 6 oylik grafik.
Future<void> showKpiTeacherDrawer(
  BuildContext context,
  TeacherKpiRow row,
  KpiMonth month,
) => showAmsDrawer<void>(
  context,
  title: row.name,
  subtitle: '${row.level.label}, ${kpiMonthLabel(month.month)}',
  width: 560,
  builder: (_) => _TeacherKpi(
    row: row,
    month: month,
    openAppeals: () => context.read<KpiCubit>().setTab(KpiTab.appeals),
  ),
);

class _TeacherKpi extends StatelessWidget {
  const _TeacherKpi({
    required this.row,
    required this.month,
    required this.openAppeals,
  });

  final TeacherKpiRow row;
  final KpiMonth month;
  final VoidCallback openAppeals;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final w = month.weights;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Row(
          children: [
            Text(
              kpiScoreLabel(row.total),
              key: const ValueKey('kpi-drawer-total'),
              style: context.style(AmsText.metric),
            ),
            const SizedBox(width: AmsSpace.s12),
            AmsBadge(row.band.label, tone: row.band.tone),
            const SizedBox(width: AmsSpace.s12),
            Expanded(
              child: row.delta == null
                  ? const SizedBox.shrink()
                  : Text(
                      "O'tgan oyga nisbatan ${UzFormat.signed(row.delta!)}",
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      style: context.style(
                        AmsText.bodySmallMedium,
                        color: row.delta! >= 0 ? c.successText : c.dangerText,
                      ),
                    ),
            ),
          ],
        ),
        if (row.openAppeals > 0) ...[
          gap,
          AmsAlert(
            tone: AmsTone.warning,
            title: "Ochiq e'tiroz bor",
            body: "Qaror chiqquncha ball o'zgarishi mumkin.",
            actionLabel: 'Ko\'rish',
            onAction: () {
              Navigator.of(context).pop();
              openAppeals();
            },
          ),
        ],
        const DrawerSection('Ball nimadan yig\'ildi'),
        AmsTable(
          minWidth: 420,
          columns: const [
            AmsColumn("Yo'nalish", flex: 3),
            AmsColumn('Vazn', width: 60, end: true),
            AmsColumn('Ball', width: 60, end: true),
            AmsColumn('Hissa', width: 64, end: true),
          ],
          rows: [
            for (final comp in KpiComponent.values)
              [
                Text(comp.label),
                Text('${w.of(comp)}%'),
                Text(
                  row.scores[comp] == null
                      ? '–'
                      : UzFormat.decimal(row.scores[comp]!),
                ),
                Text(
                  row.scores[comp] == null
                      ? '–'
                      : UzFormat.fixed1(
                          w.contribution(comp, row.scores[comp]!),
                        ),
                  style: context.style(AmsText.label),
                ),
              ],
          ],
        ),
        const SizedBox(height: AmsSpace.s8),
        Text(
          row.total == null
              ? "Ba'zi yo'nalishlar bo'yicha dalil yetarli emas — KPI hisoblanmaydi."
              : 'Hissa = Ball × Vazn. KPI = hissalar yig\'indisi = ${UzFormat.fixed1(row.total!)}',
          style: context.style(AmsText.caption, color: c.textSecondary),
        ),
        const DrawerSection('6 oylik KPI'),
        FutureBuilder<Result<KpiReport>>(
          future: GetIt.I<GetTeacherKpi>()(row.teacherId),
          builder: (context, snap) {
            final r = snap.data?.valueOrNull;
            if (snap.data == null) return const AmsSkeleton(height: 200);
            final data = [
              for (final m in r?.finalized ?? const <MonthlyKpi>[])
                AmsBarDatum(
                  label: UzFormat.monthTitle(m.month).substring(0, 3),
                  value: m.score!,
                  valueLabel: UzFormat.decimal(m.score!),
                  tooltip:
                      '${kpiMonthLabel(m.month)}: ${UzFormat.decimal(m.score!)}',
                ),
            ];
            if (data.isEmpty) {
              return Text(
                "Yakunlangan oy hali yo'q.",
                style: context.style(AmsText.bodySmall),
              );
            }
            return AmsColumnChart(
              data: data,
              minValue: 60,
              semanticLabel: '6 oylik KPI',
            );
          },
        ),
        gap,
        const AmsAlert(
          tone: AmsTone.info,
          title: 'KPI o\'zi qaror qilmaydi',
          body:
              'Ball suhbat va rivojlanish rejasi uchun asos bo\'ladi. Daraja '
              'yoki chora bo\'yicha qarorni rahbar qabul qiladi.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------- vazn taklifi

Future<bool?> showProposeWeightsModal(
  BuildContext context, {
  required KpiWeights base,
  required DateTime effectiveFrom,
}) {
  final user = context.read<SessionCubit>().user!;
  return showAmsModal<bool>(
    context,
    title: 'KPI vaznlari taklifi',
    subtitle: '${kpiMonthLabel(effectiveFrom)} dan amal qiladi',
    width: 520,
    barrierDismissible: false,
    builder: (_) => _ProposeForm(base: base, user: user),
  );
}

class _ProposeForm extends StatefulWidget {
  const _ProposeForm({required this.base, required this.user});
  final KpiWeights base;
  final AppUser user;

  @override
  State<_ProposeForm> createState() => _ProposeFormState();
}

class _ProposeFormState extends State<_ProposeForm> {
  late final _fields = {
    for (final c in KpiComponent.values)
      c: TextEditingController(text: '${widget.base.of(c)}'),
  };
  final _note = TextEditingController();
  Map<String, String> _errors = const {};
  String? _general;
  bool _busy = false;

  @override
  void dispose() {
    for (final f in _fields.values) {
      f.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  KpiWeights get _weights => KpiWeights({
    for (final e in _fields.entries) e.key: ?int.tryParse(e.value.text.trim()),
  });

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<ProposeKpiWeights>()(
      _weights,
      note: _note.text,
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
    }, (_) => Navigator.of(context).pop(true));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final sum = _weights.sum;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final comp in KpiComponent.values) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: Text(comp.label, style: context.style(AmsText.label)),
                ),
              ),
              SizedBox(
                width: 150,
                child: AmsTextField(
                  key: ValueKey('kpi-weight-${comp.name}'),
                  label: 'Vazn',
                  controller: _fields[comp],
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  suffix: unitSuffix(context, '%'),
                  error: _errors[KpiWeights.field(comp)],
                  onChanged: (_) => setState(() {
                    _errors = const {};
                    _general = null;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
        ],
        const Divider(),
        Row(
          children: [
            Expanded(child: Text("Jami", style: context.style(AmsText.label))),
            Text(
              '$sum / 100',
              key: const ValueKey('kpi-weight-sum'),
              style: context.style(
                AmsText.h3,
                color: sum == 100 ? c.successText : c.dangerText,
              ),
            ),
          ],
        ),
        if (_errors[KpiWeights.sumField] case final e?) ...[
          const SizedBox(height: AmsSpace.s4),
          Text(e, style: context.style(AmsText.caption, color: c.dangerText)),
        ],
        gap,
        AmsTextField(
          label: 'Izoh',
          hint: 'Nega o\'zgartirish kerak',
          controller: _note,
          minLines: 2,
          maxLines: 4,
          helper: 'Ixtiyoriy',
        ),
        gap,
        const AmsAlert(
          tone: AmsTone.info,
          title: 'Faqat keyingi oydan',
          body:
              'Yakunlangan oylar eski vaznlar bilan qoladi. Akademik rahbar '
              'tasdiqlagach amal qiladi.',
        ),
        if (_general != null) ...[
          gap,
          AmsAlert(tone: AmsTone.danger, title: _general!),
        ],
        const SizedBox(height: AmsSpace.s20),
        FormActions(
          buttonKey: const ValueKey('kpi-propose-send'),
          label: 'Yuborish',
          busy: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------- vazn qarori

Future<bool?> approveWeights(BuildContext context, KpiWeightsProposal p) async {
  final user = context.read<SessionCubit>().user!;
  final ok = await showAmsConfirm(
    context,
    title: 'Yangi vaznlar tasdiqlansinmi?',
    message:
        '${kpiMonthLabel(p.effectiveFrom)} dan amal qiladi. Qaror audit '
        'jurnaliga yoziladi.',
    confirmLabel: 'Tasdiqlash',
  );
  if (!ok) return false;
  final r = await GetIt.I<DecideKpiWeights>()(p, approve: true, by: user);
  if (!context.mounted) return false;
  return r.fold((f) {
    showAmsToast(context, f.message, success: false);
    return false;
  }, (_) => true);
}

Future<bool?> showRejectWeightsModal(
  BuildContext context,
  KpiWeightsProposal p,
) {
  final user = context.read<SessionCubit>().user!;
  return showAmsModal<bool>(
    context,
    title: 'Taklifni rad etish',
    subtitle: '${p.proposedByName}, ${kpiMonthLabel(p.effectiveFrom)} uchun',
    width: 520,
    barrierDismissible: false,
    builder: (_) => _CommentForm(
      fieldKey: const ValueKey('kpi-reject-comment'),
      buttonKey: const ValueKey('kpi-reject-send'),
      label: 'Sabab',
      button: 'Rad etish',
      danger: true,
      errorField: DecideKpiWeights.commentField,
      submit: (text) => GetIt.I<DecideKpiWeights>()(
        p,
        approve: false,
        comment: text,
        by: user,
      ),
    ),
  );
}

class _CommentForm extends StatefulWidget {
  const _CommentForm({
    required this.fieldKey,
    required this.buttonKey,
    required this.label,
    required this.button,
    required this.errorField,
    required this.submit,
    this.danger = false,
  });

  final Key fieldKey;
  final Key buttonKey;
  final String label;
  final String button;
  final String errorField;
  final bool danger;
  final Future<Result<Object>> Function(String text) submit;

  @override
  State<_CommentForm> createState() => _CommentFormState();
}

class _CommentFormState extends State<_CommentForm> {
  final _c = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    setState(() => _busy = true);
    final r = await widget.submit(_c.text);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final e = formErrors(f);
      setState(() => _error = e.fields[widget.errorField] ?? e.general);
    }, (_) => Navigator.of(context).pop(true));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsTextField(
        key: widget.fieldKey,
        label: widget.label,
        controller: _c,
        minLines: 3,
        maxLines: 6,
        helper: 'Majburiy, kamida $qualityCommentMin belgi',
        error: _error,
      ),
      const SizedBox(height: AmsSpace.s20),
      FormActions(
        buttonKey: widget.buttonKey,
        label: widget.button,
        danger: widget.danger,
        busy: _busy,
        onPressed: _go,
      ),
    ],
  );
}

// ---------------------------------------------------------- KPI e'tirozi

Future<bool?> showKpiAppealDrawer(BuildContext context, KpiAppeal a) {
  final user = context.read<SessionCubit>().user!;
  return showAmsDrawer<bool>(
    context,
    title: "KPI e'tirozi",
    subtitle: '${a.teacherName}, ${kpiMonthLabel(a.month)}',
    width: 520,
    builder: (_) => _AppealBody(appeal: a, user: user),
  );
}

class _AppealBody extends StatefulWidget {
  const _AppealBody({required this.appeal, required this.user});
  final KpiAppeal appeal;
  final AppUser user;

  @override
  State<_AppealBody> createState() => _AppealBodyState();
}

class _AppealBodyState extends State<_AppealBody> {
  var _accept = true;
  final _score = TextEditingController();
  final _comment = TextEditingController();
  Map<String, String> _errors = const {};
  bool _busy = false;

  KpiAppeal get a => widget.appeal;

  @override
  void dispose() {
    _score.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final r = await GetIt.I<ResolveKpiAppeal>()(
      a,
      accept: _accept,
      newScore: double.tryParse(_score.text.trim().replaceAll(',', '.')),
      comment: _comment.text,
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final e = formErrors(f);
      setState(() => _errors = e.fields);
      if (e.general != null) showAmsToast(context, e.general!, success: false);
    }, (_) => Navigator.of(context).pop(true));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final canResolve = a.isOpen && widget.user.role.canResolveKpiAppeals;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AmsBadge(a.status.label, tone: a.status.tone),
        ),
        const SizedBox(height: AmsSpace.s8),
        KeyValueRow('Ustoz', a.teacherName),
        KeyValueRow('Oy', kpiMonthLabel(a.month)),
        KeyValueRow(
          "Yo'nalish",
          '${a.component.label}, ${a.component.weight}%',
        ),
        KeyValueRow('Joriy ball', UzFormat.decimal(a.currentScore)),
        KeyValueRow('Topshirilgan', UzFormat.dateTime(a.filedAt)),
        const DrawerSection('Sabab'),
        Text('«${a.reason}»', style: context.style(AmsText.bodySmall)),
        gap,
        if (!a.isOpen)
          AmsAlert(
            tone: a.status == KpiAppealStatus.accepted
                ? AmsTone.success
                : AmsTone.info,
            title: a.status == KpiAppealStatus.accepted
                ? 'Qabul qilindi: yangi ball ${UzFormat.decimal(a.newScore!)}'
                : 'Rad etildi',
            body:
                '${a.resolvedByName}, ${UzFormat.dateTime(a.resolvedAt!)}. '
                '${a.comment}',
          )
        else if (!canResolve)
          Text(
            "E'tirozni menejer yoki akademik rahbar ko'rib chiqadi.",
            style: context.style(AmsText.caption, color: c.textSecondary),
          )
        else ...[
          AmsRadioGroup<bool>(
            value: _accept,
            options: const [true, false],
            optionLabel: (v) => v ? 'Qabul qilish' : 'Rad etish',
            onChanged: (v) => setState(() => _accept = v),
          ),
          if (_accept) ...[
            const SizedBox(height: AmsSpace.s8),
            AmsTextField(
              key: const ValueKey('kpi-appeal-score'),
              label: 'Yangi ball',
              controller: _score,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              helper: "0–100. Yo'nalish bali almashadi, KPI qayta hisoblanadi",
              error: _errors[ResolveKpiAppeal.scoreField],
            ),
          ],
          gap,
          AmsTextField(
            key: const ValueKey('kpi-appeal-comment'),
            label: 'Qaror izohi',
            controller: _comment,
            minLines: 3,
            maxLines: 6,
            helper:
                'Majburiy, kamida $qualityCommentMin belgi. Ustozga ko\'rinadi',
            error: _errors[ResolveKpiAppeal.commentField],
          ),
          const SizedBox(height: AmsSpace.s20),
          AmsButton(
            key: const ValueKey('kpi-appeal-save'),
            label: 'Qarorni saqlash',
            loading: _busy,
            expand: true,
            onPressed: _busy ? null : _save,
          ),
        ],
      ],
    );
  }
}
