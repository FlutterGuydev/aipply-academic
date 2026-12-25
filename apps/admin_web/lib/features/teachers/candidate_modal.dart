import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

/// "Nomzod qo'shish" oynasi. Saqlangan (yoki mavjud) ustoz id'sini qaytaradi.
Future<String?> showCandidateModal(BuildContext context) async {
  final options = await GetIt.I<GetTeacherFormOptions>()();
  if (!context.mounted) return null;
  final opts = options.valueOrNull;
  if (opts == null) {
    showAmsToast(context, options.failureOrNull!.message, success: false);
    return null;
  }
  final form = _CandidateForm(
    options: opts,
    add: GetIt.I<AddCandidate>(),
    user: context.read<SessionCubit>().user!,
    today: GetIt.I<Clock>().now().dateOnly,
  );
  final result = await showAmsModal<String>(
    context,
    title: "Nomzod qo'shish",
    barrierDismissible: false,
    builder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => _Body(form: form),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AmsButton(
            label: 'Bekor qilish',
            variant: AmsButtonVariant.secondary,
            onPressed: form.saving ? null : () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: AmsSpace.s12),
          AmsButton(
            key: const ValueKey('candidate-save'),
            label: 'Saqlash',
            loading: form.saving,
            onPressed: () async {
              final id = await form.save();
              if (id != null && context.mounted) Navigator.of(context).pop(id);
            },
          ),
        ],
      ),
    ),
  );
  // Forma oyna bilan birga yo'qoladi: tashqi tinglovchisi yo'q. Kontrollerlarni
  // bu yerda yopish mumkin emas — oyna yopilish animatsiyasida hali ishlatiladi.
  if (result != null && context.mounted && form.savedNew) {
    showAmsToast(context, "Nomzod qo'shildi. Onbording dasturi ochildi");
  }
  return result;
}

class _CandidateForm extends ChangeNotifier {
  _CandidateForm({
    required this.options,
    required this.add,
    required this.user,
    required this.today,
  }) : startDate = today,
       branchId = options.branches.firstOrNull?.id;

  final TeacherFormOptions options;
  final AddCandidate add;
  final AppUser user;
  final DateTime today;

  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final phone = TextEditingController();
  String? branchId;
  String? direction;
  String? mentorId;
  DateTime? startDate;

  bool saving = false;
  bool savedNew = false;
  Map<String, ValidationReason> errors = const {};

  /// Takroriy raqam: mavjud ustoz.
  String? existingId;
  Failure? failure;

  void set(VoidCallback change) {
    change();
    notifyListeners();
  }

  CandidateDraft get draft => CandidateDraft(
    firstName: firstName.text,
    lastName: lastName.text,
    phone: UzPhoneInputFormatter.digitsOf(phone.text),
    branchId: branchId,
    direction: direction,
    mentorId: mentorId,
    startDate: startDate,
  );

  String? errorOf(String field) {
    final r = errors[field];
    return r == null ? null : fieldErrorText(field, r);
  }

  /// Maydon o'zgarsa, uning xatosi o'chadi.
  void clearError(String field) {
    if (!errors.containsKey(field) && existingId == null) return;
    set(() {
      errors = {...errors}..remove(field);
      if (field == AddCandidate.phoneField) existingId = null;
    });
  }

