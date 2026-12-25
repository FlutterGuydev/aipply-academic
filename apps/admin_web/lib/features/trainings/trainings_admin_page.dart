import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../comms_common/comms_widgets.dart';
import 'training_drawers.dart';
import 'training_forms.dart';

final class TrainingsData {
  const TrainingsData({required this.board, required this.courses});
  final TrainingBoard board;
  final List<CourseProposal> courses;

  int get pendingCourses =>
      courses.where((c) => c.status == CourseStatus.pending).length;
}

Future<Result<TrainingsData>> loadTrainingsData() async {
  final (b, c) = await (
    GetIt.I<GetTrainingBoard>()(),
    GetIt.I<GetCourseProposals>()(),
  ).wait;
  if (b.failureOrNull case final f?) return Result.err(f);
  if (c.failureOrNull case final f?) return Result.err(f);
  return Result.ok(
    TrainingsData(board: b.valueOrNull!, courses: c.valueOrNull!),
  );
}

typedef TrainingsCubit = SectionCubit<TrainingsData>;

/// Treninglar (master va diktatorning haftalik majburiyati) va mustaqil
/// o'rganish uchun kurs takliflari (TZ 2.2–2.5).
class TrainingsAdminPage extends StatelessWidget {
  const TrainingsAdminPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => TrainingsCubit(loadTrainingsData)..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  int _tab = 0;

  Future<void> _schedule(TrainingsData d) async {
    final t = await showScheduleTrainingModal(
      context,
      d.board.hosts,
      d.board.now.dateOnly,
    );
    if (t == null || !mounted) return;
    showAmsToast(
      context,
      'Trening belgilandi: ${t.invited.length} ta ustozga xabar boradi',
    );
    setState(() => _tab = 0);
    await context.read<TrainingsCubit>().load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return BlocBuilder<TrainingsCubit, SectionState<TrainingsData>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          PageHeader(
            title: 'Trening va kurslar',
            subtitle: switch (s) {
              SectionLoaded(:final value) =>
                'Kelgusi treninglar: ${value.board.upcoming.length} ta, '
                    'kurs takliflari: ${value.pendingCourses} ta qaror kutmoqda',
              _ => 'Haftalik treninglar, kurs takliflari',
            },
            actions: [
              if (s case SectionLoaded(:final value)
                  when ContentAccess.managesTrainings(me))
                AmsButton(
                  key: const ValueKey('training-new'),
                  label: 'Trening belgilash',
                  icon: LucideIcons.plus,
                  onPressed: () => _schedule(value),
                ),
            ],
          ),
          const SizedBox(height: AmsSpace.s20),
          switch (s) {
            SectionLoading() => const AmsSkeleton(height: 320),
            SectionFailed(:final failure) => AmsStateView(
              kind: AmsStateKind.error,
              title: "Ma'lumot yuklanmadi",
              message: failure.message,
              actionLabel: 'Qayta urinish',
              onAction: () => context.read<TrainingsCubit>().load(),
            ),
            SectionLoaded(:final value) => _Content(
              data: value,
              tab: _tab,
              onTab: (t) => setState(() => _tab = t),
            ),
          },
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.data, required this.tab, required this.onTab});

  final TrainingsData data;
  final int tab;
  final ValueChanged<int> onTab;

  Future<void> _openTraining(BuildContext context, Training t) async {
    final changed = await showTrainingDrawer(context, t, data.board.now);
    if (changed == true && context.mounted) {
      await context.read<TrainingsCubit>().load(silent: true);
    }
  }

  Future<void> _openCourse(BuildContext context, CourseProposal c) async {
    final changed = await showCourseDrawer(context, c);
    if (changed == true && context.mounted) {
      await context.read<TrainingsCubit>().load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = data.board;
    final obligations = b.obligations;
    final missing = obligations
        .where((o) => o.state == ObligationState.missing)
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cardRow([
          AmsKpiCard(
            label: 'Kelgusi treninglar',
            value: '${b.upcoming.length}',
            caption: b.upcoming.isEmpty
                ? "Belgilangan trening yo'q"
                : 'Eng yaqini: ${UzFormat.dateTime(b.upcoming.first.startsAt)}',
            icon: LucideIcons.graduationCap,
          ),
          AmsKpiCard(
            label: 'Davomat kutilmoqda',
            value: '${b.awaitingAttendance}',
            caption: "O'tgan, davomati belgilanmagan",
            icon: LucideIcons.listChecks,
            tone: b.awaitingAttendance > 0 ? AmsTone.warning : AmsTone.success,
            actionLabel: b.awaitingAttendance > 0 ? "Ko'rish" : null,
            onAction: b.awaitingAttendance > 0 ? () => onTab(1) : null,
          ),
          AmsKpiCard(
            label: 'Haftalik majburiyat',
            value: '${obligations.length - missing}/${obligations.length}',
            caption: missing == 0
                ? 'Hamma trener shu hafta trening belgilagan'
                : '$missing ta trener hali belgilamagan',
            icon: LucideIcons.calendarCheck,
            tone: missing > 0 ? AmsTone.danger : AmsTone.success,
            actionLabel: missing > 0 ? "Ko'rish" : null,
            onAction: missing > 0 ? () => onTab(2) : null,
          ),
          AmsKpiCard(
            label: 'Kurs takliflari',
            value: '${data.pendingCourses}',
            caption: 'Xarid qarorini kutmoqda',
            icon: LucideIcons.bookOpen,
            tone: data.pendingCourses > 0 ? AmsTone.warning : AmsTone.neutral,
            actionLabel: data.pendingCourses > 0 ? 'Ochish' : null,
            onAction: data.pendingCourses > 0 ? () => onTab(3) : null,
          ),
        ]),
        const SizedBox(height: AmsSpace.s20),
        AmsTabBar(
          tabs: [
            'Kelgusi · ${b.upcoming.length}',
            "O'tgan · ${b.past.length}",
            'Majburiyat',
            'Kurs takliflari · ${data.pendingCourses}',
          ],
          index: tab,
          onChanged: onTab,
        ),
        const SizedBox(height: AmsSpace.s16),
        switch (tab) {
          0 => _TrainingTable(
            list: b.upcoming,
            now: b.now,
            empty: "Kelgusi trening yo'q",
            onOpen: (t) => _openTraining(context, t),
          ),
          1 => _TrainingTable(
            list: b.past,
            now: b.now,
            empty: "O'tgan trening yo'q",
            onOpen: (t) => _openTraining(context, t),
          ),
          2 => _Obligations(list: obligations),
          _ => _Courses(
            list: data.courses,
            onOpen: (c) => _openCourse(context, c),
          ),
        },
      ],
    );
  }
}

