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
import '../teachers/teachers_list_page.dart' show teacherPath;
import 'academic_ui.dart';
import 'group_forms.dart';

/// Guruh sahifasi: ma'lumot, progress, davomat, keyingi darslar, xavf.
class GroupPage extends StatelessWidget {
  const GroupPage({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(groupId),
    create: (_) =>
        SectionCubit<GroupDetail>(() => GetIt.I<GetGroupDetail>()(groupId))
          ..load(),
    child: BlocBuilder<SectionCubit<GroupDetail>, SectionState<GroupDetail>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          Breadcrumb(
            parent: 'Guruhlar',
            path: AdminModule.groups.path,
            current: switch (s) {
              SectionLoaded(:final value) => value.group.code,
              _ => 'Guruh',
            },
          ),
          const SizedBox(height: AmsSpace.s8),
          ...switch (s) {
            SectionLoading() => const [
              AmsSkeleton(height: 40, width: 240),
              SizedBox(height: AmsSpace.s16),
              AmsSkeleton(height: 160),
              SizedBox(height: AmsSpace.s16),
              AmsSkeleton(height: 280),
            ],
            SectionFailed(:final failure) => [
              failureView(
                failure,
                notFoundTitle: 'Guruh topilmadi',
                onRetry: context.read<SectionCubit<GroupDetail>>().load,
              ),
            ],
            SectionLoaded(:final value) => [_Body(detail: value)],
          },
        ],
      ),
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body({required this.detail});
  final GroupDetail detail;

