import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes/engagement_routes.dart';
import 'engagement_widgets.dart';

typedef _HomeData = ({
  CoinStanding? coins,
  List<LessonReminder> reminders,
  List<CultureKind> pendingCulture,
});

/// Bosh sahifa: tanga va o'rin, ertangi dars eslatmasi, yangi qoidalar.
class EngagementHomeCard extends StatelessWidget {
  const EngagementHomeCard({super.key});

  static Future<Result<_HomeData>> _load(String userId) async {
    final (board, reminders, culture) = await (
      GetIt.I<GetCoinBoard>()(),
      GetIt.I<GetLessonReminders>()(userId),
      GetIt.I<GetCulture>()(userId),
    ).wait;
    final f =
        board.failureOrNull ?? reminders.failureOrNull ?? culture.failureOrNull;
    if (f != null) return Result.err(f);
    return Result.ok((
      coins: board.valueOrNull!.standingOf(userId),
      reminders: reminders.valueOrNull!,
      pendingCulture: culture.valueOrNull!.pending,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return EngagementLoader<_HomeData>(
      load: () => _load(me.id),
      skeletonHeight: 120,
      quietErrors: true,
      builder: (context, d, reload) {
        Future<void> open(String path) async {
          await context.push(path);
          reload();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AmsSpace.s24),
            AmsSectionHeader(
              title: 'Reyting va eslatmalar',
              actionLabel: 'Xonalar',
              onAction: () => open(EngagementRoutes.rooms),
            ),
            const SizedBox(height: AmsSpace.s12),
            AmsCard(
              padding: const EdgeInsets.all(AmsSpace.s4),
              child: Column(
                children: [
                  if (d.coins case final s?)
                    AmsListRow(
                      key: const ValueKey('home-coins'),
                      icon: LucideIcons.coins,
                      iconTone: AmsTone.accent,
                      title: "${s.coins} tanga · ${s.rank}-o'rin",
                      subtitle: "Oy reytingi, ${s.onTime} ta ish o'z vaqtida",
                      dense: true,
                      onTap: () => open(EngagementRoutes.rating),
                    ),
                  if (d.reminders.firstOrNull case final r?)
                    AmsListRow(
                      key: const ValueKey('home-reminder'),
                      icon: LucideIcons.bellRing,
                      iconTone: AmsTone.info,
                      title: r.message,
                      subtitle: d.reminders.length > 1
                          ? "Ertaga yana ${d.reminders.length - 1} ta dars"
                          : r.lesson.lesson.topic,
                      dense: true,
                      onTap: () => open(EngagementRoutes.rooms),
                    ),
                  for (final k in d.pendingCulture)
                    AmsListRow(
                      key: ValueKey('home-culture-${k.name}'),
                      icon: k.icon,
                      iconTone: AmsTone.warning,
                      title: '${k.label}: tanishib chiqing',
                      subtitle: 'Yangi versiya — tasdiqlash kerak',
                      badge: const AmsBadge('Yangi', tone: AmsTone.warning),
                      dense: true,
                      onTap: () => open(EngagementRoutes.cultureDoc(k.name)),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
