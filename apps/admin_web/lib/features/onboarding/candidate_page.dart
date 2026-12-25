import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../shell/shell_cubit.dart';
import 'candidate_tab.dart';
import 'decision_tab.dart';
import 'onboarding_list_page.dart';
import 'onboarding_widgets.dart';
import 'progress_tabs.dart';
import 'review_tabs.dart';

typedef CandidateCubit = SectionCubit<CandidateOnboarding>;

/// Nomzod sahifasi (Qator 3, 3–13-ekran).
class CandidatePage extends StatelessWidget {
  const CandidatePage({
    super.key,
    required this.candidateId,
    required this.tab,
  });

  final String candidateId;
  final CandidateTab tab;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(candidateId),
    create: (_) =>
        CandidateCubit(() => GetIt.I<GetCandidateOnboarding>()(candidateId))
          ..load(),
    child: BlocBuilder<CandidateCubit, SectionState<CandidateOnboarding>>(
      builder: (context, s) {
        final now = GetIt.I<Clock>().now();
        return ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            OnboardingBreadcrumb(
              trail: switch (s) {
                SectionLoaded(:final value) when value.finalDecision == null =>
                  '. ${value.dayOf(now)}-kun, ${UzFormat.date(now)}',
                _ => '. ${UzFormat.date(now)}',
              },
            ),
            const SizedBox(height: AmsSpace.s8),
            ...switch (s) {
              SectionLoading() => const [
                AmsSkeleton(width: 260, height: 32),
                SizedBox(height: AmsSpace.s16),
                AmsSkeleton(height: 104),
                SizedBox(height: AmsSpace.s16),
                AmsSkeleton(height: 320),
              ],
              SectionFailed(:final failure) => [
                AmsStateView(
                  kind: failure is NotFoundFailure
                      ? AmsStateKind.empty
                      : AmsStateKind.error,
                  title: failure is NotFoundFailure
                      ? 'Nomzod topilmadi'
                      : "Ma'lumot yuklanmadi",
                  message: failure is NotFoundFailure
                      ? "Nomzod onbordingda emas yoki havola noto'g'ri."
                      : failure.message,
                  actionLabel: failure is NotFoundFailure
                      ? "Ro'yxatga qaytish"
                      : 'Qayta urinish',
                  onAction: failure is NotFoundFailure
                      ? () => context.go(OnboardingPaths.list)
                      : () => context.read<CandidateCubit>().load(),
                ),
              ],
              SectionLoaded(:final value) => [
                Text(
                  value.candidate.fullName,
                  style: context.style(AmsText.h1),
                ),
                const SizedBox(height: AmsSpace.s16),
                _ProfileCard(onboarding: value),
                const SizedBox(height: AmsSpace.s16),
                AmsTabBar(
                  tabs: [for (final t in CandidateTab.values) t.label],
                  index: tab.index,
                  onChanged: (i) => context.go(
                    OnboardingPaths.candidate(
                      candidateId,
                      tab: CandidateTab.values[i],
                    ),
                  ),
                ),
                const SizedBox(height: AmsSpace.s20),
                KeyedSubtree(
                  key: ValueKey(tab),
                  child: switch (tab) {
                    CandidateTab.stages => StagesTab(onboarding: value),
                    CandidateTab.videos => VideosTab(onboarding: value),
                    CandidateTab.test => TestTab(onboarding: value),
                    CandidateTab.practical => PracticalTab(onboarding: value),
                    CandidateTab.demo => DemoTab(onboarding: value),
                    CandidateTab.decision => DecisionTab(onboarding: value),
                  },
                ),
              ],
            },
          ],
        );
      },
    ),
  );
}

