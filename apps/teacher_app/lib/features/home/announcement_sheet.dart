import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

/// E'lon matni va "O'qidim" tugmasi. Tasdiqlangan bo'lsa — true qaytaradi
/// (bosh sahifa yangilanadi). Tasdiq admin paneldagi hisobga tushadi.
Future<bool> showAnnouncementSheet(
  BuildContext context,
  Announcement a,
  AppUser user,
) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: context.ams.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AmsRadius.hero)),
    ),
    builder: (_) => _Sheet(announcement: a, user: user),
  );
  return ok ?? false;
}

class _Sheet extends StatefulWidget {
  const _Sheet({required this.announcement, required this.user});

  final Announcement announcement;
  final AppUser user;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  bool _busy = false;

  Future<void> _acknowledge() async {
    setState(() => _busy = true);
    final r = await GetIt.I<AnnouncementRepository>().acknowledge(
      widget.user.id,
      widget.announcement.id,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold(
      (f) => showAmsToast(context, f.message, success: false),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final a = widget.announcement;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AmsSpace.s20,
          AmsSpace.s16,
          AmsSpace.s20,
          AmsSpace.s20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(LucideIcons.megaphone, size: 20, color: c.brandPrimary),
                const SizedBox(width: AmsSpace.s8),
                Expanded(
                  child: Text(a.title, style: context.style(AmsText.h3)),
                ),
              ],
            ),
            if (a.confirmBy != null) ...[
              const SizedBox(height: AmsSpace.s4),
              Text(
                a.isAcknowledged
                    ? 'Siz tasdiqlagansiz'
                    : "O'qidim deb tasdiqlang, "
                          '${UzFormat.date(a.confirmBy!)} gacha',
                style: context.style(AmsText.caption, color: c.textSecondary),
              ),
            ],
            const SizedBox(height: AmsSpace.s16),
            Flexible(
              child: SingleChildScrollView(
                child: Text(
                  a.body ?? a.title,
                  style: context.style(AmsText.body),
                ),
              ),
            ),
            const SizedBox(height: AmsSpace.s20),
            if (a.isAcknowledged)
              AmsButton(
                key: const Key('announcement-close'),
                label: 'Yopish',
                variant: AmsButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(false),
              )
            else
              AmsButton(
                key: const Key('announcement-ack'),
                label: "O'qidim",
                icon: LucideIcons.check,
                loading: _busy,
                onPressed: _busy ? null : _acknowledge,
              ),
          ],
        ),
      ),
    );
  }
}
