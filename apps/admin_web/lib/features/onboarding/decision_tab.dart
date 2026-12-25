import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../teachers/teachers_list_page.dart' show teacherPath;
import 'candidate_page.dart';
import 'onboarding_widgets.dart';

/// Yakuniy qaror (Qator 3, 10–13-ekran).
class DecisionTab extends StatelessWidget {
  const DecisionTab({super.key, required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  Widget build(BuildContext context) => SectionLoader<DecisionEvidence>(
    load: () => GetIt.I<GetDecisionEvidence>()(onboarding),
    emptyTitle: "Dalillar yo'q",
    emptyMessage: "Nomzod ma'lumoti topilmadi.",
    builder: (context, evidence) => pairLayout(
      _EvidencePanel(onboarding: onboarding, evidence: evidence),
      onboarding.finalDecision == null
          ? _DecisionPanel(onboarding: onboarding, evidence: evidence)
          : _ResultPanel(onboarding: onboarding),
      flexA: 3,
      flexB: 2,
    ),
  );
}

class _EvidencePanel extends StatelessWidget {
  const _EvidencePanel({required this.onboarding, required this.evidence});
  final CandidateOnboarding onboarding;
  final DecisionEvidence evidence;

  @override
  Widget build(BuildContext context) {
    final e = evidence;
    final test = e.test;
    final passedAttempt = test?.attempts.where(test.passedBy).firstOrNull;
    final latestAttempt = test?.latest;
    final task = e.approvedTask;
    final latestTask = e.practical?.latest;
    final demo = e.demo;
    final demoScore = demo?.evaluated == true ? demo!.score : null;

    const waiting = AmsBadge('Kutilmoqda', tone: AmsTone.neutral);
    return OnbPanel(
      title: 'Dalillar',
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Column(
        children: [
          AmsListRow(
            icon: LucideIcons.listChecks,
            iconTone: e.readyForApproval ? AmsTone.success : AmsTone.warning,
            title: '${e.approvedStages} bosqich tasdiqlangan',
            subtitle:
                '${onboarding.stages.length} tadan ${e.approvedStages} tasi',
            badge: e.readyForApproval
                ? const AmsBadge('Tayyor', tone: AmsTone.success)
                : const AmsBadge('Tugallanmagan', tone: AmsTone.warning),
          ),
          AmsListRow(
            icon: LucideIcons.clipboardList,
            iconTone: passedAttempt != null ? AmsTone.success : AmsTone.neutral,
            title: 'Bilim testi',
            subtitle: switch ((passedAttempt, latestAttempt)) {
              (final TestAttempt a, _) => '${a.percent}%, ${a.number}-urinish',
              (null, final TestAttempt a) =>
                '${a.percent}%, ${a.number}-urinish',
              _ => 'Hali topshirilmagan',
            },
            badge: passedAttempt != null
                ? const AmsBadge("O'tdi", tone: AmsTone.success)
                : latestAttempt != null
                ? const AmsBadge("O'tmadi", tone: AmsTone.warning)
                : waiting,
          ),
          AmsListRow(
            icon: LucideIcons.fileCheck,
            iconTone: task != null ? AmsTone.success : AmsTone.neutral,
            title: 'Amaliy topshiriq',
            subtitle: task != null
                ? '${task.review!.score} ball, ${task.number}-versiya'
                : latestTask != null
                ? '${latestTask.number}-versiya, '
                      '${latestTask.review?.outcome.label.toLowerCase() ?? 'tekshiruvda'}'
                : 'Hali yuborilmagan',
            badge: task != null
                ? const AmsBadge("O'tdi", tone: AmsTone.success)
                : waiting,
          ),
          AmsListRow(
            icon: LucideIcons.presentation,
            iconTone: demoScore == null
                ? AmsTone.neutral
                : demoScore >= demo!.passScore
                ? AmsTone.success
                : AmsTone.danger,
            title: 'Demo dars',
            subtitle: demoScore == null
                ? 'Baholanmagan'
                : '$demoScore ball, chegara ${demo!.passScore}',
            badge: demoScore == null
                ? waiting
                : demoScore >= demo!.passScore
                ? const AmsBadge("O'tdi", tone: AmsTone.success)
                : const AmsBadge("O'tmadi", tone: AmsTone.danger),
          ),
          AmsListRow(
            icon: LucideIcons.messageSquareText,
            iconTone: AmsTone.info,
            title: 'Metodist xulosasi',
            subtitle: demo?.evaluated == true
                ? '${demo!.evaluatedBy} '
                      '${switch (demo.recommendation!) {
                        DemoRecommendation.approve => 'tasdiqlashni',
                        DemoRecommendation.returnToStage => 'bosqichga qaytarishni',
                        DemoRecommendation.reject => 'rad etishni',
                      }} tavsiya qiladi. «${demo.conclusion}»'
                : 'Hali yozilmagan',
            badge: demo?.evaluated == true
                ? const AmsBadge('Tavsiya', tone: AmsTone.info)
                : waiting,
          ),
        ],
      ),
    );
  }
}

