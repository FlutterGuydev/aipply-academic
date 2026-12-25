import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../growth/growth_widgets.dart' show PageHeader;
import '../onboarding/onboarding_widgets.dart' show formErrors;
import '../rating/engagement_widgets.dart';

/// Jamoa va qadriyatlar (TZ 4.3–4.5): Aipply qadriyatlari, odob-axloq
/// (versiya + kim tasdiqlagan), networking (kim kim, vazifasi, Telegram).
class CulturePage extends StatefulWidget {
  const CulturePage({super.key});

  @override
  State<CulturePage> createState() => _CulturePageState();
}

class _CulturePageState extends State<CulturePage> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AmsSpace.s24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'Jamoa va qadriyatlar',
          subtitle:
              'Qadriyatlar va odob-axloq: yangi versiya chiqsa, ustozlar ilovada '
              'qayta tasdiqlaydi. Yozishma — Telegramda.',
        ),
        const SizedBox(height: AmsSpace.s16),
        AmsTabBar(
          tabs: [for (final k in CultureKind.values) k.label, 'Networking'],
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: AmsSpace.s16),
        if (_tab < CultureKind.values.length)
          _DocTab(
            key: ValueKey(CultureKind.values[_tab]),
            kind: CultureKind.values[_tab],
          )
        else
          const _NetworkingTab(),
      ],
    ),
  );
}

// ------------------------------------------------------------- hujjatlar

class _DocTab extends StatelessWidget {
  const _DocTab({super.key, required this.kind});
  final CultureKind kind;

  Future<void> _edit(
    BuildContext context,
    CultureDoc doc,
    VoidCallback reload,
  ) async {
    final saved = await showAmsModal<CultureDoc>(
      context,
      title: kind.label,
      subtitle: 'Yangi versiya chiqadi — ustozlar qayta tasdiqlaydi',
      width: 680,
      barrierDismissible: false,
      builder: (_) => _DocEditor(
        kind: kind,
        doc: doc,
        user: context.read<SessionCubit>().user!,
      ),
    );
    if (saved == null || !context.mounted) return;
    showAmsToast(context, '${saved.version}-versiya chiqarildi');
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context
        .read<SessionCubit>()
        .user!
        .role
        .canManageEngagement;
    return EngagementLoader<Map<CultureKind, CultureAckReport>>(
      load: GetIt.I<GetCultureAcks>().call,
      builder: (context, all, reload) {
        final r = all[kind]!;
        final doc = r.doc;
        final total = r.acknowledged.length + r.pending.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: AmsSpace.s8,
              children: [
                Wrap(
                  spacing: AmsSpace.s8,
                  children: [
                    AmsBadge('${doc.version}-versiya', tone: AmsTone.brand),
                    AmsBadge(
                      '${r.acknowledged.length}/$total tasdiqladi',
                      key: const ValueKey('culture-acks'),
                      tone: r.pending.isEmpty
                          ? AmsTone.success
                          : AmsTone.warning,
                    ),
                    Text(
                      '${doc.publishedBy}, ${UzFormat.date(doc.publishedAt)}',
                      style: context.style(
                        AmsText.bodySmall,
                        color: context.ams.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (canManage)
                  AmsButton(
                    key: const ValueKey('culture-edit'),
                    label: 'Tahrirlash',
                    icon: LucideIcons.pencil,
                    variant: AmsButtonVariant.secondary,
                    onPressed: () => _edit(context, doc, reload),
                  ),
              ],
            ),
            const SizedBox(height: AmsSpace.s16),
            LayoutBuilder(
              builder: (context, c) {
                final items = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, item) in doc.items.indexed) ...[
                      AmsCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AmsAvatar('${i + 1}', size: 32),
                            const SizedBox(width: AmsSpace.s12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: context.style(AmsText.h3),
                                  ),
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
                      const SizedBox(height: AmsSpace.s12),
                    ],
                  ],
                );
                final pending = AmsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Tasdiqlamaganlar (${r.pending.length})',
                        style: context.style(AmsText.h3),
                      ),
                      const SizedBox(height: AmsSpace.s8),
                      if (r.pending.isEmpty)
                        Text(
                          'Hamma tasdiqlagan',
                          style: context.style(
                            AmsText.bodySmall,
                            color: context.ams.successText,
                          ),
                        )
                      else
                        for (final n in r.pending)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              n,
                              style: context.style(AmsText.bodySmall),
                            ),
                          ),
                    ],
                  ),
                );
                if (c.maxWidth < 900) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [items, pending],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: items),
                    const SizedBox(width: AmsSpace.s16),
                    Expanded(child: pending),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _DocEditor extends StatefulWidget {
  const _DocEditor({required this.kind, required this.doc, required this.user});

  final CultureKind kind;
  final CultureDoc doc;
  final AppUser user;

  @override
  State<_DocEditor> createState() => _DocEditorState();
}

