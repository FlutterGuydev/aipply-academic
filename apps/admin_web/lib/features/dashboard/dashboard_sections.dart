import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';

/// Sarlavhali panel: "Bugungi darslar ........ To'liq jadval →".
class DashboardPanel extends StatelessWidget {
  const DashboardPanel({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    required this.child,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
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
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Expanded(child: Text(title, style: context.style(AmsText.h3))),
                if (actionLabel != null)
                  AmsLinkButton(label: actionLabel!, onPressed: onAction),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class KpiGrid extends StatelessWidget {
  const KpiGrid({super.key, required this.metrics, required this.onOpen});

  final DashboardMetrics metrics;
  final ValueChanged<AdminModule> onOpen;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    final cards = [
      AmsKpiCard(
        label: 'Bugungi darslar',
        value: '${m.lessonsToday}',
        caption:
            '${m.lessonsFinished} tasi tugadi, ${m.lessonsInProgress} tasi ketmoqda',
        icon: LucideIcons.presentation,
        actionLabel: 'Jadvalni ochish',
        onAction: () => onOpen(AdminModule.schedule),
      ),
      AmsKpiCard(
        label: "Muddati o'tgan vazifalar",
        value: '${m.overdueTasks}',
        caption: '${m.overdueMoreThanDay} tasi 24 soatdan oshgan',
        icon: LucideIcons.clock,
        tone: AmsTone.danger,
        actionLabel: "Vazifalarni ko'rish",
        onAction: () => onOpen(AdminModule.tasks),
      ),
      AmsKpiCard(
        label: 'Baholash navbati',
        value: '${m.reviewQueue}',
        caption: 'Eng eskisi ${m.oldestReviewWaitingDays} kun kutmoqda',
        icon: LucideIcons.badgeCheck,
        tone: AmsTone.warning,
        actionLabel: 'Navbatni ochish',
        onAction: () => onOpen(AdminModule.quality),
      ),
      AmsKpiCard(
        label: 'Daraja arizalari',
        value: '${m.levelApplications}',
        caption: '${m.applicationsAtFinalDecision} tasi yakuniy qarorda',
        icon: LucideIcons.award,
        tone: AmsTone.warning,
        actionLabel: "Arizalarni ko'rish",
        onAction: () => onOpen(AdminModule.promotion),
      ),
      AmsKpiCard(
        label: 'Faol ustozlar',
        value: '${m.activeTeachers}',
        caption: "${m.teachersOnLeave} nafari ta'tilda",
        icon: LucideIcons.users,
        tone: AmsTone.neutral,
        actionLabel: "Ro'yxatni ochish",
        onAction: () => onOpen(AdminModule.teachers),
      ),
      AmsKpiCard(
        label: 'Faol guruhlar',
        value: '${m.activeGroups}',
        caption: '${m.highRiskGroups} tasida yuqori xavf',
        icon: LucideIcons.boxes,
        tone: AmsTone.neutral,
        actionLabel: "Guruhlarni ko'rish",
        onAction: () => onOpen(AdminModule.groups),
      ),
      AmsKpiCard(
        label: 'Kutilayotgan vazifalar',
        value: '${m.pendingTasks}',
        caption: '${m.tasksDueToday} tasi bugun tugaydi',
        icon: LucideIcons.listChecks,
        tone: AmsTone.neutral,
        actionLabel: "Vazifalarni ko'rish",
        onAction: () => onOpen(AdminModule.tasks),
      ),
      AmsKpiCard(
        label: 'Dars hisobotlari',
        value: '${(m.reportRate * 100).round()}%',
        caption:
            '${m.reportsExpected} tadan ${m.reportsSubmitted} tasi topshirilgan',
        icon: LucideIcons.fileText,
        tone: AmsTone.success,
        actionLabel: 'Hisobotlarni ochish',
        onAction: () => onOpen(AdminModule.lessons),
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 1000
            ? 4
            : c.maxWidth >= 560
            ? 2
            : 1;
        const spacing = AmsSpace.s16;
        final w = (c.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [for (final card in cards) SizedBox(width: w, child: card)],
        );
      },
    );
  }
}

class TodayLessonsTable extends StatelessWidget {
  const TodayLessonsTable({
    super.key,
    required this.lessons,
    required this.onOpen,
    required this.onAll,
  });

  final List<Lesson> lessons;
  final ValueChanged<Lesson> onOpen;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final head = context.style(AmsText.caption, color: c.textSecondary);
    return DashboardPanel(
      title: 'Bugungi darslar',
      actionLabel: "To'liq jadval",
      onAction: onAll,
      child: Column(
        children: [
          Container(
            color: c.bgSubtle,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                SizedBox(width: 110, child: Text('Vaqt', style: head)),
                Expanded(flex: 3, child: Text('Guruh va mavzu', style: head)),
                Expanded(flex: 3, child: Text('Ustoz', style: head)),
                Expanded(flex: 2, child: Text('Holat', style: head)),
              ],
            ),
          ),
          for (final l in lessons)
            InkWell(
              onTap: () => onOpen(l),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.borderDefault)),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        UzFormat.timeRange(l.startsAt, l.endsAt),
                        style: context.style(AmsText.label),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l.groupCode}, ${l.room}',
                            style: context.style(AmsText.label),
                          ),
                          Text(
                            l.topic,
                            style: context.style(
                              AmsText.caption,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Row(
                        children: [
                          AmsAvatar(_initials(l.teacherName), size: 32),
                          const SizedBox(width: AmsSpace.s8),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.teacherName,
                                  style: context.style(AmsText.label),
                                ),
                                Text(
                                  "O'qituvchi",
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
                    ),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: AmsBadge(l.status.label, tone: l.status.tone),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _initials(String name) => name
    .split(' ')
    .where((p) => p.isNotEmpty)
    .take(2)
    .map((p) => p[0])
    .join()
    .toUpperCase();

class PendingDecisionsCard extends StatelessWidget {
  const PendingDecisionsCard({
    super.key,
    required this.decisions,
    required this.now,
    required this.onAll,
    required this.onOpen,
  });

  final List<PendingDecision> decisions;
  final DateTime now;
  final VoidCallback onAll;

  /// Qator bosilganda — shu qaror turiga tegishli bo'lim.
  final void Function(PendingDecision) onOpen;

  static IconData _icon(DecisionKind k) => switch (k) {
    DecisionKind.levelApplication => LucideIcons.award,
    DecisionKind.onboarding => LucideIcons.userPlus,
    DecisionKind.curriculumVersion => LucideIcons.bookOpen,
    DecisionKind.appeal => LucideIcons.scale,
    DecisionKind.kpiSettings => LucideIcons.gauge,
  };

  /// Muddat bo'lsa — qolgan vaqt; bo'lmasa — qancha kutayotgani.
  AmsBadge _badge(PendingDecision d) {
    if (d.dueAt case final due?) {
      final label = UzFormat.dueBadge(now, due);
      final today = due.difference(now) < const Duration(hours: 24);
      return AmsBadge(
        today ? 'Bugun' : label,
        tone: today ? AmsTone.danger : AmsTone.neutral,
      );
    }
    final waiting = now.difference(d.createdAt);
    return waiting.inDays >= 1
        ? AmsBadge('${waiting.inDays} kun', tone: AmsTone.warning)
        : const AmsBadge('Yangi', tone: AmsTone.brand);
  }

  @override
  Widget build(BuildContext context) => DashboardPanel(
    title: 'Qaror kutmoqda',
    actionLabel: 'Hammasi',
    onAction: onAll,
    child: decisions.isEmpty
        ? const Padding(
            padding: EdgeInsets.all(AmsSpace.s16),
            child: Text("Hozircha qaror kutayotgan ish yo'q."),
          )
        : Column(
            children: [
              for (final d in decisions)
                AmsListRow(
                  icon: _icon(d.kind),
                  title: d.title,
                  subtitle: d.subtitle,
                  badge: _badge(d),
                  onTap: () => onOpen(d),
                ),
              const SizedBox(height: AmsSpace.s8),
            ],
          ),
  );
}

class WorkloadsCard extends StatelessWidget {
  const WorkloadsCard({
    super.key,
    required this.workloads,
    required this.onAll,
  });

  final List<TeacherWorkload> workloads;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return DashboardPanel(
      title: 'Ustozlar yuklamasi',
      actionLabel: 'Taqsimot',
      onAction: onAll,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          children: [
            for (final w in workloads) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      w.teacherName,
                      style: context.style(AmsText.bodySmallMedium),
                    ),
                  ),
                  Text(
                    '${UzFormat.hours(w.workload.bookedHours)}/${UzFormat.hours(w.workload.limitHours)} soat'
                    '${w.workload.level == WorkloadLevel.over ? ', ortiqcha' : ''}',
                    style: context.style(
                      AmsText.caption,
                      color: w.workload.level == WorkloadLevel.over
                          ? c.dangerText
                          : c.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AmsSpace.s6),
              AmsProgressBar(value: w.workload.ratio, tone: w.workload.tone),
              const SizedBox(height: AmsSpace.s12),
            ],
          ],
        ),
      ),
    );
  }
}

