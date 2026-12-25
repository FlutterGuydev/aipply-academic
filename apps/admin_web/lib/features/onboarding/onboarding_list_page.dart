import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../../widgets/section_loader.dart';
import '../shell/shell_cubit.dart';
import '../teachers/candidate_modal.dart';
import 'candidate_tab.dart';

/// Onbording manzillari: ro'yxat, dastur va nomzod sahifasi.
abstract final class OnboardingPaths {
  static final list = '${AdminModule.teachers.path}/onboarding';
  static final program = '$list/program';

  static String candidate(String id, {CandidateTab? tab}) =>
      '$list/$id${tab == null ? '' : '?tab=${tab.key}'}';
}

/// Nomzodlar ro'yxati (Qator 3, 1-ekran).
class OnboardingListPage extends StatelessWidget {
  const OnboardingListPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        SectionCubit<OnboardingOverview>(GetIt.I<GetOnboardingOverview>().call)
          ..load(),
    child:
        BlocBuilder<
          SectionCubit<OnboardingOverview>,
          SectionState<OnboardingOverview>
        >(
          builder: (context, s) => ListView(
            padding: const EdgeInsets.all(AmsSpace.s24),
            children: [
              _Header(
                program: switch (s) {
                  SectionLoaded(:final value) => value.program,
                  _ => null,
                },
              ),
              const SizedBox(height: AmsSpace.s20),
              switch (s) {
                SectionLoading() => const Column(
                  children: [
                    AmsSkeleton(height: 132),
                    SizedBox(height: AmsSpace.s16),
                    AmsSkeleton(height: 280),
                  ],
                ),
                SectionFailed(:final failure) => AmsStateView(
                  kind: failure is NetworkFailure
                      ? AmsStateKind.offline
                      : AmsStateKind.error,
                  title: "Ma'lumot yuklanmadi",
                  message: failure.message,
                  actionLabel: 'Qayta urinish',
                  onAction: () =>
                      context.read<SectionCubit<OnboardingOverview>>().load(),
                ),
                SectionLoaded(:final value) => _Body(overview: value),
              },
            ],
          ),
        ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.program});
  final OnboardingProgram? program;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final role = context.read<SessionCubit>().user!.role;
    final p = program;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: AmsSpace.s12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Onbording', style: context.style(AmsText.h1)),
            if (p != null)
              Text(
                '${p.settings.durationDays} kunlik dastur, versiya ${p.version}',
                style: context.style(AmsText.bodySmall, color: c.textSecondary),
              ),
          ],
        ),
        Wrap(
          spacing: AmsSpace.s12,
          children: [
            AmsButton(
              key: const ValueKey('onboarding-program'),
              label: role.canEditProgram ? 'Dasturni sozlash' : 'Dastur',
              icon: LucideIcons.settings,
              variant: AmsButtonVariant.secondary,
              onPressed: () => context.go(OnboardingPaths.program),
            ),
            if (role.canManageTeachers)
              AmsButton(
                label: "Nomzod qo'shish",
                icon: LucideIcons.plus,
                onPressed: () async {
                  final id = await showCandidateModal(context);
                  if (id != null && context.mounted) {
                    context.go(OnboardingPaths.candidate(id));
                  }
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _Body extends StatefulWidget {
  const _Body({required this.overview});
  final OnboardingOverview overview;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  CandidateStatus? _status;

  @override
  Widget build(BuildContext context) {
    final now = GetIt.I<Clock>().now();
    final o = widget.overview;
    final branchId = context.watch<ShellCubit>().state.branchId;
    final inBranch = [
      for (final c in o.candidates)
        if (branchId == null || c.candidate.branchId == branchId) c,
    ];
    final shown = [
      for (final c in inBranch)
        if (_status == null || c.statusAt(now) == _status) c,
    ];
    final review = o.awaitingReview;
    final decision = o.awaitingDecisionAt(now);
    final finals = o.inFinalStages;

    void open(CandidateOnboarding c, CandidateTab tab) =>
        context.go(OnboardingPaths.candidate(c.id, tab: tab));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cardRow([
          AmsKpiCard(
            label: 'Faol nomzodlar',
            value: '${o.candidates.length}',
            caption: finals == 0
                ? "Yakuniy bosqichda hech kim yo'q"
                : '$finals nafari yakuniy bosqichlarda',
            icon: LucideIcons.users,
            actionLabel: "Ro'yxatni ko'rish",
            onAction: () => setState(() => _status = null),
          ),
          AmsKpiCard(
            label: 'Tekshiruv kutmoqda',
            value: '${review.length}',
            caption: '2 ish kuni ichida',
            icon: LucideIcons.clipboardCheck,
            tone: AmsTone.accent,
            actionLabel: review.isEmpty ? null : 'Topshiriqni ochish',
            onAction: review.isEmpty
                ? null
                : () => open(
                    review.first,
                    CandidateTab.forStage(review.first.current!.stage.type),
                  ),
          ),
          AmsKpiCard(
            label: 'Yakuniy tasdiqda',
            value: '${decision.length}',
            caption: 'Rahbar qarori kerak',
            icon: LucideIcons.gavel,
            tone: AmsTone.warning,
            actionLabel: decision.isEmpty ? null : "Qarorga o'tish",
            onAction: decision.isEmpty
                ? null
                : () => open(decision.first, CandidateTab.decision),
          ),
          AmsKpiCard(
            label: "O'rtacha davomiylik",
            value: o.averageDays == null ? '–' : '${o.averageDays} kun',
            caption: 'Oxirgi ${o.recentDurations.length} nomzod',
            icon: LucideIcons.timer,
            tone: AmsTone.info,
            actionLabel: 'Hisobotni ochish',
            onAction: () => context.go(AdminModule.reports.path),
          ),
        ]),
        const SizedBox(height: AmsSpace.s20),
        _CandidatesPanel(
          all: inBranch,
          shown: shown,
          status: _status,
          now: now,
          onStatus: (s) => setState(() => _status = s),
          onOpen: (c) => open(c, CandidateTab.stages),
        ),
      ],
    );
  }
}

class _CandidatesPanel extends StatelessWidget {
  const _CandidatesPanel({
    required this.all,
    required this.shown,
    required this.status,
    required this.now,
    required this.onStatus,
    required this.onOpen,
  });

  final List<CandidateOnboarding> all;
  final List<CandidateOnboarding> shown;
  final CandidateStatus? status;
  final DateTime now;
  final ValueChanged<CandidateStatus?> onStatus;
  final ValueChanged<CandidateOnboarding> onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final present = {for (final x in all) x.statusAt(now)};
    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: AmsRadius.all(AmsRadius.card),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text('Nomzodlar', style: context.style(AmsText.h3)),
                ),
                AmsMenuButton<CandidateStatus>(
                  label: 'Holat',
                  value: status,
                  options: [
                    for (final s in CandidateStatus.values)
                      if (present.contains(s) || s == status) s,
                  ],
                  optionLabel: (s) => s.label,
                  onChanged: onStatus,
                ),
              ],
            ),
          ),
          if (all.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AmsSpace.s24),
              child: AmsStateView(
                kind: AmsStateKind.empty,
                title: "Hozir onbordingda nomzod yo'q",
                message: "Yangi nomzod qo'shilganda u shu yerda ko'rinadi.",
              ),
            )
          else if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AmsSpace.s24),
              child: AmsStateView(
                kind: AmsStateKind.empty,
                title: 'Bu holatda nomzod yo\'q',
                message: 'Filtrni olib tashlab, barcha nomzodlarni ko\'ring.',
                actionLabel: 'Filtrni tozalash',
                onAction: () => onStatus(null),
              ),
            )
          else
            AmsTable(
              minWidth: 980,
              columns: const [
                AmsColumn('Nomzod', flex: 5),
                AmsColumn('Bosqichlar', flex: 3),
                AmsColumn('Hozirgi bosqich', flex: 4),
                AmsColumn('Muddat', width: 110),
                AmsColumn('Mentor', flex: 3),
                AmsColumn('Holat', width: 150),
                AmsColumn('', width: 70),
              ],
              rowKeys: [for (final x in shown) ValueKey('candidate-${x.id}')],
              onRowTap: (i) => onOpen(shown[i]),
              rows: [for (final x in shown) _row(context, x)],
            ),
        ],
      ),
    );
  }

  List<Widget> _row(BuildContext context, CandidateOnboarding o) {
    final c = context.ams;
    final status = o.statusAt(now);
    final current = o.current;
    final late = o.delayDays(now) > 0;
    final t = o.candidate;
    return [
      Row(
        children: [
          AmsAvatar(t.initials, size: 32),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.style(AmsText.label),
                ),
                Text(
                  '${o.dayOf(now)}-kun, jami ${o.durationDays}',
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
      Row(
        children: [
          Expanded(
            child: AmsProgressBar(
              value: o.progress,
              tone: late ? AmsTone.warning : AmsTone.brand,
            ),
          ),
          const SizedBox(width: AmsSpace.s8),
          Text(
            '${o.approvedCount}/${o.stages.length}',
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
        ],
      ),
      Text(
        current == null
            ? 'Hammasi bajarilgan'
            : '${o.currentOrder}. ${current.stage.title}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.style(AmsText.bodySmall),
      ),
      Text(
        current == null ? '–' : UzFormat.date(current.dueDate),
        style: context.style(
          late ? AmsText.bodySmallMedium : AmsText.bodySmall,
          color: late ? c.dangerText : null,
        ),
      ),
      Text(
        o.mentorName ?? 'Biriktirilmagan',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.style(AmsText.bodySmall),
      ),
      AmsBadge(status.label, tone: status.tone),
      Text('Ochish', style: context.style(AmsText.label, color: c.brandText)),
    ];
  }
}
