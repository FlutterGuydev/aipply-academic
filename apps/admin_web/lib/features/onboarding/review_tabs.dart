import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import 'candidate_page.dart';
import 'onboarding_widgets.dart';

StageProgress _stage(CandidateOnboarding o, StageType type) =>
    o.stages.firstWhere((s) => s.stage.type == type);

bool _canReview(BuildContext context) =>
    context.read<SessionCubit>().user!.role.canReviewOnboarding;

// -------------------------------------------------------- Amaliy topshiriq

/// Qator 3, 6–8-ekran.
class PracticalTab extends StatelessWidget {
  const PracticalTab({super.key, required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  Widget build(BuildContext context) => SectionLoader<PracticalTask>(
    load: () => GetIt.I<GetPracticalTask>()(onboarding.id),
    emptyTitle: 'Topshiriq hali yuborilmagan',
    emptyMessage:
        'Nomzod amaliy topshiriqni yuborganda u shu yerda tekshiriladi. '
        'Muddat: ${UzFormat.date(_stage(onboarding, StageType.practical).dueDate)}.',
    builder: (context, task) => _PracticalReview(
      key: ValueKey(task),
      onboarding: onboarding,
      task: task,
    ),
  );
}

class _PracticalReview extends StatefulWidget {
  const _PracticalReview({
    super.key,
    required this.onboarding,
    required this.task,
  });

  final CandidateOnboarding onboarding;
  final PracticalTask task;

  @override
  State<_PracticalReview> createState() => _PracticalReviewState();
}

class _PracticalReviewState extends State<_PracticalReview> {
  late int _index = widget.task.versions.length - 1;
  late final Map<String, int> _scores = {
    ...?widget.task.versions[_index].review?.scores,
  };
  String? _scoresError;
  bool _busy = false;

  TaskVersion get _version => widget.task.versions[_index];

  /// Shu versiyani hozir baholash mumkinmi.
  bool get _editable =>
      _canReview(context) &&
      identical(_version, widget.task.awaitingReview) &&
      _stage(widget.onboarding, StageType.practical).status ==
          StageStatus.inReview;

  /// Nomzod va bo'lim bir vaqtda yangilanadi.
  Future<void> _reload() => Future.wait([
    refreshCandidate(context),
    context.read<SectionCubit<PracticalTask>>().load(silent: true),
  ]);

  bool _checkScores() {
    final ok = weightedScore(widget.task.criteria, _scores) != null;
    setState(
      () => _scoresError = ok
          ? null
          : fieldErrorText(
              ReviewPracticalTask.scoresField,
              ValidationReason.empty,
            ),
    );
    return ok;
  }

  Future<void> _approve() async {
    if (!_checkScores()) return;
    setState(() => _busy = true);
    final r = await GetIt.I<ReviewPracticalTask>()(
      widget.onboarding.id,
      scores: _scores,
      outcome: ReviewOutcome.approved,
      by: context.read<SessionCubit>().user!,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (r.failureOrNull case final f?) {
      showAmsToast(context, f.message, success: false);
      return;
    }
    showAmsToast(context, 'Topshiriq tasdiqlandi');
    await _reload();
  }

  Future<void> _send(ReviewOutcome outcome) async {
    if (!_checkScores()) return;
    final t = widget.onboarding;
    final order =
        t.stages.indexWhere((s) => s.stage.type == StageType.practical) + 1;
    final done = await showAmsModal<bool>(
      context,
      title: outcome == ReviewOutcome.rework
          ? 'Qayta ishlashga yuborish'
          : 'Topshiriqni rad etish',
      subtitle: '${t.candidate.fullName}, $order. Amaliy topshiriq',
      width: 520,
      barrierDismissible: false,
      builder: (_) => _ReviewSendForm(
        candidateId: t.id,
        outcome: outcome,
        scores: Map.of(_scores),
        user: context.read<SessionCubit>().user!,
      ),
    );
    if (done != true || !mounted) return;
    showAmsToast(
      context,
      outcome == ReviewOutcome.rework
          ? 'Topshiriq qayta ishlashga yuborildi'
          : 'Topshiriq rad etildi. Yakuniy qarorni rahbar qabul qiladi',
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final v = _version;
    final review = v.review;
    final editable = _editable;
    final prev = _index > 0 ? task.versions[_index - 1] : null;
    final fixedNow =
        prev?.review?.outcome == ReviewOutcome.rework &&
        !task.meetsPracticeRule(prev!) &&
        task.meetsPracticeRule(v);

    final left = OnbPanel(
      title: 'Topshiriq: ${task.title}, ${v.number}-versiya',
      trailing: task.versions.length > 1
          ? Wrap(
              spacing: AmsSpace.s4,
              children: [
                for (final (i, x) in task.versions.indexed)
                  ChoiceChip(
                    key: ValueKey('version-${x.number}'),
                    label: Text('${x.number}-versiya'),
                    selected: i == _index,
                    showCheckmark: false,
                    onSelected: (_) => setState(() {
                      _index = i;
                      _scores
                        ..clear()
                        ..addAll({...?x.review?.scores});
                      _scoresError = null;
                    }),
                  ),
              ],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            task.description,
            style: context.style(
              AmsText.bodySmall,
              color: context.ams.textSecondary,
            ),
          ),
          gap,
          _PlanPreview(
            version: v,
            minPractice: task.minPracticeMinutes,
            improved: fixedNow,
          ),
          gap,
          for (final f in v.files)
            AmsListRow(
              icon: f.name.endsWith('.pdf')
                  ? LucideIcons.fileText
                  : LucideIcons.fileType,
              iconTone: AmsTone.info,
              dense: true,
              title: f.name,
              subtitle: UzFormat.fileSize(f.sizeKb),
            ),
          gap,
          if (!task.meetsPracticeRule(v))
            AmsAlert(
              tone: AmsTone.warning,
              title: 'Amaliy qism qisqa',
              body:
                  'Dasturda kamida ${task.minPracticeMinutes} daqiqa talab '
                  'qilinadi.',
            )
          else if (fixedNow)
            AmsAlert(
              tone: AmsTone.success,
              title: 'Izoh bajarilgan',
              body: 'Amaliy qism ${v.practiceMinutes} daqiqaga uzaytirildi.',
            ),
          if (review?.outcome == ReviewOutcome.rework) ...[
            gap,
            AmsAlert(
              tone: AmsTone.neutral,
              title: 'Qayta ishlashga yuborilgan: ${review!.comment}',
              body: [
                review.byName,
                UzFormat.dateTime(review.at),
                if (review.newDeadline != null)
                  'yangi muddat ${UzFormat.dateTime(review.newDeadline!)}',
              ].join(', '),
            ),
          ],
        ],
      ),
    );

    final right = OnbPanel(
      title: 'Baholash mezonlari',
      trailing: review == null
          ? null
          : AmsBadge(review.outcome.label, tone: review.outcome.tone),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CriteriaScores(
            criteria: task.criteria,
            scores: _scores,
            error: _scoresError,
            onChanged: editable
                ? (id, s) => setState(() {
                    _scores[id] = s;
                    _scoresError = null;
                  })
                : null,
          ),
          const SizedBox(height: AmsSpace.s20),
          if (editable)
            Wrap(
              spacing: AmsSpace.s8,
              runSpacing: AmsSpace.s8,
              alignment: WrapAlignment.end,
              children: [
                AmsButton(
                  key: const ValueKey('practical-reject'),
                  label: 'Rad etish',
                  variant: AmsButtonVariant.danger,
                  onPressed: _busy ? null : () => _send(ReviewOutcome.rejected),
                ),
                AmsButton(
                  key: const ValueKey('practical-rework'),
                  label: 'Qayta ishlashga yuborish',
                  variant: AmsButtonVariant.secondary,
                  onPressed: _busy ? null : () => _send(ReviewOutcome.rework),
                ),
                AmsButton(
                  key: const ValueKey('practical-approve'),
                  label: 'Tasdiqlash',
                  loading: _busy,
                  onPressed: _approve,
                ),
              ],
            )
          else if (review != null) ...[
            KeyValueRow('Tekshirdi', review.byName),
            KeyValueRow('Sana', UzFormat.dateTime(review.at)),
          ] else
            const AmsAlert(
              tone: AmsTone.info,
              title: 'Topshiriqni metodist tekshiradi',
              body: "Baho va qaror shu yerda ko'rinadi.",
            ),
        ],
      ),
    );

    return pairLayout(left, right, flexA: 3, flexB: 2);
  }
}

