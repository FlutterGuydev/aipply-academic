import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../dashboard/dashboard_sections.dart' show DashboardPanel;
import '../../widgets/section_loader.dart';
import '../growth/growth_widgets.dart' show GrowthPaths;
import '../quality/schedule_observation_modal.dart';
import '../stages/stage_profile_panel.dart';

Widget _muted(BuildContext context, String text) => Text(
  text,
  style: context.style(AmsText.caption, color: context.ams.textSecondary),
);

String _soat(double h) => '${UzFormat.hours(h)} soat';

// ------------------------------------------------------------------ Umumiy

class OverviewTab extends StatelessWidget {
  const OverviewTab({super.key, required this.profile});
  final TeacherProfile profile;

  @override
  Widget build(BuildContext context) {
    final t = profile.summary;
    final w = t.workload;
    final kpi = t.kpi;
    final now = GetIt.I<Clock>().now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cardRow([
          AmsKpiCard(
            label: kpi == null
                ? 'KPI'
                : 'KPI, ${UzFormat.monthName(kpi.month)}',
            value: kpi?.score == null ? '–' : UzFormat.decimal(kpi!.score!),
            caption: kpi == null
                ? 'Hali yakunlangan oy yo\'q'
                : kpi.score == null
                ? "Kam ma'lumot, ball ko'rsatilmaydi"
                : profile.kpiDelta == null
                ? 'Birinchi yakunlangan oy'
                : "O'tgan oyga nisbatan ${UzFormat.signed(profile.kpiDelta!)}",
            icon: LucideIcons.gauge,
          ),
          AmsKpiCard(
            label: 'Sifat bali',
            value: profile.qualityScore == null
                ? '–'
                : UzFormat.decimal(profile.qualityScore!),
            caption: 'Oxirgi 3 ta baholash',
            icon: LucideIcons.badgeCheck,
            tone: AmsTone.accent,
          ),
          AmsKpiCard(
            label: 'Yuklama',
            value: w == null
                ? '–'
                : '${UzFormat.hours(w.bookedHours)}/'
                      '${UzFormat.hours(w.limitHours)} soat',
            caption: w == null ? 'Guruh biriktirilmagan' : w.levelLabel,
            icon: LucideIcons.clock,
            tone: w?.tone ?? AmsTone.neutral,
          ),
          AmsKpiCard(
            label: 'Hisobotlar',
            value: profile.reportRate == null
                ? '–'
                : '${(profile.reportRate! * 100).round()}%',
            caption: 'Oxirgi 30 kun',
            icon: LucideIcons.fileText,
            tone: AmsTone.success,
          ),
        ]),
        gap,
        pairLayout(
          _GroupsPanel(groups: profile.groups),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CompetenciesPanel(items: profile.competencies),
              gap,
              _UpcomingPanel(
                items: profile.upcoming,
                now: now,
                teacherId: profile.id,
              ),
              gap,
              StageProfilePanel(teacherId: profile.id),
              if (profile.application case final app?) ...[
                gap,
                DashboardPanel(
                  title: 'Ochiq ariza',
                  child: AmsListRow(
                    icon: LucideIcons.award,
                    iconTone: AmsTone.warning,
                    title: '${app.target.label} darajasi',
                    subtitle: app.awaitsDecision
                        ? '${app.recommendations} ta tavsiya olingan, '
                              'qaror kutmoqda'
                        : '${app.recommendations} ta tavsiya olingan, '
                              '${LevelApplication.requiredRecommendations} '
                              'tasi kerak',
                    badge: AmsBadge(app.status.label, tone: app.status.tone),
                    onTap: () => context.go(GrowthPaths.application(app.id)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _GroupsPanel extends StatelessWidget {
  const _GroupsPanel({required this.groups});
  final List<TeacherGroup> groups;

  @override
  Widget build(BuildContext context) => DashboardPanel(
    title: 'Guruhlar',
    actionLabel: groups.isEmpty ? null : 'Guruhlar moduli',
    onAction: () => context.go(AdminModule.groups.path),
    child: groups.isEmpty
        ? const Padding(
            padding: EdgeInsets.all(AmsSpace.s16),
            child: AmsStateView(
              kind: AmsStateKind.empty,
              title: "Guruh yo'q",
              message: "Ustozga hali guruh biriktirilmagan.",
              boxed: false,
            ),
          )
        : AmsTable(
            minWidth: 560,
            columns: const [
              AmsColumn('Guruh'),
              AmsColumn('Kurs', flex: 2),
              AmsColumn('Jadval', flex: 2),
              AmsColumn('Dars'),
              AmsColumn('Xavf'),
            ],
            rows: [
              for (final g in groups)
                [
                  Text(g.code, style: context.style(AmsText.label)),
                  Text(g.course),
                  Text(UzFormat.weeklySlot(g.weekdays, g.startMinute)),
                  Text('${g.lessonsDone}/${g.lessonsTotal}'),
                  AmsBadge(g.risk.label, tone: g.risk.tone),
                ],
            ],
          ),
  );
}

class _CompetenciesPanel extends StatelessWidget {
  const _CompetenciesPanel({required this.items});
  final List<Competency> items;

  @override
  Widget build(BuildContext context) => DashboardPanel(
    title: 'Kompetensiyalar',
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: items.isEmpty
          ? _muted(context, 'Onbording yakunlangach baholanadi.')
          : Column(
              children: [
                for (final k in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AmsSpace.s12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 140,
                          child: Text(
                            k.name,
                            style: context.style(AmsText.bodySmall),
                          ),
                        ),
                        Expanded(
                          child: AmsProgressBar(
                            value: k.ratio,
                            tone: k.score <= 3
                                ? AmsTone.warning
                                : AmsTone.brand,
                          ),
                        ),
                        const SizedBox(width: AmsSpace.s12),
                        Text(
                          '${k.score}/${k.max}',
                          style: context.style(AmsText.bodySmallMedium),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    ),
  );
}

class _UpcomingPanel extends StatelessWidget {
  const _UpcomingPanel({
    required this.items,
    required this.now,
    required this.teacherId,
  });
  final List<UpcomingDeadline> items;
  final DateTime now;
  final String teacherId;

  @override
  Widget build(BuildContext context) => DashboardPanel(
    title: 'Yaqin sanalar',
    child: Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: _muted(context, "Yaqin muddatlar yo'q."),
            )
          : Column(
              children: [
                for (final d in items)
                  AmsListRow(
                    icon: d.kind.icon,
                    dense: true,
                    title: d.title,
                    subtitle: d.dueAt.isSameDay(now)
                        ? 'Bugun ${UzFormat.time(d.dueAt)}'
                        : UzFormat.date(d.dueAt),
                    badge: AmsBadge(
                      UzFormat.dueBadge(now, d.dueAt),
                      tone: d.dueAt.isBefore(now)
                          ? AmsTone.danger
                          : d.dueAt.isSameDay(now)
                          ? AmsTone.warning
                          : AmsTone.neutral,
                    ),
                    onTap: () => context.go(switch (d.kind) {
                      DeadlineKind.development => GrowthPaths.plan(teacherId),
                      DeadlineKind.task => AdminModule.tasks.path,
                      _ => AdminModule.lessons.path,
                    }),
                  ),
              ],
            ),
    ),
  );
}

// ----------------------------------------------------------------- Yuklama

class WorkloadTab extends StatelessWidget {
  const WorkloadTab({super.key, required this.profile});
  final TeacherProfile profile;

  @override
  Widget build(BuildContext context) => SectionLoader<WorkloadBreakdown>(
    load: () => GetIt.I<GetTeacherWorkload>()(profile.id),
    emptyTitle: "Yuklama yo'q",
    emptyMessage: 'Ustozga guruh biriktirilgach, soatlar shu yerda ko\'rinadi.',
    builder: (context, b) {
      final w = b.workload;
      final maxPart = b.parts.values.fold<double>(0, (a, v) => v > a ? v : a);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (w.level != WorkloadLevel.normal) ...[
            AmsAlert(
              tone: w.level == WorkloadLevel.over
                  ? AmsTone.danger
                  : AmsTone.warning,
              title: w.level == WorkloadLevel.over
                  ? 'Yuklama chegaradan oshgan'
                  : 'Yuklama yuqori',
              body: w.level == WorkloadLevel.over
                  ? '${UzFormat.hours(w.limitHours)} soatdan '
                        '${UzFormat.hours(w.bookedHours)} soat band. '
                        "O'rinbosarlik taklif qilinmaydi, yangi dars uchun "
                        "menejer tasdig'i kerak."
                  : '${UzFormat.hours(w.limitHours)} soatdan '
                        '${UzFormat.hours(w.bookedHours)} soat band. '
                        "Yangi guruh qo'shilsa, chegara oshadi.",
            ),
            gap,
          ],
          pairLayout(
            DashboardPanel(
              title: 'Shu hafta, soatlar taqsimoti',
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  children: [
                    for (final part in WorkloadPart.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AmsSpace.s16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    part.label,
                                    style: context.style(AmsText.bodySmall),
                                  ),
                                ),
                                Text(
                                  _soat(b.parts[part] ?? 0),
                                  style: context.style(AmsText.bodySmallMedium),
                                ),
                              ],
                            ),
                            const SizedBox(height: AmsSpace.s6),
                            AmsProgressBar(
                              value: maxPart == 0
                                  ? 0
                                  : (b.parts[part] ?? 0) / maxPart,
                            ),
                          ],
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Jami',
                            style: context.style(AmsText.label),
                          ),
                        ),
                        Text(
                          '${_soat(w.bookedHours)} / '
                          '${UzFormat.hours(w.limitHours)}',
                          style: context.style(AmsText.label),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            DashboardPanel(
              title: 'Oxirgi ${b.history.length} hafta, soat',
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: AmsColumnChart(
                  semanticLabel: 'Haftalik band soatlar',
                  data: [
                    for (final h in b.history)
                      AmsBarDatum(
                        label: UzFormat.dayMonth(h.weekStart),
                        value: h.hours,
                        valueLabel: UzFormat.hours(h.hours),
                        tooltip:
                            '${UzFormat.date(h.weekStart)} haftasi: '
                            '${_soat(h.hours)}',
                      ),
                  ],
                ),
              ),
            ),
            flexA: 1,
            flexB: 1,
          ),
          gap,
          DashboardPanel(
            title: 'Haftalik darslar',
            child: AmsTable(
              minWidth: 640,
              columns: const [
                AmsColumn('Kun'),
                AmsColumn('Guruh'),
                AmsColumn('Vaqt'),
                AmsColumn('Xona'),
                AmsColumn('Mavzu', flex: 2),
              ],
              rows: [
                for (final l in b.lessons)
                  [
                    Text(UzFormat.weekdays[l.weekday - 1]),
                    Text(l.groupCode, style: context.style(AmsText.label)),
                    Text(
                      '${UzFormat.minuteOfDay(l.startMinute)}–'
                      '${UzFormat.minuteOfDay(l.startMinute + l.durationMinutes)}',
                    ),
                    Text(l.room),
                    Text(l.topic),
                  ],
              ],
            ),
          ),
        ],
      );
    },
  );
}

// --------------------------------------------------------------------- KPI

class KpiTab extends StatelessWidget {
  const KpiTab({super.key, required this.profile});
  final TeacherProfile profile;

