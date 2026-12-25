import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

/// "Profilni tahrirlash" drawer'i. Saqlansa — natija, bekor qilinsa — null.
Future<ProfileUpdate?> showEditProfileDrawer(
  BuildContext context,
  TeacherProfile profile,
) async {
  final options = await GetIt.I<GetTeacherFormOptions>()();
  if (!context.mounted) return null;
  final opts = options.valueOrNull;
  if (opts == null) {
    showAmsToast(context, options.failureOrNull!.message, success: false);
    return null;
  }
  final form = _EditForm(
    teacher: profile.summary,
    options: opts,
    update: GetIt.I<UpdateTeacherProfile>(),
    user: context.read<SessionCubit>().user!,
  );
  return showAmsDrawer<ProfileUpdate>(
    context,
    title: 'Profilni tahrirlash',
    subtitle: profile.summary.fullName,
    width: 480,
    builder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => _Body(form: form),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => Row(
        children: [
          Expanded(
            child: AmsButton(
              label: 'Bekor qilish',
              variant: AmsButtonVariant.secondary,
              onPressed: form.saving ? null : () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: AmsButton(
              key: const ValueKey('profile-save'),
              label: 'Saqlash',
              loading: form.saving,
              onPressed: () async {
                final r = await form.save();
                if (r != null && context.mounted) Navigator.of(context).pop(r);
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _EditForm extends ChangeNotifier {
  _EditForm({
    required this.teacher,
    required this.options,
    required this.update,
    required this.user,
  }) : changes = ProfileChanges.of(teacher),
       firstName = TextEditingController(text: teacher.firstName),
       lastName = TextEditingController(text: teacher.lastName),
       limit = TextEditingController(
         text: UzFormat.hours(teacher.weeklyLimitHours),
       );

  final TeacherSummary teacher;
  final TeacherFormOptions options;
  final UpdateTeacherProfile update;
  final AppUser user;

  // Forma drawer bilan birga yo'qoladi; kontrollerlarni yopish yopilish
  // animatsiyasidan keyin kerak bo'lardi, tashqi tinglovchisi esa yo'q.
  final TextEditingController firstName;
  final TextEditingController lastName;
  final TextEditingController limit;
  ProfileChanges changes;

  bool saving = false;
  Map<String, ValidationReason> errors = const {};
  Failure? failure;

  void set(ProfileChanges next, {String? clear}) {
    changes = next;
    if (clear != null) errors = {...errors}..remove(clear);
    notifyListeners();
  }

  String? errorOf(String field) {
    final r = errors[field];
    return r == null ? null : fieldErrorText(field, r);
  }

  Future<ProfileUpdate?> save() async {
    if (saving) return null;
    saving = true;
    failure = null;
    notifyListeners();
    final r = await update(
      teacher,
      changes.copyWith(
        firstName: firstName.text,
        lastName: lastName.text,
        weeklyLimitHours:
            double.tryParse(limit.text.replaceAll(',', '.').trim()) ?? -1,
      ),
      by: user,
    );
    saving = false;
    switch (r) {
      case Ok(:final value):
        notifyListeners();
        return value;
      case Err(failure: InvalidFormFailure(:final fields)):
        errors = fields;
      case Err(:final failure):
        this.failure = failure;
    }
    notifyListeners();
    return null;
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.form});
  final _EditForm form;

  @override
  Widget build(BuildContext context) {
    final f = form;
    final ch = f.changes;
    final o = f.options;
    final mentors = o.mentors.where((m) => m.id != f.teacher.id).toList();
    final onboarding = f.teacher.status == TeacherStatus.onboarding;
    const gap = SizedBox(height: AmsSpace.s16);

    return ListView(
      padding: const EdgeInsets.all(AmsSpace.s24),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AmsTextField(
                label: 'Ism',
                controller: f.firstName,
                error: f.errorOf(UpdateTeacherProfile.firstNameField),
              ),
            ),
            const SizedBox(width: AmsSpace.s12),
            Expanded(
              child: AmsTextField(
                label: 'Familiya',
                controller: f.lastName,
                error: f.errorOf(UpdateTeacherProfile.lastNameField),
              ),
            ),
          ],
        ),
        gap,
        AmsSelectField<String>(
          label: 'Filial',
          value: ch.branchId,
          options: [for (final b in o.branches) b.id],
          optionLabel: (id) =>
              o.branches.where((b) => b.id == id).firstOrNull?.name ?? id,
          onChanged: (v) => f.set(ch.copyWith(branchId: v)),
        ),
        gap,
        AmsChipSelect(
          label: "Yo'nalish",
          options: o.directions,
          selected: ch.directions.toSet(),
          error: f.errorOf(UpdateTeacherProfile.directionsField),
          onChanged: (s) => f.set(
            ch.copyWith(
              directions: [
                for (final d in o.directions)
                  if (s.contains(d)) d,
              ],
            ),
            clear: UpdateTeacherProfile.directionsField,
          ),
        ),
        gap,
        AmsSelectField<String?>(
          label: 'Mentor',
          value: ch.mentorId,
          hint: 'Biriktirilmagan',
          options: [null, for (final m in mentors) m.id],
          optionLabel: (id) => id == null
              ? 'Biriktirilmagan'
              : mentors.where((m) => m.id == id).firstOrNull?.name ?? id,
          onChanged: (v) => f.set(ch.copyWith(mentorId: () => v)),
        ),
        gap,
        AmsTextField(
          key: const ValueKey('profile-limit'),
          label: 'Haftalik chegara',
          controller: f.limit,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
          ],
          suffix: Padding(
            padding: const EdgeInsets.only(right: AmsSpace.s12),
            child: Center(
              widthFactor: 1,
              child: Text(
                'soat',
                style: context.style(
                  AmsText.body,
                  color: context.ams.textSecondary,
                ),
              ),
            ),
          ),
          helper: "O'zgartirish uchun akademik rahbar tasdig'i kerak",
          error: f.errorOf(UpdateTeacherProfile.weeklyLimitField),
        ),
        gap,
        AmsSelectField<TeacherStatus>(
          label: 'Holat',
          value: ch.status,
          options: onboarding
              ? const [TeacherStatus.onboarding]
              : const [
                  TeacherStatus.active,
                  TeacherStatus.inactive,
                  TeacherStatus.archived,
                ],
          optionLabel: (s) => s.label,
          helper: onboarding
              ? "Moslashuvdan onbording yakuniy qarori bilan chiqadi"
              : null,
          onChanged: onboarding ? null : (s) => f.set(ch.copyWith(status: s)),
        ),
        gap,
        const AmsAlert(
          tone: AmsTone.info,
          title: "Daraja bu yerda o'zgarmaydi",
          body: 'Daraja faqat ariza va rahbar qarori bilan o\'zgaradi.',
        ),
        if (f.failure != null) ...[
          gap,
          AmsAlert(
            tone: AmsTone.danger,
            title: 'Profil saqlanmadi',
            body: f.failure!.message,
          ),
        ] else if (f.errors.isNotEmpty) ...[
          gap,
          AmsAlert(
            tone: AmsTone.danger,
            title: 'Profil saqlanmadi',
            body: InvalidFormFailure(f.errors).message,
          ),
        ],
      ],
    );
  }
}
