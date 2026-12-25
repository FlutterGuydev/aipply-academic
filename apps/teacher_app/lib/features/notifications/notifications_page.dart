import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import 'notifications_cubit.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = context.read<SessionCubit>().user!.id;
    return BlocProvider(
      create: (_) =>
          NotificationsCubit(GetIt.I(), GetIt.I(), GetIt.I(), userId)..load(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bildirishnomalar'),
          leading: IconButton(
            tooltip: 'Orqaga',
            icon: const Icon(LucideIcons.arrowLeft),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          shape: Border(bottom: BorderSide(color: context.ams.borderDefault)),
        ),
        body: BlocBuilder<NotificationsCubit, NotificationsState>(
          builder: (context, s) {
            if (s.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (s.failure != null) {
              return Padding(
                padding: const EdgeInsets.all(AmsSpace.s16),
                child: AmsStateView(
                  kind: AmsStateKind.error,
                  title: "Ma'lumot yuklanmadi",
                  message: s.failure!.message,
                  actionLabel: 'Qayta urinish',
                  onAction: context.read<NotificationsCubit>().load,
                ),
              );
            }
            if (s.items!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(AmsSpace.s16),
                child: AmsStateView(
                  kind: AmsStateKind.empty,
                  title: "Bildirishnoma yo'q",
                  message: "Yangi xabar kelsa, shu yerda ko'rinadi.",
                ),
              );
            }
            return ListView(
              children: [
                for (final n in s.items!)
                  AmsNotificationRow(
                    icon: n.kind.icon,
                    title: n.title,
                    body: n.body,
                    time: UzFormat.stamp(s.now!, n.createdAt),
                    unread: !n.isRead,
                    onTap: () => context.read<NotificationsCubit>().open(n),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
