import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.greeting,
    required this.date,
    required this.initials,
    required this.hasUnread,
    required this.onNotifications,
    required this.onProfile,
  });

  final String greeting;
  final String date;
  final String initials;
  final bool hasUnread;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: context.style(AmsText.h1.copyWith(fontSize: 22)),
              ),
              Text(
                date,
                style: context.style(AmsText.caption, color: c.textSecondary),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Bildirishnomalar',
          onPressed: onNotifications,
          icon: Badge(
            isLabelVisible: hasUnread,
            smallSize: 8,
            backgroundColor: c.chartDanger,
            child: Icon(LucideIcons.bell, color: c.textPrimary, size: 22),
          ),
        ),
        InkWell(
          onTap: onProfile,
          customBorder: const CircleBorder(),
          child: AmsAvatar(initials, size: 36),
        ),
      ],
    );
  }
}

/// Keyingi dars — sahifadagi asosiy harakat.
class NextLessonCard extends StatelessWidget {
  const NextLessonCard({
    super.key,
    required this.lesson,
    required this.now,
    required this.onContinue,
  });

  final Lesson lesson;
  final DateTime now;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    // Shisha mavzuda: chuqur ko'k gradient, oq matn, oltin tugma.
    final glass = c.glass;
    final fg = glass ? Colors.white : c.textOnBrand;
    final muted = fg.withValues(alpha: 0.82);
    final buttonBg = glass ? AmsGlass.gold : fg;
    final buttonFg = glass ? const Color(0xFF1A1405) : c.brandPrimary;
    final prep = lesson.preparation;
    final started = !lesson.startsAt.isAfter(now);
    return Container(
      padding: const EdgeInsets.all(AmsSpace.s16),
      decoration: glass
          ? BoxDecoration(
              borderRadius: AmsRadius.all(AmsRadius.hero),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1C5BB8), Color(0xFF0B2A5E)],
              ),
              border: Border.all(color: AmsGlass.borderBright),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x553AA6EC),
                  blurRadius: 30,
                  spreadRadius: -6,
                ),
              ],
            )
          : BoxDecoration(
              color: c.brandPrimary,
              borderRadius: AmsRadius.all(AmsRadius.hero),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Keyingi dars',
                style: context.style(AmsText.caption, color: muted),
              ),
              const SizedBox(width: AmsSpace.s8),
              Expanded(
                child: Text(
                  started
                      ? 'Dars boshlandi'
                      : UzFormat.startsIn(lesson.startsAt.difference(now)),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.style(AmsText.captionStrong, color: fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          Text(lesson.topic, style: context.style(AmsText.h2, color: fg)),
          const SizedBox(height: AmsSpace.s4),
          Text(
            '${lesson.groupCode}, ${lesson.lessonNumber}-dars. '
            '${UzFormat.timeRange(lesson.startsAt, lesson.endsAt)}, ${lesson.room}',
            style: context.style(AmsText.bodySmall, color: muted),
          ),
          if (prep != null) ...[
            const SizedBox(height: AmsSpace.s16),
            Text(
              'Tayyorgarlik: ${prep.total} banddan ${prep.done} tasi, '
              '${UzFormat.time(prep.deadline)} gacha',
              style: context.style(AmsText.caption, color: fg),
            ),
            const SizedBox(height: AmsSpace.s8),
            AmsSegmentedProgress(
              done: prep.done,
              total: prep.total,
              color: fg,
              trackColor: fg.withValues(alpha: 0.3),
            ),
          ],
          const SizedBox(height: AmsSpace.s16),
          SizedBox(
            width: double.infinity,
            height: AmsDensity.mobile.controlHeight,
            child: TextButton(
              onPressed: onContinue,
              style: TextButton.styleFrom(
                backgroundColor: buttonBg,
                foregroundColor: buttonFg,
                shape: RoundedRectangleBorder(
                  borderRadius: AmsRadius.all(AmsRadius.control),
                ),
              ),
              child: Text(
                prep == null || prep.isComplete
                    ? 'Darsni ochish'
                    : 'Tayyorgarlikni davom ettirish',
                style: context.style(AmsText.buttonLarge, color: buttonFg),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DeadlinesCard extends StatelessWidget {
  const DeadlinesCard({
    super.key,
    required this.deadlines,
    required this.now,
    required this.onTap,
  });

  final List<UpcomingDeadline> deadlines;
  final DateTime now;
  final ValueChanged<UpcomingDeadline> onTap;

  AmsTone _tone(DateTime due) {
    final left = due.difference(now);
    if (left < const Duration(hours: 1)) return AmsTone.danger;
    if (left < const Duration(hours: 24)) return AmsTone.warning;
    return AmsTone.neutral;
  }

  @override
  Widget build(BuildContext context) => AmsCard(
    padding: const EdgeInsets.all(AmsSpace.s4),
    child: Column(
      children: [
        for (final d in deadlines)
          AmsListRow(
            icon: d.kind.icon,
            title: d.title,
            subtitle: UzFormat.stamp(now, d.dueAt) == UzFormat.time(d.dueAt)
                ? 'Bugun ${UzFormat.time(d.dueAt)}'
                : UzFormat.date(d.dueAt),
            badge: AmsBadge(
              UzFormat.dueBadge(now, d.dueAt),
              tone: _tone(d.dueAt),
            ),
            onTap: () => onTap(d),
          ),
      ],
    ),
  );
}

class WeeklySummaryCard extends StatelessWidget {
  const WeeklySummaryCard({super.key, required this.summary});

  final WeeklySummary summary;

  @override
  Widget build(BuildContext context) => AmsCard(
    child: Row(
      children: [
        AmsRing(value: summary.completion, size: 76),
        const SizedBox(width: AmsSpace.s20),
        Expanded(
          child: Column(
            children: [
              _Metric(
                'Darslar',
                summary.lessonsDone,
                summary.lessonsTotal,
                AmsTone.brand,
              ),
              const SizedBox(height: AmsSpace.s8),
              _Metric(
                'Hisobotlar',
                summary.reportsDone,
                summary.reportsTotal,
                AmsTone.brand,
              ),
              const SizedBox(height: AmsSpace.s8),
              _Metric(
                'Vazifalar',
                summary.tasksDone,
                summary.tasksTotal,
                AmsTone.success,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.done, this.total, this.tone);

  final String label;
  final int done;
  final int total;
  final AmsTone tone;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.style(AmsText.caption),
            ),
          ),
          Text('$done/$total', style: context.style(AmsText.captionStrong)),
        ],
      ),
      const SizedBox(height: AmsSpace.s4),
      AmsProgressBar(
        value: total == 0 ? 0 : done / total,
        tone: tone,
        height: 5,
      ),
    ],
  );
}

class WorkloadCard extends StatelessWidget {
  const WorkloadCard({super.key, required this.workload});

  final Workload workload;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final hours = UzFormat.hours;
    return AmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Haftalik yuklama',
                  style: context.style(AmsText.label),
                ),
              ),
              if (workload.level != WorkloadLevel.normal)
                AmsBadge(workload.levelLabel, tone: workload.tone),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          AmsProgressBar(value: workload.ratio, tone: workload.tone),
          const SizedBox(height: AmsSpace.s8),
          Text(
            '${hours(workload.limitHours)} soatdan ${hours(workload.bookedHours)} soat band.'
            '${workload.needsApprovalForNewLesson ? " Yangi dars qo'shilsa, menejer tasdig'i kerak." : ''}',
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Yuklanmoqda — kontent shakli.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AmsSpace.s16),
    physics: const NeverScrollableScrollPhysics(),
    children: const [
      AmsSkeleton(width: 200, height: 28, radius: AmsRadius.chip),
      SizedBox(height: AmsSpace.s6),
      AmsSkeleton(width: 140, height: 14, radius: AmsRadius.chip),
      SizedBox(height: AmsSpace.s16),
      AmsSkeleton(height: 56),
      SizedBox(height: AmsSpace.s12),
      AmsSkeleton(height: 190, radius: AmsRadius.hero),
      SizedBox(height: AmsSpace.s12),
      AmsSkeleton(height: 56),
      SizedBox(height: AmsSpace.s24),
      AmsSkeleton(height: 84),
      SizedBox(height: AmsSpace.s8),
      AmsSkeleton(height: 84),
    ],
  );
}
