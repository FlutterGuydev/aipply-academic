import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../comms_common/comms_widgets.dart';

const _durations = [30, 45, 60, 90, 120, 180];

/// Formalar uchun umumiy: xatolar, saqlash holati, umumiy xato matni.
abstract class _Form extends ChangeNotifier {
  bool busy = false;
  Map<String, ValidationReason> errors = const {};
  String? failure;

  String? errorOf(String field) {
    final r = errors[field];
    return r == null ? null : fieldErrorText(field, r);
  }

  void set(VoidCallback change) {
    change();
    notifyListeners();
  }

  /// [run] natijasi: muvaffaqiyat — true.
  Future<bool> submit<T>(Future<Result<T>> Function() run) async {
    if (busy) return false; // Ikki marta bosish — bitta so'rov.
    set(() {
      busy = true;
      failure = null;
    });
    final r = await run();
    busy = false;
    switch (r) {
      case Ok():
        errors = const {};
        notifyListeners();
        return true;
      case Err(failure: InvalidFormFailure(:final fields)):
        errors = fields;
      case Err(failure: ValidationFailure(:final field, :final reason)):
        errors = {field: reason};
      case Err(:final failure):
        this.failure = failure.message;
    }
    notifyListeners();
    return false;
  }
}

Widget _failure(String? text) => text == null
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.only(top: AmsSpace.s16),
        child: AmsAlert(tone: AmsTone.danger, title: text),
      );

Widget _conflicts(List<MeetingConflict> list) {
  if (list.isEmpty) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(top: AmsSpace.s16),
    child: AmsAlert(
      tone: AmsTone.warning,
      title: 'Vaqt to\'qnashuvi',
      body: [
        for (final c in list.take(4))
          '${c.personName}: «${c.meeting.title}», '
              '${UzFormat.timeRange(c.meeting.startsAt, c.meeting.endsAt)}',
        if (list.length > 4) 'Yana ${list.length - 4} ta',
      ].join('\n'),
    ),
  );
}

// ------------------------------------------------------------ yangi uchrashuv

class _CreateForm extends _Form {
  _CreateForm({required this.people, required this.board, required this.today});

  final List<MeetingPerson> people;
  final MeetingBoard board;
  final DateTime today;

  final title = TextEditingController();
  final place = TextEditingController();
  final agenda = TextEditingController();
  MeetingKind? kind;
  DateTime? date;
  int? minute;
  int duration = 60;
  Set<String> participants = {};

  DateTime? get startsAt =>
      date == null || minute == null ? null : atMinute(date!, minute!);

  String nameOf(String id) => people.firstWhere((p) => p.id == id).name;

  List<MeetingConflict> get conflicts {
    final s = startsAt;
    if (s == null || participants.isEmpty) return const [];
    return meetingConflicts(
      board.all,
      participantIds: participants,
      start: s,
      minutes: duration,
    );
  }

  MeetingDraft get draft => MeetingDraft(
    title: title.text,
    kind: kind,
    startsAt: startsAt,
    durationMinutes: duration,
    place: place.text,
    participantIds: participants,
    agenda: agenda.text.split('\n'),
  );
}

/// "Uchrashuv belgilash" oynasi. Saqlangan uchrashuvni qaytaradi.
Future<Meeting?> showCreateMeetingModal(
  BuildContext context,
  MeetingBoard board,
) async {
  final people = await GetIt.I<GetMeetingPeople>()();
  if (!context.mounted) return null;
  if (people case Err(:final failure)) {
    showAmsToast(context, failure.message, success: false);
    return null;
  }
  final user = context.read<SessionCubit>().user!;
  final form = _CreateForm(
    people: people.valueOrNull!.where((p) => p.id != user.id).toList(),
    board: board,
    today: board.now.dateOnly,
  );
  Meeting? created;
  await showAmsModal<void>(
    context,
    title: 'Uchrashuv belgilash',
    subtitle: 'Ishtirokchilarga ilova va Telegram orqali xabar boradi',
    width: 640,
    barrierDismissible: false,
    builder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => _CreateBody(form: form),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => ModalActions(
        label: 'Saqlash',
        busy: form.busy,
        saveKey: const ValueKey('meeting-save'),
        onPressed: () async {
          final ok = await form.submit(() async {
            final r = await GetIt.I<CreateMeeting>()(form.draft, by: user);
            created = r.valueOrNull;
            return r;
          });
          if (ok && context.mounted) Navigator.of(context).pop();
        },
      ),
    ),
  );
  return created;
}