  /// Ball darajasi — faqat izoh, qaror emas.
  static String grade(double score) => switch (score) {
    >= 85 => "A'lo",
    >= 75 => 'Yaxshi',
    >= 60 => 'Qoniqarli',
    _ => 'Past',
  };

  @override
  Widget build(BuildContext context) => SectionLoader<KpiReport>(
    load: () => GetIt.I<GetTeacherKpi>()(profile.id),
    emptyTitle: "KPI yo'q",
    emptyMessage: 'Birinchi oy yakunlangach, ball shu yerda chiqadi.',
    builder: (context, r) {
      final latest = r.latest;
      final finalized = r.finalized;
      if (latest == null) {
        return const AmsStateView(
          kind: AmsStateKind.empty,
          title: 'Hali yakunlangan oy yo\'q',
          message: 'KPI oy yakunida dalillar asosida hisoblanadi.',
        );
      }
      final total = r.total;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cardRow([
            AmsKpiCard(
              label: '${UzFormat.monthTitle(latest.month)} balli',
              value: latest.score == null
                  ? "Kam ma'lumot"
                  : UzFormat.decimal(latest.score!),
              caption: latest.score == null
                  ? "Dalil yetarli emas, ball ko'rsatilmaydi"
                  : "${grade(latest.score!)}. Ma'lumot yetarli",
              icon: LucideIcons.gauge,
              tone: latest.score == null ? AmsTone.neutral : AmsTone.brand,
            ),
            AmsKpiCard(
              label: 'Yakunlangan oylar',
              value: '${finalized.length}',
              caption: finalized.isEmpty
                  ? "Hali yo'q"
                  : '${UzFormat.monthTitle(finalized.first.month)}–'
                        '${UzFormat.monthName(finalized.last.month)}',
              icon: LucideIcons.calendarDays,
              tone: AmsTone.accent,
            ),
            AmsKpiCard(
              label: "E'tirozlar",
              value: '${r.openAppeals}',
              caption: r.openAppeals == 0
                  ? "Ochiq e'tiroz yo'q"
                  : "Ko'rib chiqilmoqda",
              icon: LucideIcons.messageSquareWarning,
              tone: r.openAppeals == 0 ? AmsTone.success : AmsTone.warning,
            ),
          ]),
          gap,
          pairLayout(
            DashboardPanel(
              title: '${r.months.length} oylik KPI',
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: finalized.isEmpty
                    ? _muted(context, "Yakunlangan oy yo'q.")
                    : AmsColumnChart(
                        minValue: 50,
                        semanticLabel: 'Oylik KPI ballari',
                        data: [
                          for (final m in finalized)
                            AmsBarDatum(
                              label: UzFormat.monthTitle(m.month),
                              value: m.score!,
                              valueLabel: UzFormat.decimal(m.score!),
                              tooltip:
                                  '${UzFormat.monthYear(m.month)}: '
                                  '${UzFormat.decimal(m.score!)} ball',
                            ),
                        ],
                      ),
              ),
            ),
            DashboardPanel(
              title: "Ball nimadan yig'ildi",
              child: total == null
                  ? const Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: AmsAlert(
                        tone: AmsTone.warning,
                        title: "Kam ma'lumot",
                        body:
                            "Hamma yo'nalish bo'yicha dalil yig'ilmagan. "
                            "Ball ko'rsatilmaydi.",
                      ),
                    )
                  : AmsTable(
                      minWidth: 420,
                      columns: const [
                        AmsColumn("Yo'nalish", flex: 3),
                        AmsColumn('Vazn', end: true),
                        AmsColumn('Ball', end: true),
                        AmsColumn('Hissa', end: true),
                      ],
                      rows: [
                        for (final c in KpiComponent.values)
                          [
                            Text(c.label),
                            Text('${c.weight}%'),
                            Text(UzFormat.decimal(r.scores[c]!)),
                            Text(UzFormat.fixed1(c.contribution(r.scores[c]!))),
                          ],
                        [
                          Text('KPI', style: context.style(AmsText.label)),
                          Text('100%', style: context.style(AmsText.label)),
                          const Text(''),
                          Text(
                            UzFormat.fixed1(total),
                            style: context.style(AmsText.label),
                          ),
                        ],
                      ],
                    ),
            ),
            flexA: 1,
            flexB: 1,
          ),
          gap,
          const AmsAlert(
            tone: AmsTone.info,
            title: "KPI o'zi qaror qilmaydi",
            body:
                'Ball suhbat va rivojlanish rejasi uchun asos bo\'ladi. '
                "Daraja yoki chora bo'yicha qarorni rahbar qabul qiladi.",
          ),
        ],
      );
    },
  );
}

