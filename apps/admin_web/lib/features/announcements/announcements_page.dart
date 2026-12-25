import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../comms_common/comms_widgets.dart';
import '../shell/shell_cubit.dart';
import 'announcement_drawer.dart';
import 'announcement_modal.dart';

typedef AnnouncementsCubit = SectionCubit<List<AnnouncementPost>>;

/// E'lonlar: chiqarish, kim tasdiqladi, eslatma, arxiv.
class AnnouncementsPage extends StatelessWidget {
  const AnnouncementsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        AnnouncementsCubit(() => GetIt.I<GetAnnouncementBoard>()())..load(),
    child: const _View(),
  );
}

/// Tablar: holat bo'yicha filtr (null — hammasi).
const _tabs = <AnnouncementState?>[
  null,
  AnnouncementState.active,
  AnnouncementState.expired,
  AnnouncementState.archived,
];

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  int _tab = 0;

  Future<void> _create() async {
    final post = await showAnnouncementModal(context);
    if (post == null || !mounted) return;
    showAmsToast(context, "E'lon chiqarildi: ${post.total} ta ustozga");
    setState(() => _tab = 1);
    await context.read<AnnouncementsCubit>().load(silent: true);
  }

  Future<void> _open(AnnouncementPost p) async {
    final changed = await showAnnouncementDrawer(context, p);
    if (changed == true && mounted) {
      await context.read<AnnouncementsCubit>().load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.read<SessionCubit>().user!;
    final now = GetIt.I<Clock>().now();
    return BlocBuilder<
      AnnouncementsCubit,
      SectionState<List<AnnouncementPost>>
    >(
      builder: (context, s) {
        final posts = switch (s) {
          SectionLoaded(:final value) => value,
          _ => const <AnnouncementPost>[],
        };
        final active = posts
            .where((p) => p.stateAt(now) == AnnouncementState.active)
            .toList();
        final waiting = active
            .where((p) => p.requiresConfirmation && p.pending.isNotEmpty)
            .length;
        return ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            PageHeader(
              title: "E'lonlar",
              subtitle: s is SectionLoaded
                  ? '${active.length} ta faol, $waiting tasida tasdiq kutilmoqda'
                  : "Ustozlarga e'lon va tasdiq",
              actions: [
                if (user.role.canPublishAnnouncements)
                  AmsButton(
                    key: const ValueKey('announcement-new'),
                    label: "E'lon chiqarish",
                    icon: LucideIcons.plus,
                    onPressed: _create,
                  ),
              ],
            ),
            const SizedBox(height: AmsSpace.s20),
            switch (s) {
              SectionLoading() => const AmsSkeleton(height: 320),
              SectionFailed(:final failure) => AmsStateView(
                kind: AmsStateKind.error,
                title: "Ma'lumot yuklanmadi",
                message: failure.message,
                actionLabel: 'Qayta urinish',
                onAction: () => context.read<AnnouncementsCubit>().load(),
              ),
              SectionLoaded() => _content(context, posts, active, now),
            },
          ],
        );
      },
    );
  }

  Widget _content(
    BuildContext context,
    List<AnnouncementPost> posts,
    List<AnnouncementPost> active,
    DateTime now,
  ) {
    final confirm = active.where((p) => p.requiresConfirmation).toList();
    final total = confirm.fold(0, (s, p) => s + p.total);
    final acked = confirm.fold(0, (s, p) => s + p.acknowledgedCount);
    final expired = posts
        .where((p) => p.stateAt(now) == AnnouncementState.expired)
        .toList();
    final filter = _tabs[_tab];
    final list = filter == null
        ? posts
        : posts.where((p) => p.stateAt(now) == filter).toList();
    int count(AnnouncementState? st) => st == null
        ? posts.length
        : posts.where((p) => p.stateAt(now) == st).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cardRow([
          AmsKpiCard(
            label: "Faol e'lonlar",
            value: '${active.length}',
            caption: 'Ustoz ilovasida ko\'rinadi',
            icon: LucideIcons.megaphone,
          ),
          AmsKpiCard(
            label: 'Tasdiqlash darajasi',
            value: total == 0 ? '—' : '${(acked / total * 100).round()}%',
            caption: '$total tadan $acked tasi tasdiqlagan',
            icon: LucideIcons.circleCheck,
            tone: AmsTone.success,
          ),
          AmsKpiCard(
            label: 'Tasdiqlamaganlar',
            value: '${total - acked}',
            caption: 'Faol e\'lonlar bo\'yicha',
            icon: LucideIcons.bellRing,
            tone: total - acked > 0 ? AmsTone.warning : AmsTone.success,
          ),
          AmsKpiCard(
            label: "Muddati o'tgan",
            value: '${expired.length}',
            caption: expired.isEmpty
                ? "Yo'q"
                : '${expired.fold(0, (s, p) => s + p.pending.length)} kishi '
                      'tasdiqlamagan',
            icon: LucideIcons.calendarX,
            tone: AmsTone.neutral,
          ),
        ]),
        const SizedBox(height: AmsSpace.s20),
        AmsTabBar(
          tabs: [
            for (final st in _tabs) '${st?.label ?? 'Hammasi'} · ${count(st)}',
          ],
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: AmsSpace.s16),
        if (list.isEmpty)
          const AmsStateView(
            kind: AmsStateKind.empty,
            title: "E'lon yo'q",
            message: "Bu holatda e'lon topilmadi.",
          )
        else
          AmsCard(
            padding: EdgeInsets.zero,
            child: AmsTable(
              columns: const [
                AmsColumn("E'lon", flex: 4),
                AmsColumn('Kimga', flex: 2),
                AmsColumn('Tasdiq', flex: 3),
                AmsColumn('Muddat', flex: 2),
                AmsColumn('Holat', flex: 2),
              ],
              rowKeys: [for (final p in list) ValueKey('announcement-${p.id}')],
              onRowTap: (i) => _open(list[i]),
              rows: [
                for (final p in list)
                  [
                    TwoLine(
                      p.title,
                      '${p.authorName}, ${UzFormat.date(p.createdAt)}',
                    ),
                    Text(
                      audienceLabel(
                        p.audience,
                        context.read<ShellCubit>().state.branches,
                      ),
                    ),
                    p.requiresConfirmation
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AmsProgressBar(
                                value: p.ratio,
                                tone: p.ratio >= 0.9
                                    ? AmsTone.success
                                    : AmsTone.brand,
                              ),
                              const SizedBox(height: AmsSpace.s4),
                              Text(
                                '${p.total} tadan ${p.acknowledgedCount} tasi',
                                style: context.style(
                                  AmsText.caption,
                                  color: context.ams.textSecondary,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            'Tasdiq talab qilinmaydi',
                            style: context.style(
                              AmsText.caption,
                              color: context.ams.textSecondary,
                            ),
                          ),
                    Text(
                      p.confirmBy == null ? '—' : UzFormat.date(p.confirmBy!),
                    ),
                    AmsBadge(p.stateAt(now).label, tone: p.stateAt(now).tone),
                  ],
              ],
            ),
          ),
      ],
    );
  }
}

/// "Barcha ustozlar", "1-filial", "O'qituvchi darajasi".
String audienceLabel(
  AnnouncementAudience a, [
  List<Branch> branches = const [],
]) => switch (a.kind) {
  AudienceKind.all => 'Barcha ustozlar',
  AudienceKind.branch =>
    branches.where((b) => b.id == a.branchId).firstOrNull?.name ?? 'Filial',
  AudienceKind.level => '${a.level!.label} darajasi',
};
