import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import 'academic_ui.dart';

/// Forma tanlovlari va hozirgi guruhlar — qoidalarni oldindan ko'rsatish uchun.
Future<(GroupFormOptions, List<AcademicGroup>)?> _loadContext(
  BuildContext context,
) async {
  final results = await Future.wait([
    GetIt.I<GetGroupFormOptions>()().then((r) => r as Result<Object>),
    GetIt.I<GetGroups>()().then((r) => r as Result<Object>),
  ]);
  if (!context.mounted) return null;
  for (final r in results) {
    if (r.failureOrNull case final f?) {
      showAmsToast(context, f.message, success: false);
      return null;
    }
  }
  return (
    results[0].valueOrNull! as GroupFormOptions,
    (results[1].valueOrNull! as GroupsOverview).groups,
  );
}

String _teacherHint(GroupTeacherOption t) {
  final w = t.workload;
  final hours = w == null
      ? ''
      : ', ${UzFormat.hours(w.bookedHours)}/${UzFormat.hours(w.limitHours)} soat';
  return '${t.level.label}, ${t.groupCount}/${t.level.maxGroups} guruh$hours';
}

Widget _footer(
  BuildContext context, {
  required String label,
  required bool busy,
  required VoidCallback? onSave,
  Key? saveKey,
}) => Row(
  children: [
    Expanded(
      child: AmsButton(
        label: 'Bekor qilish',
        variant: AmsButtonVariant.secondary,
        onPressed: busy ? null : () => Navigator.of(context).pop(),
      ),
    ),
    const SizedBox(width: AmsSpace.s12),
    Expanded(
      child: AmsButton(
        key: saveKey,
        label: label,
        loading: busy,
        onPressed: onSave,
      ),
    ),
  ],
);

// ------------------------------------------------------------ yaratish

Future<AcademicGroup?> showCreateGroupModal(BuildContext context) async {
  final ctx = await _loadContext(context);
  if (ctx == null || !context.mounted) return null;
  final form = _CreateForm(
    options: ctx.$1,
    groups: ctx.$2,
    user: context.read<SessionCubit>().user!,
    create: GetIt.I<CreateGroup>(),
    today: GetIt.I<Clock>().now().dateOnly,
  );
  return showAmsModal<AcademicGroup>(
    context,
    title: 'Guruh yaratish',
    subtitle: 'Guruh boshlagan dastur versiyasida davom etadi',
    width: 640,
    builder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => _CreateBody(form: form),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => _footer(
        context,
        label: 'Saqlash',
        busy: form.saving,
        saveKey: const ValueKey('group-save'),
        onSave: () async {
          final g = await form.save();
          if (g != null && context.mounted) Navigator.of(context).pop(g);
        },
      ),
    ),
  );
}

class _CreateForm extends ChangeNotifier {
  _CreateForm({
    required this.options,
    required this.groups,
    required this.user,
    required this.create,
    required this.today,
  }) : draft = GroupDraft(startDate: today);

  final GroupFormOptions options;
  final List<AcademicGroup> groups;
  final AppUser user;
  final CreateGroup create;
  final DateTime today;
  final code = TextEditingController();
  final students = TextEditingController(text: '14');

  GroupDraft draft;
  bool saving = false;
  Map<String, ValidationReason> errors = const {};
  Failure? failure;

  void set(GroupDraft d, {String? clear}) {
    draft = d;
    if (clear != null) errors = {...errors}..remove(clear);
    failure = null;
    notifyListeners();
  }

  Future<AcademicGroup?> save() async {
    if (saving) return null;
    saving = true;
    failure = null;
    notifyListeners();
    final r = await create(
      draft.copyWith(
        code: code.text,
        studentCount: int.tryParse(students.text.trim()) ?? 0,
      ),
      by: user,
      options: options,
      groups: groups,
    );
    saving = false;
    switch (r) {
      case Ok(:final value):
        notifyListeners();
        return value;
      case Err(failure: InvalidFormFailure(:final fields)):
        errors = fields;
      case Err(:final failure):
        errors = const {};
        this.failure = failure;
    }
    notifyListeners();
    return null;
  }
}

class _CreateBody extends StatelessWidget {
  const _CreateBody({required this.form});
  final _CreateForm form;