class WarningsCard extends StatelessWidget {
  const WarningsCard({
    super.key,
    required this.warnings,
    required this.onAll,
    required this.onOpen,
  });

  final List<AcademicWarning> warnings;
  final VoidCallback onAll;

  /// Qator bosilganda — muammo hal qilinadigan bo'lim.
  final void Function(AcademicWarning) onOpen;

  @override
  Widget build(BuildContext context) => DashboardPanel(
    title: 'Akademik ogohlantirishlar',
    actionLabel: 'Hammasi',
    onAction: onAll,
    child: Column(
      children: [
        for (final w in warnings)
          AmsListRow(
            icon: switch (w.kind) {
              WarningKind.roomConflict => LucideIcons.triangleAlert,
              WarningKind.overload => LucideIcons.gauge,
              WarningKind.curriculumBehind => LucideIcons.trendingUp,
            },
            title: w.title,
            subtitle: w.subtitle,
            badge: switch (w.severity) {
              WarningSeverity.high => const AmsBadge(
                'Yuqori',
                tone: AmsTone.danger,
              ),
              WarningSeverity.medium => const AmsBadge(
                "O'rta",
                tone: AmsTone.warning,
              ),
              WarningSeverity.low => const AmsBadge(
                'Past',
                tone: AmsTone.neutral,
              ),
            },
            onTap: () => onOpen(w),
          ),
        const SizedBox(height: AmsSpace.s8),
      ],
    ),
  );
}

