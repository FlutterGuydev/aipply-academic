import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes/content_routes.dart';
import '../../content/content_shared.dart';
import '../../shared/load_cubit.dart';

/// Bosh sahifadagi bo'lim: shu haftaning material/video normasi va
/// navbatdagi trening. Har bir vidjet o'z yuqori oralig'ini o'zi qo'yadi.
List<Widget> contentHomeSections(BuildContext context) => const [
  _ContentHome(key: ValueKey('home-content')),
];

typedef _HomeData = ({MyContent content, MyTrainings trainings});

Future<Result<_HomeData>> _load(AppUser me) async {
  final sl = GetIt.I;
  final (c, t) = await (sl<GetMyContent>()(me), sl<GetMyTrainings>()(me)).wait;
  if (c.failureOrNull case final f?) return Result.err(f);
  if (t.failureOrNull case final f?) return Result.err(f);
  return Result.ok((content: c.valueOrNull!, trainings: t.valueOrNull!));
}

class _ContentHome extends StatelessWidget {
  const _ContentHome({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return BlocProvider(
      create: (_) => LoadCubit<_HomeData>(() => _load(me))..load(),
      child: BlocBuilder<LoadCubit<_HomeData>, Load<_HomeData>>(
        builder: (context, state) => switch (state) {
          Loaded<_HomeData>(:final value) => _Card(data: value),
          // Yuklanmasa bosh sahifa baribir ishlaydi — bo'lim chiqmaydi.
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.data});
  final _HomeData data;

  @override
  Widget build(BuildContext context) {
    final c = data.content;
    final next = data.trainings.next;
    if (!c.producer && next == null) return const SizedBox.shrink();
    final cubit = context.read<LoadCubit<_HomeData>>();
    Future<void> open(String route) async {
      await context.push(route);
      cubit.load(silent: true);
    }

    return Padding(
      padding: const EdgeInsets.only(top: AmsSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsSectionHeader(
            title: 'Material va treninglar',
            actionLabel: 'Barchasi',
            onAction: () => open(ContentRoutes.content),
          ),
          const SizedBox(height: AmsSpace.s12),
          AmsCard(
            padding: const EdgeInsets.all(AmsSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (c.producer)
                  InkWell(
                    key: const ValueKey('home-content-quota'),
                    onTap: () => open(ContentRoutes.content),
                    child: Padding(
                      padding: const EdgeInsets.all(AmsSpace.s12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            "Mavzular: ${c.topics.map((t) => t.label).join(', ')}",
                            style: context.style(
                              AmsText.bodySmall,
                              color: context.ams.textSecondary,
                            ),
                          ),
                          QuotaRow(c.materials, keyPrefix: 'home-quota'),
                          QuotaRow(c.videos, keyPrefix: 'home-quota'),
                          if (c.returned > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: AmsSpace.s8),
                              child: AmsAlert(
                                tone: AmsTone.warning,
                                title: '${c.returned} ta ish qaytarilgan',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (next != null)
                  AmsListRow(
                    key: const ValueKey('home-next-training'),
                    icon: LucideIcons.presentation,
                    iconTone: AmsTone.info,
                    title: next.topic,
                    subtitle:
                        '${next.track.short} · ${UzFormat.dateTime(next.startsAt)}'
                        ' · ${next.place}',
                    onTap: () => open(ContentRoutes.trainings),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