class _DocEditorState extends State<_DocEditor> {
  late final _items = [
    for (final i in widget.doc.items)
      (
        TextEditingController(text: i.title),
        TextEditingController(text: i.body),
      ),
  ];
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final (a, b) in _items) {
      a.dispose();
      b.dispose();
    }
    super.dispose();
  }

  Future<void> _publish() async {
    setState(() => _busy = true);
    final r = await GetIt.I<PublishCultureDoc>()(widget.kind, [
      for (final (a, b) in _items) CultureItem(title: a.text, body: b.text),
    ], by: widget.user);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final e = formErrors(f);
      setState(() => _error = e.general ?? e.fields.values.firstOrNull);
    }, (doc) => Navigator.of(context).pop(doc));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, (title, body)) in _items.indexed) ...[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  AmsTextField(
                    key: ValueKey('culture-title-$i'),
                    label: '${i + 1}. Sarlavha',
                    controller: title,
                  ),
                  const SizedBox(height: AmsSpace.s8),
                  AmsTextField(
                    key: ValueKey('culture-body-$i'),
                    label: 'Matn',
                    controller: body,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: "Bandni o'chirish",
              icon: const Icon(LucideIcons.trash2),
              onPressed: () => setState(() => _items.removeAt(i)),
            ),
          ],
        ),
        const SizedBox(height: AmsSpace.s16),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: AmsButton(
          key: const ValueKey('culture-add-item'),
          label: "Band qo'shish",
          icon: LucideIcons.plus,
          variant: AmsButtonVariant.secondary,
          onPressed: () => setState(
            () =>
                _items.add((TextEditingController(), TextEditingController())),
          ),
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: AmsSpace.s12),
        AmsAlert(tone: AmsTone.danger, title: _error!),
      ],
      const SizedBox(height: AmsSpace.s20),
      Align(
        alignment: Alignment.centerRight,
        child: AmsButton(
          key: const ValueKey('culture-publish'),
          label: '${widget.doc.version + 1}-versiyani chiqarish',
          loading: _busy,
          onPressed: _busy ? null : _publish,
        ),
      ),
    ],
  );
}

// ------------------------------------------------------------- networking

class _NetworkingTab extends StatefulWidget {
  const _NetworkingTab();

  @override
  State<_NetworkingTab> createState() => _NetworkingTabState();
}

class _NetworkingTabState extends State<_NetworkingTab> {
  final _query = TextEditingController();
  String _q = '';
  late Future<Result<List<StaffProfile>>> Function() _load = _loader();

