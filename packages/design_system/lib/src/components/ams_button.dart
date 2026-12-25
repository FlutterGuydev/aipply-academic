import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/ams_theme.dart';
import '../tokens/ams_tokens.dart';

enum AmsButtonVariant { primary, secondary, ghost, danger }

/// Action/Button: 4 variant × 6 holat (default, hover, pressed, focus,
/// disabled, loading). Holatlarni Material o'zi boshqaradi.
class AmsButton extends StatelessWidget {
  const AmsButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AmsButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = false,
    this.density = AmsDensity.web,
  });

  final String label;
  final VoidCallback? onPressed;
  final AmsButtonVariant variant;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final AmsDensity density;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final (bg, fg, border, hover, pressed) = switch (variant) {
      AmsButtonVariant.primary => (
        c.brandPrimary,
        c.textOnBrand,
        null,
        c.brandHover,
        c.brandPressed,
      ),
      AmsButtonVariant.secondary => (
        c.bgSurface,
        c.textPrimary,
        c.borderStrong,
        c.bgSubtle,
        c.borderDefault,
      ),
      AmsButtonVariant.ghost => (
        Colors.transparent,
        c.brandText,
        null,
        c.brandSubtle,
        c.bgSubtle,
      ),
      AmsButtonVariant.danger => (
        c.bgSurface,
        c.dangerText,
        c.dangerText,
        c.dangerSubtle,
        c.dangerSubtle,
      ),
    };
    final enabled = onPressed != null && !loading;
    final textStyle = context.style(
      density == AmsDensity.mobile ? AmsText.buttonLarge : AmsText.label,
      color: fg,
    );

    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, density.controlHeight)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AmsSpace.s16),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AmsRadius.all(AmsRadius.control)),
      ),
      elevation: const WidgetStatePropertyAll(0),
      textStyle: WidgetStatePropertyAll(textStyle),
      backgroundColor: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.disabled) && !loading) return c.bgSubtle;
        if (s.contains(WidgetState.pressed)) return pressed;
        if (s.contains(WidgetState.hovered)) return hover;
        return bg;
      }),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.disabled) && !loading ? c.textSecondary : fg,
      ),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      side: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.focused)) {
          return BorderSide(color: c.accentDefault, width: 2);
        }
        if (border == null || (s.contains(WidgetState.disabled) && !loading)) {
          return BorderSide.none;
        }
        return BorderSide(color: border);
      }),
    );

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (icon != null)
          Icon(icon, size: 18),
        if (loading || icon != null) const SizedBox(width: AmsSpace.s8),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );

    final button = TextButton(
      onPressed: enabled ? onPressed : (loading ? () {} : null),
      style: style,
      child: content,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Matnli havola: "Jadvalni ochish →".
class AmsLinkButton extends StatelessWidget {
  const AmsLinkButton({
    super.key,
    required this.label,
    this.onPressed,
    this.arrow = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool arrow;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return InkWell(
      onTap: onPressed,
      borderRadius: AmsRadius.all(AmsRadius.chip),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AmsSpace.s4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.style(AmsText.label, color: c.brandText),
              ),
            ),
            if (arrow) ...[
              const SizedBox(width: AmsSpace.s4),
              Icon(LucideIcons.arrowRight, size: 14, color: c.brandText),
            ],
          ],
        ),
      ),
    );
  }
}