  Future<void> _run(
    BuildContext context,
    Future<AcademicGroup?> Function() open,
    String msg,
  ) async {
    final g = await open();
    if (g == null || !context.mounted) return;
    showAmsToast(context, msg);
    await context.read<SectionCubit<GroupDetail>>().load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final g = detail.group;
    final now = GetIt.I<Clock>().now();
    final a = g.assess(now);
    final canManage = context.read<SessionCubit>().user!.role.canManageGroups;
    final branches = context.read<ShellCubit>().state.branches;
    final branch =
        branches.where((b) => b.id == g.branchId).firstOrNull?.name ??
        g.branchId;
    final t = detail.teacher;
    final w = t?.workload;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: g.code,
          subtitle: '${g.courseName} · ${g.slot.label} · ${g.room}',
          actions: [
            if (canManage) ...[
              AmsButton(
                key: const ValueKey('group-reschedule'),
                label: "Jadvalni o'zgartirish",
                icon: LucideIcons.calendarClock,
                variant: AmsButtonVariant.secondary,
                onPressed: () => _run(
                  context,
                  () => showRescheduleDrawer(context, g),
                  'Jadval saqlandi',
                ),
              ),
              AmsButton(
                key: const ValueKey('group-change-teacher'),
                label: 'Ustozni almashtirish',
                icon: LucideIcons.userRoundCog,
                onPressed: () => _run(
                  context,
                  () => showChangeTeacherDrawer(context, g),
                  'Ustoz almashtirildi',
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AmsSpace.s16),
        cardRow([
          AmsKpiCard(
            label: 'Dars progressi',
            value: '${g.lessonsDone}/${g.lessonsTotal}',
            caption: a.expectedDone > g.lessonsDone
                ? 'Reja bo\'yicha ${a.expectedDone} bo\'lishi kerak edi'
                : 'Reja bo\'yicha',
            icon: LucideIcons.bookOpenCheck,
            tone: a.expectedDone - g.lessonsDone >= GroupAssessment.mediumLag
                ? AmsTone.warning
                : AmsTone.brand,
          ),
          AmsKpiCard(
            label: 'Davomat',
            value: '${(g.attendance * 100).round()}%',
            caption: "Oxirgi 4 hafta, ${g.studentCount} nafar o'quvchi",
            icon: LucideIcons.userCheck,
            tone: g.attendance < GroupAssessment.highAttendance
                ? AmsTone.danger
                : g.attendance < GroupAssessment.mediumAttendance
                ? AmsTone.warning
                : AmsTone.success,
          ),
          AmsKpiCard(
            label: 'Xavf',
            value: a.risk.label,
            caption: a.reasons.isEmpty
                ? "Xavf belgisi yo'q"
                : '${a.reasons.length} ta sabab',
            icon: LucideIcons.shieldAlert,
            tone: a.risk.tone,
          ),
          AmsKpiCard(
            label: 'Ustoz yuklamasi',
            value: w == null
                ? '–'
                : '${UzFormat.hours(w.bookedHours)}/${UzFormat.hours(w.limitHours)}',
            caption: w == null ? "Ma'lumot yo'q" : 'soat, shu hafta',
            icon: LucideIcons.gauge,
            tone: w?.tone ?? AmsTone.neutral,
          ),
        ]),
        gap,
        pairLayout(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TitledCard(
                title: "Guruh ma'lumoti",
                trailing: AmsBadge(
                  'Dastur ${g.versionLabel}',
                  tone: AmsTone.info,
                ),
                child: Column(
                  children: [
                    KeyValue('Kurs', g.courseName),
                    KeyValue(
                      'Ustoz',
                      t == null ? g.teacherName : '${t.name}, ${t.level.label}',
                    ),
                    KeyValue(
                      'Jadval',
                      '${g.slot.label}–${UzFormat.minuteOfDay(g.slot.endMinute)}',
                    ),
                    KeyValue('Xona', g.room),
                    KeyValue('Filial', branch),
                    KeyValue('Boshlangan', UzFormat.date(g.startDate)),
                    KeyValue("O'quvchilar", '${g.studentCount} nafar'),
                    const SizedBox(height: AmsSpace.s8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AmsLinkButton(
                        label: 'Ustoz profili',
                        onPressed: () => context.go(teacherPath(g.teacherId)),
                      ),
                    ),
                  ],
                ),
              ),
              gap,
              TitledCard(
                title: 'Davomat, oxirgi 6 hafta',
                child: g.attendanceHistory.isEmpty
                    ? Text(
                        "Guruh hali boshlanmagan — davomat ma'lumoti yo'q.",
                        style: context.style(
                          AmsText.bodySmall,
                          color: c.textSecondary,
                        ),
                      )
                    : AmsColumnChart(
                        minValue: 0.4,
                        semanticLabel: 'Haftalik davomat',
                        data: [
                          for (var i = 0; i < g.attendanceHistory.length; i++)
                            AmsBarDatum(
                              label: UzFormat.dayMonth(
                                weekStart(now).subtract(
                                  Duration(
                                    days:
                                        7 *
                                        (g.attendanceHistory.length - 1 - i),
                                  ),
                                ),
                              ),
                              value: g.attendanceHistory[i],
                              valueLabel:
                                  '${(g.attendanceHistory[i] * 100).round()}%',
                            ),
                        ],
                      ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TitledCard(
                title: 'Xavf sabablari',
                child: a.reasons.isEmpty
                    ? const AmsAlert(
                        tone: AmsTone.success,
                        title: 'Guruh reja bo\'yicha',
                        body:
                            "Davomat 80% dan yuqori va dasturdan orqada "
                            "qolish yo'q.",
                      )
                    : Column(
                        children: [
                          for (final r in a.reasons)
                            AmsListRow(
                              dense: true,
                              icon: r.kind == RiskReasonKind.lowAttendance
                                  ? LucideIcons.userX
                                  : LucideIcons.clock,
                              iconTone: r.risk.tone,
                              title: riskReasonText(r),
                              badge: AmsBadge(r.risk.label, tone: r.risk.tone),
                            ),
                        ],
                      ),
              ),
              gap,
              TitledCard(
                title: 'Keyingi darslar',
                trailing: AmsLinkButton(
                  label: 'Jadval',
                  onPressed: () => context.go(AdminModule.schedule.path),
                ),
                child: detail.upcoming.isEmpty
                    ? Text(
                        "Yaqin 3 haftada dars yo'q.",
                        style: context.style(
                          AmsText.bodySmall,
                          color: c.textSecondary,
                        ),
                      )
                    : Column(
                        children: [
                          for (final l in detail.upcoming)
                            AmsListRow(
                              dense: true,
                              icon: LucideIcons.presentation,
                              iconTone: l.status.tone,
                              title: '${l.lessonNumber}-dars · ${l.topic}',
                              subtitle:
                                  '${UzFormat.dayHeader(l.startsAt)} · '
                                  '${UzFormat.timeRange(l.startsAt, l.endsAt)} · '
                                  '${l.room}',
                              badge: AmsBadge(
                                l.status.label,
                                tone: l.status.tone,
                              ),
                            ),
                        ],
                      ),
              ),
              gap,
              AmsAlert(
                tone: AmsTone.info,
                title: 'Dastur versiyasi ${g.versionLabel}',
                body:
                    "Guruh boshlagan versiyasida davom etadi. Yangi versiya "
                    'faqat yangi guruhlarga beriladi.',
                actionLabel: 'Dasturni ochish',
                onAction: () =>
                    context.go('${AdminModule.curricula.path}/${g.courseId}'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
