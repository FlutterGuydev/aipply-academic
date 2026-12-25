import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../exams/readiness_card.dart';
import '../growth/growth_widgets.dart';
import '../teachers/teachers_list_page.dart' show teacherPath;

typedef ApplicationCubit = SectionCubit<PromotionApplication>;

/// Daraja arizasi: talablar, baholovchilar, qaror.
class ApplicationPage extends StatelessWidget {
  const ApplicationPage({super.key, required this.applicationId});

  final String applicationId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(applicationId),
    create: (_) => ApplicationCubit(
      () => GetIt.I<GetPromotionApplication>()(applicationId),
    )..load(),
    child: BlocBuilder<ApplicationCubit, SectionState<PromotionApplication>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          GrowthBreadcrumb(
            section: 'Daraja oshirish',
            path: GrowthPaths.promotion,
            trail: switch (s) {
              SectionLoaded(:final value) => value.teacherName,
              _ => null,
            },
          ),
          const SizedBox(height: AmsSpace.s8),
          sectionBody(
            context,
            s,
            notFoundTitle: 'Ariza topilmadi',
            notFoundMessage: "Ariza o'chirilgan yoki havola noto'g'ri.",
            onBack: () => context.go(GrowthPaths.promotion),
            builder: (a) => _Content(app: a),
          ),
        ],
      ),
    ),
  );
}

Future<void> _refresh(BuildContext context) =>
    context.read<ApplicationCubit>().load(silent: true);

class _Content extends StatelessWidget {
  const _Content({required this.app});
  final PromotionApplication app;

  @override
  Widget build(BuildContext context) {
    final user = context.read<SessionCubit>().user;
    if (user == null) return const SizedBox.shrink();
    final a = app;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: a.teacherName,
          subtitle:
              '${a.from.label} → ${a.target.label}. Ariza '
              '${UzFormat.dateTime(a.submittedAt)}',
          actions: [
            AmsButton(
              label: 'Daraja tarixi',
              icon: LucideIcons.user,
              variant: AmsButtonVariant.secondary,
              onPressed: () =>
                  context.go(teacherPath(a.teacherId, tab: 'daraja')),
            ),
          ],
        ),
        const SizedBox(height: AmsSpace.s16),
        _StageAlert(app: a, user: user),
        gap,
        pairLayout(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _RequirementsPanel(app: a),
              gap,
              ExamReadinessCard(teacherId: a.teacherId),
              gap,
              _EvaluatorsPanel(app: a, user: user),
            ],
          ),
          _DecisionPanel(app: a, user: user),
          flexA: 3,
          flexB: 2,
        ),
      ],
    );
  }
}

class _StageAlert extends StatelessWidget {
  const _StageAlert({required this.app, required this.user});
  final PromotionApplication app;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final a = app;
    final pending = a.evaluators
        .where((e) => e.verdict == RecommendationVerdict.pending)
        .length;
    return switch (a.stage) {
      PromotionStage.review => AmsAlert(
        tone: AmsTone.warning,
        title:
            "Ko'rilmoqda: ${a.positive}/"
            '${PromotionApplication.requiredRecommendations} ta ijobiy tavsiya',
        body: pending > 0
            ? '$pending ta baholovchi tavsiyasi kutilmoqda.'
            : "Tavsiya yetarli emas — yana baholovchi biriktiring.",
      ),
      PromotionStage.awaitingDecision => AmsAlert(
        tone: AmsTone.info,
        title: 'Qaror kutmoqda',
        body: user.role.canDecidePromotion
            ? 'Tavsiyalar olingan. Talablarni tekshirib, qaror qabul qiling.'
            : 'Tavsiyalar olingan. Qarorni akademik rahbar qabul qiladi.',
      ),
      PromotionStage.approved => AmsAlert(
        tone: AmsTone.success,
        title: '${a.target.label} darajasi tasdiqlandi',
        body:
            '${a.decidedByName}, ${UzFormat.dateTime(a.decidedAt!)}. '
            "Daraja yo'li va profil yangilandi.",
      ),
      PromotionStage.rejected => AmsAlert(
        tone: AmsTone.danger,
        title: 'Ariza rad etildi',
        body:
            '${a.decisionNote ?? ''} Qayta ariza '
            '${UzFormat.date(a.reapplyFrom!)} dan keyin.',
      ),
    };
  }
}

