import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

/// Bildirishnomalar — o'ngdan drawer.
Future<void> showNotificationsDrawer(
  BuildContext context,
  String userId,
) async {
  final result = await GetIt.I<GetNotifications>()(userId);
  if (!context.mounted) return;
  final items = result.valueOrNull ?? const <AppNotification>[];
  final now = GetIt.I<Clock>().now();
  final unread = items.where((n) => !n.isRead).length;
  await showAmsDrawer<void>(
    context,
    title: 'Bildirishnomalar',
    subtitle: "$unread ta o'qilmagan",
    width: 440,
    builder: (context) => result.failureOrNull != null
        ? Padding(
            padding: const EdgeInsets.all(AmsSpace.s24),
            child: AmsStateView(
              kind: AmsStateKind.error,
              title: "Ma'lumot yuklanmadi",
              message: result.failureOrNull!.message,
            ),
          )
        : _NotificationList(items: items, now: now, userId: userId),
  );
}

class _NotificationList extends StatefulWidget {
  const _NotificationList({
    required this.items,
    required this.now,
    required this.userId,
  });

  final List<AppNotification> items;
  final DateTime now;
  final String userId;

  @override
  State<_NotificationList> createState() => _NotificationListState();
}

class _NotificationListState extends State<_NotificationList> {
  late var _items = widget.items;
  final _markRead = GetIt.I<MarkNotificationRead>();

  Future<void> _open(AppNotification n) async {
    if (n.isRead) return;
    setState(
      () => _items = [for (final i in _items) i.id == n.id ? i.markRead() : i],
    );
    await _markRead(widget.userId, n.id);
  }

  Future<void> _readAll() async {
    final unread = _items.where((n) => !n.isRead).toList();
    setState(() => _items = [for (final i in _items) i.markRead()]);
    for (final n in unread) {
      await _markRead(widget.userId, n.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(AmsSpace.s24),
        child: AmsStateView(
          kind: AmsStateKind.empty,
          title: "Bildirishnoma yo'q",
          message: "Yangi xabar kelsa, shu yerda ko'rinadi.",
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              for (final n in _items)
                AmsNotificationRow(
                  icon: n.kind.icon,
                  title: n.title,
                  body: n.body,
                  time: UzFormat.stamp(widget.now, n.createdAt),
                  unread: !n.isRead,
                  onTap: () => _open(n),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AmsSpace.s16),
          child: AmsButton(
            label: "Hammasini o'qilgan qilish",
            variant: AmsButtonVariant.secondary,
            expand: true,
            onPressed: _items.any((n) => !n.isRead) ? _readAll : null,
          ),
        ),
      ],
    );
  }
}