class _DecisionPanel extends StatefulWidget {
  const _DecisionPanel({required this.onboarding, required this.evidence});
  final CandidateOnboarding onboarding;
  final DecisionEvidence evidence;

  @override
  State<_DecisionPanel> createState() => _DecisionPanelState();
}

class _DecisionPanelState extends State<_DecisionPanel> {
  FirstPosition? _position = FirstPosition.juniorMentorAssistant;
  late String? _mentorId = widget.onboarding.candidate.mentorId;
  final _comment = TextEditingController();
  List<MentorOption>? _mentors;
  Map<String, String> _errors = const {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    GetIt.I<GetTeacherFormOptions>()().then((r) {
      if (mounted) {
        setState(() => _mentors = r.valueOrNull?.mentors ?? const []);
      }
    });
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  CandidateOnboarding get _o => widget.onboarding;

  String? _mentorName(String? id) =>
      _mentors?.where((m) => m.id == id).firstOrNull?.name;

  Future<void> _decide(
    OnboardingDecisionKind kind, {
    String? comment,
    int? stageOrder,
    bool retryAllowed = false,
  }) async {
    setState(() => _busy = true);
    final r = await GetIt.I<DecideOnboarding>()(
      _o,
      kind,
      position: _position,
      mentorId: _mentorId,
      mentorName: _mentorName(_mentorId),
      comment: comment ?? _comment.text,
      stageOrder: stageOrder,
      retryAllowed: retryAllowed,
      by: context.read<SessionCubit>().user!,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (r.failureOrNull case final f?) {
      final e = formErrors(f);
      setState(() => _errors = e.fields);
      if (e.general != null) showAmsToast(context, e.general!, success: false);
      return;
    }
    showAmsToast(context, 'Qaror saqlandi');
    await refreshCandidate(context);
  }

  Future<void> _approve() async {
    // Avval maydonlarni tekshiramiz, keyin tasdiq oynasi (11-ekran).
    final errors = GetIt.I<DecideOnboarding>().validate(
      OnboardingDecisionKind.approve,
      position: _position,
      mentorId: _mentorId,
      comment: _comment.text,
    );
    setState(
      () => _errors = {
        for (final e in errors.entries) e.key: fieldErrorText(e.key, e.value),
      },
    );
    if (errors.isNotEmpty) return;
    final ok = await showAmsConfirm(
      context,
      title: '${_o.candidate.fullName}ni tasdiqlaysizmi?',
      message:
          'Holati Faol, darajasi Assistent bo\'ladi. Qaror audit '
          'jurnaliga yoziladi.',
      confirmLabel: 'Tasdiqlash',
    );
    if (ok && mounted) await _decide(OnboardingDecisionKind.approve);
  }

  Future<void> _returnToStage() async {
    final result = await showAmsModal<({int order, String comment})>(
      context,
      title: 'Bosqichga qaytarish',
      subtitle: _o.candidate.fullName,
      width: 520,
      barrierDismissible: false,
      builder: (_) => _ReturnForm(onboarding: _o),
    );
    if (result == null || !mounted) return;
    await _decide(
      OnboardingDecisionKind.returnToStage,
      comment: result.comment,
      stageOrder: result.order,
    );
  }

  Future<void> _reject() async {
    final result = await showAmsModal<({String reason, bool retry})>(
      context,
      title: 'Nomzodni rad etish',
      subtitle: _o.candidate.fullName,
      width: 520,
      barrierDismissible: false,
      builder: (_) => const _RejectForm(),
    );
    if (result == null || !mounted) return;
    await _decide(
      OnboardingDecisionKind.reject,
      comment: result.reason,
      retryAllowed: result.retry,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    // Chiqish paytida sessiya sahifadan oldin tozalanadi.
    final role = context.read<SessionCubit>().user?.role;
    if (role == null) return const SizedBox.shrink();
    final now = GetIt.I<Clock>().now();
    final awaiting = _o.statusAt(now) == CandidateStatus.awaitingDecision;

    if (!awaiting || !role.canDecideOnboarding) {
      return OnbPanel(
        title: 'Qaror',
        child: AmsAlert(
          tone: AmsTone.info,
          title: !awaiting
              ? 'Qaror bosqichi hali ochilmagan'
              : 'Qarorni akademik rahbar qabul qiladi',
          body: !awaiting
              ? 'Avval demo dars baholanib, metodist xulosasi yuborilishi '
                    'kerak.'
              : 'Dalillar tayyor. Rahbar tasdiqlaydi, bosqichga qaytaradi '
                    'yoki rad etadi.',
        ),
      );
    }

    final mentors = _mentors;
    return OnbPanel(
      title: 'Qaror',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsSelectField<FirstPosition>(
            label: 'Birinchi lavozim',
            value: _position,
            options: FirstPosition.values,
            optionLabel: (p) => p.label,
            error: _errors[DecideOnboarding.positionField],
            onChanged: (p) => setState(() => _position = p),
          ),
          gap,
          mentors == null
              ? const AmsSkeleton(height: 68)
              : AmsSelectField<String>(
                  label: 'Biriktiriladigan mentor',
                  value: mentors.any((m) => m.id == _mentorId)
                      ? _mentorId
                      : null,
                  options: [for (final m in mentors) m.id],
                  optionLabel: (id) => _mentorName(id) ?? id,
                  error: _errors[DecideOnboarding.mentorField],
                  onChanged: (id) => setState(() => _mentorId = id),
                ),
          gap,
          AmsTextField(
            key: const ValueKey('decision-comment'),
            label: 'Qaror izohi',
            controller: _comment,
            maxLines: 3,
            minLines: 2,
            maxLength: 400,
            helper: 'Majburiy',
            error: _errors[DecideOnboarding.commentField],
          ),
          const SizedBox(height: AmsSpace.s20),
          AmsButton(
            key: const ValueKey('decision-approve'),
            label: 'Tasdiqlash',
            expand: true,
            loading: _busy,
            onPressed: widget.evidence.readyForApproval ? _approve : null,
          ),
          const SizedBox(height: AmsSpace.s8),
          AmsButton(
            key: const ValueKey('decision-return'),
            label: 'Bosqichga qaytarish',
            variant: AmsButtonVariant.secondary,
            expand: true,
            onPressed: _busy ? null : _returnToStage,
          ),
          const SizedBox(height: AmsSpace.s8),
          AmsButton(
            key: const ValueKey('decision-reject'),
            label: 'Rad etish',
            variant: AmsButtonVariant.danger,
            expand: true,
            onPressed: _busy ? null : _reject,
          ),
          const SizedBox(height: AmsSpace.s12),
          Text(
            widget.evidence.readyForApproval
                ? 'Mustaqil dars berish huquqi alohida beriladi.'
                : 'Tasdiqlash uchun barcha bosqichlar tasdiqlangan bo\'lishi '
                      'kerak.',
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ReturnForm extends StatefulWidget {
  const _ReturnForm({required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  State<_ReturnForm> createState() => _ReturnFormState();
}

class _ReturnFormState extends State<_ReturnForm> {
  int? _order;
  final _comment = TextEditingController();
  Map<String, String> _errors = const {};

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _submit() {
    final errors = GetIt.I<DecideOnboarding>().validate(
      OnboardingDecisionKind.returnToStage,
      stageOrder: _order,
      comment: _comment.text,
    );
    setState(
      () => _errors = {
        for (final e in errors.entries) e.key: fieldErrorText(e.key, e.value),
      },
    );
    if (errors.isEmpty) {
      Navigator.of(context).pop((order: _order!, comment: _comment.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    final stages = [
      for (final (i, s) in widget.onboarding.stages.indexed)
        if (s.stage.type != StageType.decision) (i + 1, s.stage.title),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmsSelectField<int>(
          label: 'Qaysi bosqichga',
          value: _order,
          options: [for (final s in stages) s.$1],
          optionLabel: (o) => '$o. ${stages.firstWhere((s) => s.$1 == o).$2}',
          error: _errors[DecideOnboarding.stageField],
          onChanged: (o) => setState(() => _order = o),
        ),
        gap,
        AmsTextField(
          label: 'Nimani qayta bajarish kerak',
          controller: _comment,
          maxLines: 4,
          minLines: 3,
          maxLength: 500,
          helper: 'Majburiy, kamida $reviewCommentMinLength belgi',
          error: _errors[DecideOnboarding.commentField],
        ),
        gap,
        const AmsAlert(
          tone: AmsTone.info,
          title: 'Keyingi bosqichlar qayta yopiladi',
          body: 'Nomzodga 2 kun muddat beriladi va xabar boradi.',
        ),
        const SizedBox(height: AmsSpace.s20),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AmsButton(
              label: 'Bekor qilish',
              variant: AmsButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: AmsSpace.s12),
            AmsButton(label: 'Qaytarish', onPressed: _submit),
          ],
        ),
      ],
    );
  }
}

/// 13-ekran.
class _RejectForm extends StatefulWidget {
  const _RejectForm();

  @override
  State<_RejectForm> createState() => _RejectFormState();
}

class _RejectFormState extends State<_RejectForm> {
  final _reason = TextEditingController();
  bool _retry = true;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final errors = GetIt.I<DecideOnboarding>().validate(
      OnboardingDecisionKind.reject,
      comment: _reason.text,
    );
    final reason = errors[DecideOnboarding.reasonField];
    setState(
      () => _error = reason == null
          ? null
          : fieldErrorText(DecideOnboarding.reasonField, reason),
    );
    if (reason == null) {
      Navigator.of(context).pop((reason: _reason.text, retry: _retry));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsTextField(
        key: const ValueKey('reject-reason'),
        label: 'Sabab',
        controller: _reason,
        maxLines: 4,
        minLines: 3,
        maxLength: 500,
        autofocus: true,
        helper: "Majburiy, nomzodga ko'rinadi",
        error: _error,
      ),
      const SizedBox(height: AmsSpace.s8),
      AmsCheckbox(
        label:
            'Nomzod ${OnboardingDecision.retryAfterDays} kundan keyin qayta '
            'topshirishi mumkin',
        value: _retry,
        onChanged: (v) => setState(() => _retry = v),
      ),
      gap,
      AmsAlert(
        tone: AmsTone.warning,
        title: 'Bu qaror kirish huquqini yopadi',
        body:
            "Ma'lumotlar arxivda saqlanadi. E'tiroz muddati "
            '${OnboardingDecision.appealWorkingDays} ish kuni.',
      ),
      const SizedBox(height: AmsSpace.s20),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AmsButton(
            label: 'Bekor qilish',
            variant: AmsButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: AmsSpace.s12),
          AmsButton(
            key: const ValueKey('reject-confirm'),
            label: 'Rad etish',
            variant: AmsButtonVariant.danger,
            onPressed: _submit,
          ),
        ],
      ),
    ],
  );
}

/// 12-ekran: qaror chiqqandan keyin.
class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  Widget build(BuildContext context) {
    final o = onboarding;
    final d = o.finalDecision!;
    final approved = d.kind == OnboardingDecisionKind.approve;
    final name = o.candidate.fullName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmsAlert(
          tone: approved ? AmsTone.success : AmsTone.neutral,
          title: approved ? 'Onbording yakunlandi' : 'Nomzod rad etildi',
          body: approved
              ? '$name endi Assistent. Mentori ${d.mentorName ?? '—'}.'
              : '${d.comment}. ${d.retryAllowed ? 'Nomzod ${OnboardingDecision.retryAfterDays} kundan keyin qayta topshirishi mumkin.' : 'Qayta topshirish huquqi berilmagan.'}',
          actionLabel: approved ? 'Profilni ochish' : null,
          onAction: approved ? () => context.go(teacherPath(o.id)) : null,
        ),
        gap,
        OnbPanel(
          title: 'Qaror tarixi',
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Column(
            children: [
              for (final x in o.decisions.reversed) ...[
                AmsListRow(
                  icon: switch (x.kind) {
                    OnboardingDecisionKind.approve => LucideIcons.circleCheck,
                    OnboardingDecisionKind.reject => LucideIcons.circleX,
                    OnboardingDecisionKind.returnToStage =>
                      LucideIcons.rotateCcw,
                  },
                  iconTone: switch (x.kind) {
                    OnboardingDecisionKind.approve => AmsTone.success,
                    OnboardingDecisionKind.reject => AmsTone.danger,
                    OnboardingDecisionKind.returnToStage => AmsTone.warning,
                  },
                  title: switch (x.kind) {
                    OnboardingDecisionKind.approve => 'Tasdiqlandi',
                    OnboardingDecisionKind.reject => 'Rad etildi',
                    OnboardingDecisionKind.returnToStage =>
                      '${x.stageOrder}-bosqichga qaytarildi',
                  },
                  subtitle: '${x.byName}, ${UzFormat.dateTime(x.at)}',
                  badge: switch (x.kind) {
                    OnboardingDecisionKind.approve => const AmsBadge(
                      'Tasdiqlangan',
                      tone: AmsTone.success,
                    ),
                    OnboardingDecisionKind.reject => const AmsBadge(
                      'Rad etilgan',
                      tone: AmsTone.danger,
                    ),
                    OnboardingDecisionKind.returnToStage => const AmsBadge(
                      'Qaytarilgan',
                      tone: AmsTone.warning,
                    ),
                  },
                ),
                if (x.kind == OnboardingDecisionKind.approve)
                  AmsListRow(
                    icon: LucideIcons.userPlus,
                    iconTone: AmsTone.brand,
                    title: 'Mentorga biriktirildi',
                    subtitle:
                        '${x.mentorName ?? '—'}, ${x.position?.label ?? ''}'
                            .trim(),
                    badge: const AmsBadge('Yangi', tone: AmsTone.brand),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
