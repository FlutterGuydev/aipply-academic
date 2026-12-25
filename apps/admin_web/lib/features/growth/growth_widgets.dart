import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../../widgets/section_loader.dart';

/// Rivojlanish, Daraja oshirish, Intizom sahifalari manzillari.
abstract final class GrowthPaths {
  static String get growth => AdminModule.growth.path;
  static String plan(String teacherId) => '$growth/$teacherId';
  static String get promotion => AdminModule.promotion.path;
  static String application(String id) => '$promotion/$id';
  static String get discipline => AdminModule.discipline.path;
  static String disciplineCase(String id) => '$discipline/$id';
}

/// Sarlavha: h1 + izoh, o'ngda tugmalar (tor ekranda pastga tushadi).
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    runSpacing: AmsSpace.s12,
    spacing: AmsSpace.s16,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.style(AmsText.h1)),
          Text(
            subtitle,
            style: context.style(
              AmsText.bodySmall,
              color: context.ams.textSecondary,
            ),
          ),
        ],
      ),
      if (actions.isNotEmpty)
        Wrap(spacing: AmsSpace.s12, runSpacing: AmsSpace.s8, children: actions),
    ],
  );
}

/// "Daraja oshirish / Madina Karimova".
class GrowthBreadcrumb extends StatelessWidget {
  const GrowthBreadcrumb({
    super.key,
    required this.section,
    required this.path,
    this.trail,
  });

  final String section;
  final String path;
  final String? trail;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Wrap(
      children: [
        InkWell(
          onTap: () => context.go(path),
          child: Text(
            section,
            style: context.style(AmsText.bodySmallMedium, color: c.brandText),
          ),
        ),
        if (trail != null)
          Text(
            '  /  $trail',
            style: context.style(AmsText.bodySmall, color: c.textSecondary),
          ),
      ],
    );
  }
}

/// Sarlavhali karta (onbording sahifalaridagi kabi).
class GrowthPanel extends StatelessWidget {
  const GrowthPanel({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 16),
    required this.child,
  });

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: AmsRadius.all(AmsRadius.card),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Expanded(child: Text(title, style: context.style(AmsText.h3))),
                ?trailing,
              ],
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Kalit — qiymat qatori ("Muddat — 25.12.2026").
class FactRow extends StatelessWidget {
  const FactRow(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AmsSpace.s4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 160,
          child: Text(
            label,
            style: context.style(
              AmsText.bodySmall,
              color: context.ams.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(value, style: context.style(AmsText.bodySmallMedium)),
        ),
      ],
    ),
  );
}

/// Ism va initsial: jadvaldagi "Ustoz" katagi.
class PersonCell extends StatelessWidget {
  const PersonCell({
    super.key,
    required this.initials,
    required this.name,
    this.caption,
  });

  final String initials;
  final String name;
  final String? caption;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      AmsAvatar(initials, size: 32),
      const SizedBox(width: AmsSpace.s8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: context.style(AmsText.bodySmallMedium),
              overflow: TextOverflow.ellipsis,
            ),
            if (caption != null)
              Text(
                caption!,
                style: context.style(
                  AmsText.caption,
                  color: context.ams.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    ],
  );
}

/// Bo'lim holati: skelet → kontent yoki xato (qayta urinish bilan).
Widget sectionBody<T>(
  BuildContext context,
  SectionState<T> s, {
  required Widget Function(T value) builder,
  String notFoundTitle = 'Topilmadi',
  String notFoundMessage = "Yozuv o'chirilgan yoki havola noto'g'ri.",
  VoidCallback? onBack,
}) => switch (s) {
  SectionLoading() => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsSkeleton(height: 104),
      SizedBox(height: AmsSpace.s16),
      AmsSkeleton(height: 320),
    ],
  ),
  SectionFailed(failure: NotFoundFailure()) => AmsStateView(
    kind: AmsStateKind.empty,
    title: notFoundTitle,
    message: notFoundMessage,
    actionLabel: onBack == null ? null : "Ro'yxatga qaytish",
    onAction: onBack,
  ),
  SectionFailed(:final failure) => AmsStateView(
    kind: failure is NetworkFailure ? AmsStateKind.offline : AmsStateKind.error,
    title: "Ma'lumot yuklanmadi",
    message: failure.message,
    actionLabel: 'Qayta urinish',
    onAction: () => context.read<SectionCubit<T>>().load(),
  ),
  SectionLoaded(:final value) => builder(value),
};

