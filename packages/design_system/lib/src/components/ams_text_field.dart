import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/ams_theme.dart';
import '../tokens/ams_tokens.dart';

/// Input/Field: empty, filled, hover, focus, disabled, success, error.
class AmsTextField extends StatelessWidget {
  const AmsTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.error,
    this.success = false,
    this.enabled = true,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.prefixIcon,
    this.prefixText,
    this.suffix,
    this.onSubmitted,
    this.onChanged,
    this.autofillHints,
    this.autofocus = false,
    this.density = AmsDensity.web,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final String? error;
  final bool success;
  final bool enabled;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final IconData? prefixIcon;

  /// Doimiy prefiks, masalan "+998 ".
  final String? prefixText;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;
  final bool autofocus;
  final AmsDensity density;

  /// Izoh maydonlari uchun: bir necha qator.
  final int? maxLines;
  final int? minLines;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final hasError = error != null;
    final borderColor = hasError
        ? c.dangerText
        : success
        ? c.successText
        : c.borderStrong;

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: AmsRadius.all(AmsRadius.control),
          borderSide: BorderSide(color: color, width: width),
        );

    final status = hasError
        ? Icon(LucideIcons.circleX, color: c.dangerText, size: 20)
        : success
        ? Icon(LucideIcons.circleCheck, color: c.successText, size: 20)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: context.style(AmsText.label)),
        const SizedBox(height: AmsSpace.s6),
        TextField(
          controller: controller,
          enabled: enabled,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          inputFormatters: inputFormatters,
          onSubmitted: onSubmitted,
          onChanged: onChanged,
          autofillHints: autofillHints,
          autofocus: autofocus,
          maxLines: maxLines,
          minLines: minLines,
          maxLength: maxLength,
          style: context.style(AmsText.body),
          cursorColor: c.brandPrimary,
          decoration: InputDecoration(
            isDense: true,
            // isDense rejimida minHeight e'tiborga olinmaydi, qator balandligi
            // esa shrift o'lchamiga teng. Balandlik dizayndagidek (veb 44,
            // mobil 48) bo'lishi uchun chekinish shundan hisoblanadi.
            contentPadding: EdgeInsets.symmetric(
              horizontal: AmsSpace.s12,
              vertical: (density.controlHeight - AmsText.body.fontSize!) / 2,
            ),
            hintText: hint,
            counterText: '',
            hintStyle: context.style(AmsText.body, color: c.textSecondary),
            filled: true,
            fillColor: enabled ? c.bgSurface : c.bgSubtle,
            // Prefiks (+998) maydon bo'sh bo'lsa ham doim ko'rinadi.
            prefixIcon: prefixText != null
                ? Padding(
                    padding: const EdgeInsets.only(
                      left: AmsSpace.s12,
                      right: AmsSpace.s4,
                    ),
                    child: Text(
                      prefixText!,
                      style: context.style(AmsText.body),
                    ),
                  )
                : prefixIcon == null
                ? null
                : Icon(prefixIcon, size: 18, color: c.textSecondary),
            prefixIconConstraints: prefixText != null
                ? const BoxConstraints(minWidth: 0, minHeight: 0)
                : null,
            suffixIcon: suffix ?? status,
            enabledBorder: border(borderColor),
            disabledBorder: border(c.borderDefault),
            focusedBorder: border(hasError ? c.dangerText : c.brandPrimary, 2),
            errorBorder: border(c.dangerText),
            focusedErrorBorder: border(c.dangerText, 2),
          ),
        ),
        if (error != null || helper != null) ...[
          const SizedBox(height: AmsSpace.s4),
          Text(
            error ?? helper!,
            style: context.style(
              AmsText.caption,
              color: hasError ? c.dangerText : c.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
