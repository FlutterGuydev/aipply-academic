import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../comms_common/comms_widgets.dart';
import '../content/content_common.dart';
import 'training_forms.dart';

/// Trening tafsiloti: taklif qilinganlar, davomat, fikrlar, bekor qilish.
/// Natija — o'zgardimi.
Future<bool?> showTrainingDrawer(
  BuildContext context,
  Training t,
  DateTime now,
) {
  final user = context.read<SessionCubit>().user!;
  final state = t.stateAt(now);
  final canMark =
      (state == TrainingState.awaitingAttendance ||
          state == TrainingState.held) &&
      (t.host.id == user.id || ContentAccess.managesTrainings(user));
  final canCancel =
      state == TrainingState.upcoming &&
      (t.host.id == user.id || ContentAccess.managesTrainings(user));
  final form = _AttendanceForm(t);
  return showAmsDrawer<bool>(
    context,
    title: t.topic,
    subtitle: '${t.track.short} · ${t.host.name}',
    width: 560,
    builder: (context) =>
        _TrainingBody(training: t, state: state, form: canMark ? form : null),
    footerBuilder: canMark || canCancel
        ? (context) => ListenableBuilder(
            listenable: form,
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (canCancel)
                  AmsButton(
                    key: const ValueKey('training-cancel'),
                    label: 'Bekor qilish',
                    variant: AmsButtonVariant.danger,
                    onPressed: () async {
                      final r = await showReasonModal<Training>(
                        context,
                        title: 'Treningni bekor qilish',
                        label: 'Sabab',
                        confirmLabel: 'Bekor qilish',
                        field: CancelTraining.reasonField,
                        keyPrefix: 'training-cancel',
                        run: (text) =>
                            GetIt.I<CancelTraining>()(t.id, text, by: user),
                      );
                      if (r != null && context.mounted) {
                        showAmsToast(context, 'Trening bekor qilindi');
                        Navigator.of(context).pop(true);
                      }
                    },
                  ),
                if (canMark)
                  AmsButton(
                    key: const ValueKey('attendance-save'),
                    label: 'Davomatni saqlash',
                    loading: form.busy,
                    onPressed: () async {
                      final r = await form.submit(
                        () => GetIt.I<MarkTrainingAttendance>()(
                          t.id,
                          form.attended,
                          by: user,
                        ),
                      );
                      if (r != null && context.mounted) {
                        showAmsToast(
                          context,
                          'Davomat saqlandi: ${r.attended?.length ?? 0}/'
                          '${r.invited.length}',
                        );
                        Navigator.of(context).pop(true);
                      }
                    },
                  ),
              ],
            ),
          )
        : null,
  );
}

class _AttendanceForm extends ContentFormState {
  _AttendanceForm(Training t) : attended = {...?t.attended};
  final Set<String> attended;
}

class _TrainingBody extends StatelessWidget {
  const _TrainingBody({
    required this.training,
    required this.state,
    required this.form,
  });

  final Training training;
  final TrainingState state;
  final _AttendanceForm? form;

  @override
  Widget build(BuildContext context) {
    final t = training;
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AmsBadge(state.label, tone: state.tone),
        ),
        const SizedBox(height: AmsSpace.s12),
        KvRow(
          'Vaqt',
          '${UzFormat.date(t.startsAt)}, '
              '${UzFormat.timeRange(t.startsAt, t.endsAt)}',
        ),
        KvRow('Joy', t.place),
        KvRow("Yo'nalish", t.track.label),
        KvRow('Trener', '${t.host.name}, ${t.host.level.label}'),
        KvRow('Kimlar uchun', t.audience.label),
        if (t.cancelReason case final r?) KvRow('Bekor sababi', r),
        if (t.averageRating case final avg?)
          KvRow('O\'rtacha baho', '${UzFormat.fixed1(avg)} / 5'),
        const SizedBox(height: AmsSpace.s16),
        Text(
          form != null
              ? 'Davomat (${form!.attended.length}/${t.invited.length})'
              : 'Taklif qilinganlar (${t.invited.length})',
          style: context.style(AmsText.h3),
        ),
        const SizedBox(height: AmsSpace.s8),
        if (form case final f?)
          ListenableBuilder(
            listenable: f,
            builder: (context, _) => Column(
              children: [
                for (final p in t.invited)
                  AmsCheckbox(
                    key: ValueKey('attended-${p.id}'),
                    label: '${p.name} · ${p.level.label}',
                    value: f.attended.contains(p.id),
                    onChanged: (v) => f.set(() {
                      if (v) {
                        f.attended.add(p.id);
                      } else {
                        f.attended.remove(p.id);
                      }
                    }),
                  ),
                formFailure(f.failure),
              ],
            ),
          )
        else
          Wrap(
            spacing: AmsSpace.s8,
            runSpacing: AmsSpace.s8,
            children: [
              for (final p in t.invited)
                AmsBadge(
                  p.name,
                  tone: t.attendedBy(p.id) ? AmsTone.success : AmsTone.neutral,
                ),
            ],
          ),
        if (t.feedback.isNotEmpty) ...[
          const SizedBox(height: AmsSpace.s20),
          Text('Fikrlar', style: context.style(AmsText.h3)),
          const SizedBox(height: AmsSpace.s8),
          for (final f in t.feedback)
            Padding(
              padding: const EdgeInsets.only(bottom: AmsSpace.s8),
              child: Text(
                '${f.authorName}: ${'★' * f.rating}${'☆' * (5 - f.rating)}'
                '${f.note == null ? '' : ' — ${f.note}'}',
                style: context.style(AmsText.bodySmall, color: c.textPrimary),
              ),
            ),
        ],
      ],
    );
  }
}