class _TrainingTable extends StatelessWidget {
  const _TrainingTable({
    required this.list,
    required this.now,
    required this.empty,
    required this.onOpen,
  });

  final List<Training> list;
  final DateTime now;
  final String empty;
  final ValueChanged<Training> onOpen;

  @override
  Widget build(BuildContext context) {
    if (list.isEmpty) {
      return AmsStateView(
        kind: AmsStateKind.empty,
        title: empty,
        message:
            'Master va diktatorlar haftasiga kamida bitta trening o\'tadi.',
      );
    }
    return AmsCard(
      padding: EdgeInsets.zero,
      child: AmsTable(
        columns: const [
          AmsColumn('Sana va vaqt', flex: 2),
          AmsColumn('Trening', flex: 4),
          AmsColumn('Trener', flex: 3),
          AmsColumn("Yo'nalish", flex: 1),
          AmsColumn('Ishtirok', flex: 2),
          AmsColumn('Holat', flex: 2),
        ],
        rowKeys: [for (final t in list) ValueKey('training-${t.id}')],
        onRowTap: (i) => onOpen(list[i]),
        rows: [
          for (final t in list)
            [
              TwoLine(
                UzFormat.date(t.startsAt),
                UzFormat.timeRange(t.startsAt, t.endsAt),
              ),
              TwoLine(t.topic, t.place),
              TwoLine(t.host.name, t.host.level.label),
              Text(t.track.short),
              Text(
                t.attended == null
                    ? '${t.invited.length} taklif'
                    : '${t.attended!.length}/${t.invited.length} keldi',
              ),
              () {
                final st = t.stateAt(now);
                return AmsBadge(st.label, tone: st.tone);
              }(),
            ],
        ],
      ),
    );
  }
}

class _Obligations extends StatelessWidget {
  const _Obligations({required this.list});
  final List<TrainingObligation> list;

  @override
  Widget build(BuildContext context) => AmsCard(
    padding: EdgeInsets.zero,
    child: AmsTable(
      columns: const [
        AmsColumn('Trener', flex: 3),
        AmsColumn('Etap', flex: 2),
        AmsColumn('Talab', flex: 3),
        AmsColumn('Shu hafta', flex: 2),
        AmsColumn('Holat', flex: 2),
      ],
      rowKeys: [for (final o in list) ValueKey('obligation-${o.host.id}')],
      rows: [
        for (final o in list)
          [
            Text(o.host.name),
            Text(o.host.level.label),
            Text(
              TrainingAudience.forHost(o.host.level) ==
                      TrainingAudience.allTeachers
                  ? 'Haftasiga 1 ta AI treningi'
                  : 'Haftasiga 1 ta KS yoki AI treningi',
            ),
            Text("${o.held} o'tdi, ${o.scheduled} belgilangan"),
            AmsBadge(o.state.label, tone: o.state.tone),
          ],
      ],
    ),
  );
}

class _Courses extends StatelessWidget {
  const _Courses({required this.list, required this.onOpen});
  final List<CourseProposal> list;
  final ValueChanged<CourseProposal> onOpen;

  @override
  Widget build(BuildContext context) {
    if (list.isEmpty) {
      return const AmsStateView(
        kind: AmsStateKind.empty,
        title: "Kurs taklifi yo'q",
        message: 'Ustozlar ilovadan foydali kurs taklif qiladi.',
      );
    }
    return AmsCard(
      padding: EdgeInsets.zero,
      child: AmsTable(
        columns: const [
          AmsColumn('Ustoz', flex: 3),
          AmsColumn('Kurs', flex: 4),
          AmsColumn('Narx', flex: 2),
          AmsColumn('Progress', flex: 2),
          AmsColumn('Holat', flex: 2),
        ],
        rowKeys: [for (final c in list) ValueKey('course-${c.id}')],
        onRowTap: (i) => onOpen(list[i]),
        rows: [
          for (final c in list)
            [
              TwoLine(c.authorName, c.authorLevel.label),
              TwoLine(c.title, '${c.platform} · ${c.topic}'),
              Text(coursePriceLabel(c)),
              Text(
                c.status.learnable || c.status == CourseStatus.completed
                    ? '${c.progress}%'
                    : '—',
              ),
              AmsBadge(c.status.label, tone: c.status.tone),
            ],
        ],
      ),
    );
  }
}
