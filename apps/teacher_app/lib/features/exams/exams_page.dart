import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../growth/growth_widgets.dart';

/// "Imtihon va loyiha" (TZ 3-bo'lim): qoidalar, urinishlar, keyingi sana,
/// loyiha brifi, bosqichlar va natijani yuborish.
class ExamsPage extends StatefulWidget {
  const ExamsPage({super.key});

  @override
  State<ExamsPage> createState() => _ExamsPageState();
}

class _ExamsPageState extends State<ExamsPage> {
  late final AppUser _user = context.read<SessionCubit>().user!;
  Result<TeacherExamStatus>? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await GetIt.I<GetTeacherExamStatus>()(_user.id);
    if (mounted) setState(() => _status = r);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Imtihon va loyiha'),
        leading: IconButton(
          tooltip: 'Orqaga',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        shape: Border(bottom: BorderSide(color: c.borderDefault)),
      ),
      body: switch (_status) {
        null => const Center(child: CircularProgressIndicator()),
        final r when r.failureOrNull is NotFoundFailure => const Padding(
          padding: EdgeInsets.all(AmsSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AmsStateView(
                kind: AmsStateKind.empty,
                title: "Bu etapda imtihon yo'q",
                message:
                    "Imtihon O'qituvchi etapidan boshlab har 2 oyda olinadi.",
              ),
              growthGap,
              _PolicyCard(),
            ],
          ),
        ),
        final r when r.failureOrNull != null => Padding(
          padding: const EdgeInsets.all(AmsSpace.s16),
          child: AmsStateView(
            kind: AmsStateKind.error,
            title: "Ma'lumot yuklanmadi",
            message: r.failureOrNull!.message,
            actionLabel: 'Qayta urinish',
            onAction: _load,
          ),
        ),
        final r => GrowthList(
          onRefresh: _load,
          children: _content(r.valueOrNull!),
        ),
      },
    );
  }

  List<Widget> _content(TeacherExamStatus s) {
    final el = s.eligibility;
    final next = s.level.next;
    final upcoming = s.upcoming;
    return [
      GrowthSection(
        title: next == null
            ? s.level.title
            : '${s.level.title} → ${next.title}',
        trailing: AmsBadge(el.state.label, tone: el.state.tone),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GrowthIconLine(icon: LucideIcons.calendarClock, text: el.summary),
            const SizedBox(height: AmsSpace.s6),
            GrowthIconLine(
              icon: LucideIcons.repeat,
              text:
                  '${el.attemptsLabel} (6 oylik davr '
                  '${el.windowEnd == null ? '' : '${UzFormat.date(el.windowEnd!)} gacha'})',
            ),
            if (upcoming != null) ...[
              const SizedBox(height: AmsSpace.s12),
              AmsAlert(
                tone: AmsTone.info,
                title: 'Imtihon: ${UzFormat.dateTime(upcoming.scheduledAt)}',
                body:
                    '${upcoming.format.label}. Imtihon oluvchi: '
                    '${upcoming.examinerName}.',
              ),
            ],
            if (s.readyForNext) ...[
              const SizedBox(height: AmsSpace.s12),
              AmsAlert(
                tone: AmsTone.success,
                title: 'Keyingi etapga tayyorsiz',
                body: next == null
                    ? null
                    : '${next.title} etapiga o\'tish bo\'yicha qaror '
                          'rahbariyatda.',
              ),
            ] else if (s.examPassed && s.projectRequired) ...[
              const SizedBox(height: AmsSpace.s12),
              const AmsAlert(
                tone: AmsTone.warning,
                title: "Imtihondan o'tdingiz",
                body: 'Keyingi etapga o\'tish uchun loyiha qabul qilinishi kerak.',
              ),
            ],
          ],
        ),
      ),
      growthGap,
      if (s.projectRequired) ...[
        _ProjectCard(status: s, user: _user, onChanged: _load),
        growthGap,
      ],
      GrowthSection(
        title: 'Urinishlar',
        child: s.completed.isEmpty
            ? Text(
                "Hali imtihon topshirilmagan.",
                style: context.style(
                  AmsText.bodySmall,
                  color: context.ams.textSecondary,
                ),
              )
            : Column(
                children: [
                  for (final (i, e) in s.completed.indexed)
                    _AttemptTile(number: i + 1, exam: e),
                ],
              ),
      ),
      growthGap,
      const _PolicyCard(),
    ];
  }
}

