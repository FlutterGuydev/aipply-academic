import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../growth/growth_widgets.dart';
import 'content_shared.dart';

/// Trener (master/diktator) o'z treningini belgilaydi.
Future<Training?> showScheduleTraining(
  BuildContext context, {
  required AppUser me,
  required DateTime now,
}) =>
    showGrowthSheet<Training>(context, (_) => _ScheduleForm(me: me, now: now));

class _ScheduleForm extends StatefulWidget {
  const _ScheduleForm({required this.me, required this.now});
  final AppUser me;
  final DateTime now;

  @override
  State<_ScheduleForm> createState() => _ScheduleFormState();
}

class _ScheduleFormState extends State<_ScheduleForm> {
  final _form = SheetForm();
  final _topic = TextEditingController();
  final _place = TextEditingController();
  late final List<TrainingTrack> _tracks =
      TrainingAudience.forHost(widget.me.level!) == TrainingAudience.allTeachers
      ? const [TrainingTrack.ai]
      : TrainingTrack.values;
  late TrainingTrack? _track = _tracks.length == 1 ? _tracks.single : null;
  late DateTime _day = widget.now.dateOnly.add(const Duration(days: 1));
  int _minute = 15 * 60;
  int _duration = 90;

  static final _slots = [for (var m = 8 * 60; m <= 20 * 60; m += 30) m];

  @override
  void dispose() {
    _form.dispose();
    _topic.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = await _form.submit(
      () => GetIt.I<ScheduleTraining>()(
        TrainingDraft(
          track: _track,
          topic: _topic.text,
          startsAt: _day.add(Duration(minutes: _minute)),
          durationMinutes: _duration,
          place: _place.text,
        ),
        by: widget.me,
      ),
    );
    if (t == null || !mounted) return;
    Navigator.of(context).pop(t);
    showAmsToast(context, 'Trening belgilandi', success: true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _form,
    builder: (context, _) => GrowthSheetBody(
      title: 'Trening belgilash',
      subtitle: TrainingAudience.forHost(widget.me.level!).label,
      children: [
        AmsSelectField<TrainingTrack>(
          key: const ValueKey('training-track'),
          label: "Yo'nalish",
          value: _track,
          options: _tracks,
          optionLabel: (t) => t.label,
          error: _form.errorOf(ScheduleTraining.trackField),
          onChanged: (t) {
            setState(() => _track = t);
            _form.clear(ScheduleTraining.trackField);
          },
        ),
        sheetGap,
        AmsTextField(
          key: const ValueKey('training-topic'),
          label: 'Mavzu',
          controller: _topic,
          density: AmsDensity.mobile,
          error: _form.errorOf(ScheduleTraining.topicField),
          onChanged: (_) => _form.clear(ScheduleTraining.topicField),
        ),
        sheetGap,
        AmsDateField(
          label: 'Sana',
          value: _day,
          firstDate: widget.now.dateOnly,
          lastDate: widget.now.dateOnly.add(const Duration(days: 60)),
          error: _form.errorOf(ScheduleTraining.startsAtField),
          onChanged: (d) => setState(() => _day = d.dateOnly),
        ),
        sheetGap,
        Row(
          children: [
            Expanded(
              child: AmsSelectField<int>(
                key: const ValueKey('training-time'),
                label: 'Vaqt',
                value: _minute,
                options: _slots,
                optionLabel: UzFormat.minuteOfDay,
                onChanged: (m) => setState(() => _minute = m),
              ),
            ),
            const SizedBox(width: AmsSpace.s8),
            Expanded(
              child: AmsSelectField<int>(
                key: const ValueKey('training-duration'),
                label: 'Davomiyligi',
                value: _duration,
                options: const [45, 60, 90, 120],
                optionLabel: (m) => '$m daq',
                onChanged: (m) => setState(() => _duration = m),
              ),
            ),
          ],
        ),
        sheetGap,
        AmsTextField(
          key: const ValueKey('training-place'),
          label: 'Joy',
          hint: '105-xona yoki Onlayn',
          controller: _place,
          density: AmsDensity.mobile,
          error: _form.errorOf(ScheduleTraining.placeField),
          onChanged: (_) => _form.clear(ScheduleTraining.placeField),
        ),
        SheetFailure(_form.failure),
        const SizedBox(height: AmsSpace.s16),
        AmsButton(
          key: const ValueKey('training-save'),
          label: 'Belgilash',
          icon: LucideIcons.calendarPlus,
          expand: true,
          density: AmsDensity.mobile,
          loading: _form.busy,
          onPressed: _form.busy ? null : _save,
        ),
      ],
    ),
  );
}

/// Trener davomatni belgilaydi.
Future<Training?> showTrainingAttendance(
  BuildContext context, {
  required AppUser me,
  required Training training,
}) => showGrowthSheet<Training>(
  context,
  (_) => _AttendanceForm(me: me, training: training),
);

class _AttendanceForm extends StatefulWidget {
  const _AttendanceForm({required this.me, required this.training});
  final AppUser me;
  final Training training;