class _RequirementsPanel extends StatelessWidget {
  const _RequirementsPanel({required this.app});
  final PromotionApplication app;

  @override
  Widget build(BuildContext context) => GrowthPanel(
    title: 'Talablar',
    trailing: AmsBadge(
      '${app.requirements.length} talabdan ${app.requirementsMet} tasi',
      tone: app.allRequirementsMet ? AmsTone.success : AmsTone.warning,
    ),
    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
    child: Column(
      children: [
        for (final r in app.requirements)
          AmsListRow(
            key: ValueKey('requirement-${r.id}'),
            dense: true,
            icon: r.met ? LucideIcons.circleCheck : LucideIcons.circleDashed,
            iconTone: r.met ? AmsTone.success : AmsTone.warning,
            title: r.title,
            subtitle: r.evidence,
            badge: AmsBadge(
              r.met ? 'Bajarilgan' : 'Bajarilmagan',
              tone: r.met ? AmsTone.success : AmsTone.warning,
            ),
          ),
      ],
    ),
  );
}

class _EvaluatorsPanel extends StatelessWidget {
  const _EvaluatorsPanel({required this.app, required this.user});
  final PromotionApplication app;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final a = app;
    final me = a.evaluatorOf(user.id);
    final canAssign =
        a.isOpen &&
        user.role.canAssignEvaluators &&
        a.evaluators.length < PromotionApplication.maxEvaluators;
    return GrowthPanel(
      title: 'Baholovchilar',
      trailing: canAssign
          ? AmsLinkButton(
              key: const ValueKey('evaluator-assign'),
              label: "Baholovchi qo'shish",
              arrow: false,
              onPressed: () => _assign(context, a),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (a.evaluators.isEmpty)
            Text(
              'Baholovchi hali biriktirilmagan.',
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
          for (final e in a.evaluators) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AmsAvatar(_initials(e.name), size: 36),
                const SizedBox(width: AmsSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.name,
                        style: context.style(AmsText.bodySmallMedium),
                      ),
                      Text(
                        [
                          e.position,
                          if (e.at != null) UzFormat.dateTime(e.at!),
                        ].join(' · '),
                        style: context.style(
                          AmsText.caption,
                          color: c.textSecondary,
                        ),
                      ),
                      if (e.comment != null) ...[
                        const SizedBox(height: AmsSpace.s4),
                        Text(
                          e.comment!,
                          style: context.style(AmsText.bodySmall),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AmsSpace.s8),
                AmsBadge(e.verdict.label, tone: e.verdict.tone),
              ],
            ),
            const SizedBox(height: AmsSpace.s12),
          ],
          if (a.isOpen &&
              me != null &&
              me.verdict == RecommendationVerdict.pending)
            Align(
              alignment: Alignment.centerLeft,
              child: AmsButton(
                key: const ValueKey('recommendation-write'),
                label: 'Tavsiya yozish',
                icon: LucideIcons.penLine,
                onPressed: () => _recommend(context, a),
              ),
            ),
        ],
      ),
    );
  }

  static String _initials(String name) => name
      .split(' ')
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p[0])
      .join()
      .toUpperCase();
}

