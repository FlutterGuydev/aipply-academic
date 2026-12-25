import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../growth/growth_widgets.dart';
import '../shell/shell_cubit.dart';

/// "Kirish-chiqish" (dars intizomi, TZ 4-bo'lim 2-band): kim darsga o'z
/// vaqtida keldi, kim kech qoldi, kim kelmadi. Oylik xulosa — ustozlar
/// bo'yicha. Kamera/NVR orqali tekshirish — keyingi bosqich.
class CheckInsPage extends StatefulWidget {
  const CheckInsPage({super.key});

  @override
  State<CheckInsPage> createState() => _CheckInsPageState();
}

class _CheckInsPageState extends State<CheckInsPage> {
  late DateTime _date = GetIt.I<Clock>().now().dateOnly;
  int _tab = 0;
  late final _day = SectionCubit<CheckInDay>(
    () => GetIt.I<GetCheckInDay>()(_date),
  )..load();
  late final _month = SectionCubit<List<TeacherPunctuality>>(
    () => GetIt.I<GetMonthlyPunctuality>()(GetIt.I<Clock>().now()),
  );

  @override
  void dispose() {
    _day.close();
    _month.close();
    super.dispose();
  }

  void _shift(int days) {
    setState(
      () => _date = days == 0
          ? GetIt.I<Clock>().now().dateOnly
          : DateTime(_date.year, _date.month, _date.day + days),
    );
    _day.load();
  }

  void _setTab(int i) {
    setState(() => _tab = i);
    if (i == 1 && _month.state is SectionLoading) _month.load();
  }

  Future<void> _openCase(CheckInRow r) async {
    final l = r.lesson;
    final type = r.state == CheckInState.missing
        ? DisciplineType.missedLesson
        : DisciplineType.lateForLesson;
    final initial = r.state == CheckInState.missing
        ? '${l.groupCode}, ${l.lessonNumber}-dars (${UzFormat.time(l.startsAt)}): '
              "darsga kelganlik belgisi qo'yilmagan."
        : '${l.groupCode}, ${l.lessonNumber}-dars: ${UzFormat.time(l.startsAt)} '
              'dagi darsga ${r.lateMinutes} daqiqa kech kelgan '
              '(${UzFormat.time(r.checkInAt!)}).';
    NewDisciplineCase draft(String text) => NewDisciplineCase(
      teacherId: l.teacherId,
      type: type,
      incidentDate: l.startsAt.dateOnly,
      description: text,
    );
    final text = await showTextActionModal(
      context,
      title: 'Intizom ishini ochish',
      subtitle: '${l.teacherName}, ${type.label}',
      label: 'Holat tavsifi',
      confirmLabel: 'Ish ochish',
      field: OpenDisciplineCase.descriptionField,
      initial: initial,
      validate: (t) => {
        for (final e
            in GetIt.I<OpenDisciplineCase>().validate(draft(t)).entries)
          if (e.key == OpenDisciplineCase.descriptionField) e.key: e.value,
      },
      fieldKey: const ValueKey('checkin-case-text'),
      confirmKey: const ValueKey('checkin-case-open'),
    );
    if (text == null || !mounted) return;
    final c = await runGrowthAction(
      context,
      () =>
          GetIt.I<OpenDisciplineCase>()(draft(text), by: currentUser(context)),
      success: 'Intizom ishi ochildi',
    );
    if (c != null && mounted) context.go(GrowthPaths.disciplineCase(c.id));
  }

  @override
  Widget build(BuildContext context) {
    final branchId = context.select((ShellCubit c) => c.state.branchId);
    final role = context.read<SessionCubit>().user?.role;
    return ListView(
      padding: const EdgeInsets.all(AmsSpace.s24),
      children: [
        const PageHeader(
          title: 'Kirish-chiqish',
          subtitle: "Darsga o'z vaqtida kelish, kechikish va kelmaslik",
        ),
        const SizedBox(height: AmsSpace.s16),
        const AmsAlert(
          tone: AmsTone.info,
          title: "Ustoz dars oynasida \"Darsga keldim\" belgisini qo'yadi",
          body:
              "Belgi darsdan 30 daqiqa oldin ochiladi; boshlanishdan 5 daqiqa "
              "o'tgach — kech keldi. Kamera va NVR orqali tekshirish keyingi "
              "bosqichda qo'shiladi.",
        ),
        const SizedBox(height: AmsSpace.s16),
        AmsTabBar(
          tabs: const ['Kun', 'Oylik xulosa'],
          index: _tab,
          onChanged: _setTab,
        ),
        const SizedBox(height: AmsSpace.s16),
        if (_tab == 0)
          BlocProvider.value(
            value: _day,
            child:
                BlocBuilder<SectionCubit<CheckInDay>, SectionState<CheckInDay>>(
                  builder: (context, s) => sectionBody(
                    context,
                    s,
                    builder: (d) => _dayView(
                      context,
                      d.forBranch(branchId),
                      role?.canHandleDiscipline ?? false,
                    ),
                  ),
                ),
          )
        else
          BlocProvider.value(
            value: _month,
            child:
                BlocBuilder<
                  SectionCubit<List<TeacherPunctuality>>,
                  SectionState<List<TeacherPunctuality>>
                >(
                  builder: (context, s) => sectionBody(
                    context,
                    s,
                    builder: (list) => _monthView(context, [
                      for (final p in list)
                        if (branchId == null || p.branchId == branchId) p,
                    ]),
                  ),
                ),
          ),
      ],
    );
  }