class _CreateBody extends StatelessWidget {
  const _CreateBody({required this.form});
  final _CreateForm form;

  @override
  Widget build(BuildContext context) {
    final f = form;
    final names = {for (final p in f.people) p.name: p.id};
    const gap = SizedBox(height: AmsSpace.s16);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmsTextField(
          key: const ValueKey('meeting-title'),
          label: 'Mavzu',
          controller: f.title,
          hint: 'Masalan: Haftalik metodik kengash',
          error: f.errorOf(CreateMeeting.titleField),
        ),
        gap,
        fieldPair(
          AmsSelectField<MeetingKind>(
            label: 'Turi',
            value: f.kind,
            options: MeetingKind.values,
            optionLabel: (k) => k.label,
            error: f.errorOf(CreateMeeting.kindField),
            onChanged: (k) => f.set(() => f.kind = k),
          ),
          AmsTextField(
            key: const ValueKey('meeting-place'),
            label: 'Joy',
            controller: f.place,
            hint: '301-xona yoki onlayn havola',
            error: f.errorOf(CreateMeeting.placeField),
          ),
        ),
        gap,
        fieldPair(
          AmsDateField(
            label: 'Sana',
            value: f.date,
            firstDate: f.today,
            lastDate: f.today.add(const Duration(days: 120)),
            error: f.errorOf(CreateMeeting.startField),
            onChanged: (d) => f.set(() => f.date = d),
          ),
          fieldPair(
            AmsSelectField<int>(
              label: 'Vaqt',
              value: f.minute,
              options: dayTimeSlots,
              optionLabel: UzFormat.minuteOfDay,
              onChanged: (m) => f.set(() => f.minute = m),
            ),
            AmsSelectField<int>(
              label: 'Davomiyligi',
              value: f.duration,
              options: _durations,
              optionLabel: (d) => '$d daqiqa',
              error: f.errorOf(CreateMeeting.durationField),
              onChanged: (d) => f.set(() => f.duration = d),
            ),
          ),
        ),
        gap,
        AmsChipSelect(
          label: 'Ishtirokchilar',
          options: names.keys.toList(),
          selected: {for (final id in f.participants) f.nameOf(id)},
          error: f.errorOf(CreateMeeting.participantsField),
          helper: f.kind == MeetingKind.oneOnOne
              ? 'Yakkama-yakka suhbat — bitta ishtirokchi'
              : '${f.participants.length} ta tanlangan',
          onChanged: (s) =>
              f.set(() => f.participants = {for (final n in s) names[n]!}),
        ),
        gap,
        AmsTextField(
          key: const ValueKey('meeting-agenda'),
          label: 'Kun tartibi',
          controller: f.agenda,
          minLines: 3,
          maxLines: 6,
          helper: 'Har bir band — yangi qatordan',
          error: f.errorOf(CreateMeeting.agendaField),
        ),
        _conflicts(f.conflicts),
        _failure(f.failure),
      ],
    );
  }
}

// ------------------------------------------------------------------ ko'chirish

class _RescheduleForm extends _Form {
  _RescheduleForm(this.meeting, this.board)
    : date = meeting.startsAt.dateOnly,
      minute = meeting.startsAt.hour * 60 + meeting.startsAt.minute,
      duration = meeting.durationMinutes;

  final Meeting meeting;
  final MeetingBoard board;
  DateTime? date;
  int? minute;
  int duration;

  DateTime? get startsAt =>
      date == null || minute == null ? null : atMinute(date!, minute!);

  List<MeetingConflict> get conflicts {
    final s = startsAt;
    if (s == null) return const [];
    return meetingConflicts(
      board.all,
      participantIds: {for (final p in meeting.participants) p.id},
      start: s,
      minutes: duration,
      excludeId: meeting.id,
    );
  }
}