class _DecisionPanel extends StatelessWidget {
  const _DecisionPanel({required this.app, required this.user});
  final PromotionApplication app;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final a = app;
    if (!a.isOpen) {
      return GrowthPanel(
        title: 'Qaror',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FactRow(
              'Natija',
              a.status == LevelApplicationStatus.approved
                  ? 'Tasdiqlangan'
                  : 'Rad etilgan',
            ),
            FactRow('Qaror qildi', a.decidedByName ?? '—'),
            FactRow('Sana', UzFormat.dateTime(a.decidedAt!)),
            if (a.decisionNote != null) FactRow('Asos', a.decisionNote!),
            if (a.reapplyFrom != null)
              FactRow('Qayta ariza', '${UzFormat.date(a.reapplyFrom!)} dan'),
          ],
        ),
      );
    }
    if (!user.role.canDecidePromotion) {
      return const GrowthPanel(
        title: 'Qaror',
        child: AmsAlert(
          tone: AmsTone.info,
          title: 'Qarorni akademik rahbar qabul qiladi',
          body:
              'Metodist va menejer baholovchi biriktiradi va tavsiyalarni '
              'kuzatadi.',
        ),
      );
    }
    final blocker = a.approvalBlocker;
    return GrowthPanel(
      title: 'Qaror',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FactRow('Tavsiyalar', '${a.positive} ijobiy, ${a.negative} salbiy'),
          FactRow(
            'Talablar',
            '${a.requirements.length} tadan ${a.requirementsMet} tasi',
          ),
          const SizedBox(height: AmsSpace.s12),
          if (blocker != null) ...[
            AmsAlert(
              tone: AmsTone.warning,
              title: 'Hozircha tasdiqlab bo\'lmaydi',
              body: RuleFailure(blocker).message,
            ),
            const SizedBox(height: AmsSpace.s12),
          ],
          AmsButton(
            key: const ValueKey('promotion-approve'),
            label: 'Tasdiqlash',
            icon: LucideIcons.check,
            expand: true,
            onPressed: blocker == null ? () => _approve(context, a) : null,
          ),
          const SizedBox(height: AmsSpace.s8),
          AmsButton(
            key: const ValueKey('promotion-reject'),
            label: 'Rad etish',
            variant: AmsButtonVariant.danger,
            expand: true,
            onPressed: () => _reject(context, a),
          ),
          const SizedBox(height: AmsSpace.s12),
          Text(
            "Tasdiqlansa, ustoz darajasi ${a.target.label} bo'ladi va daraja "
            "yo'liga yoziladi.",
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

Future<void> _approve(BuildContext context, PromotionApplication a) async {
  final ok = await showAmsConfirm(
    context,
    title: '${a.teacherName}ni ${a.target.label} darajasiga tasdiqlaysizmi?',
    message:
        "Daraja va daraja yo'li o'zgaradi, ochiq ariza yopiladi. Qaror audit "
        'jurnaliga yoziladi.',
    confirmLabel: 'Tasdiqlash',
  );
  if (!ok || !context.mounted) return;
  final user = currentUser(context);
  final r = await runGrowthAction(
    context,
    () => GetIt.I<DecidePromotion>()(a.id, approve: true, by: user),
    success: 'Daraja tasdiqlandi',
  );
  if (r != null && context.mounted) await _refresh(context);
}

Future<void> _reject(BuildContext context, PromotionApplication a) async {
  final use = GetIt.I<DecidePromotion>();
  final note = await showTextActionModal(
    context,
    title: 'Arizani rad etish',
    subtitle: '${a.teacherName}, ${a.target.label}',
    label: 'Sabab',
    helper: "Majburiy, ustozga ko'rinadi",
    confirmLabel: 'Rad etish',
    destructive: true,
    field: DecidePromotion.noteField,
    validate: (t) => use.validate(approve: false, note: t),
    fieldKey: const ValueKey('promotion-reject-note'),
    confirmKey: const ValueKey('promotion-reject-confirm'),
    note: const AmsAlert(
      tone: AmsTone.warning,
      title:
          'Qayta ariza '
          '${PromotionApplication.reapplyAfterDays} kundan keyin',
      body: 'Mentor bilan rivojlanish rejasini tuzish tavsiya etiladi.',
    ),
  );
  if (note == null || !context.mounted) return;
  final user = currentUser(context);
  final r = await runGrowthAction(
    context,
    () => use(a.id, approve: false, note: note, by: user),
    success: 'Ariza rad etildi',
  );
  if (r != null && context.mounted) await _refresh(context);
}

Future<void> _assign(BuildContext context, PromotionApplication a) async {
  final user = currentUser(context);
  final option = await showAmsModal<EvaluatorOption>(
    context,
    title: "Baholovchi qo'shish",
    subtitle: '${a.teacherName}, ${a.target.label}',
    width: 480,
    builder: (_) => _AssignForm(app: a),
  );
  if (option == null || !context.mounted) return;
  final r = await runGrowthAction(
    context,
    () => GetIt.I<AssignPromotionEvaluator>()(a.id, option, by: user),
    success: '${option.name} baholovchi etib biriktirildi',
  );
  if (r != null && context.mounted) await _refresh(context);
}

class _AssignForm extends StatefulWidget {
  const _AssignForm({required this.app});
  final PromotionApplication app;

  @override
  State<_AssignForm> createState() => _AssignFormState();
}

class _AssignFormState extends State<_AssignForm> {
  late final _options = GetIt.I<GetEvaluatorOptions>()(widget.app);
  EvaluatorOption? _selected;
  String? _error;

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _options,
    builder: (context, snap) {
      final list = snap.data?.valueOrNull;
      if (snap.connectionState != ConnectionState.done) {
        return const AmsSkeleton(height: 68);
      }
      if (list == null || list.isEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AmsAlert(
              tone: AmsTone.info,
              title: 'Tanlash uchun boshqa baholovchi yo\'q',
              body: snap.data?.failureOrNull?.message,
            ),
            const SizedBox(height: AmsSpace.s12),
            Align(
              alignment: Alignment.centerRight,
              child: AmsButton(
                label: 'Yopish',
                variant: AmsButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsSelectField<EvaluatorOption>(
            label: 'Baholovchi',
            value: _selected,
            options: list,
            optionLabel: (o) => '${o.name} — ${o.position}',
            helper: "Metodist, akademik rahbar yoki master",
            error: _error,
            onChanged: (o) => setState(() {
              _selected = o;
              _error = null;
            }),
          ),
          ModalActions(
            confirmKey: const ValueKey('evaluator-assign-confirm'),
            confirmLabel: 'Biriktirish',
            onConfirm: () => _selected == null
                ? setState(() => _error = 'Baholovchini tanlang.')
                : Navigator.of(context).pop(_selected),
          ),
        ],
      );
    },
  );
}

Future<void> _recommend(BuildContext context, PromotionApplication a) async {
  final user = currentUser(context);
  final ok = await showAmsModal<bool>(
    context,
    title: 'Tavsiya yozish',
    subtitle: '${a.teacherName}, ${a.target.label}',
    width: 520,
    barrierDismissible: false,
    builder: (_) => _RecommendForm(app: a, user: user),
  );
  if (ok == true && context.mounted) {
    showAmsToast(context, 'Tavsiya saqlandi');
    await _refresh(context);
  }
}

class _RecommendForm extends StatefulWidget {
  const _RecommendForm({required this.app, required this.user});
  final PromotionApplication app;
  final AppUser user;

  @override
  State<_RecommendForm> createState() => _RecommendFormState();
}

class _RecommendFormState extends State<_RecommendForm> {
  final _comment = TextEditingController();
  RecommendationVerdict? _verdict;
  Map<String, String> _errors = const {};
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final use = GetIt.I<RecordRecommendation>();
    final errors = use.validate(_verdict, _comment.text);
    setState(() => _errors = formErrors(errors));
    if (errors.isNotEmpty) return;
    setState(() => _busy = true);
    final r = await use(
      widget.app.id,
      _verdict,
      _comment.text,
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
    final c = context.ams;
    final verdictError = _errors[RecordRecommendation.verdictField];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tavsiya', style: context.style(AmsText.label)),
        const SizedBox(height: AmsSpace.s4),
        AmsRadioGroup<RecommendationVerdict?>(
          value: _verdict,
          options: const [
            RecommendationVerdict.recommend,
            RecommendationVerdict.notRecommend,
          ],
          optionLabel: (v) => v!.label,
          onChanged: (v) => setState(() => _verdict = v),
        ),
        if (verdictError != null)
          Text(
            verdictError,
            style: context.style(
              AmsText.caption,
              color: c.tone(AmsTone.danger).fg,
            ),
          ),
        gap,
        AmsTextField(
          key: const ValueKey('recommendation-comment'),
          label: 'Asos',
          controller: _comment,
          minLines: 3,
          maxLines: 5,
          maxLength: 500,
          helper:
              'Kamida ${RecordRecommendation.commentMin} belgi: dars, natija '
              'yoki dalilga tayaning',
          error: _errors[RecordRecommendation.commentField],
        ),
        ModalActions(
          confirmKey: const ValueKey('recommendation-save'),
          confirmLabel: 'Saqlash',
          busy: _busy,
          onConfirm: _submit,
        ),
      ],
    );
  }
}
