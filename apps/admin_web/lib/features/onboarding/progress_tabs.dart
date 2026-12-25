import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import 'onboarding_widgets.dart';

StageProgress _stage(CandidateOnboarding o, StageType type) =>
    o.stages.firstWhere((s) => s.stage.type == type);

// ---------------------------------------------------------------- Videolar

/// Qator 3, 4-ekran.
class VideosTab extends StatelessWidget {
  const VideosTab({super.key, required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  Widget build(BuildContext context) {
    final stage = _stage(onboarding, StageType.videos);
    return SectionLoader<List<VideoProgress>>(
      load: () => GetIt.I<GetOnboardingVideos>()(onboarding.id),
      emptyTitle: "Videolar yo'q",
      emptyMessage: 'Bu dastur versiyasida majburiy videodarslar yo\'q.',
      builder: (context, videos) {
        final c = context.ams;
        final done = videos.where((v) => v.done).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OnbPanel(
              title: '${stage.stage.title}, ${videos.length} tadan $done tasi',
              padding: EdgeInsets.zero,
              trailing: AmsBadge(
                stage.status == StageStatus.approved
                    ? 'Bosqich tasdiqlangan'
                    : stage.status.label,
                tone: stage.status.tone,
              ),
              child: AmsTable(
                minWidth: 760,
                columns: const [
                  AmsColumn('Video', flex: 5),
                  AmsColumn('Davomiyligi', width: 120),
                  AmsColumn("Ko'rilgan", flex: 2),
                  AmsColumn('Nazorat savoli', width: 140),
                  AmsColumn('Sana', width: 110),
                ],
                rows: [
                  for (final v in videos)
                    [
                      Text(
                        v.title,
                        style: context.style(AmsText.bodySmallMedium),
                      ),
                      Text(
                        '${v.minutes} daqiqa',
                        style: context.style(AmsText.bodySmall),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: AmsProgressBar(
                              value: v.watched,
                              tone: v.watched >= 0.9
                                  ? AmsTone.success
                                  : AmsTone.brand,
                            ),
                          ),
                          const SizedBox(width: AmsSpace.s8),
                          SizedBox(
                            width: 40,
                            child: Text(
                              '${(v.watched * 100).round()}%',
                              style: context.style(
                                AmsText.caption,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      switch (v.quizAttempt) {
                        null => Text(
                          '–',
                          style: context.style(
                            AmsText.bodySmall,
                            color: c.textSecondary,
                          ),
                        ),
                        1 => const AmsBadge("To'g'ri", tone: AmsTone.success),
                        final n => AmsBadge(
                          '$n-urinishda',
                          tone: AmsTone.warning,
                        ),
                      },
                      Text(
                        v.watchedAt == null ? '–' : UzFormat.date(v.watchedAt!),
                        style: context.style(AmsText.bodySmall),
                      ),
                    ],
                ],
              ),
            ),
            gap,
            const AmsAlert(
              tone: AmsTone.info,
              title: 'Video ko\'rish bilimni tasdiqlamaydi',
              body:
                  'Bilim keyingi bosqichdagi test va amaliy topshiriq bilan '
                  'tekshiriladi.',
            ),
          ],
        );
      },
    );
  }
}

// -------------------------------------------------------------------- Test

/// Qator 3, 5-ekran.
class TestTab extends StatelessWidget {
  const TestTab({super.key, required this.onboarding});
  final CandidateOnboarding onboarding;

  @override
  Widget build(BuildContext context) => SectionLoader<TestReport>(
    load: () => GetIt.I<GetOnboardingTest>()(onboarding.id),
    emptyTitle: "Test ma'lumoti yo'q",
    emptyMessage: 'Nomzod testni hali boshlamagan.',
    builder: (context, report) {
      final latest = report.latest;
      if (latest == null) {
        final stage = _stage(onboarding, StageType.test);
        return AmsStateView(
          kind: stage.status == StageStatus.locked
              ? AmsStateKind.locked
              : AmsStateKind.empty,
          title: stage.status == StageStatus.locked
              ? 'Test hali ochilmagan'
              : 'Nomzod testni hali boshlamagan',
          message: stage.status == StageStatus.locked
              ? 'Oldingi bosqichlar tasdiqlangandan keyin ochiladi.'
              : 'Muddat: ${UzFormat.date(stage.dueDate)}. O\'tish bali '
                    '${report.passPercent}%, ${report.maxAttempts} ta urinish.',
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          pairLayout(
            _ResultPanel(report: report, attempt: latest),
            _AttemptsPanel(report: report),
            flexA: 1,
            flexB: 1,
          ),
          gap,
          _TopicsPanel(report: report),
        ],
      );
    },
  );
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.report, required this.attempt});
  final TestReport report;
  final TestAttempt attempt;

  @override
  Widget build(BuildContext context) {
    final passed = report.passedBy(attempt);
    final next = report.nextAttemptAt;
    return OnbPanel(
      title: 'Bilim testi, ${attempt.number}-urinish',
      trailing: AmsBadge(
        passed ? "O'tdi" : "O'tmadi",
        tone: passed ? AmsTone.success : AmsTone.warning,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AmsRing(
                value: attempt.percent / 100,
                size: 96,
                stroke: 9,
                tone: passed ? AmsTone.success : AmsTone.warning,
              ),
              const SizedBox(width: AmsSpace.s24),
              Expanded(
                child: Column(
                  children: [
                    KeyValueRow(
                      "To'g'ri javob",
                      '${attempt.total} tadan ${attempt.correct} ta',
                    ),
                    KeyValueRow("O'tish bali", '${report.passPercent}%'),
                    KeyValueRow('Sarflangan vaqt', '${attempt.minutes} daqiqa'),
                    KeyValueRow('Sana', UzFormat.dateTime(attempt.at)),
                  ],
                ),
              ),
            ],
          ),
          if (report.needsInterview) ...[
            gap,
            AmsAlert(
              tone: AmsTone.danger,
              title: '${report.maxAttempts} ta urinish tugadi',
              body: 'Metodist nomzod bilan suhbat o\'tkazishi kerak.',
            ),
          ] else if (next != null) ...[
            gap,
            AmsAlert(
              tone: AmsTone.info,
              title: 'Yana ${report.attemptsLeft} ta urinish bor',
              body:
                  'Keyingisi ${UzFormat.dateTime(next)} dan ochiladi '
                  '(oralig\'i ${report.gapHours} soat).',
            ),
          ],
        ],
      ),
    );
  }
}