/// "Dars-rejasi.docx" ichidan qisqa ko'rinish.
class _PlanPreview extends StatelessWidget {
  const _PlanPreview({
    required this.version,
    required this.minPractice,
    required this.improved,
  });

  final TaskVersion version;
  final int minPractice;
  final bool improved;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final doc = version.files.firstOrNull?.name ?? 'Dars rejasi';
    return Container(
      padding: const EdgeInsets.all(AmsSpace.s16),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: AmsRadius.all(AmsRadius.control),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.fileText, size: 16, color: c.textSecondary),
              const SizedBox(width: AmsSpace.s8),
              Text(doc, style: context.style(AmsText.label)),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          for (final p in version.plan)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AmsSpace.s2),
              child: Text(
                '${p.title}: ${p.minutes} daqiqa',
                style: context.style(
                  p.practice ? AmsText.bodySmallMedium : AmsText.bodySmall,
                  color: !p.practice
                      ? null
                      : p.minutes < minPractice
                      ? c.dangerText
                      : improved
                      ? c.successText
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Qayta ishlash (7-ekran) yoki rad etish formasi.
class _ReviewSendForm extends StatefulWidget {
  const _ReviewSendForm({
    required this.candidateId,
    required this.outcome,
    required this.scores,
    required this.user,
  });

  final String candidateId;
  final ReviewOutcome outcome;
  final Map<String, int> scores;
  final AppUser user;

  @override
  State<_ReviewSendForm> createState() => _ReviewSendFormState();
}

class _ReviewSendFormState extends State<_ReviewSendForm> {
  final _comment = TextEditingController();
  late final DateTime _now = GetIt.I<Clock>().now();
  late DateTime? _deadline = _now.dateOnly.add(
    const Duration(days: 3, hours: 18),
  );
  Map<String, String> _errors = const {};
  bool _busy = false;

  bool get _rework => widget.outcome == ReviewOutcome.rework;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<ReviewPracticalTask>()(
      widget.candidateId,
      scores: widget.scores,
      outcome: widget.outcome,
      comment: _comment.text,
      newDeadline: _rework ? _deadline : null,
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsTextField(
        key: const ValueKey('review-comment'),
        label: _rework ? 'Nimani tuzatish kerak' : 'Rad etish sababi',
        controller: _comment,
        maxLines: 4,
        minLines: 3,
        maxLength: 500,
        autofocus: true,
        helper: 'Majburiy, kamida $reviewCommentMinLength belgi',
        error: _errors[ReviewPracticalTask.commentField],
      ),
      if (_rework) ...[
        gap,
        DateTimeFields(
          label: 'Yangi muddat',
          value: _deadline,
          firstDate: _now.dateOnly,
          error: _errors[ReviewPracticalTask.deadlineField],
          onChanged: (d) => setState(() => _deadline = d),
        ),
      ],
      gap,
      AmsAlert(
        tone: _rework ? AmsTone.info : AmsTone.warning,
        title: _rework
            ? 'Nomzodga xabar boradi'
            : 'Yakuniy qarorni rahbar qabul qiladi',
        body: _rework
            ? 'Oldingi versiya va izoh tarixda saqlanadi.'
            : 'Bosqich "Rad etilgan" bo\'ladi va nomzod rahbar qaroriga '
                  "o'tadi.",
      ),
      const SizedBox(height: AmsSpace.s20),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AmsButton(
            label: 'Bekor qilish',
            variant: AmsButtonVariant.secondary,
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          ),
          const SizedBox(width: AmsSpace.s12),
          AmsButton(
            key: const ValueKey('review-send'),
            label: _rework ? 'Yuborish' : 'Rad etish',
            variant: _rework
                ? AmsButtonVariant.primary
                : AmsButtonVariant.danger,
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    ],
  );
}

// --------------------------------------------------------------- Demo dars

/// Qator 3, 9-ekran.
class DemoTab extends StatelessWidget {
  const DemoTab({super.key, required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  Widget build(BuildContext context) => SectionLoader<DemoLesson>(
    load: () => GetIt.I<GetDemoLesson>()(onboarding.id),
    emptyTitle: "Demo dars hali o'tkazilmagan",
    emptyMessage:
        'Rejaga ko\'ra '
        '${UzFormat.date(_stage(onboarding, StageType.demoLesson).dueDate)}. '
        "Amaliy topshiriq tasdiqlangandan keyin belgilanadi.",
    builder: (context, demo) =>
        _DemoReview(key: ValueKey(demo), onboarding: onboarding, demo: demo),
  );
}

class _DemoReview extends StatefulWidget {
  const _DemoReview({super.key, required this.onboarding, required this.demo});
  final CandidateOnboarding onboarding;
  final DemoLesson demo;

  @override
  State<_DemoReview> createState() => _DemoReviewState();
}

class _DemoReviewState extends State<_DemoReview> {
  late final Map<String, int> _scores = {...widget.demo.scores};
  late final _conclusion = TextEditingController(text: widget.demo.conclusion);
  late DemoRecommendation? _recommendation = widget.demo.recommendation;
  Map<String, String> _errors = const {};
  bool _busy = false;

  @override
  void dispose() {
    _conclusion.dispose();
    super.dispose();
  }

  StageProgress get _stageNow =>
      _stage(widget.onboarding, StageType.demoLesson);

  bool get _editable =>
      _canReview(context) &&
      !widget.demo.evaluated &&
      _stageNow.status == StageStatus.inReview;

  /// Nomzod va bo'lim bir vaqtda yangilanadi.
  Future<void> _reload() => Future.wait([
    refreshCandidate(context),
    context.read<SectionCubit<DemoLesson>>().load(silent: true),
  ]);

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<SubmitDemoEvaluation>()(
      widget.onboarding.id,
      DemoEvaluation(
        scores: _scores,
        conclusion: _conclusion.text,
        recommendation: _recommendation,
      ),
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
    showAmsToast(context, 'Xulosa rahbarga yuborildi');
    await _reload();
  }

  Future<void> _reschedule() async {
    final now = GetIt.I<Clock>().now();
    final user = context.read<SessionCubit>().user!;
    final at = await showAmsModal<DateTime>(
      context,
      title: 'Qayta demo belgilash',
      subtitle: widget.onboarding.candidate.fullName,
      width: 480,
      builder: (_) => _RescheduleForm(
        candidateId: widget.onboarding.id,
        now: now,
        user: user,
      ),
    );
    if (at == null || !mounted) return;
    showAmsToast(context, 'Demo dars ${UzFormat.dateTime(at)} ga belgilandi');
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final demo = widget.demo;
    final editable = _editable;
    final score = weightedScore(demo.criteria, _scores);
    final stage = _stageNow;

    final left = OnbPanel(
      title: 'Demo darsni baholash',
      trailing: AmsBadge(stage.status.label, tone: stage.status.tone),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stage.status == StageStatus.open) ...[
            AmsAlert(
              tone: AmsTone.info,
              title:
                  'Demo dars ${UzFormat.dateTime(demo.heldAt)} ga belgilangan',
              body: "Dars o'tgandan keyin baholanadi.",
            ),
            gap,
          ],
          CriteriaScores(
            criteria: demo.criteria,
            scores: _scores,
            error: _errors[SubmitDemoEvaluation.scoresField],
            onChanged: editable
                ? (id, s) => setState(() {
                    _scores[id] = s;
                    _errors = {..._errors}
                      ..remove(SubmitDemoEvaluation.scoresField);
                  })
                : null,
          ),
        ],
      ),
    );

    final passed = score != null && score >= demo.passScore;
    final result = OnbPanel(
      title: 'Natija',
      child: Row(
        children: [
          AmsRing(
            key: const ValueKey('demo-score'),
            value: (score ?? 0) / 100,
            size: 96,
            stroke: 9,
            label: score == null ? '–' : '$score',
            tone: score == null
                ? null
                : passed
                ? AmsTone.success
                : AmsTone.warning,
          ),
          const SizedBox(width: AmsSpace.s24),
          Expanded(
            child: Column(
              children: [
                KeyValueRow("O'tish bali", '${demo.passScore}'),
                KeyValueRow('Guruh', demo.groupLabel),
                KeyValueRow('Davomiyligi', '${demo.minutes} daqiqa'),
                KeyValueRow('Sana', UzFormat.dateTime(demo.heldAt)),
              ],
            ),
          ),
        ],
      ),
    );

    final conclusion = OnbPanel(
      title: 'Metodist xulosasi',
      child: editable
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AmsTextField(
                  key: const ValueKey('demo-conclusion'),
                  label: 'Xulosa',
                  controller: _conclusion,
                  maxLines: 4,
                  minLines: 3,
                  maxLength: 600,
                  helper: 'Rahbar va nomzodga ko\'rinadi',
                  error: _errors[SubmitDemoEvaluation.conclusionField],
                ),
                gap,
                AmsSelectField<DemoRecommendation>(
                  label: 'Tavsiya',
                  value: _recommendation,
                  options: DemoRecommendation.values,
                  optionLabel: (r) => r.label,
                  error: _errors[SubmitDemoEvaluation.recommendationField],
                  onChanged: (r) => setState(() => _recommendation = r),
                ),
                const SizedBox(height: AmsSpace.s20),
                Wrap(
                  spacing: AmsSpace.s8,
                  runSpacing: AmsSpace.s8,
                  alignment: WrapAlignment.end,
                  children: [
                    AmsButton(
                      label: 'Qayta demo belgilash',
                      variant: AmsButtonVariant.secondary,
                      onPressed: _busy ? null : _reschedule,
                    ),
                    AmsButton(
                      key: const ValueKey('demo-submit'),
                      label: 'Xulosani yuborish',
                      loading: _busy,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ],
            )
          : demo.evaluated
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(demo.conclusion!, style: context.style(AmsText.bodySmall)),
                const SizedBox(height: AmsSpace.s8),
                KeyValueRow('Tavsiya', demo.recommendation!.label),
                KeyValueRow('Metodist', demo.evaluatedBy!),
              ],
            )
          : const AmsAlert(
              tone: AmsTone.info,
              title: 'Xulosani metodist yozadi',
              body: 'Demo dars baholangach, xulosa rahbarga yuboriladi.',
            ),
    );

    return pairLayout(
      left,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [result, gap, conclusion],
      ),
      flexA: 1,
      flexB: 1,
    );
  }
}

class _RescheduleForm extends StatefulWidget {
  const _RescheduleForm({
    required this.candidateId,
    required this.now,
    required this.user,
  });

  final String candidateId;
  final DateTime now;
  final AppUser user;

  @override
  State<_RescheduleForm> createState() => _RescheduleFormState();
}

class _RescheduleFormState extends State<_RescheduleForm> {
  late DateTime? _at = widget.now.dateOnly.add(
    const Duration(days: 2, hours: 15),
  );
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await GetIt.I<RescheduleDemo>()(
      widget.candidateId,
      _at,
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final e = formErrors(f);
      setState(() => _error = e.fields[RescheduleDemo.dateField] ?? e.general);
    }, (_) => Navigator.of(context).pop(_at));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DateTimeFields(
        label: 'Yangi sana',
        value: _at,
        firstDate: widget.now.dateOnly,
        error: _error,
        onChanged: (d) => setState(() => _at = d),
      ),
      gap,
      const AmsAlert(
        tone: AmsTone.info,
        title: 'Joriy baholar tozalanadi',
        body: 'Nomzod va mentorga yangi sana haqida xabar boradi.',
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
          AmsButton(label: 'Belgilash', loading: _busy, onPressed: _submit),
        ],
      ),
    ],
  );
}
