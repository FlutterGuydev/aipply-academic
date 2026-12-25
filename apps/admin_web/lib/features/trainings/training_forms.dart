import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../comms_common/comms_widgets.dart';
import '../content/content_common.dart';

const _durations = [45, 60, 90, 120];

class _ScheduleForm extends ContentFormState {
  ContentPerson? host;
  TrainingTrack? track;
  final topic = TextEditingController();
  final place = TextEditingController();
  DateTime? date;
  int? minute;
  int duration = 90;

  DateTime? get startsAt =>
      date == null || minute == null ? null : atMinute(date!, minute!);

  /// Diktator faqat AI bo'yicha o'tadi.
  List<TrainingTrack> get tracks =>
      host != null && host!.level.rank >= TeacherLevel.dictator.rank
      ? const [TrainingTrack.ai]
      : TrainingTrack.values;
}

/// "Trening belgilash": trener, yo'nalish, mavzu, vaqt va joy.
Future<Training?> showScheduleTrainingModal(
  BuildContext context,
  List<ContentPerson> hosts,
  DateTime today,
) {
  final user = context.read<SessionCubit>().user!;
  final form = _ScheduleForm();
  return showAmsModal<Training>(
    context,
    title: 'Trening belgilash',
    subtitle: "Master — KS yoki AI; diktator — ustozlararo AI treningi",
    width: 600,
    barrierDismissible: false,
    builder: (_) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          fieldPair(
            AmsSelectField<ContentPerson>(
              key: const ValueKey('training-host'),
              label: 'Trener',
              value: form.host,
              options: hosts,
              optionLabel: (h) => '${h.name}, ${h.level.label}',
              error: form.errorOf(ScheduleTraining.hostField),
              onChanged: (h) => form.set(() {
                form.host = h;
                if (!form.tracks.contains(form.track)) form.track = null;
              }),
            ),
            AmsSelectField<TrainingTrack>(
              key: const ValueKey('training-track'),
              label: "Yo'nalish",
              value: form.track,
              options: form.tracks,
              optionLabel: (t) => t.label,
              error: form.errorOf(ScheduleTraining.trackField),
              onChanged: (t) => form.set(() => form.track = t),
            ),
          ),
          if (form.host case final h?) ...[
            const SizedBox(height: AmsSpace.s8),
            Text(
              'Kimlar uchun: ${TrainingAudience.forHost(h.level).label}',
              style: context.style(
                AmsText.caption,
                color: context.ams.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: AmsSpace.s16),
          AmsTextField(
            key: const ValueKey('training-topic'),
            label: 'Mavzu',
            hint: 'Masalan: Excel — pivot jadval bilan dars qurish',
            controller: form.topic,
            error: form.errorOf(ScheduleTraining.topicField),
          ),
          const SizedBox(height: AmsSpace.s16),
          fieldPair(
            AmsDateField(
              label: 'Sana',
              value: form.date,
              firstDate: today,
              lastDate: today.add(const Duration(days: 60)),
              error: form.errorOf(ScheduleTraining.startsAtField),
              onChanged: (d) => form.set(() => form.date = d),
            ),
            AmsSelectField<int>(
              key: const ValueKey('training-time'),
              label: 'Vaqt',
              value: form.minute,
              options: dayTimeSlots,
              optionLabel: UzFormat.minuteOfDay,
              onChanged: (m) => form.set(() => form.minute = m),
            ),
          ),
          const SizedBox(height: AmsSpace.s16),
          fieldPair(
            AmsSelectField<int>(
              label: 'Davomiyligi',
              value: form.duration,
              options: _durations,
              optionLabel: (m) => '$m daqiqa',
              onChanged: (m) => form.set(() => form.duration = m),
            ),
            AmsTextField(
              key: const ValueKey('training-place'),
              label: 'Joy',
              hint: '204-xona yoki Onlayn',
              controller: form.place,
              error: form.errorOf(ScheduleTraining.placeField),
            ),
          ),
          formFailure(form.failure),
          const SizedBox(height: AmsSpace.s20),
          ModalActions(
            label: 'Belgilash',
            busy: form.busy,
            saveKey: const ValueKey('training-save'),
            onPressed: () async {
              final t = await form.submit(
                () => GetIt.I<ScheduleTraining>()(
                  TrainingDraft(
                    hostId: form.host?.id,
                    track: form.track,
                    topic: form.topic.text,
                    startsAt: form.startsAt,
                    durationMinutes: form.duration,
                    place: form.place.text,
                  ),
                  by: user,
                ),
              );
              if (t != null && context.mounted) Navigator.of(context).pop(t);
            },
          ),
        ],
      ),
    ),
  );
}

/// Sabab bilan tasdiqlash oynasi (bekor qilish, rad etish). Natija — matn.
Future<T?> showReasonModal<T>(
  BuildContext context, {
  required String title,
  required String label,
  required String confirmLabel,
  required String field,
  required Future<Result<T>> Function(String text) run,
  bool danger = true,
  String keyPrefix = 'reason',
}) {
  final form = ContentFormState();
  final text = TextEditingController();
  return showAmsModal<T>(
    context,
    title: title,
    builder: (_) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsTextField(
            key: ValueKey('$keyPrefix-text'),
            label: label,
            controller: text,
            minLines: 2,
            maxLines: 4,
            error: form.errorOf(field),
          ),
          formFailure(form.failure),
          const SizedBox(height: AmsSpace.s20),
          ModalActions(
            label: confirmLabel,
            danger: danger,
            busy: form.busy,
            saveKey: ValueKey('$keyPrefix-confirm'),
            onPressed: () async {
              final r = await form.submit(() => run(text.text));
              if (r != null && context.mounted) Navigator.of(context).pop(r);
            },
          ),
        ],
      ),
    ),
  );
}