  @override
  Widget build(BuildContext context) {
    final f = form;
    final d = f.draft;
    final o = f.options;
    final teacher = o.teacher(d.teacherId);
    final rule = teacher == null || d.weekdays.isEmpty || d.startMinute == null
        ? null
        : GroupRules.teacher(
            teacher: teacher,
            slot: WeeklySlot(weekdays: d.weekdays, startMinute: d.startMinute!),
            groups: f.groups,
          );
    final rooms = d.branchId == null
        ? const <String>[]
        : o.rooms[d.branchId] ?? const [];
    const gap = SizedBox(height: AmsSpace.s16, width: AmsSpace.s12);
    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        gap,
        Expanded(child: b),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pair(
          AmsTextField(
            key: const ValueKey('group-code'),
            label: 'Guruh kodi',
            hint: 'PE-18',
            controller: f.code,
            helper: '2–4 harf, chiziqcha, raqam',
            error: errorOf(f.errors, CreateGroup.codeField),
            onChanged: (_) => f.set(d, clear: CreateGroup.codeField),
          ),
          AmsSelectField<String>(
            label: 'Kurs',
            value: d.courseId,
            options: [for (final c in o.courses) c.id],
            optionLabel: (id) =>
                o.courses.where((c) => c.id == id).firstOrNull?.name ?? id,
            error: errorOf(f.errors, CreateGroup.courseField),
            onChanged: (v) {
              final prefix = o.courses.firstWhere((c) => c.id == v).prefix;
              if (f.code.text.trim().isEmpty) f.code.text = '$prefix-';
              f.set(d.copyWith(courseId: v), clear: CreateGroup.courseField);
            },
          ),
        ),
        gap,
        pair(
          AmsSelectField<String>(
            label: 'Filial',
            value: d.branchId,
            options: [
              for (final b in o.branches)
                if ((o.rooms[b.id] ?? const []).isNotEmpty) b.id,
            ],
            optionLabel: (id) =>
                o.branches.where((b) => b.id == id).firstOrNull?.name ?? id,
            error: errorOf(f.errors, CreateGroup.branchField),
            onChanged: (v) => f.set(
              d.copyWith(branchId: v, room: () => null),
              clear: CreateGroup.branchField,
            ),
          ),
          AmsSelectField<String>(
            label: 'Xona',
            value: d.room,
            options: rooms,
            optionLabel: (r) => r,
            hint: d.branchId == null ? 'Avval filialni tanlang' : 'Tanlang',
            enabled: d.branchId != null,
            error: errorOf(f.errors, CreateGroup.roomField),
            onChanged: (v) =>
                f.set(d.copyWith(room: () => v), clear: CreateGroup.roomField),
          ),
        ),
        gap,
        AmsSelectField<String>(
          label: 'Ustoz',
          value: d.teacherId,
          options: [
            for (final t in o.teachers)
              if (t.isActive) t.id,
          ],
          optionLabel: (id) {
            final t = o.teacher(id)!;
            return '${t.name} — ${_teacherHint(t)}';
          },
          error: errorOf(f.errors, CreateGroup.teacherField),
          helper: teacher == null ? null : _teacherHint(teacher),
          onChanged: (v) =>
              f.set(d.copyWith(teacherId: v), clear: CreateGroup.teacherField),
        ),
        gap,
        AmsChipSelect(
          label: 'Dars kunlari',
          options: weekdayLabels,
          selected: weekdaysToLabels(d.weekdays),
          error: errorOf(f.errors, CreateGroup.daysField),
          onChanged: (s) => f.set(
            d.copyWith(weekdays: labelsToWeekdays(s)),
            clear: CreateGroup.daysField,
          ),
        ),
        gap,
        pair(
          AmsSelectField<int>(
            label: 'Boshlanish vaqti',
            value: d.startMinute,
            options: lessonStartMinutes,
            optionLabel: UzFormat.minuteOfDay,
            helper: '90 daqiqalik dars',
            error: errorOf(f.errors, CreateGroup.timeField),
            onChanged: (v) =>
                f.set(d.copyWith(startMinute: v), clear: CreateGroup.timeField),
          ),
          AmsDateField(
            label: 'Birinchi dars',
            value: d.startDate,
            firstDate: f.today,
            lastDate: f.today.add(const Duration(days: 180)),
            error: errorOf(f.errors, CreateGroup.startField),
            onChanged: (v) =>
                f.set(d.copyWith(startDate: v), clear: CreateGroup.startField),
          ),
        ),
        gap,
        SizedBox(
          width: 200,
          child: AmsTextField(
            label: "O'quvchilar soni",
            controller: f.students,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            error: errorOf(f.errors, CreateGroup.studentsField),
            onChanged: (_) => f.set(d, clear: CreateGroup.studentsField),
          ),
        ),
        if (rule != null) ...[
          gap,
          AmsAlert(
            tone: AmsTone.warning,
            title: 'Bu ustozni biriktirib bo\'lmaydi',
            body: RuleFailure(rule).message,
          ),
        ],
        if (f.failure != null) ...[
          gap,
          AmsAlert(
            tone: AmsTone.danger,
            title: 'Guruh saqlanmadi',
            body: f.failure!.message,
          ),
        ] else if (f.errors.isNotEmpty) ...[
          gap,
          AmsAlert(
            tone: AmsTone.danger,
            title: 'Guruh saqlanmadi',
            body: InvalidFormFailure(f.errors).message,
          ),
        ],
      ],
    );
  }
}