/// Kurs taklifi: sabab, havola, narx; qaror (tasdiqlash / rad etish).
Future<bool?> showCourseDrawer(BuildContext context, CourseProposal c) {
  final user = context.read<SessionCubit>().user!;
  final canDecide =
      c.status == CourseStatus.pending && ContentAccess.decidesCourses(user);
  final form = ContentFormState();
  return showAmsDrawer<bool>(
    context,
    title: c.title,
    subtitle: '${c.authorName} · ${c.authorLevel.label}',
    width: 520,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AmsBadge(c.status.label, tone: c.status.tone),
        ),
        const SizedBox(height: AmsSpace.s12),
        KvRow('Platforma', c.platform),
        KvRow('Havola', c.link),
        KvRow('Narx', coursePriceLabel(c)),
        KvRow('Mavzu', c.topic),
        KvRow('Taklif qilingan', UzFormat.date(c.createdAt)),
        if (c.decidedByName case final by?)
          KvRow(
            'Qaror',
            '$by${c.decisionNote == null ? '' : ': ${c.decisionNote}'}',
          ),
        if (c.status.learnable || c.status == CourseStatus.completed)
          KvRow('Progress', '${c.progress}%'),
        const SizedBox(height: AmsSpace.s12),
        Text('Nima uchun foydali', style: context.style(AmsText.h3)),
        const SizedBox(height: AmsSpace.s6),
        Text(c.reason, style: context.style(AmsText.bodySmall)),
        if (c.takeaway case final t?) ...[
          const SizedBox(height: AmsSpace.s16),
          Text("Nimani o'rgandi", style: context.style(AmsText.h3)),
          const SizedBox(height: AmsSpace.s6),
          Text(t, style: context.style(AmsText.bodySmall)),
        ],
      ],
    ),
    footerBuilder: canDecide
        ? (context) => ListenableBuilder(
            listenable: form,
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AmsButton(
                  key: const ValueKey('course-reject'),
                  label: 'Rad etish',
                  variant: AmsButtonVariant.secondary,
                  onPressed: () async {
                    final r = await showReasonModal<CourseProposal>(
                      context,
                      title: 'Kurs taklifini rad etish',
                      label: 'Sabab (ustozga boradi)',
                      confirmLabel: 'Rad etish',
                      field: DecideCourseProposal.noteField,
                      keyPrefix: 'course-reject',
                      run: (text) => GetIt.I<DecideCourseProposal>()(
                        c.id,
                        approve: false,
                        note: text,
                        by: user,
                      ),
                    );
                    if (r != null && context.mounted) {
                      showAmsToast(context, 'Taklif rad etildi');
                      Navigator.of(context).pop(true);
                    }
                  },
                ),
                const SizedBox(width: AmsSpace.s12),
                AmsButton(
                  key: const ValueKey('course-approve'),
                  label: 'Xaridni tasdiqlash',
                  loading: form.busy,
                  onPressed: () async {
                    final r = await form.submit(
                      () => GetIt.I<DecideCourseProposal>()(
                        c.id,
                        approve: true,
                        by: user,
                      ),
                    );
                    if (r != null && context.mounted) {
                      showAmsToast(context, 'Kurs xaridi tasdiqlandi');
                      Navigator.of(context).pop(true);
                    } else if (form.failure != null && context.mounted) {
                      showAmsToast(context, form.failure!, success: false);
                    }
                  },
                ),
              ],
            ),
          )
        : null,
  );
}