// ---------------------------------------------------------------- Baholash

class EvaluationsTab extends StatelessWidget {
  const EvaluationsTab({super.key, required this.profile});
  final TeacherProfile profile;

  Future<void> _scheduleObservation(BuildContext context) async {
    final o = await showScheduleObservationModal(
      context,
      teacherId: profile.id,
    );
    if (o == null || !context.mounted) return;
    showAmsToast(
      context,
      'Kuzatuv ${UzFormat.dateTime(o.scheduledAt)} ga belgilandi',
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return SectionLoader<List<LessonEvaluation>>(
      load: () => GetIt.I<GetTeacherEvaluations>()(profile.id),
      emptyTitle: "Baholash yo'q",
      emptyMessage: '',
      builder: (context, list) => DashboardPanel(
        title: 'Dars baholashlari',
        actionLabel: 'Kuzatuv belgilash',
        onAction: () => _scheduleObservation(context),
        child: list.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(AmsSpace.s16),
                child: AmsStateView(
                  kind: AmsStateKind.empty,
                  title: "Hali baholash yo'q",
                  message:
                      'Metodist dars kuzatuvini belgilaganda natija shu yerda '
                      'chiqadi.',
                  boxed: false,
                ),
              )
            : AmsTable(
                minWidth: 760,
                onRowTap: (_) => context.go(AdminModule.quality.path),
                columns: const [
                  AmsColumn('Sana'),
                  AmsColumn('Guruh va dars'),
                  AmsColumn('Baholovchi', flex: 2),
                  AmsColumn('Ball', end: true),
                  AmsColumn('Holat', flex: 2),
                  AmsColumn('', width: 70, end: true),
                ],
                rows: [
                  for (final e in list)
                    [
                      Text(UzFormat.date(e.date)),
                      Text('${e.groupCode}, ${e.lessonNumber}-dars'),
                      Row(
                        children: [
                          AmsAvatar(
                            e.evaluatorName
                                .split(' ')
                                .map((p) => p[0])
                                .take(2)
                                .join(),
                            size: 28,
                          ),
                          const SizedBox(width: AmsSpace.s8),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.evaluatorName,
                                  style: context.style(AmsText.label),
                                ),
                                _muted(context, e.evaluatorRole.label),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Text('${e.score}', style: context.style(AmsText.label)),
                      AmsBadge(e.status.label, tone: e.status.tone),
                      Text(
                        'Ochish',
                        style: context.style(AmsText.label, color: c.brandText),
                      ),
                    ],
                ],
              ),
      ),
    );
  }
}

// ------------------------------------------------------------- Rivojlanish

class DevelopmentTab extends StatelessWidget {
  const DevelopmentTab({super.key, required this.profile});
  final TeacherProfile profile;