  Widget _dayView(BuildContext context, CheckInDay d, bool canOpenCase) {
    final c = context.ams;
    final counted = [
      for (final r in d.rows)
        if (r.state != CheckInState.excluded) r,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              key: const ValueKey('checkin-prev'),
              tooltip: 'Oldingi kun',
              icon: const Icon(LucideIcons.chevronLeft),
              onPressed: () => _shift(-1),
            ),
            Text(UzFormat.dayHeader(d.date), style: context.style(AmsText.h3)),
            IconButton(
              key: const ValueKey('checkin-next'),
              tooltip: 'Keyingi kun',
              icon: const Icon(LucideIcons.chevronRight),
              onPressed: () => _shift(1),
            ),
            const Spacer(),
            AmsButton(
              key: const ValueKey('checkin-today'),
              label: 'Bugun',
              variant: AmsButtonVariant.ghost,
              onPressed: () => _shift(0),
            ),
          ],
        ),
        const SizedBox(height: AmsSpace.s12),
        cardRow([
          for (final (s, icon) in [
            (CheckInState.onTime, LucideIcons.circleCheck),
            (CheckInState.late, LucideIcons.clockAlert),
            (CheckInState.missing, LucideIcons.userX),
            (CheckInState.pending, LucideIcons.clock),
          ])
            AmsKpiCard(
              key: ValueKey('checkin-kpi-${s.name}'),
              label: s.label,
              value: '${d.count(s)}',
              caption: '${counted.length} ta darsdan',
              icon: icon,
              tone: d.count(s) == 0 ? AmsTone.neutral : s.tone,
            ),
        ]),
        gap,
        if (d.rows.isEmpty)
          const AmsStateView(
            kind: AmsStateKind.empty,
            title: "Bu kunda dars yo'q",
            message: 'Boshqa kunni tanlang.',
          )
        else
          AmsCard(
            padding: EdgeInsets.zero,
            child: AmsTable(
              minWidth: 900,
              columns: const [
                AmsColumn('Vaqt', flex: 2),
                AmsColumn('Guruh', flex: 2),
                AmsColumn('Ustoz', flex: 3),
                AmsColumn('Xona', flex: 2),
                AmsColumn('Keldi', flex: 1),
                AmsColumn('Holat', flex: 2),
                AmsColumn('', width: 130, end: true),
              ],
              rowKeys: [
                for (final r in d.rows) ValueKey('checkin-${r.lesson.id}'),
              ],
              rows: [
                for (final r in d.rows)
                  [
                    Text(
                      UzFormat.timeRange(r.lesson.startsAt, r.lesson.endsAt),
                    ),
                    Text(
                      '${r.lesson.groupCode}, ${r.lesson.lessonNumber}-dars',
                    ),
                    Text(r.lesson.teacherName, overflow: TextOverflow.ellipsis),
                    Text(r.lesson.room, overflow: TextOverflow.ellipsis),
                    Text(
                      r.checkInAt == null ? '—' : UzFormat.time(r.checkInAt!),
                    ),
                    Row(
                      children: [
                        Icon(
                          r.state.icon,
                          size: 16,
                          color: c.tone(r.state.tone).fg,
                        ),
                        const SizedBox(width: AmsSpace.s6),
                        Flexible(
                          child: Text(
                            r.lateMinutes > 0
                                ? '${r.state.label}, ${r.lateMinutes} daq.'
                                : r.state.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (canOpenCase &&
                        (r.state == CheckInState.late ||
                            r.state == CheckInState.missing))
                      AmsButton(
                        key: ValueKey('checkin-case-${r.lesson.id}'),
                        label: 'Intizom ishi',
                        variant: AmsButtonVariant.ghost,
                        onPressed: () => _openCase(r),
                      )
                    else
                      const SizedBox.shrink(),
                  ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _monthView(BuildContext context, List<TeacherPunctuality> list) {
    if (list.isEmpty) {
      return const AmsStateView(
        kind: AmsStateKind.empty,
        title: "Bu oyda ma'lumot yo'q",
        message: 'Darslar boshlangach xulosa shu yerda paydo bo\'ladi.',
      );
    }
    return AmsCard(
      padding: EdgeInsets.zero,
      child: AmsTable(
        columns: const [
          AmsColumn('Ustoz', flex: 3),
          AmsColumn('Darslar', flex: 1),
          AmsColumn("O'z vaqtida", flex: 2),
          AmsColumn('Kech', flex: 1),
          AmsColumn('Kelmagan', flex: 1),
          AmsColumn('Jami kechikish', flex: 2),
        ],
        rowKeys: [for (final p in list) ValueKey('punct-${p.teacherId}')],
        rows: [
          for (final p in list)
            [
              Text(p.teacherName, overflow: TextOverflow.ellipsis),
              Text('${p.lessons}'),
              Text('${p.onTime} (${(p.onTimeRate * 100).round()}%)'),
              Text('${p.late}'),
              Text('${p.missing}'),
              Text(p.lateMinutes == 0 ? '—' : '${p.lateMinutes} daqiqa'),
            ],
        ],
      ),
    );
  }
}