// ----------------------------------------------------- ustozni almashtirish

/// Ustozni almashtirish drawer'i. Saqlansa — yangilangan guruh.
Future<AcademicGroup?> showChangeTeacherDrawer(
  BuildContext context,
  AcademicGroup group,
) async {
  final ctx = await _loadContext(context);
  if (ctx == null || !context.mounted) return null;
  final (options, groups) = ctx;
  final user = context.read<SessionCubit>().user!;
  final change = GetIt.I<ChangeGroupTeacher>();
  GroupTeacherOption? selected;
  var busy = false;
  final tick = ValueNotifier(0);
  void setState(VoidCallback f) {
    f();
    tick.value++;
  }

  return showAmsDrawer<AcademicGroup>(
    context,
    title: 'Ustozni almashtirish',
    subtitle: '${group.code}, ${group.slot.label}',
    width: 520,
    builder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) {
        final c = context.ams;
        final teachers =
            [
              for (final t in options.teachers)
                if (t.id != group.teacherId)
                  (
                    t,
                    GroupRules.teacher(
                      teacher: t,
                      slot: group.slot,
                      groups: groups,
                      excludeGroupId: group.id,
                    ),
                  ),
            ]..sort((a, b) {
              if ((a.$2 == null) != (b.$2 == null)) {
                return a.$2 == null ? -1 : 1;
              }
              return (a.$1.workload?.ratio ?? 0).compareTo(
                b.$1.workload?.ratio ?? 0,
              );
            });
        return ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            KeyValue('Hozirgi ustoz', group.teacherName),
            KeyValue(
              'Haftalik soat',
              '+${UzFormat.hours(group.slot.weeklyHours)} soat',
            ),
            const SizedBox(height: AmsSpace.s12),
            for (final (t, rule) in teachers) ...[
              _TeacherTile(
                key: ValueKey('teacher-option-${t.id}'),
                teacher: t,
                rule: rule,
                selected: selected?.id == t.id,
                onTap: rule == null ? () => setState(() => selected = t) : null,
              ),
              const SizedBox(height: AmsSpace.s8),
            ],
            Text(
              "Daraja limiti to'lgan, yuklamasi chegaradan oshadigan yoki shu "
              "vaqtda band ustozni tanlab bo'lmaydi.",
              style: context.style(AmsText.caption, color: c.textSecondary),
            ),
          ],
        );
      },
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) => _footer(
        context,
        label: 'Saqlash',
        busy: busy,
        saveKey: const ValueKey('teacher-save'),
        onSave: () async {
          final t = selected;
          if (t == null) {
            showAmsToast(context, 'Ustozni tanlang', success: false);
            return;
          }
          setState(() => busy = true);
          final r = await change(group, t, by: user, groups: groups);
          if (!context.mounted) return;
          setState(() => busy = false);
          r.fold(
            (f) => showAmsToast(context, f.message, success: false),
            (g) => Navigator.of(context).pop(g),
          );
        },
      ),
    ),
  );
}

class _TeacherTile extends StatelessWidget {
  const _TeacherTile({
    super.key,
    required this.teacher,
    required this.rule,
    required this.selected,
    this.onTap,
  });