  @override
  Widget build(BuildContext context) => SectionLoader<DevelopmentPlan>(
    load: () => GetIt.I<GetDevelopmentPlan>()(profile.id),
    emptyTitle: "Reja yo'q",
    emptyMessage: 'Rivojlanish rejasi hali tuzilmagan.',
    builder: (context, p) {
      final c = context.ams;
      final plan = Container(
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: AmsRadius.all(AmsRadius.card),
          border: Border.all(color: c.borderDefault),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Rivojlanish rejasi, ${p.year}-yil ${p.quarter}-chorak',
                      style: context.style(AmsText.h3),
                    ),
                  ),
                  AmsBadge(
                    '${p.goals.length} maqsaddan ${p.approvedCount} tasi',
                    tone: AmsTone.info,
                  ),
                ],
              ),
            ),
            AmsTable(
              minWidth: 560,
              columns: const [
                AmsColumn('Maqsad', flex: 2),
                AmsColumn('Dalil', flex: 2),
                AmsColumn('Muddat'),
                AmsColumn('Holat'),
              ],
              rows: [
                for (final g in p.goals)
                  [
                    Text(g.title, style: context.style(AmsText.label)),
                    Text(g.evidence),
                    Text(UzFormat.date(g.dueDate)),
                    AmsBadge(g.status.label, tone: g.status.tone),
                  ],
              ],
            ),
          ],
        ),
      );
      final mentor = DashboardPanel(
        title: 'Mentor izohi',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                p.mentorNote ?? "Mentor hali izoh qoldirmagan.",
                style: context.style(
                  AmsText.bodySmall,
                  color: p.mentorNote == null ? c.textSecondary : null,
                ),
              ),
              const SizedBox(height: AmsSpace.s16),
              _kv(context, 'Mentor', p.mentorName ?? 'Biriktirilmagan'),
              const SizedBox(height: AmsSpace.s8),
              _kv(
                context,
                'Keyingi suhbat',
                p.nextMeeting == null
                    ? 'Belgilanmagan'
                    : UzFormat.date(p.nextMeeting!),
              ),
              const SizedBox(height: AmsSpace.s16),
              AmsButton(
                label: "Maqsad qo'shish",
                icon: LucideIcons.plus,
                variant: AmsButtonVariant.secondary,
                onPressed: () => context.go(GrowthPaths.plan(profile.id)),
              ),
            ],
          ),
        ),
      );
      return pairLayout(plan, mentor, flexA: 2, flexB: 1);
    },
  );

  static Widget _kv(BuildContext context, String k, String v) => Row(
    children: [
      Expanded(child: _muted(context, k)),
      Text(v, style: context.style(AmsText.bodySmallMedium)),
    ],
  );
}