class ActivityCard extends StatelessWidget {
  const ActivityCard({super.key, required this.entries, required this.onAll});

  final List<ActivityEntry> entries;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return DashboardPanel(
      title: "So'nggi harakatlar",
      actionLabel: 'Audit jurnali',
      onAction: onAll,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Column(
          children: [
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: AmsSpace.s12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 48,
                      child: Text(
                        UzFormat.time(e.at),
                        style: context.style(
                          AmsText.caption,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.title,
                            style: context.style(AmsText.bodySmallMedium),
                          ),
                          Text(
                            e.subtitle,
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
              ),
          ],
        ),
      ),
    );
  }
}

/// Yuklanmoqda: 8 ta KPI skeleti va ro'yxat skeleti.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final cols = c.maxWidth >= 1000
          ? 4
          : c.maxWidth >= 560
          ? 2
          : 1;
      final w = (c.maxWidth - AmsSpace.s16 * (cols - 1)) / cols;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AmsSpace.s16,
            runSpacing: AmsSpace.s16,
            children: [
              for (var i = 0; i < 8; i++) AmsSkeleton(width: w, height: 148),
            ],
          ),
          const SizedBox(height: AmsSpace.s16),
          for (var i = 0; i < 5; i++) ...[
            Row(
              children: [
                const AmsSkeleton(
                  width: 40,
                  height: 40,
                  radius: AmsRadius.control,
                ),
                const SizedBox(width: AmsSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AmsSkeleton(width: w, height: 12, radius: AmsRadius.chip),
                      const SizedBox(height: AmsSpace.s6),
                      AmsSkeleton(
                        width: w * 0.6,
                        height: 10,
                        radius: AmsRadius.chip,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AmsSpace.s16),
          ],
        ],
      );
    },
  );
}
