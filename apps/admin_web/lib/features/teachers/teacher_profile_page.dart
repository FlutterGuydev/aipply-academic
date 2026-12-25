import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../onboarding/onboarding_list_page.dart';
import '../shell/shell_cubit.dart';
import '../tasks/create_task_modal.dart';
import 'edit_profile_drawer.dart';
import 'profile_tabs.dart';
import 'teacher_profile_cubit.dart';
import 'teachers_list_page.dart';
import '../rating/engagement_widgets.dart' show EngagementBadges;

/// Profil bo'limlari. [key] — manzildagi `?tab=` qiymati.
enum ProfileTab {
  overview('umumiy', 'Umumiy'),
  workload('yuklama', 'Yuklama'),
  kpi('kpi', 'KPI'),
  evaluations('baholash', 'Baholash'),
  development('rivojlanish', 'Rivojlanish'),
  levels('daraja', 'Daraja tarixi'),
  activity('faoliyat', 'Faoliyat');

  const ProfileTab(this.key, this.label);
  final String key;
  final String label;

  static ProfileTab parse(String? key) =>
      values.where((t) => t.key == key).firstOrNull ?? overview;
}

/// Ustoz profili (Qator 2: 5–13-ekranlar).
class TeacherProfilePage extends StatelessWidget {
  const TeacherProfilePage({
    super.key,
    required this.teacherId,
    required this.tab,
  });

