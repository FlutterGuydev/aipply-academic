import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/ams_theme.dart';
import '../tokens/ams_tokens.dart';
import 'ams_button.dart';

/// Overlay/Drawer — o'ngdan chiqadigan panel (veb). Sarlavha, kontent, pastki tugmalar.
Future<T?> showAmsDrawer<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required WidgetBuilder builder,
  WidgetBuilder? footerBuilder,
  double width = 480,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Yopish',
  barrierColor: const Color(0xFF0B1B3F).withValues(alpha: 0.45),
  transitionDuration: const Duration(milliseconds: 220),
  pageBuilder: (context, _, _) => Align(
    alignment: Alignment.centerRight,
    child: _DrawerBody(
      title: title,
      subtitle: subtitle,
      width: width,
      builder: builder,
      footerBuilder: footerBuilder,
    ),
  ),
  transitionBuilder: (context, anim, _, child) => SlideTransition(
    position: Tween(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
    child: child,
  ),
);

class _DrawerBody extends StatelessWidget {
  const _DrawerBody({
    required this.title,
    required this.subtitle,
    required this.width,
    required this.builder,
    required this.footerBuilder,
  });

  final String title;
  final String? subtitle;
  final double width;
  final WidgetBuilder builder;
  final WidgetBuilder? footerBuilder;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final screen = MediaQuery.sizeOf(context).width;
    return Material(
      color: c.bgSurface,
      elevation: 0,
      child: SizedBox(
        width: screen < width ? screen : width,
        height: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 12, 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.borderDefault)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: context.style(AmsText.h2)),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: context.style(
                              AmsText.bodySmall,
                              color: c.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Yopish',
                    icon: Icon(LucideIcons.x, color: c.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(child: Builder(builder: builder)),
            if (footerBuilder != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.borderDefault)),
                ),
                child: Builder(builder: footerBuilder!),
              ),
          ],
        ),
      ),
    );
  }
}

/// Overlay/Modal — markaziy oyna: sarlavha, izoh, kontent va pastki tugmalar.
Future<T?> showAmsModal<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required WidgetBuilder builder,
  WidgetBuilder? footerBuilder,
  double width = 560,
  bool barrierDismissible = true,
}) => showDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  barrierColor: const Color(0xFF0B1B3F).withValues(alpha: 0.45),
  builder: (context) {
    final c = context.ams;
    return Dialog(
      backgroundColor: c.bgSurface,
      insetPadding: const EdgeInsets.all(AmsSpace.s24),
      shape: RoundedRectangleBorder(
        borderRadius: AmsRadius.all(AmsRadius.hero),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: width,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: context.style(AmsText.h2)),
                        if (subtitle != null)
                          Text(
                            subtitle,
                            style: context.style(
                              AmsText.bodySmall,
                              color: c.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Yopish',
                    icon: Icon(LucideIcons.x, color: c.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                child: Builder(builder: builder),
              ),
            ),
            if (footerBuilder != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.borderDefault)),
                ),
                child: Builder(builder: footerBuilder),
              ),
          ],
        ),
      ),
    );
  },
);

/// Tasdiqlash dialogi: "Vazifani tasdiqlaysizmi? Bu amal audit jurnaliga yoziladi."
Future<bool> showAmsConfirm(
  BuildContext context, {
  required String title,
  String message = 'Bu amal audit jurnaliga yoziladi.',
  required String confirmLabel,
  bool destructive = false,
}) async {
  final c = context.ams;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: c.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: AmsRadius.all(AmsRadius.hero),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(AmsSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.style(AmsText.h3)),
              const SizedBox(height: AmsSpace.s8),
              Text(
                message,
                style: context.style(AmsText.bodySmall, color: c.textSecondary),
              ),
              const SizedBox(height: AmsSpace.s24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AmsButton(
                    label: 'Ortga',
                    variant: AmsButtonVariant.secondary,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(width: AmsSpace.s12),
                  AmsButton(
                    label: confirmLabel,
                    variant: destructive
                        ? AmsButtonVariant.danger
                        : AmsButtonVariant.primary,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return ok ?? false;
}
