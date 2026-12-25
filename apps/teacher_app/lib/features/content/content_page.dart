import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../growth/growth_widgets.dart';
import '../shared/load_cubit.dart';
import 'content_sheets.dart';
import 'content_shared.dart';

/// "Material va videolar": shu haftaning mavzulari, norma, ishlarim,
/// video darsliklar kutubxonasi va (master uchun) tekshiruv navbati.
class ContentPage extends StatelessWidget {
  const ContentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    final sl = GetIt.I;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              LoadCubit<MyContent>(() => sl<GetMyContent>()(me))..load(),
        ),
        BlocProvider(
          create: (_) =>
              LoadCubit<List<ContentItem>>(() => sl<GetVideoLibrary>()())
                ..load(),
        ),
      ],
      child: _ContentView(me: me),
    );
  }
}

class _ContentView extends StatefulWidget {
  const _ContentView({required this.me});
  final AppUser me;

  @override
  State<_ContentView> createState() => _ContentViewState();
}

class _ContentViewState extends State<_ContentView> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final queue = context.watch<LoadCubit<MyContent>>().value?.reviewQueue;
    final tabs = [
      'Bu hafta',
      'Kutubxona',
      if (queue != null) 'Tekshiruv · ${queue.length}',
    ];
    final tab = _tab.clamp(0, tabs.length - 1);
    return Scaffold(
      appBar: AppBar(title: const Text('Material va videolar')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AmsSpace.s16),
            child: AmsTabBar(
              tabs: tabs,
              index: tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: switch (tab) {
              0 => LoadBuilder<MyContent>(
                builder: (context, v) => _WeekTab(me: widget.me, data: v),
              ),
              1 => LoadBuilder<List<ContentItem>>(
                builder: (context, v) => _LibraryTab(items: v),
              ),
              _ => LoadBuilder<MyContent>(
                builder: (context, v) =>
                    _ReviewTab(me: widget.me, queue: v.reviewQueue ?? const []),
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// Ish o'zgarganda: o'z ro'yxatim va kutubxona yangilanadi.
void _reload(BuildContext context) {
  context.read<LoadCubit<MyContent>>().load(silent: true);
  context.read<LoadCubit<List<ContentItem>>>().load(silent: true);
}

class _WeekTab extends StatelessWidget {
  const _WeekTab({required this.me, required this.data});
  final AppUser me;
  final MyContent data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    Future<void> add(ContentKind kind) async {
      final saved = await showContentForm(
        context,
        me: me,
        kind: kind,
        topics: d.topics,
      );
      if (saved != null && context.mounted) _reload(context);
    }

    Future<void> open(ContentItem i) async {
      final changed = await showContentDetails(
        context,
        me: me,
        item: i,
        topics: d.topics,
      );
      if (changed == true && context.mounted) _reload(context);
    }

    return GrowthList(
      onRefresh: () => context.read<LoadCubit<MyContent>>().load(silent: true),
      children: [
        if (!d.producer)
          const AmsStateView(
            kind: AmsStateKind.locked,
            title: 'Material topshirish hali ochilmagan',
            message:
                "Haftalik material va video O'qituvchi darajasidan boshlab "
                'topshiriladi. Kutubxonadan foydalanishingiz mumkin.',
          )
        else ...[
          GrowthSection(
            title: 'Shu haftaning mavzulari',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AmsSpace.s8,
                  runSpacing: AmsSpace.s8,
                  children: [
                    for (final t in d.topics)
                      AmsBadge(
                        t.label,
                        key: ValueKey('my-topic-${t.name}'),
                        tone: AmsTone.brand,
                      ),
                  ],
                ),
                growthGap,
                GrowthIconLine(
                  icon: LucideIcons.clock,
                  text: 'Muddat: ${UzFormat.dateTime(d.week.deadline)}',
                ),
              ],
            ),
          ),
          growthGap,
          GrowthSection(
            title: 'Haftalik norma',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                QuotaRow(d.materials),
                QuotaRow(d.videos),
                if (d.returned > 0) ...[
                  growthGap,
                  AmsAlert(
                    tone: AmsTone.warning,
                    title:
                        '${d.returned} ta ish qaytarilgan — tuzatib qayta '
                        'yuboring',
                  ),
                ],
                growthGap,
                Row(
                  children: [
                    Expanded(
                      child: AmsButton(
                        key: const ValueKey('content-add-material'),
                        label: 'Material',
                        icon: LucideIcons.plus,
                        density: AmsDensity.mobile,
                        expand: true,
                        onPressed: () => add(ContentKind.material),
                      ),
                    ),
                    const SizedBox(width: AmsSpace.s8),
                    Expanded(
                      child: AmsButton(
                        key: const ValueKey('content-add-video'),
                        label: 'Video',
                        icon: LucideIcons.plus,
                        variant: AmsButtonVariant.secondary,
                        density: AmsDensity.mobile,
                        expand: true,
                        onPressed: () => add(ContentKind.video),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (d.history.isNotEmpty) ...[
          const SizedBox(height: AmsSpace.s24),
          const AmsSectionHeader(title: 'Ishlarim'),
          const SizedBox(height: AmsSpace.s12),
          for (final i in d.history)
            ContentCard(
              key: ValueKey('my-item-${i.id}'),
              title: i.title,
              badge: AmsBadge(i.status.label, tone: i.status.tone),
              lines: [
                '${i.kind.label} · ${i.topic.label}',
                if (i.lastReview case final r?
                    when i.status == ContentStatus.returned)
                  '${r.reviewerName}: ${r.comment}',
              ],
              onTap: () => open(i),
            ),
        ],
      ],
    );
  }
}

class _LibraryTab extends StatefulWidget {
  const _LibraryTab({required this.items});
  final List<ContentItem> items;

  @override
  State<_LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<_LibraryTab> {
  ContentTopic? _topic;
  String? _author;

  @override
  Widget build(BuildContext context) {
    final authors = <String, String>{
      for (final i in widget.items) i.authorId: i.authorName,
    };
    final shown = [
      for (final i in widget.items)
        if ((_topic == null || i.topic == _topic) &&
            (_author == null || i.authorId == _author))
          i,
    ];
    final me = context.read<SessionCubit>().user!;
    return GrowthList(
      onRefresh: () =>
          context.read<LoadCubit<List<ContentItem>>>().load(silent: true),
      children: [
        ChipFilter<ContentTopic>(
          keyPrefix: 'lib-topic',
          options: ContentTopic.values,
          label: (t) => t.label,
          value: _topic,
          onChanged: (t) => setState(() => _topic = t),
        ),
        growthGap,
        AmsSelectField<String>(
          key: const ValueKey('lib-author'),
          label: 'Ustoz',
          value: _author ?? '',
          options: ['', ...authors.keys],
          optionLabel: (id) => id.isEmpty ? 'Hammasi' : authors[id]!,
          onChanged: (id) => setState(() => _author = id.isEmpty ? null : id),
        ),
        growthGap,
        if (shown.isEmpty)
          const AmsStateView(
            kind: AmsStateKind.empty,
            title: 'Video topilmadi',
            message: "Filtrni o'zgartirib ko'ring.",
          ),
        for (final i in shown)
          ContentCard(
            key: ValueKey('library-${i.id}'),
            title: i.title,
            badge: AmsBadge(i.topic.label),
            lines: [
              '${i.authorName} · ${i.durationMinutes ?? '—'} daq',
              UzFormat.date(i.updatedAt),
            ],
            onTap: () =>
                showContentDetails(context, me: me, item: i, topics: const []),
          ),
      ],
    );
  }
}

class _ReviewTab extends StatelessWidget {
  const _ReviewTab({required this.me, required this.queue});
  final AppUser me;
  final List<ContentItem> queue;

  @override
  Widget build(BuildContext context) => GrowthList(
    onRefresh: () => context.read<LoadCubit<MyContent>>().load(silent: true),
    children: [
      if (queue.isEmpty)
        const AmsStateView(
          kind: AmsStateKind.success,
          title: "Navbat bo'sh",
          message: 'Tekshirilishi kerak bo\'lgan ish yo\'q.',
        ),
      for (final i in queue)
        ContentCard(
          key: ValueKey('queue-${i.id}'),
          title: i.title,
          badge: AmsBadge(i.kind.label),
          lines: [
            '${i.authorName} · ${i.topic.label}',
            if (i.submittedAt case final s?)
              'Yuborilgan: ${UzFormat.dateTime(s)}',
          ],
          onTap: () async {
            final r = await showContentReview(context, me: me, item: i);
            if (r != null && context.mounted) _reload(context);
          },
        ),
    ],
  );
}
