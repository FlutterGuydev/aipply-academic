import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../schedule/lesson_sheet.dart';
import '../shared/load_cubit.dart';
import '../tasks/tasks_page.dart';
import 'announcement_sheet.dart';
import 'home_cubit.dart';
import 'home_widgets.dart';
import 'sections/career_home.dart';
import 'sections/exams_home.dart';
import 'sections/content_home.dart';
import 'sections/engagement_home.dart';

/// Bosh sahifa: ustoz ilovani ochganda hozir nima qilish kerakligini darhol biladi.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<SessionCubit>().user!;
    return BlocProvider(
      create: (_) => HomeCubit(GetIt.I(), GetIt.I(), user)..load(),
      // Vazifa boshlangan yoki topshirilgan bo'lsa — Bosh sahifa ham yangilanadi.
      child: BlocListener<TaskBoardCubit, Load<TaskBoard>>(
        listenWhen: (a, b) => a is Loaded && b is Loaded,
        listener: (context, _) => context.read<HomeCubit>().load(),
        child: const _HomeView(),
      ),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) => switch (state) {
          HomeLoading() => const HomeSkeleton(),
          HomeFailed(:final failure) => _Failed(failure: failure),
          HomeLoaded(:final home, :final now) => RefreshIndicator(
            onRefresh: () => context.read<HomeCubit>().load(),
            child: _HomeContent(home: home, now: now),
          ),
        },
      ),
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.failure});
  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final offline = failure is NetworkFailure;
    return Padding(
      padding: const EdgeInsets.all(AmsSpace.s16),
      child: Center(
        child: AmsStateView(
          kind: offline ? AmsStateKind.offline : AmsStateKind.error,
          title: offline ? "Internet yo'q" : "Ma'lumot yuklanmadi",
          message: failure.message,
          actionLabel: offline ? 'Qayta ulanish' : 'Qayta urinish',
          onAction: () => context.read<HomeCubit>().load(),
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.home, required this.now});

  final TeacherHome home;
  final DateTime now;

  static const _gap = SizedBox(height: AmsSpace.s24);
  static const _small = SizedBox(height: AmsSpace.s12);

  @override
  Widget build(BuildContext context) {
    // Muddat o'z sahifasini ochadi: dars sahifalari ustiga ochiladi va
    // qaytgach Bosh sahifa yangilanadi; bo'limlar tab orqali almashadi.
    Future<void> openDeadline(UpcomingDeadline d) async {
      final target = d.targetId;
      final push = switch (d.kind) {
        DeadlineKind.preparation when target != null => Routes.lessonPrep(
          target,
        ),
        DeadlineKind.report when target != null => Routes.lessonReport(target),
        _ => null,
      };
      if (push == null) {
        context.go(switch (d.kind) {
          DeadlineKind.development => Routes.growth,
          _ when target != null => Routes.task(target),
          _ => Routes.tasks,
        });
        return;
      }
      final cubit = context.read<HomeCubit>();
      await context.push(push);
      await cubit.load();
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AmsSpace.s16,
        AmsSpace.s12,
        AmsSpace.s16,
        AmsSpace.s32,
      ),
      children: [
        HomeHeader(
          greeting: '${UzFormat.greeting(now)}, ${home.user.firstName}',
          date: UzFormat.dayHeader(now),
          initials: home.user.initials,
          hasUnread: home.unreadNotifications > 0,
          onNotifications: () => context.push(Routes.notifications),
          onProfile: () =>
              StatefulNavigationShell.maybeOf(context)?.goBranch(4),
        ),
        _small,
        AmsCard(
          onTap: () => StatefulNavigationShell.maybeOf(context)?.goBranch(3),
          padding: const EdgeInsets.symmetric(
            horizontal: AmsSpace.s4,
            vertical: AmsSpace.s2,
          ),
          child: AmsListRow(
            icon: LucideIcons.award,
            title: home.levelProgress.current.label,
            subtitle: home.levelProgress.statusLine,
            dense: true,
            onTap: () => StatefulNavigationShell.maybeOf(context)?.goBranch(3),
          ),
        ),
        _small,
        if (home.nextLesson case final lesson?)
          NextLessonCard(
            lesson: lesson,
            now: now,
            onContinue: () => showLessonSheet(context, lesson, now),
          )
        // Kandidat hali dars bermaydi: uning kuni "Bugungi reja"da.
        else if (home.user.level != TeacherLevel.candidate)
          AmsStateView(
            kind: AmsStateKind.empty,
            title: home.hasLessonsToday
                ? 'Bugungi darslar tugadi'
                : "Bugun darsingiz yo'q",
            message: home.hasLessonsToday
                ? "Hisobotlarni yuborishni unutmang."
                : "Keyingi darsni jadvalda ko'rishingiz mumkin.",
            actionLabel: 'Jadvalni ochish',
            onAction: () =>
                StatefulNavigationShell.maybeOf(context)?.goBranch(2),
          ),
        if (home.pendingReport case final report?) ...[
          _small,
          AmsCard(
            onTap: () => showLessonSheet(context, report, now),
            padding: const EdgeInsets.symmetric(
              horizontal: AmsSpace.s4,
              vertical: AmsSpace.s2,
            ),
            child: AmsListRow(
              icon: LucideIcons.fileText,
              title: '${report.groupCode} hisobotini yuboring',
              subtitle: UzFormat.until(now, report.reportDeadline),
              badge: const AmsBadge('Muhim', tone: AmsTone.warning),
              dense: true,
              onTap: () => showLessonSheet(context, report, now),
            ),
          ),
        ],
        // Etaplar, imtihon, material va reyting bo'limlari (modul fayllari).
        ...careerHomeSections(context),
        ...examsHomeSections(context),
        ...contentHomeSections(context),
        ...engagementHomeSections(context),
        if (home.hasLessonsToday) ...[
          _gap,
          AmsSectionHeader(
            title: 'Bugungi jadval',
            actionLabel: 'Jadval',
            onAction: () =>
                StatefulNavigationShell.maybeOf(context)?.goBranch(2),
          ),
          _small,
          for (final l in home.todayLessons) ...[
            LessonTile(lesson: l, now: now),
            const SizedBox(height: AmsSpace.s8),
          ],
        ],
        _gap,
        AmsSectionHeader(
          title: 'Bugungi vazifalar',
          actionLabel: 'Hammasi',
          onAction: () => StatefulNavigationShell.maybeOf(context)?.goBranch(1),
        ),
        _small,
        if (home.openTasks.isEmpty)
          const AmsStateView(
            kind: AmsStateKind.empty,
            title: "Hozircha vazifa yo'q",
            message: "Yangi vazifa kelsa, shu yerda ko'rinadi.",
          )
        else
          for (final t in home.openTasks) ...[
            TaskTile(task: t, now: now),
            const SizedBox(height: AmsSpace.s8),
          ],
        if (home.deadlines.isNotEmpty) ...[
          _gap,
          const AmsSectionHeader(title: 'Yaqin muddatlar'),
          _small,
          DeadlinesCard(
            deadlines: home.deadlines,
            now: now,
            onTap: openDeadline,
          ),
        ],
        _gap,
        AmsSectionHeader(
          title: 'Haftalik natija',
          actionLabel: 'Rivojlanish',
          onAction: () => StatefulNavigationShell.maybeOf(context)?.goBranch(3),
        ),
        _small,
        WeeklySummaryCard(summary: home.weekly),
        const SizedBox(height: AmsSpace.s8),
        WorkloadCard(workload: home.workload),
        if (home.announcements.isNotEmpty) ...[
          _gap,
          const AmsSectionHeader(title: "E'lonlar"),
          _small,
          AmsCard(
            padding: const EdgeInsets.all(AmsSpace.s4),
            child: Column(
              children: [
                for (final a in home.announcements)
                  AmsListRow(
                    icon: LucideIcons.megaphone,
                    title: a.title,
                    subtitle: a.confirmBy == null
                        ? null
                        : "O'qidim deb tasdiqlang, ${UzFormat.date(a.confirmBy!)} gacha",
                    badge: a.isAcknowledged
                        ? null
                        : const AmsBadge('Yangi', tone: AmsTone.brand),
                    onTap: () async {
                      final user = context.read<SessionCubit>().user!;
                      final ok = await showAnnouncementSheet(context, a, user);
                      if (!ok || !context.mounted) return;
                      showAmsToast(context, "E'lon tasdiqlandi");
                      await context.read<HomeCubit>().load();
                    },
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