// ----------------------------------------------------------- Daraja tarixi

class LevelPathTab extends StatelessWidget {
  const LevelPathTab({super.key, required this.profile});
  final TeacherProfile profile;

  static String _range(LevelMilestone m) {
    final to = m.to;
    if (to == null) return '${UzFormat.date(m.from)} dan';
    return m.from.year == to.year
        ? '${m.from.year}-yil ${UzFormat.monthName(m.from)} – '
              '${UzFormat.monthName(to)}'
        : '${UzFormat.monthYear(m.from)} – ${UzFormat.monthYear(to)}';
  }

  static String note(LevelStep s) => switch (s.state) {
    LevelStepState.completed =>
      s.milestone?.note ??
          (s.milestone == null ? 'Tugallangan' : _range(s.milestone!)),
    LevelStepState.current =>
      s.level.maxGroups == 0
          ? 'Onbording davom etmoqda'
          : '${s.milestone == null ? '' : '${_range(s.milestone!)}. '}'
                '${s.level.maxGroups} tagacha guruh',
    LevelStepState.next => switch (s.application) {
      LevelApplication(
        status: LevelApplicationStatus.underReview,
        :final requirementsMet,
        :final requirementsTotal,
      ) =>
        "Ariza ko'rib chiqilmoqda. $requirementsTotal talabdan "
            '$requirementsMet tasi bajarilgan',
      _ => 'Talablar bajarilgach, ustoz ariza topshiradi',
    },
    LevelStepState.locked =>
      '${TeacherLevel.values[s.level.rank - 2].label} darajasidan keyin',
  };