  final String teacherId;
  final ProfileTab tab;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(teacherId),
    create: (_) => TeacherProfileCubit(GetIt.I(), teacherId)..load(),
    child: BlocBuilder<TeacherProfileCubit, TeacherProfileState>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          const _Breadcrumb(),
          const SizedBox(height: AmsSpace.s8),
          ...switch (s) {
            ProfileLoading() => const [_Skeleton()],
            ProfileFailed(:final failure) => [
              AmsStateView(
                kind: switch (failure) {
                  NotFoundFailure() => AmsStateKind.empty,
                  NetworkFailure() => AmsStateKind.offline,
                  _ => AmsStateKind.error,
                },
                title: failure is NotFoundFailure
                    ? 'Ustoz topilmadi'
                    : "Ma'lumot yuklanmadi",
                message: failure is NotFoundFailure
                    ? "Profil o'chirilgan yoki havola noto'g'ri."
                    : failure.message,
                actionLabel: failure is NotFoundFailure
                    ? "Ro'yxatga qaytish"
                    : 'Qayta urinish',
                onAction: failure is NotFoundFailure
                    ? () => context.go(AdminModule.teachers.path)
                    : context.read<TeacherProfileCubit>().load,
              ),
            ],
            ProfileLoaded(:final profile) => [
              _Header(profile: profile),
              const SizedBox(height: AmsSpace.s16),
              _ProfileCard(profile: profile),
              const SizedBox(height: AmsSpace.s16),
              AmsTabBar(
                tabs: [for (final t in ProfileTab.values) t.label],
                index: tab.index,
                onChanged: (i) => context.go(
                  teacherPath(teacherId, tab: ProfileTab.values[i].key),
                ),
              ),
              const SizedBox(height: AmsSpace.s20),
              KeyedSubtree(
                key: ValueKey('${tab.key}-${profile.hashCode}'),
                child: switch (tab) {
                  ProfileTab.overview => OverviewTab(profile: profile),
                  ProfileTab.workload => WorkloadTab(profile: profile),
                  ProfileTab.kpi => KpiTab(profile: profile),
                  ProfileTab.evaluations => EvaluationsTab(profile: profile),
                  ProfileTab.development => DevelopmentTab(profile: profile),
                  ProfileTab.levels => LevelPathTab(profile: profile),
                  ProfileTab.activity => ActivityTab(profile: profile),
                },
              ),
            ],
          },
        ],
      ),
    ),
  );
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb();

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Row(
      children: [
        InkWell(
          onTap: () => context.go(AdminModule.teachers.path),
          child: Text(
            'Ustozlar',
            style: context.style(AmsText.bodySmallMedium, color: c.brandText),
          ),
        ),
        Text(
          '  /  Profil',
          style: context.style(AmsText.bodySmall, color: c.textSecondary),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profile});
  final TeacherProfile profile;

  @override
  Widget build(BuildContext context) {
    final canManage = context.read<SessionCubit>().user!.role.canManageTeachers;
    final onboarding = profile.summary.status == TeacherStatus.onboarding;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: AmsSpace.s12,
      children: [
        Wrap(
          spacing: AmsSpace.s12,
          runSpacing: AmsSpace.s4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(profile.summary.fullName, style: context.style(AmsText.h1)),
            // O'quvchi bahosi va oy tangasi (Reyting va tangalar moduli).
            EngagementBadges(teacherId: profile.summary.id),
          ],
        ),
        if (canManage || onboarding)
          Wrap(
            spacing: AmsSpace.s12,
            children: [
              if (onboarding)
                AmsButton(
                  key: const ValueKey('profile-onboarding'),
                  label: 'Onbording jarayoni',
                  icon: LucideIcons.listChecks,
                  variant: AmsButtonVariant.secondary,
                  onPressed: () =>
                      context.go(OnboardingPaths.candidate(profile.summary.id)),
                ),
              if (canManage) ...[
                AmsButton(
                  key: const ValueKey('profile-edit'),
                  label: 'Tahrirlash',
                  icon: LucideIcons.pencil,
                  variant: AmsButtonVariant.secondary,
                  onPressed: () => _edit(context),
                ),
                AmsButton(
                  key: const ValueKey('profile-assign-task'),
                  label: 'Vazifa berish',
                  icon: LucideIcons.plus,
                  onPressed: () => _assignTask(context),
                ),
              ],
            ],
          ),
      ],
    );
  }

  Future<void> _assignTask(BuildContext context) async {
    final n = await showCreateTaskModal(context, teacherId: profile.id);
    if (n == null || !context.mounted) return;
    showAmsToast(
      context,
      n == 1 ? 'Vazifa berildi' : 'Vazifa $n ta ustozga berildi',
    );
  }

  Future<void> _edit(BuildContext context) async {
    final update = await showEditProfileDrawer(context, profile);
    if (update == null || !context.mounted) return;
    await context.read<TeacherProfileCubit>().load(silent: true);
    if (!context.mounted) return;
    showAmsToast(
      context,
      update.limitPendingApproval
          ? 'Profil saqlandi. Haftalik chegara akademik rahbar '
                "tasdig'idan keyin o'zgaradi"
          : 'Profil saqlandi',
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile});
  final TeacherProfile profile;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final t = profile.summary;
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
      '${UzFormat.date(profile.levelSince)} dan shu darajada',
      branch,
      if (profile.mentorName != null) 'Mentori: ${profile.mentorName}',
    ].join('. ');
    final pending = profile.pendingLimitHours;

    final phone = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Telefon',
          style: context.style(AmsText.caption, color: c.textSecondary),
        ),
        Text(t.phone.masked, style: context.style(AmsText.bodySmallMedium)),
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
                        AmsBadge(t.status.label, tone: t.status.tone),
                        AmsBadge(t.level.label, tone: AmsTone.brand),
                      ],
                    ),
                    const SizedBox(height: AmsSpace.s4),
                    Text(
                      '$caption.',
                      style: context.style(
                        AmsText.bodySmall,
                        color: c.textSecondary,
                      ),
                    ),
                    if (pending != null) ...[
                      const SizedBox(height: AmsSpace.s8),
                      AmsBadge(
                        'Haftalik chegara ${UzFormat.hours(pending)} soat — '
                        'tasdiq kutmoqda',
                        tone: AmsTone.warning,
                        icon: LucideIcons.clock,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          phone,
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AmsSkeleton(width: 260, height: 32),
      SizedBox(height: AmsSpace.s16),
      AmsSkeleton(height: 104),
      SizedBox(height: AmsSpace.s16),
      AmsSkeleton(height: 40),
      SizedBox(height: AmsSpace.s20),
      AmsSkeleton(height: 220),
    ],
  );
}