/// Amal bajarilgandan keyin nomzod ma'lumotini jimgina yangilaydi.
Future<void> refreshCandidate(BuildContext context) =>
    context.read<CandidateCubit>().load(silent: true);

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final t = onboarding.candidate;
    final branch =
        context
            .read<ShellCubit>()
            .state
            .branches
            .where((b) => b.id == t.branchId)
            .firstOrNull
            ?.name ??
        t.branchId;
    final caption = [
      branch,
      ...t.directions,
      'Mentori: ${onboarding.mentorName ?? 'biriktirilmagan'}',
    ].join('. ');

    Widget dateBlock(String label, DateTime d) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.style(AmsText.caption, color: c.textSecondary),
        ),
        Text(UzFormat.date(d), style: context.style(AmsText.bodySmallMedium)),
      ],
    );

    return AmsCard(
      padding: const EdgeInsets.all(AmsSpace.s20),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: AmsSpace.s16,
        spacing: AmsSpace.s24,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AmsAvatar(t.initials, size: 64),
              const SizedBox(width: AmsSpace.s16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AmsSpace.s8,
                      runSpacing: AmsSpace.s4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(t.fullName, style: context.style(AmsText.h3)),
                        AmsBadge(
                          t.status.label,
                          key: const ValueKey('candidate-status'),
                          tone: t.status.tone,
                        ),
                        AmsBadge(t.level.label, tone: AmsTone.brand),
                      ],
                    ),
                    const SizedBox(height: AmsSpace.s4),
                    Text(
                      caption,
                      style: context.style(
                        AmsText.bodySmall,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: AmsSpace.s32,
            children: [
              dateBlock('Boshlangan', onboarding.startDate),
              dateBlock('Yakuniy muddat', onboarding.deadline),
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- Bosqichlar

class StagesTab extends StatelessWidget {
  const StagesTab({super.key, required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  Widget build(BuildContext context) {
    final o = onboarding;
    return pairLayout(
      OnbPanel(
        title:
            '${o.stages.length} bosqichdan ${o.approvedCount} tasi '
            'tasdiqlangan',
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Column(
          children: [
            for (final (i, s) in o.stages.indexed)
              _StageTile(
                order: i + 1,
                progress: s,
                isCurrent: identical(s, o.current),
                onTap: () => context.go(
                  OnboardingPaths.candidate(
                    o.id,
                    tab: CandidateTab.forStage(s.stage.type),
                  ),
                ),
              ),
          ],
        ),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ProcessPanel(onboarding: o),
          gap,
          _MentorPanel(onboarding: o),
        ],
      ),
    );
  }
}

class _StageTile extends StatelessWidget {
  const _StageTile({
    required this.order,
    required this.progress,
    required this.isCurrent,
    required this.onTap,
  });

  final int order;
  final StageProgress progress;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final s = progress.status;
    final subtitle = switch (s) {
      StageStatus.approved when progress.completedAt != null =>
        'Tasdiqlangan, ${UzFormat.date(progress.completedAt!)}',
      StageStatus.approved => 'Tasdiqlangan',
      StageStatus.open =>
        'Hozirgi bosqich, muddat '
            '${UzFormat.date(progress.dueDate)}',
      StageStatus.inReview => 'Tekshiruvda',
      StageStatus.rework =>
        'Qayta ishlash, muddat '
            '${UzFormat.dateTime(progress.dueDate)}',
      StageStatus.rejected => 'Rad etilgan, rahbar qarori kutilmoqda',
      StageStatus.locked => 'Oldingi bosqichdan keyin ochiladi',
    };
    return Container(
      key: ValueKey('stage-row-$order'),
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: isCurrent ? c.brandSubtle : null,
        borderRadius: AmsRadius.all(AmsRadius.control),
      ),
      child: AmsListRow(
        icon: s.icon,
        iconTone: s.tone,
        dense: true,
        title: '$order. ${progress.stage.title}',
        subtitle: subtitle,
        badge: AmsBadge(s.label, tone: s.tone),
        onTap: onTap,
      ),
    );
  }
}

class _ProcessPanel extends StatelessWidget {
  const _ProcessPanel({required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final now = GetIt.I<Clock>().now();
    final o = onboarding;
    final delay = o.delayDays(now);
    final percent = (o.progress * 100).round();
    return OnbPanel(
      title: 'Jarayon',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bajarildi',
                  style: context.style(
                    AmsText.bodySmall,
                    color: c.textSecondary,
                  ),
                ),
              ),
              Text('$percent%', style: context.style(AmsText.label)),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          AmsProgressBar(
            value: o.progress,
            tone: delay > 0 ? AmsTone.warning : AmsTone.brand,
          ),
          const SizedBox(height: AmsSpace.s8),
          KeyValueRow(
            'Rejadan',
            delay == 0 ? "Kechikish yo'q" : '$delay kun kechikish',
            valueColor: delay > 0 ? c.dangerText : null,
          ),
          KeyValueRow(
            'Oxirgi faollik',
            o.lastActivity == null
                ? "Hali yo'q"
                : UzFormat.stamp(now, o.lastActivity!),
          ),
          KeyValueRow('Dastur versiyasi', '${o.programVersion}'),
        ],
      ),
    );
  }
}