  @override
  Widget build(BuildContext context) => SectionLoader<List<LevelStep>>(
    load: () => GetIt.I<GetLevelPath>()(profile),
    emptyTitle: "Tarix yo'q",
    emptyMessage: '',
    builder: (context, steps) {
      final c = context.ams;
      return DashboardPanel(
        title: "Daraja yo'li",
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final s in steps) ...[
                Opacity(
                  opacity: s.state == LevelStepState.locked ? 0.6 : 1,
                  child: Container(
                    padding: const EdgeInsets.all(AmsSpace.s12),
                    decoration: BoxDecoration(
                      color: s.state == LevelStepState.current
                          ? c.brandSubtle
                          : null,
                      borderRadius: AmsRadius.all(AmsRadius.card),
                      border: Border.all(
                        color: s.state == LevelStepState.current
                            ? c.brandPrimary
                            : c.borderDefault,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: c.tone(s.state.tone).bg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            s.state.icon,
                            size: 18,
                            color: c.tone(s.state.tone).fg,
                          ),
                        ),
                        const SizedBox(width: AmsSpace.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.level.label,
                                style: context.style(AmsText.label),
                              ),
                              _muted(context, note(s)),
                            ],
                          ),
                        ),
                        AmsBadge(s.state.label, tone: s.state.tone),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AmsSpace.s8),
              ],
              const SizedBox(height: AmsSpace.s4),
              _muted(
                context,
                'Har bir daraja qarori yozma asos, sana va tasdiqlagan rahbar '
                'bilan saqlanadi.',
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ---------------------------------------------------------------- Faoliyat

class ActivityTab extends StatefulWidget {
  const ActivityTab({super.key, required this.profile});
  final TeacherProfile profile;

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  var _period = ActivityPeriod.month;

  static String _label(ActivityPeriod p) => 'Oxirgi ${p.days} kun';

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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Faoliyat tarixi',
                    style: context.style(AmsText.h3),
                  ),
                ),
                PopupMenuButton<ActivityPeriod>(
                  tooltip: 'Davr',
                  position: PopupMenuPosition.under,
                  onSelected: (p) => setState(() => _period = p),
                  itemBuilder: (_) => [
                    for (final p in ActivityPeriod.values)
                      CheckedPopupMenuItem(
                        value: p,
                        checked: p == _period,
                        child: Text(_label(p)),
                      ),
                  ],
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: c.borderStrong),
                      borderRadius: AmsRadius.all(AmsRadius.control),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _label(_period),
                          style: context.style(AmsText.bodySmallMedium),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          LucideIcons.chevronDown,
                          size: 16,
                          color: c.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SectionLoader<List<ActivityRecord>>(
            key: ValueKey(_period),
            load: () =>
                GetIt.I<GetTeacherActivity>()(widget.profile.id, _period),
            emptyTitle: '',
            emptyMessage: '',
            builder: (context, list) => list.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(AmsSpace.s16),
                    child: AmsStateView(
                      kind: AmsStateKind.empty,
                      title: "Bu davrda faoliyat yo'q",
                      message: 'Davrni kengaytirib ko\'ring.',
                      boxed: false,
                    ),
                  )
                : Column(
                    children: [
                      for (final a in list)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(color: c.borderDefault),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 150,
                                child: _muted(context, UzFormat.dateTime(a.at)),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      a.title,
                                      style: context.style(AmsText.label),
                                    ),
                                    if (a.details != null)
                                      _muted(context, a.details!),
                                  ],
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
    );
  }
}
