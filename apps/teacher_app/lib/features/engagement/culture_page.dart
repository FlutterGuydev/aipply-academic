import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import 'engagement_widgets.dart';

/// Jamoa va qadriyatlar: Aipply qadriyatlari, odob-axloq (yangi versiyani
/// tasdiqlash) va networking (kim kim, Telegram — yozishma u yerda).
class CulturePage extends StatefulWidget {
  const CulturePage({super.key, this.initialTab = 0});

  /// 0 — qadriyatlar, 1 — odob-axloq, 2 — jamoa.
  final int initialTab;

  /// `?tab=ethics` → 1.
  static int tabOf(String? name) => switch (name) {
    'ethics' => 1,
    'team' => 2,
    _ => 0,
  };

  @override
  State<CulturePage> createState() => _CulturePageState();
}

class _CulturePageState extends State<CulturePage> {
  late var _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) => EngagementScaffold(
    title: 'Jamoa va qadriyatlar',
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: AmsTabBar(
            tabs: const ['Qadriyatlar', 'Odob-axloq', 'Jamoa'],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
        ),
        Expanded(
          child: switch (_tab) {
            0 => const _DocView(kind: CultureKind.coreValues),
            1 => const _DocView(kind: CultureKind.ethics),
            _ => const _Directory(),
          },
        ),
      ],
    ),
  );
}

class _DocView extends StatelessWidget {
  const _DocView({required this.kind});
  final CultureKind kind;

  Future<void> _ack(BuildContext context, VoidCallback reload) async {
    final r = await GetIt.I<AcknowledgeCulture>()(
      kind,
      by: context.read<SessionCubit>().user!,
    );
    if (!context.mounted) return;
    r.fold(
      (f) => showAmsToast(context, f.message, success: false),
      (_) => showAmsToast(context, '${kind.label} tasdiqlandi'),
    );
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return EngagementLoader<CultureView>(
      key: ValueKey(kind),
      load: () => GetIt.I<GetCulture>()(me.id),
      builder: (context, v, reload) {
        final doc = v.doc(kind);
        final done = v.isAcknowledged(kind);
        return ListView(
          padding: const EdgeInsets.all(AmsSpace.s16),
          children: [
            Text(
              '${doc.version}-versiya · ${UzFormat.date(doc.publishedAt)}, '
              '${doc.publishedBy}',
              style: context.style(
                AmsText.caption,
                color: context.ams.textSecondary,
              ),
            ),
            const SizedBox(height: AmsSpace.s12),
            for (final (i, item) in doc.items.indexed) ...[
              AmsCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AmsAvatar('${i + 1}', size: 28),
                    const SizedBox(width: AmsSpace.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: context.style(AmsText.h3)),
                          const SizedBox(height: AmsSpace.s4),
                          Text(
                            item.body,
                            style: context.style(AmsText.bodySmall),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AmsSpace.s8),
            ],
            const SizedBox(height: AmsSpace.s8),
            if (done)
              AmsAlert(
                key: ValueKey('culture-done-${kind.name}'),
                tone: AmsTone.success,
                title: 'Siz bu versiyani tasdiqlagansiz',
              )
            else
              AmsButton(
                key: ValueKey('culture-ack-${kind.name}'),
                label: 'Tanishdim, qabul qilaman',
                icon: LucideIcons.check,
                density: AmsDensity.mobile,
                expand: true,
                onPressed: () => _ack(context, reload),
              ),
          ],
        );
      },
    );
  }
}

class _Directory extends StatefulWidget {
  const _Directory();

  @override
  State<_Directory> createState() => _DirectoryState();
}

class _DirectoryState extends State<_Directory> {
  String _q = '';
  late Future<Result<List<StaffProfile>>> Function() _load = _loader();

  Future<Result<List<StaffProfile>>> Function() _loader() {
    final q = _q;
    return () => GetIt.I<GetStaffDirectory>()(query: q);
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AmsSpace.s16),
    children: [
      AmsTextField(
        key: const ValueKey('staff-search'),
        label: 'Qidirish',
        hint: 'Ism, lavozim yoki vazifa',
        prefixIcon: LucideIcons.search,
        density: AmsDensity.mobile,
        onSubmitted: (v) => setState(() {
          _q = v;
          _load = _loader();
        }),
      ),
      const SizedBox(height: AmsSpace.s12),
      EngagementLoader<List<StaffProfile>>(
        load: _load,
        builder: (context, list, _) => list.isEmpty
            ? const AmsStateView(
                kind: AmsStateKind.empty,
                title: 'Hech kim topilmadi',
                message: "Boshqa so'z bilan qidirib ko'ring.",
              )
            : Column(
                children: [
                  for (final p in list) ...[
                    _PersonCard(key: ValueKey('staff-${p.id}'), profile: p),
                    const SizedBox(height: AmsSpace.s8),
                  ],
                ],
              ),
      ),
    ],
  );
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({super.key, required this.profile});
  final StaffProfile profile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return AmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AmsAvatar(p.initials),
              const SizedBox(width: AmsSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: context.style(AmsText.label)),
                    Text(
                      p.position,
                      style: context.style(
                        AmsText.caption,
                        color: context.ams.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          Text(p.duties, style: context.style(AmsText.bodySmall)),
          if (p.telegram case final tg?) ...[
            const SizedBox(height: AmsSpace.s8),
            // Ilovada chat yo'q — Telegram manzili nusxalanadi.
            InkWell(
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: tg));
                if (context.mounted) {
                  showAmsToast(context, '$tg nusxalandi — Telegramda yozing');
                }
              },
              child: AmsBadge(tg, icon: LucideIcons.send, tone: AmsTone.info),
            ),
          ],
        ],
      ),
    );
  }
}
