import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../growth/growth_widgets.dart';
import '../shared/load_cubit.dart';
import 'content_shared.dart';
import 'training_sheets.dart';

/// "Treninglar": kelgusi va o'tgan treninglar, fikr qoldirish. Master va
/// diktator o'z haftalik treningini belgilaydi va davomatni yuritadi.
class TrainingsPage extends StatelessWidget {
  const TrainingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return BlocProvider(
      create: (_) =>
          LoadCubit<MyTrainings>(() => GetIt.I<GetMyTrainings>()(me))..load(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Treninglar')),
        body: LoadBuilder<MyTrainings>(
          builder: (context, v) => _TrainingsView(me: me, data: v),
        ),
      ),
    );
  }
}

class _TrainingsView extends StatelessWidget {
  const _TrainingsView({required this.me, required this.data});
  final AppUser me;
  final MyTrainings data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final cubit = context.read<LoadCubit<MyTrainings>>();
    Future<void> run(Future<Training?> Function() sheet) async {
      if (await sheet() != null) await cubit.load(silent: true);
    }

    return GrowthList(
      onRefresh: () => cubit.load(silent: true),
      children: [
        if (d.obligation case final o?) ...[
          GrowthSection(
            title: 'Haftalik majburiyat',
            trailing: AmsBadge(
              o.state.label,
              key: const ValueKey('my-obligation'),
              tone: o.state.tone,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GrowthIconLine(
                  icon: LucideIcons.users,
                  text: TrainingAudience.forHost(me.level!).label,
                ),
                const SizedBox(height: AmsSpace.s4),
                GrowthIconLine(
                  icon: LucideIcons.calendarCheck,
                  text:
                      "Bu hafta: ${o.held} ta o'tkazildi, "
                      '${o.scheduled} ta belgilangan',
                ),
                growthGap,
                AmsButton(
                  key: const ValueKey('training-new'),
                  label: 'Trening belgilash',
                  icon: LucideIcons.calendarPlus,
                  expand: true,
                  density: AmsDensity.mobile,
                  onPressed: () => run(
                    () => showScheduleTraining(context, me: me, now: d.now),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AmsSpace.s24),
        ],
        const AmsSectionHeader(title: 'Kelgusi'),
        const SizedBox(height: AmsSpace.s12),
        if (d.upcoming.isEmpty)
          const AmsStateView(
            kind: AmsStateKind.empty,
            title: "Kelgusi trening yo'q",
            message: 'Yangi trening belgilansa shu yerda chiqadi.',
          ),
        for (final t in d.upcoming)
          _TrainingCard(me: me, t: t, now: d.now, onAction: run),
        const SizedBox(height: AmsSpace.s24),
        const AmsSectionHeader(title: "O'tgan"),
        const SizedBox(height: AmsSpace.s12),
        if (d.past.isEmpty)
          const AmsStateView(
            kind: AmsStateKind.empty,
            title: "Hali trening o'tmagan",
            message: 'Qatnashgan treninglaringiz shu yerda chiqadi.',
          ),
        for (final t in d.past)
          _TrainingCard(me: me, t: t, now: d.now, onAction: run),
      ],
    );
  }
}

class _TrainingCard extends StatelessWidget {
  const _TrainingCard({
    required this.me,
    required this.t,
    required this.now,
    required this.onAction,
  });

  final AppUser me;
  final Training t;
  final DateTime now;
  final Future<void> Function(Future<Training?> Function() sheet) onAction;

  @override
  Widget build(BuildContext context) {
    final state = t.stateAt(now);
    final host = t.host.id == me.id;
    final canFeedback =
        state == TrainingState.held &&
        t.attendedBy(me.id) &&
        !t.feedback.any((f) => f.authorId == me.id);
    final attendance = host && state != TrainingState.upcoming;
    return ContentCard(
      key: ValueKey('training-${t.id}'),
      title: t.topic,
      badge: AmsBadge(
        state == TrainingState.held && !host
            ? (t.attendedBy(me.id) ? 'Qatnashdingiz' : 'Qatnashmadingiz')
            : state.label,
        tone: state == TrainingState.held && !host
            ? (t.attendedBy(me.id) ? AmsTone.success : AmsTone.danger)
            : state.tone,
      ),
      lines: [
        '${t.track.short} · ${host ? 'Siz trenersiz' : t.host.name}',
        '${UzFormat.dateTime(t.startsAt)}–${UzFormat.time(t.endsAt)} · '
            '${t.place}',
        if (host && t.attended != null)
          [
            'Qatnashdi: ${t.attended!.length}/${t.invited.length}',
            if (t.averageRating case final r?) 'baho ${UzFormat.fixed1(r)}',
          ].join(' · '),
      ],
      footer: canFeedback || attendance
          ? Padding(
              padding: const EdgeInsets.only(top: AmsSpace.s12),
              child: canFeedback
                  ? AmsButton(
                      key: ValueKey('feedback-${t.id}'),
                      label: 'Fikr qoldirish',
                      icon: LucideIcons.star,
                      variant: AmsButtonVariant.secondary,
                      density: AmsDensity.mobile,
                      onPressed: () => onAction(
                        () =>
                            showTrainingFeedback(context, me: me, training: t),
                      ),
                    )
                  : AmsButton(
                      key: ValueKey('attendance-${t.id}'),
                      label: t.attended == null
                          ? 'Davomatni belgilash'
                          : "Davomatni o'zgartirish",
                      icon: LucideIcons.listChecks,
                      variant: AmsButtonVariant.secondary,
                      density: AmsDensity.mobile,
                      onPressed: () => onAction(
                        () => showTrainingAttendance(
                          context,
                          me: me,
                          training: t,
                        ),
                      ),
                    ),
            )
          : null,
    );
  }
}