  Future<Result<List<StaffProfile>>> Function() _loader() {
    final q = _q;
    return () => GetIt.I<GetStaffDirectory>()(query: q);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _edit(StaffProfile p, VoidCallback reload) async {
    final saved = await showAmsModal<StaffProfile>(
      context,
      title: p.name,
      subtitle: 'Networking kartasi',
      barrierDismissible: false,
      builder: (_) =>
          _StaffEditor(profile: p, user: context.read<SessionCubit>().user!),
    );
    if (saved == null || !mounted) return;
    showAmsToast(context, 'Karta saqlandi');
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context
        .read<SessionCubit>()
        .user!
        .role
        .canManageEngagement;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 360,
          child: AmsTextField(
            key: const ValueKey('staff-search'),
            label: 'Qidirish',
            hint: 'Ism, lavozim yoki vazifa',
            prefixIcon: LucideIcons.search,
            controller: _query,
            onSubmitted: (v) => setState(() {
              _q = v;
              _load = _loader();
            }),
          ),
        ),
        const SizedBox(height: AmsSpace.s16),
        EngagementLoader<List<StaffProfile>>(
          load: _load,
          builder: (context, list, reload) => list.isEmpty
              ? const AmsStateView(
                  kind: AmsStateKind.empty,
                  title: 'Hech kim topilmadi',
                  message: "Boshqa so'z bilan qidirib ko'ring.",
                )
              : Wrap(
                  spacing: AmsSpace.s16,
                  runSpacing: AmsSpace.s16,
                  children: [
                    for (final p in list)
                      SizedBox(
                        width: 330,
                        child: StaffCard(
                          key: ValueKey('staff-${p.id}'),
                          profile: p,
                          onEdit: canManage ? () => _edit(p, reload) : null,
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Networking kartasi: rasm (bosh harflar), lavozim, vazifa, Telegram.
class StaffCard extends StatelessWidget {
  const StaffCard({super.key, required this.profile, this.onEdit});

  final StaffProfile profile;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final p = profile;
    return AmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AmsAvatar(p.initials, size: 44),
              const SizedBox(width: AmsSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: context.style(AmsText.h3)),
                    Text(
                      p.position,
                      style: context.style(
                        AmsText.bodySmall,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onEdit != null)
                IconButton(
                  tooltip: 'Tahrirlash',
                  icon: const Icon(LucideIcons.pencil, size: 18),
                  onPressed: onEdit,
                ),
            ],
          ),
          const SizedBox(height: AmsSpace.s8),
          Text(p.duties, style: context.style(AmsText.bodySmall)),
          const SizedBox(height: AmsSpace.s8),
          Wrap(
            spacing: AmsSpace.s8,
            runSpacing: AmsSpace.s4,
            children: [
              for (final b in p.branchNames)
                if (b.isNotEmpty) AmsBadge(b, icon: LucideIcons.building2),
              if (p.telegram case final tg?)
                AmsBadge(tg, icon: LucideIcons.send, tone: AmsTone.info),
            ],
          ),
        ],
      ),
    );
  }
}

class _StaffEditor extends StatefulWidget {
  const _StaffEditor({required this.profile, required this.user});
  final StaffProfile profile;
  final AppUser user;

  @override
  State<_StaffEditor> createState() => _StaffEditorState();
}

class _StaffEditorState extends State<_StaffEditor> {
  late final _position = TextEditingController(text: widget.profile.position);
  late final _duties = TextEditingController(text: widget.profile.duties);
  late final _telegram = TextEditingController(
    text: widget.profile.telegram ?? '',
  );
  Map<String, String> _errors = const {};
  bool _busy = false;

  @override
  void dispose() {
    _position.dispose();
    _duties.dispose();
    _telegram.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final r = await GetIt.I<UpdateStaffProfile>()(
      widget.profile.id,
      position: _position.text,
      duties: _duties.text,
      telegram: _telegram.text,
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold(
      (f) => setState(() => _errors = formErrors(f).fields),
      (p) => Navigator.of(context).pop(p),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsTextField(
        key: const ValueKey('staff-position'),
        label: 'Lavozim',
        controller: _position,
        error: _errors[UpdateStaffProfile.positionField],
      ),
      const SizedBox(height: AmsSpace.s12),
      AmsTextField(
        key: const ValueKey('staff-duties'),
        label: 'Ish vazifasi',
        controller: _duties,
        maxLines: 3,
        error: _errors[UpdateStaffProfile.dutiesField],
      ),
      const SizedBox(height: AmsSpace.s12),
      AmsTextField(
        key: const ValueKey('staff-telegram'),
        label: 'Telegram',
        hint: '@username',
        controller: _telegram,
        error: _errors[UpdateStaffProfile.telegramField],
      ),
      const SizedBox(height: AmsSpace.s20),
      Align(
        alignment: Alignment.centerRight,
        child: AmsButton(
          key: const ValueKey('staff-save'),
          label: 'Saqlash',
          loading: _busy,
          onPressed: _busy ? null : _save,
        ),
      ),
    ],
  );
}