  @override
  State<_AttendanceForm> createState() => _AttendanceFormState();
}

class _AttendanceFormState extends State<_AttendanceForm> {
  final _form = SheetForm();
  late final Set<String> _attended = {...?widget.training.attended};

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = await _form.submit(
      () => GetIt.I<MarkTrainingAttendance>()(widget.training.id, {
        ..._attended,
      }, by: widget.me),
    );
    if (t == null || !mounted) return;
    Navigator.of(context).pop(t);
    showAmsToast(
      context,
      'Davomat saqlandi: ${_attended.length}/${t.invited.length}',
      success: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.training;
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) => GrowthSheetBody(
        title: 'Davomat',
        subtitle: t.topic,
        children: [
          for (final p in t.invited)
            AmsCheckbox(
              key: ValueKey('attended-${p.id}'),
              label: '${p.name} · ${p.level.title}',
              value: _attended.contains(p.id),
              onChanged: (v) => setState(
                () => v ? _attended.add(p.id) : _attended.remove(p.id),
              ),
            ),
          SheetFailure(_form.failure),
          const SizedBox(height: AmsSpace.s16),
          AmsButton(
            key: const ValueKey('attendance-save'),
            label: 'Saqlash',
            icon: LucideIcons.check,
            expand: true,
            density: AmsDensity.mobile,
            loading: _form.busy,
            onPressed: _form.busy ? null : _save,
          ),
        ],
      ),
    );
  }
}

/// Qatnashgan ustoz treningga baho va fikr qoldiradi.
Future<Training?> showTrainingFeedback(
  BuildContext context, {
  required AppUser me,
  required Training training,
}) => showGrowthSheet<Training>(
  context,
  (_) => _FeedbackForm(me: me, training: training),
);

class _FeedbackForm extends StatefulWidget {
  const _FeedbackForm({required this.me, required this.training});
  final AppUser me;
  final Training training;

  @override
  State<_FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<_FeedbackForm> {
  final _form = SheetForm();
  final _note = TextEditingController();
  int _rating = 0;

  @override
  void dispose() {
    _form.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = await _form.submit(
      () => GetIt.I<LeaveTrainingFeedback>()(
        widget.training.id,
        _rating,
        _note.text,
        by: widget.me,
      ),
    );
    if (t == null || !mounted) return;
    Navigator.of(context).pop(t);
    showAmsToast(context, 'Fikringiz uchun rahmat', success: true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _form,
    builder: (context, _) => GrowthSheetBody(
      title: 'Trening haqida fikr',
      subtitle: widget.training.topic,
      children: [
        Text('Baho', style: context.style(AmsText.label)),
        const SizedBox(height: AmsSpace.s8),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                key: ValueKey('rating-$i'),
                tooltip: '$i',
                onPressed: () => setState(() {
                  _rating = i;
                  _form.clear(LeaveTrainingFeedback.ratingField);
                }),
                icon: Icon(
                  LucideIcons.star,
                  color: i <= _rating
                      ? context.ams.accentDefault
                      : context.ams.textSecondary,
                ),
              ),
          ],
        ),
        if (_form.errorOf(LeaveTrainingFeedback.ratingField) case final e?)
          Text(
            e,
            style: context.style(
              AmsText.caption,
              color: context.ams.dangerText,
            ),
          ),
        sheetGap,
        AmsTextField(
          key: const ValueKey('feedback-note'),
          label: 'Izoh (ixtiyoriy)',
          hint: "Nima foydali bo'ldi, nimani qo'shish kerak",
          controller: _note,
          minLines: 2,
          maxLines: 5,
          density: AmsDensity.mobile,
        ),
        SheetFailure(_form.failure),
        const SizedBox(height: AmsSpace.s16),
        AmsButton(
          key: const ValueKey('feedback-save'),
          label: 'Yuborish',
          icon: LucideIcons.send,
          expand: true,
          density: AmsDensity.mobile,
          loading: _form.busy,
          onPressed: _form.busy ? null : _save,
        ),
      ],
    ),
  );
}