class _AttemptsPanel extends StatelessWidget {
  const _AttemptsPanel({required this.report});
  final TestReport report;

  @override
  Widget build(BuildContext context) => OnbPanel(
    title: 'Urinishlar',
    padding: EdgeInsets.zero,
    child: AmsTable(
      minWidth: 420,
      columns: const [
        AmsColumn('Urinish', flex: 2),
        AmsColumn('Sana', flex: 2),
        AmsColumn('Ball', width: 70),
        AmsColumn('Natija', width: 100),
      ],
      rows: [
        for (final a in report.attempts.reversed)
          [
            Text(
              '${a.number}-urinish',
              style: context.style(AmsText.bodySmallMedium),
            ),
            Text(UzFormat.date(a.at), style: context.style(AmsText.bodySmall)),
            Text('${a.percent}%', style: context.style(AmsText.bodySmall)),
            report.passedBy(a)
                ? const AmsBadge("O'tdi", tone: AmsTone.success)
                : const AmsBadge("O'tmadi", tone: AmsTone.warning),
          ],
      ],
    ),
  );
}

class _TopicsPanel extends StatelessWidget {
  const _TopicsPanel({required this.report});
  final TestReport report;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return OnbPanel(
      title: "Mavzular bo'yicha",
      child: Column(
        children: [
          for (final t in report.topics)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AmsSpace.s6),
              child: Row(
                children: [
                  SizedBox(
                    width: 220,
                    child: Text(
                      t.name,
                      style: context.style(AmsText.bodySmall),
                    ),
                  ),
                  Expanded(
                    child: AmsProgressBar(
                      value: t.ratio,
                      tone: t.ratio * 100 >= report.passPercent
                          ? AmsTone.success
                          : AmsTone.warning,
                    ),
                  ),
                  const SizedBox(width: AmsSpace.s12),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${t.correct}/${t.total}',
                      textAlign: TextAlign.end,
                      style: context.style(
                        AmsText.bodySmallMedium,
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