class _AttemptTile extends StatelessWidget {
  const _AttemptTile({required this.number, required this.exam});
  final int number;
  final StageExam exam;

  @override
  Widget build(BuildContext context) {
    final a = exam.attempt!;
    return Padding(
      key: ValueKey('attempt-${exam.id}'),
      padding: const EdgeInsets.symmetric(vertical: AmsSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$number-urinish · ${UzFormat.date(a.takenAt)}',
                  style: context.style(AmsText.bodySmallMedium),
                ),
              ),
              Text(a.scoreLabel, style: context.style(AmsText.bodySmallMedium)),
              const SizedBox(width: AmsSpace.s8),
              AmsBadge(a.verdict, tone: a.tone),
            ],
          ),
          if (a.comment case final text?)
            Padding(
              padding: const EdgeInsets.only(top: AmsSpace.s4),
              child: Text(
                '${a.examinerName}: $text',
                style: context.style(
                  AmsText.caption,
                  color: context.ams.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard();

  static const _rules = [
    "Imtihon O'qituvchi etapidan boshlab har 2 oyda olinadi.",
    '6 oylik davrda 3 ta urinish bor.',
    "1-urinishdan o'tmasangiz, 2-urinish ertasi kuni.",
    "2-urinishdan ham o'tmasangiz, 3-urinish 2 oydan keyin.",
    '3 urinish ishlatilsa, yangi davr (6 oy) boshlanguncha kutiladi.',
    "O'qituvchi → Master va Master → Diktator o'tishida katta loyiha "
        '(taxminan 1 oy) ham qabul qilinishi kerak.',
  ];

  @override
  Widget build(BuildContext context) => GrowthSection(
    title: 'Qoidalar',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final r in _rules)
          Padding(
            padding: const EdgeInsets.only(bottom: AmsSpace.s6),
            child: GrowthIconLine(icon: LucideIcons.dot, text: r),
          ),
      ],
    ),
  );
}

/// Loyiha: taklif formasi yoki brif, bosqichlar va natija yuborish.
class _ProjectCard extends StatefulWidget {
  const _ProjectCard({
    required this.status,
    required this.user,
    required this.onChanged,
  });

  final TeacherExamStatus status;
  final AppUser user;
  final Future<void> Function() onChanged;