/// Amalni bajaradi: muvaffaqiyatda toast, xatoda xato matni. Natija qaytadi.
Future<T?> runGrowthAction<T>(
  BuildContext context,
  Future<Result<T>> Function() action, {
  required String success,
}) async {
  final r = await action();
  if (!context.mounted) return r.valueOrNull;
  r.fold(
    (f) => showAmsToast(context, f.message, success: false),
    (_) => showAmsToast(context, success),
  );
  return r.valueOrNull;
}

/// Forma maydonlari xatolari: [InvalidFormFailure] → maydon → matn.
Map<String, String> formErrors(Map<String, ValidationReason> errors) => {
  for (final e in errors.entries) e.key: fieldErrorText(e.key, e.value),
};

/// Modal pastidagi "Bekor qilish" + asosiy tugma.
class ModalActions extends StatelessWidget {
  const ModalActions({
    super.key,
    required this.confirmLabel,
    required this.onConfirm,
    this.confirmKey,
    this.destructive = false,
    this.busy = false,
  });

  final String confirmLabel;
  final VoidCallback onConfirm;
  final Key? confirmKey;
  final bool destructive;
  final bool busy;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AmsSpace.s20),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        AmsButton(
          label: 'Bekor qilish',
          variant: AmsButtonVariant.secondary,
          onPressed: busy ? null : () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: AmsSpace.s12),
        AmsButton(
          key: confirmKey,
          label: confirmLabel,
          loading: busy,
          variant: destructive
              ? AmsButtonVariant.danger
              : AmsButtonVariant.primary,
          onPressed: busy ? null : onConfirm,
        ),
      ],
    ),
  );
}

/// Bitta matn maydonli modal (izoh, sabab, tushuntirish). [validate] —
/// use case'ning `validate` natijasi; bo'sh bo'lsa matn qaytariladi.
Future<String?> showTextActionModal(
  BuildContext context, {
  required String title,
  String? subtitle,
  required String label,
  String? helper,
  required String confirmLabel,
  required String field,
  required Map<String, ValidationReason> Function(String text) validate,
  bool destructive = false,
  Widget? note,
  String initial = '',
  Key? fieldKey,
  Key? confirmKey,
}) => showAmsModal<String>(
  context,
  title: title,
  subtitle: subtitle,
  width: 520,
  barrierDismissible: false,
  builder: (_) => _TextActionForm(
    label: label,
    helper: helper,
    confirmLabel: confirmLabel,
    field: field,
    validate: validate,
    destructive: destructive,
    note: note,
    initial: initial,
    fieldKey: fieldKey,
    confirmKey: confirmKey,
  ),
);

class _TextActionForm extends StatefulWidget {
  const _TextActionForm({
    required this.label,
    required this.helper,
    required this.confirmLabel,
    required this.field,
    required this.validate,
    required this.destructive,
    required this.note,
    required this.initial,
    required this.fieldKey,
    required this.confirmKey,
  });

  final String label;
  final String? helper;
  final String confirmLabel;
  final String field;
  final Map<String, ValidationReason> Function(String) validate;
  final bool destructive;
  final Widget? note;
  final String initial;
  final Key? fieldKey;
  final Key? confirmKey;

  @override
  State<_TextActionForm> createState() => _TextActionFormState();
}

class _TextActionFormState extends State<_TextActionForm> {
  late final _text = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = widget.validate(_text.text)[widget.field];
    setState(
      () =>
          _error = reason == null ? null : fieldErrorText(widget.field, reason),
    );
    if (reason == null) Navigator.of(context).pop(_text.text.trim());
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsTextField(
        key: widget.fieldKey,
        label: widget.label,
        controller: _text,
        minLines: 3,
        maxLines: 5,
        maxLength: 500,
        autofocus: true,
        helper: widget.helper,
        error: _error,
      ),
      if (widget.note != null) ...[gap, widget.note!],
      ModalActions(
        confirmKey: widget.confirmKey,
        confirmLabel: widget.confirmLabel,
        destructive: widget.destructive,
        onConfirm: _submit,
      ),
    ],
  );
}

/// Joriy foydalanuvchi (sahifalar faqat kirilganda ochiladi).
AppUser currentUser(BuildContext context) => context.read<SessionCubit>().user!;