  Future<String?> save() async {
    if (saving) return null; // Ikki marta bosish — bitta so'rov.
    set(() {
      saving = true;
      failure = null;
      existingId = null;
    });
    final r = await add(draft, by: user);
    saving = false;
    switch (r) {
      case Ok(:final value):
        savedNew = true;
        notifyListeners();
        return value.id;
      case Err(failure: InvalidFormFailure(:final fields)):
        errors = fields;
      case Err(failure: AlreadyExistsFailure(:final existingId)):
        errors = {AddCandidate.phoneField: ValidationReason.invalidFormat};
        this.existingId = existingId;
      case Err(:final failure):
        this.failure = failure;
    }
    notifyListeners();
    return null;
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.form});
  final _CandidateForm form;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final f = form;
    final o = f.options;
    final mentor = o.mentors.where((m) => m.id == f.mentorId).firstOrNull;
    final existing = f.existingId;
    final invalidCount = f.errors.length;

    Widget pair(Widget a, Widget b) => LayoutBuilder(
      builder: (context, box) => box.maxWidth < 440
          ? Column(
              children: [
                a,
                const SizedBox(height: AmsSpace.s16),
                b,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: a),
                const SizedBox(width: AmsSpace.s16),
                Expanded(child: b),
              ],
            ),
    );
    const gap = SizedBox(height: AmsSpace.s16);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          invalidCount > 0 && existing == null
              ? '$invalidCount ta maydonni to\'g\'rilang'
              : 'Saqlangach, onbording dasturi avtomatik ochiladi',
          style: context.style(
            AmsText.bodySmall,
            color: invalidCount > 0 ? c.dangerText : c.textSecondary,
          ),
        ),
        gap,
        pair(
          AmsTextField(
            label: 'Ism',
            controller: f.firstName,
            error: f.errorOf(AddCandidate.firstNameField),
            onChanged: (_) => f.clearError(AddCandidate.firstNameField),
          ),
          AmsTextField(
            label: 'Familiya',
            controller: f.lastName,
            error: f.errorOf(AddCandidate.lastNameField),
            onChanged: (_) => f.clearError(AddCandidate.lastNameField),
          ),
        ),
        gap,
        AmsTextField(
          key: const ValueKey('candidate-phone'),
          label: 'Telefon raqami',
          controller: f.phone,
          prefixText: '+998 ',
          hint: 'XX XXX XX XX',
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d +]')),
            UzPhoneInputFormatter(),
          ],
          helper: 'Kirish havolasi shu raqamga boradi',
          error: existing != null
              ? 'Bu raqam bilan ustoz allaqachon bor'
              : f.errorOf(AddCandidate.phoneField),
          onChanged: (_) => f.clearError(AddCandidate.phoneField),
        ),
        gap,
        pair(
          AmsSelectField<String>(
            label: 'Filial',
            value: f.branchId,
            options: [for (final b in o.branches) b.id],
            optionLabel: (id) => o.branches.firstWhere((b) => b.id == id).name,
            error: f.errorOf(AddCandidate.branchField),
            onChanged: (v) => f
              ..set(() => f.branchId = v)
              ..clearError(AddCandidate.branchField),
          ),
          AmsSelectField<String>(
            label: "Yo'nalish",
            value: f.direction,
            options: o.directions,
            optionLabel: (d) => d,
            error: f.errorOf(AddCandidate.directionField),
            onChanged: (v) => f
              ..set(() => f.direction = v)
              ..clearError(AddCandidate.directionField),
          ),
        ),
        gap,
        pair(
          AmsSelectField<String>(
            label: 'Mentor',
            value: f.mentorId,
            hint: 'Keyinroq biriktiriladi',
            options: [for (final m in o.mentors) m.id],
            optionLabel: (id) => o.mentors.firstWhere((m) => m.id == id).name,
            helper: mentor == null
                ? null
                : mentor.candidateCount == 0
                ? "Hozir nomzodi yo'q"
                : 'Hozir ${mentor.candidateCount} nomzodi bor',
            onChanged: (v) => f.set(() => f.mentorId = v),
          ),
          AmsDateField(
            label: 'Onbording boshlanishi',
            value: f.startDate,
            firstDate: f.today,
            lastDate: f.today.add(const Duration(days: 180)),
            helper: '${AddCandidate.programDays} kunlik dastur',
            error: f.errorOf(AddCandidate.startDateField),
            onChanged: (d) => f
              ..set(() => f.startDate = d)
              ..clearError(AddCandidate.startDateField),
          ),
        ),
        if (existing != null) ...[
          gap,
          AmsAlert(
            tone: AmsTone.danger,
            title: 'Nomzod saqlanmadi',
            body: 'Bu telefon raqami bilan ustoz allaqachon tizimda bor.',
            actionLabel: 'Profilni ochish',
            onAction: () => Navigator.of(context).pop(existing),
          ),
        ] else if (invalidCount > 0) ...[
          gap,
          AmsAlert(
            tone: AmsTone.danger,
            title: 'Nomzod saqlanmadi',
            body:
                f.errors.length == 1 &&
                    f.errors.containsKey(AddCandidate.phoneField)
                ? "Telefon raqamini to'g'rilang va qayta saqlang."
                : "Belgilangan maydonlarni to'g'rilang va qayta saqlang.",
          ),
        ] else if (f.failure != null) ...[
          gap,
          AmsAlert(
            tone: AmsTone.danger,
            title: 'Nomzod saqlanmadi',
            body: f.failure!.message,
          ),
        ],
      ],
    );
  }
}