  final GroupTeacherOption teacher;
  final AcademicRule? rule;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final t = teacher;
    return Opacity(
      opacity: rule == null ? 1 : .7,
      child: AmsCard(
        onTap: onTap,
        borderColor: selected ? c.brandPrimary : null,
        color: selected ? c.brandSubtle : null,
        padding: const EdgeInsets.all(AmsSpace.s12),
        child: Row(
          children: [
            AmsAvatar(
              t.name.split(' ').map((p) => p[0]).take(2).join(),
              size: 36,
            ),
            const SizedBox(width: AmsSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.name, style: context.style(AmsText.label)),
                  Text(
                    rule == null ? _teacherHint(t) : RuleFailure(rule!).message,
                    style: context.style(
                      AmsText.caption,
                      color: rule == null ? c.textSecondary : c.dangerText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AmsSpace.s8),
            rule == null
                ? const AmsBadge('Mos', tone: AmsTone.success)
                : AmsBadge(switch (rule!) {
                    AcademicRule.teacherAtGroupLimit => 'Limit',
                    AcademicRule.teacherOverloaded => 'Chegara',
                    AcademicRule.teacherBusy => 'Band',
                    _ => 'Faol emas',
                  }, tone: AmsTone.danger),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------- jadval va xona

/// Jadval va xonani o'zgartirish. Saqlansa — yangilangan guruh.
Future<AcademicGroup?> showRescheduleDrawer(
  BuildContext context,
  AcademicGroup group,
) async {
  final ctx = await _loadContext(context);
  if (ctx == null || !context.mounted) return null;
  final (options, groups) = ctx;
  final user = context.read<SessionCubit>().user!;
  final reschedule = GetIt.I<RescheduleGroup>();
  var days = group.slot.weekdays;
  var start = group.slot.startMinute;
  var room = group.room;
  var busy = false;
  var errors = const <String, ValidationReason>{};
  final tick = ValueNotifier(0);
  void setState(VoidCallback f) {
    f();
    tick.value++;
  }

  final rooms = options.rooms[group.branchId] ?? [group.room];
  return showAmsDrawer<AcademicGroup>(
    context,
    title: "Jadvalni o'zgartirish",
    subtitle: '${group.code}, hozir: ${group.slot.label}, ${group.room}',
    width: 480,
    builder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) {
        final slot = WeeklySlot(weekdays: days, startMinute: start);
        final clash = days.isEmpty
            ? null
            : GroupRules.roomClash(
                room: room,
                branchId: group.branchId,
                slot: slot,
                groups: groups,
                excludeGroupId: group.id,
              );
        return ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            AmsChipSelect(
              label: 'Dars kunlari',
              options: weekdayLabels,
              selected: weekdaysToLabels(days),
              error: errorOf(errors, RescheduleGroup.daysField),
              onChanged: (s) => setState(() => days = labelsToWeekdays(s)),
            ),
            const SizedBox(height: AmsSpace.s16),
            AmsSelectField<int>(
              label: 'Boshlanish vaqti',
              value: start,
              options: lessonStartMinutes,
              optionLabel: UzFormat.minuteOfDay,
              error: errorOf(errors, RescheduleGroup.timeField),
              onChanged: (v) => setState(() => start = v),
            ),
            const SizedBox(height: AmsSpace.s16),
            AmsSelectField<String>(
              label: 'Xona',
              value: room,
              options: rooms,
              optionLabel: (r) => r,
              error: errorOf(errors, RescheduleGroup.roomField),
              onChanged: (v) => setState(() => room = v),
            ),
            const SizedBox(height: AmsSpace.s16),
            if (clash != null)
              AmsAlert(
                tone: AmsTone.warning,
                title: '$room shu vaqtda band',
                body:
                    '${clash.code}: ${clash.slot.label}–'
                    '${UzFormat.minuteOfDay(clash.slot.endMinute)}',
              )
            else
              const AmsAlert(
                tone: AmsTone.info,
                title: "Ustoz va o'quvchilarga xabar boradi",
                body:
                    "O'zgarish keyingi darsdan kuchga kiradi va audit "
                    'jurnaliga yoziladi.',
              ),
          ],
        );
      },
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) => _footer(
        context,
        label: 'Saqlash',
        busy: busy,
        saveKey: const ValueKey('reschedule-save'),
        onSave: () async {
          setState(() => busy = true);
          final r = await reschedule(
            group,
            weekdays: days,
            startMinute: start,
            room: room,
            by: user,
            groups: groups,
          );
          if (!context.mounted) return;
          setState(() => busy = false);
          switch (r) {
            case Ok(:final value):
              Navigator.of(context).pop(value);
            case Err(failure: InvalidFormFailure(:final fields)):
              setState(() => errors = fields);
              showAmsToast(
                context,
                InvalidFormFailure(fields).message,
                success: false,
              );
            case Err(:final failure):
              showAmsToast(context, failure.message, success: false);
          }
        },
      ),
    ),
  );
}