Future<bool> showRescheduleMeetingModal(
  BuildContext context,
  Meeting meeting,
  MeetingBoard board,
) async {
  final user = context.read<SessionCubit>().user!;
  final form = _RescheduleForm(meeting, board);
  final today = board.now.dateOnly;
  final slots = {
    ...dayTimeSlots,
    if (form.minute != null) form.minute!,
  }.toList()..sort();
  final ok = await showAmsModal<bool>(
    context,
    title: "Uchrashuvni ko'chirish",
    subtitle: meeting.title,
    barrierDismissible: false,
    builder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsDateField(
            label: 'Yangi sana',
            value: form.date,
            firstDate: today,
            lastDate: today.add(const Duration(days: 120)),
            error: form.errorOf(CreateMeeting.startField),
            onChanged: (d) => form.set(() => form.date = d),
          ),
          const SizedBox(height: AmsSpace.s16),
          fieldPair(
            AmsSelectField<int>(
              label: 'Vaqt',
              value: form.minute,
              options: slots,
              optionLabel: UzFormat.minuteOfDay,
              onChanged: (m) => form.set(() => form.minute = m),
            ),
            AmsSelectField<int>(
              label: 'Davomiyligi',
              value: form.duration,
              options: {..._durations, form.duration}.toList()..sort(),
              optionLabel: (d) => '$d daqiqa',
              error: form.errorOf(CreateMeeting.durationField),
              onChanged: (d) => form.set(() => form.duration = d),
            ),
          ),
          _conflicts(form.conflicts),
          const SizedBox(height: AmsSpace.s16),
          const AmsAlert(
            tone: AmsTone.info,
            title: 'Ishtirokchilarga yangi vaqt yuboriladi',
            body: 'Eski vaqt audit jurnalida saqlanadi.',
          ),
          _failure(form.failure),
        ],
      ),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => ModalActions(
        label: "Ko'chirish",
        busy: form.busy,
        saveKey: const ValueKey('meeting-reschedule-save'),
        onPressed: () async {
          final ok = await form.submit(
            () => GetIt.I<RescheduleMeeting>()(
              meeting.id,
              startsAt: form.startsAt,
              durationMinutes: form.duration,
              by: user,
            ),
          );
          if (ok && context.mounted) Navigator.of(context).pop(true);
        },
      ),
    ),
  );
  return ok ?? false;
}

// ---------------------------------------------------------------- bekor qilish

class _ReasonForm extends _Form {
  final reason = TextEditingController();
}

Future<bool> showCancelMeetingModal(
  BuildContext context,
  Meeting meeting,
) async {
  final user = context.read<SessionCubit>().user!;
  final form = _ReasonForm();
  final ok = await showAmsModal<bool>(
    context,
    title: 'Uchrashuvni bekor qilish',
    subtitle: meeting.title,
    barrierDismissible: false,
    builder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsTextField(
            key: const ValueKey('meeting-cancel-reason'),
            label: 'Sabab',
            controller: form.reason,
            minLines: 2,
            maxLines: 4,
            helper:
                'Majburiy, kamida ${CancelMeeting.reasonMin} belgi. '
                "Ishtirokchilarga ko'rinadi",
            error: form.errorOf(CancelMeeting.reasonField),
          ),
          _failure(form.failure),
        ],
      ),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => ModalActions(
        label: 'Bekor qilish',
        danger: true,
        busy: form.busy,
        saveKey: const ValueKey('meeting-cancel-save'),
        onPressed: () async {
          final ok = await form.submit(
            () => GetIt.I<CancelMeeting>()(
              meeting.id,
              reason: form.reason.text,
              by: user,
            ),
          );
          if (ok && context.mounted) Navigator.of(context).pop(true);
        },
      ),
    ),
  );
  return ok ?? false;
}

// --------------------------------------------------------------------- natija

class _ItemRow {
  final title = TextEditingController();
  String? ownerId;
  DateTime? due;
}