class _MentorPanel extends StatelessWidget {
  const _MentorPanel({required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final o = onboarding;
    final user = context.read<SessionCubit>().user!;
    final name = o.mentorName;
    return OnbPanel(
      title: 'Mentor',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AmsAvatar(
                name == null
                    ? '–'
                    : name.split(' ').map((p) => p[0]).take(2).join(),
                size: 40,
              ),
              const SizedBox(width: AmsSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name ?? 'Biriktirilmagan',
                      style: context.style(AmsText.label),
                    ),
                    if (o.mentorLevel != null)
                      Text(
                        o.mentorLevel!.label,
                        style: context.style(
                          AmsText.caption,
                          color: c.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (user.role.canChangeCandidateMentor &&
              o.finalDecision == null) ...[
            const SizedBox(height: AmsSpace.s16),
            AmsButton(
              key: const ValueKey('mentor-change'),
              label: name == null
                  ? 'Mentor biriktirish'
                  : 'Mentorni almashtirish',
              variant: AmsButtonVariant.secondary,
              expand: true,
              onPressed: () => _change(context),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _change(BuildContext context) async {
    final options = await GetIt.I<GetTeacherFormOptions>()();
    if (!context.mounted) return;
    final mentors = options.valueOrNull?.mentors;
    if (mentors == null) {
      showAmsToast(context, options.failureOrNull!.message, success: false);
      return;
    }
    final picked = await showAmsModal<String>(
      context,
      title: 'Mentorni almashtirish',
      subtitle: onboarding.candidate.fullName,
      width: 480,
      builder: (_) => _MentorPicker(
        mentors: mentors,
        current: onboarding.candidate.mentorId,
      ),
    );
    if (picked == null || !context.mounted) return;
    final r = await GetIt.I<ChangeCandidateMentor>()(
      onboarding,
      picked,
      by: context.read<SessionCubit>().user!,
    );
    if (!context.mounted) return;
    r.fold(
      (f) => showAmsToast(context, f.message, success: false),
      (c) => showAmsToast(context, 'Mentor almashtirildi: ${c.mentorName}'),
    );
    await refreshCandidate(context);
  }
}

class _MentorPicker extends StatefulWidget {
  const _MentorPicker({required this.mentors, required this.current});
  final List<MentorOption> mentors;
  final String? current;

  @override
  State<_MentorPicker> createState() => _MentorPickerState();
}

class _MentorPickerState extends State<_MentorPicker> {
  late String? _value = widget.current;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsSelectField<String>(
        label: 'Yangi mentor',
        value: _value,
        options: [for (final m in widget.mentors) m.id],
        optionLabel: (id) {
          final m = widget.mentors.firstWhere((m) => m.id == id);
          return m.candidateCount == 0
              ? m.name
              : '${m.name} — ${m.candidateCount} nomzodi bor';
        },
        onChanged: (v) => setState(() => _value = v),
      ),
      const SizedBox(height: AmsSpace.s12),
      const AmsAlert(
        tone: AmsTone.info,
        title: 'Nomzod va mentorga xabar boradi',
        body: "Almashtirish faoliyat tarixiga yoziladi.",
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
            label: 'Saqlash',
            onPressed: _value == null || _value == widget.current
                ? null
                : () => Navigator.of(context).pop(_value),
          ),
        ],
      ),
    ],
  );
}
