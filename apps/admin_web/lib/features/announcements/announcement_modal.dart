import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../comms_common/comms_widgets.dart';

class _Form extends ChangeNotifier {
  _Form(this.options, this.today);

  final AudienceOptions options;
  final DateTime today;

  final title = TextEditingController();
  final body = TextEditingController();
  AnnouncementDraft draft = const AnnouncementDraft();
  bool busy = false;
  Map<String, ValidationReason> errors = const {};
  String? failure;

  void update(AnnouncementDraft Function(AnnouncementDraft) change) {
    draft = change(draft);
    notifyListeners();
  }

  String? errorOf(String field) {
    final r = errors[field];
    return r == null ? null : fieldErrorText(field, r);
  }

  AnnouncementDraft get current =>
      draft.copyWith(title: title.text, body: body.text);

  Future<AnnouncementPost?> save(AppUser user) async {
    if (busy) return null; // Ikki marta bosish — bitta so'rov.
    busy = true;
    failure = null;
    notifyListeners();
    final r = await GetIt.I<CreateAnnouncement>()(current, by: user);
    busy = false;
    switch (r) {
      case Ok(:final value):
        return value;
      case Err(failure: InvalidFormFailure(:final fields)):
        errors = fields;
      case Err(:final failure):
        errors = const {};
        this.failure = failure.message;
    }
    notifyListeners();
    return null;
  }

  int? get audienceSize {
    final a = draft.audience;
    return a == null ? null : options.countFor(a);
  }
}

/// "E'lon chiqarish" oynasi. Chiqarilgan e'lonni qaytaradi.
Future<AnnouncementPost?> showAnnouncementModal(BuildContext context) async {
  final options = await GetIt.I<GetAudienceOptions>()();
  if (!context.mounted) return null;
  if (options case Err(:final failure)) {
    showAmsToast(context, failure.message, success: false);
    return null;
  }
  final user = context.read<SessionCubit>().user!;
  final today = GetIt.I<Clock>().now().dateOnly;
  final form = _Form(options.valueOrNull!, today)
    ..draft = AnnouncementDraft(confirmBy: today.add(const Duration(days: 3)));
  AnnouncementPost? created;

  Future<void> save(BuildContext ctx) async {
    created = await form.save(user);
    if (created != null && ctx.mounted) Navigator.of(ctx).pop();
  }

  await showAmsModal<void>(
    context,
    title: "E'lon chiqarish",
    subtitle: 'Ustoz ilovasining bosh sahifasida chiqadi',
    width: 600,
    barrierDismissible: false,
    builder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => _Body(form: form),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => ModalActions(
        label: 'Chiqarish',
        busy: form.busy,
        saveKey: const ValueKey('announcement-save'),
        onPressed: () => save(context),
      ),
    ),
  );
  return created;
}

class _Body extends StatelessWidget {
  const _Body({required this.form});
  final _Form form;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final f = form;
    final d = f.draft;
    const gap = SizedBox(height: AmsSpace.s16);
    final size = f.audienceSize;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmsTextField(
          key: const ValueKey('announcement-title'),
          label: 'Sarlavha',
          controller: f.title,
          hint: 'Masalan: Yangi yil dam olish kunlari',
          error: f.errorOf(CreateAnnouncement.titleField),
        ),
        gap,
        AmsTextField(
          key: const ValueKey('announcement-body'),
          label: 'Matn',
          controller: f.body,
          minLines: 4,
          maxLines: 8,
          maxLength: 2000,
          helper: 'Kamida ${CreateAnnouncement.bodyMin} belgi',
          error: f.errorOf(CreateAnnouncement.bodyField),
        ),
        gap,
        fieldPair(
          AmsSelectField<AudienceKind>(
            label: 'Kimga',
            value: d.audienceKind,
            options: AudienceKind.values,
            optionLabel: (k) => k.label,
            onChanged: (k) => f.update((d) => d.copyWith(audienceKind: k)),
          ),
          switch (d.audienceKind) {
            AudienceKind.all => const SizedBox.shrink(),
            AudienceKind.branch => AmsSelectField<String>(
              label: 'Filial',
              value: d.branchId,
              options: [for (final b in f.options.branches) b.id],
              optionLabel: (id) =>
                  f.options.branches.firstWhere((b) => b.id == id).name,
              error: f.errorOf(CreateAnnouncement.audienceField),
              onChanged: (id) =>
                  f.update((d) => d.copyWith(branchId: () => id)),
            ),
            AudienceKind.level => AmsSelectField<TeacherLevel>(
              label: 'Daraja',
              value: d.level,
              options: TeacherLevel.values,
              optionLabel: (l) => l.label,
              error: f.errorOf(CreateAnnouncement.audienceField),
              onChanged: (l) => f.update((d) => d.copyWith(level: () => l)),
            ),
          },
        ),
        if (size != null) ...[
          const SizedBox(height: AmsSpace.s8),
          Text(
            size == 0
                ? "Bu auditoriyada ustoz yo'q"
                : 'Auditoriya: $size ta ustoz (faol va moslashuvdagi)',
            style: context.style(
              AmsText.caption,
              color: size == 0 ? c.dangerText : c.textSecondary,
            ),
          ),
        ],
        gap,
        AmsCheckbox(
          label: "\"O'qidim\" deb tasdiqlash talab qilinadi",
          value: d.requiresConfirmation,
          onChanged: (v) =>
              f.update((d) => d.copyWith(requiresConfirmation: v)),
        ),
        if (d.requiresConfirmation) ...[
          const SizedBox(height: AmsSpace.s8),
          AmsDateField(
            label: 'Tasdiqlash muddati',
            value: d.confirmBy,
            firstDate: f.today,
            lastDate: f.today.add(const Duration(days: 90)),
            error: f.errorOf(CreateAnnouncement.confirmByField),
            onChanged: (v) => f.update((d) => d.copyWith(confirmBy: () => v)),
          ),
        ],
        if (f.failure != null) ...[
          gap,
          AmsAlert(tone: AmsTone.danger, title: f.failure!),
        ],
      ],
    );
  }
}