class _OutcomeForm extends _Form {
  _OutcomeForm(this.meeting);

  final Meeting meeting;
  final decisions = TextEditingController();
  final items = <_ItemRow>[];

  /// Mas'ul bo'la oladiganlar: tashkilotchi va ishtirokchilar.
  late final owners = {
    meeting.organizerId: meeting.organizerName,
    for (final p in meeting.participants) p.id: p.name,
  };

  OutcomeDraft draft(DateTime today) => OutcomeDraft(
    decisions: decisions.text,
    actionItems: [
      for (final i in items)
        if (i.title.text.trim().isNotEmpty || i.ownerId != null)
          ActionItem(
            title: i.title.text.trim(),
            ownerId: i.ownerId ?? '',
            ownerName: owners[i.ownerId] ?? '',
            dueDate: i.due ?? today,
          ),
    ],
  );
}

Future<bool> showMeetingOutcomeModal(
  BuildContext context,
  Meeting meeting,
) async {
  final user = context.read<SessionCubit>().user!;
  final today = GetIt.I<Clock>().now().dateOnly;
  final form = _OutcomeForm(meeting);
  final ok = await showAmsModal<bool>(
    context,
    title: 'Uchrashuv natijasi',
    subtitle: meeting.title,
    width: 720,
    barrierDismissible: false,
    builder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) {
        final c = context.ams;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AmsTextField(
              key: const ValueKey('meeting-decisions'),
              label: 'Qabul qilingan qarorlar',
              controller: form.decisions,
              minLines: 3,
              maxLines: 6,
              helper:
                  'Majburiy, kamida ${RecordMeetingOutcome.decisionsMin} belgi',
              error: form.errorOf(RecordMeetingOutcome.decisionsField),
            ),
            const SizedBox(height: AmsSpace.s20),
            Text('Topshiriqlar', style: context.style(AmsText.label)),
            if (form.errorOf(RecordMeetingOutcome.actionItemsField)
                case final e?)
              Text(
                e,
                style: context.style(AmsText.caption, color: c.dangerText),
              ),
            const SizedBox(height: AmsSpace.s8),
            for (final (n, i) in form.items.indexed) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: AmsTextField(
                      label: 'Topshiriq',
                      controller: i.title,
                    ),
                  ),
                  const SizedBox(width: AmsSpace.s12),
                  Expanded(
                    flex: 2,
                    child: AmsSelectField<String>(
                      label: "Mas'ul",
                      value: i.ownerId,
                      options: form.owners.keys.toList(),
                      optionLabel: (id) => form.owners[id]!,
                      onChanged: (id) => form.set(() => i.ownerId = id),
                    ),
                  ),
                  const SizedBox(width: AmsSpace.s12),
                  Expanded(
                    flex: 2,
                    child: AmsDateField(
                      label: 'Muddat',
                      value: i.due,
                      firstDate: today,
                      lastDate: today.add(const Duration(days: 120)),
                      onChanged: (d) => form.set(() => i.due = d),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: IconButton(
                      tooltip: "Olib tashlash",
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: () => form.set(() => form.items.removeAt(n)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AmsSpace.s12),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: AmsLinkButton(
                label: "+ Topshiriq qo'shish",
                onPressed: () => form.set(
                  () => form.items.add(
                    _ItemRow()..due = today.add(const Duration(days: 7)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AmsSpace.s8),
            const AmsAlert(
              tone: AmsTone.info,
              title: "Topshiriqlar mas'ullarga boradi",
              body: 'Natija saqlangach, uchrashuv "O\'tkazildi" bo\'ladi.',
            ),
            _failure(form.failure),
          ],
        );
      },
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => ModalActions(
        label: 'Saqlash',
        busy: form.busy,
        saveKey: const ValueKey('meeting-outcome-save'),
        onPressed: () async {
          final ok = await form.submit(
            () => GetIt.I<RecordMeetingOutcome>()(
              meeting.id,
              form.draft(today),
              by: user,
            ),
          );
          if (ok && context.mounted) Navigator.of(context).pop(true);
        },
      ),
    ),
  );
  return ok ?? false;
}