  @override
  State<_ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends State<_ProjectCard> {
  final _title = TextEditingController();
  final _brief = TextEditingController();
  final _link = TextEditingController();
  final _note = TextEditingController();
  Map<String, String> _errors = const {};
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _brief.dispose();
    _link.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<Result<StageProject>> Function() action,
    String success,
  ) async {
    setState(() => _busy = true);
    final r = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r.failureOrNull) {
      case InvalidFormFailure(:final fields):
        setState(
          () => _errors = {
            for (final e in fields.entries)
              e.key: fieldErrorText(e.key, e.value),
          },
        );
      case final f?:
        showAmsToast(context, f.message, success: false);
      case null:
        setState(() => _errors = const {});
        showAmsToast(context, success);
        await widget.onChanged();
    }
  }

  void _propose() => _run(
    () => GetIt.I<CreateStageProject>()(
      NewStageProject(
        teacherId: widget.user.id,
        title: _title.text,
        brief: _brief.text,
      ),
      proposal: true,
      by: widget.user,
    ),
    'Taklif yuborildi',
  );

  void _submit(StageProject p) => _run(
    () => GetIt.I<SubmitStageProject>()(
      p.id,
      link: _link.text,
      note: _note.text,
      by: widget.user,
    ),
    'Loyiha tekshiruvga yuborildi',
  );

  void _toggle(StageProject p, int i, bool done) => _run(
    () =>
        GetIt.I<ToggleProjectMilestone>()(p.id, i, done: done, by: widget.user),
    done ? 'Bosqich bajarildi' : 'Belgi olib tashlandi',
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.status.project;
    final c = context.ams;
    if (p == null) {
      return GrowthSection(
        title: 'Loyiha',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Keyingi etapga o'tish uchun katta loyiha kerak (taxminan "
              "1 oy). Mavzuni o'zingiz taklif qiling yoki rahbariyat beradi.",
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
            const SizedBox(height: AmsSpace.s12),
            AmsTextField(
              key: const ValueKey('project-title'),
              label: 'Mavzu',
              hint: "Masalan: Excel bo'yicha amaliy keyslar to'plami",
              controller: _title,
              density: AmsDensity.mobile,
              error: _errors[CreateStageProject.titleField],
            ),
            const SizedBox(height: AmsSpace.s12),
            AmsTextField(
              key: const ValueKey('project-brief'),
              label: 'Tavsif',
              hint: 'Nima qilinadi va natija qanday bo\'ladi',
              controller: _brief,
              density: AmsDensity.mobile,
              minLines: 3,
              maxLines: 6,
              error: _errors[CreateStageProject.briefField],
            ),
            const SizedBox(height: AmsSpace.s12),
            AmsButton(
              key: const ValueKey('project-propose'),
              label: 'Taklif yuborish',
              icon: LucideIcons.send,
              density: AmsDensity.mobile,
              expand: true,
              loading: _busy,
              onPressed: _busy ? null : _propose,
            ),
          ],
        ),
      );
    }
    return GrowthSection(
      title: 'Loyiha',
      trailing: AmsBadge(p.status.label, tone: p.status.tone),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(p.title, style: context.style(AmsText.bodySmallMedium)),
          const SizedBox(height: AmsSpace.s4),
          Text(
            p.brief,
            style: context.style(AmsText.bodySmall, color: c.textSecondary),
          ),
          if (p.deadline case final d?) ...[
            const SizedBox(height: AmsSpace.s8),
            GrowthIconLine(
              icon: LucideIcons.calendarDays,
              text: 'Muddat: ${UzFormat.date(d)}',
            ),
          ],
          if (p.milestones.isNotEmpty) ...[
            const SizedBox(height: AmsSpace.s12),
            Text(
              'Bosqichlar: ${p.milestones.length} tadan ${p.milestonesDone} tasi',
              style: context.style(AmsText.label),
            ),
            for (final (i, m) in p.milestones.indexed)
              Padding(
                key: ValueKey('project-ms-$i'),
                padding: const EdgeInsets.only(top: AmsSpace.s6),
                child: p.status.canSubmit
                    ? AmsCheckbox(
                        label: '${m.title} · ${UzFormat.date(m.due)}',
                        value: m.done,
                        onChanged: (v) => _toggle(p, i, v),
                      )
                    : GrowthIconLine(
                        icon: m.done
                            ? LucideIcons.circleCheck
                            : LucideIcons.circle,
                        text: '${m.title} · ${UzFormat.date(m.due)}',
                      ),
              ),
          ],
          if (p.status == ProjectStatus.returned &&
              p.reviewComment != null) ...[
            const SizedBox(height: AmsSpace.s12),
            AmsAlert(
              tone: AmsTone.danger,
              title: 'Qayta ishlashga qaytarildi',
              body: p.reviewComment,
            ),
          ],
          if (p.status == ProjectStatus.proposed) ...[
            const SizedBox(height: AmsSpace.s12),
            const AmsAlert(
              tone: AmsTone.info,
              title: 'Mavzu tasdiqni kutmoqda',
              body: 'Rahbariyat tasdiqlab, muddat belgilaydi.',
            ),
          ],
          if (p.status == ProjectStatus.submitted) ...[
            const SizedBox(height: AmsSpace.s12),
            AmsAlert(
              tone: AmsTone.accent,
              title: 'Natija tekshiruvda',
              body: p.resultLink,
            ),
          ],
          if (p.status.canSubmit) ...[
            const SizedBox(height: AmsSpace.s16),
            AmsTextField(
              key: const ValueKey('project-link'),
              label: 'Natija havolasi',
              hint: 'https://drive.google.com/…',
              controller: _link,
              density: AmsDensity.mobile,
              keyboardType: TextInputType.url,
              error: _errors[SubmitStageProject.linkField],
            ),
            const SizedBox(height: AmsSpace.s12),
            AmsTextField(
              key: const ValueKey('project-note'),
              label: 'Izoh',
              hint: 'Nima qilindi, qayerda joylangan',
              controller: _note,
              density: AmsDensity.mobile,
              minLines: 2,
              maxLines: 5,
              error: _errors[SubmitStageProject.noteField],
            ),
            const SizedBox(height: AmsSpace.s12),
            AmsButton(
              key: const ValueKey('project-submit'),
              label: 'Natijani yuborish',
              icon: LucideIcons.send,
              density: AmsDensity.mobile,
              expand: true,
              loading: _busy,
              onPressed: _busy ? null : () => _submit(p),
            ),
          ],
        ],
      ),
    );
  }
}
