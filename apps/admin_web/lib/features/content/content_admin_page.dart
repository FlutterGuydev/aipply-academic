import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../comms_common/comms_widgets.dart';
import 'content_common.dart';
import 'content_review_drawer.dart';

/// "Material va videolar" sahifasi uchun ma'lumot.
final class ContentBoard {
  const ContentBoard({
    required this.week,
    required this.queue,
    required this.library,
  });

  final ContentWeek week;

  /// Tekshiruv navbati (tekshiruvchi bo'lmasa — shu haftaning yuborilganlari).
  final List<ContentItem> queue;
  final List<ContentItem> library;
}

Future<Result<ContentBoard>> loadContentBoard(AppUser me) async {
  final reviewer = ContentAccess.reviewsContent(me);
  final (week, library, queue) = await (
    GetIt.I<GetContentWeek>()(),
    GetIt.I<GetVideoLibrary>()(),
    reviewer
        ? GetIt.I<GetContentReviewQueue>()(me)
        : Future.value(const Result<List<ContentItem>>.ok([])),
  ).wait;
  for (final r in [week, library, queue]) {
    if (r.failureOrNull case final f?) return Result.err(f);
  }
  final w = week.valueOrNull!;
  return Result.ok(
    ContentBoard(
      week: w,
      queue: reviewer
          ? queue.valueOrNull!
          : [
              for (final i in w.items)
                if (i.status == ContentStatus.submitted) i,
            ],
      library: library.valueOrNull!,
    ),
  );
}

typedef ContentCubit = SectionCubit<ContentBoard>;

/// Material va video darsliklar: haftalik mavzu taqsimoti, master
/// tekshiruvi va "Video darsliklar" kutubxonasi (TZ 2.3–2.4).
class ContentAdminPage extends StatelessWidget {
  const ContentAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return BlocProvider(
      create: (_) => ContentCubit(() => loadContentBoard(me))..load(),
      child: const _View(),
    );
  }
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  int _tab = 0;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ContentCubit, SectionState<ContentBoard>>(
    builder: (context, s) => ListView(
      padding: const EdgeInsets.all(AmsSpace.s24),
      children: [
        PageHeader(
          title: 'Material va videolar',
          subtitle: switch (s) {
            SectionLoaded(:final value) =>
              'Hafta: ${UzFormat.weekRange(value.week.weekStart, value.week.weekStart.add(const Duration(days: 6)))}'
                  ' · muddat ${UzFormat.dayMonth(value.week.deadline)}, '
                  '${UzFormat.time(value.week.deadline)}',
            _ => "Mavzu taqsimoti, master tekshiruvi, kutubxona",
          },
        ),
        const SizedBox(height: AmsSpace.s20),
        switch (s) {
          SectionLoading() => const AmsSkeleton(height: 320),
          SectionFailed(:final failure) => AmsStateView(
            kind: AmsStateKind.error,
            title: "Ma'lumot yuklanmadi",
            message: failure.message,
            actionLabel: 'Qayta urinish',
            onAction: () => context.read<ContentCubit>().load(),
          ),
          SectionLoaded(:final value) => _Content(
            board: value,
            tab: _tab,
            onTab: (t) => setState(() => _tab = t),
          ),
        },
      ],
    ),
  );
}

class _Content extends StatelessWidget {
  const _Content({required this.board, required this.tab, required this.onTab});

  final ContentBoard board;
  final int tab;
  final ValueChanged<int> onTab;

  Future<void> _open(BuildContext context, ContentItem item) async {
    final changed = await showContentDrawer(context, item);
    if (changed == true && context.mounted) {
      await context.read<ContentCubit>().load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final week = board.week;
    int sum(ContentKind k) =>
        week.producers.fold(0, (s, p) => s + week.quota(p.id, k).done);
    final required = week.producers.length * 3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cardRow([
          AmsKpiCard(
            label: 'Materiallar (hafta)',
            value: '${sum(ContentKind.material)}/$required',
            caption: "Har bir o'qituvchidan 3 ta",
            icon: LucideIcons.fileText,
          ),
          AmsKpiCard(
            label: 'Video darsliklar (hafta)',
            value: '${sum(ContentKind.video)}/$required',
            caption: '5–10 daqiqalik, 3 ta',
            icon: LucideIcons.clapperboard,
            tone: AmsTone.info,
          ),
          AmsKpiCard(
            label: 'Tekshiruvda',
            value: '${board.queue.length}',
            caption: 'Andragogika qoidalari bo\'yicha',
            icon: LucideIcons.clipboardCheck,
            tone: board.queue.isEmpty ? AmsTone.success : AmsTone.warning,
            actionLabel: board.queue.isEmpty ? null : 'Ochish',
            onAction: board.queue.isEmpty ? null : () => onTab(1),
          ),
          AmsKpiCard(
            label: 'Normadan orqada',
            value: '${week.behind}',
            caption: "O'qituvchi (material yoki video < 3)",
            icon: LucideIcons.triangleAlert,
            tone: week.behind > 0 ? AmsTone.danger : AmsTone.success,
          ),
        ]),
        const SizedBox(height: AmsSpace.s20),
        AmsTabBar(
          tabs: [
            'Mavzu taqsimoti',
            'Tekshiruv · ${board.queue.length}',
            'Video darsliklar · ${board.library.length}',
          ],
          index: tab,
          onChanged: onTab,
        ),
        const SizedBox(height: AmsSpace.s16),
        switch (tab) {
          0 => _Allocation(week: week),
          1 => _Queue(
            items: board.queue,
            now: week.now,
            onOpen: (i) => _open(context, i),
          ),
          _ => _Library(items: board.library, onOpen: (i) => _open(context, i)),
        },
      ],
    );
  }
}

// ------------------------------------------------------------ taqsimot

class _Allocation extends StatelessWidget {
  const _Allocation({required this.week});
  final ContentWeek week;

  Future<void> _edit(BuildContext context, ContentPerson p) async {
    final ok = await showTopicsModal(context, p, week.topics[p.id] ?? const []);
    if (ok == true && context.mounted) {
      showAmsToast(context, '${p.name}: mavzular yangilandi');
      await context.read<ContentCubit>().load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    final canEdit = ContentAccess.managesTopics(me);
    final people = [...week.producers]
      ..sort((a, b) => a.name.compareTo(b.name));
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitledCard(
          title: 'Mavzular qamrovi',
          trailing: Text(
            'Mavzu har hafta 3 qadam suriladi — 8 haftada har kim barchasini oladi',
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
          child: Wrap(
            spacing: AmsSpace.s8,
            runSpacing: AmsSpace.s8,
            children: [
              for (final MapEntry(:key, :value) in week.coverage.entries)
                AmsBadge(
                  '${key.label} · $value',
                  tone: value == 0 ? AmsTone.danger : AmsTone.neutral,
                ),
            ],
          ),
        ),
        const SizedBox(height: AmsSpace.s16),
        if (people.isEmpty)
          const AmsStateView(
            kind: AmsStateKind.empty,
            title: "O'qituvchi yo'q",
            message:
                "\"O'qituvchi\" etapidagi faol ustozlar shu yerda chiqadi.",
          )
        else
          AmsCard(
            padding: EdgeInsets.zero,
            child: AmsTable(
              columns: const [
                AmsColumn('Ustoz', flex: 3),
                AmsColumn('Shu hafta mavzulari', flex: 5),
                AmsColumn('Materiallar', flex: 2),
                AmsColumn('Videolar', flex: 2),
                AmsColumn('Taqsimot', flex: 2),
              ],
              rowKeys: [for (final p in people) ValueKey('alloc-${p.id}')],
              onRowTap: canEdit ? (i) => _edit(context, people[i]) : null,
              rows: [
                for (final p in people)
                  [
                    TwoLine(p.name, p.level.label),
                    Text(
                      (week.topics[p.id] ?? const [])
                          .map((t) => t.label)
                          .join(', '),
                    ),
                    QuotaCell(week.quota(p.id, ContentKind.material)),
                    QuotaCell(week.quota(p.id, ContentKind.video)),
                    week.overridden.contains(p.id)
                        ? const AmsBadge("Qo'lda", tone: AmsTone.warning)
                        : const AmsBadge('Avtomatik'),
                  ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Ustozning shu haftalik mavzularini qo'lda tanlash (aynan 3 ta).
Future<bool?> showTopicsModal(
  BuildContext context,
  ContentPerson person,
  List<ContentTopic> current,
) {
  final user = context.read<SessionCubit>().user!;
  final form = ContentFormState();
  final selected = [...current];
  return showAmsModal<bool>(
    context,
    title: 'Haftalik mavzular',
    subtitle:
        '${person.name} · aynan ${TopicAllocator.perWeek} ta har xil mavzu',
    builder: (_) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsChipSelect(
            label: 'Mavzular',
            options: [for (final t in ContentTopic.values) t.label],
            selected: {for (final t in selected) t.label},
            error: form.errorOf(SetWeekTopics.topicsField),
            helper: "Tanlangan: ${selected.length}/${TopicAllocator.perWeek}",
            onChanged: (labels) => form.set(() {
              selected
                ..clear()
                ..addAll([
                  for (final t in ContentTopic.values)
                    if (labels.contains(t.label)) t,
                ]);
            }),
          ),
          formFailure(form.failure),
          const SizedBox(height: AmsSpace.s20),
          ModalActions(
            label: 'Saqlash',
            busy: form.busy,
            saveKey: const ValueKey('topics-save'),
            onPressed: () async {
              final r = await form.submit(
                () async => (await GetIt.I<SetWeekTopics>()(
                  person.id,
                  selected,
                  by: user,
                )).map((_) => true),
              );
              if (r == true && context.mounted) Navigator.of(context).pop(true);
            },
          ),
        ],
      ),
    ),
  );
}

// --------------------------------------------------------- tekshiruv

class _Queue extends StatelessWidget {
  const _Queue({required this.items, required this.now, required this.onOpen});

  final List<ContentItem> items;
  final DateTime now;
  final ValueChanged<ContentItem> onOpen;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const AmsStateView(
        kind: AmsStateKind.empty,
        title: "Tekshiruv navbati bo'sh",
        message:
            "O'qituvchilar yuborgan material va videolar shu yerda chiqadi.",
      );
    }
    return AmsCard(
      padding: EdgeInsets.zero,
      child: AmsTable(
        columns: const [
          AmsColumn('Yuborilgan', flex: 2),
          AmsColumn('Ish', flex: 5),
          AmsColumn('Turi', flex: 2),
          AmsColumn('Mavzu', flex: 2),
          AmsColumn('Muddat', flex: 2),
        ],
        rowKeys: [for (final i in items) ValueKey('content-${i.id}')],
        onRowTap: (i) => onOpen(items[i]),
        rows: [
          for (final i in items)
            [
              Text(UzFormat.stamp(now, i.submittedAt!)),
              TwoLine(i.title, i.authorName),
              Text(i.kind.label),
              Text(i.topic.label),
              i.late
                  ? const AmsBadge('Kech', tone: AmsTone.warning)
                  : const AmsBadge("O'z vaqtida", tone: AmsTone.success),
            ],
        ],
      ),
    );
  }
}

// --------------------------------------------------------- kutubxona

class _Library extends StatefulWidget {
  const _Library({required this.items, required this.onOpen});

  final List<ContentItem> items;
  final ValueChanged<ContentItem> onOpen;

  @override
  State<_Library> createState() => _LibraryState();
}

class _LibraryState extends State<_Library> {
  ContentTopic? _topic;
  String? _author;

  @override
  Widget build(BuildContext context) {
    final authors = {
      for (final i in widget.items) i.authorId: i.authorName,
    }.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    final list = [
      for (final i in widget.items)
        if ((_topic == null || i.topic == _topic) &&
            (_author == null || i.authorId == _author))
          i,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilterChips<ContentTopic>(
          options: ContentTopic.values,
          selected: _topic,
          label: (t) => t.label,
          keyPrefix: 'library-topic',
          onChanged: (t) => setState(() => _topic = t),
        ),
        const SizedBox(height: AmsSpace.s12),
        SizedBox(
          width: 320,
          child: AmsSelectField<String>(
            label: 'Ustoz',
            value: _author ?? '',
            options: ['', for (final a in authors) a.key],
            optionLabel: (id) => id.isEmpty
                ? 'Hammasi'
                : authors.firstWhere((a) => a.key == id).value,
            onChanged: (id) => setState(() => _author = id.isEmpty ? null : id),
          ),
        ),
        const SizedBox(height: AmsSpace.s16),
        if (list.isEmpty)
          const AmsStateView(
            kind: AmsStateKind.empty,
            title: 'Video topilmadi',
            message: 'Filtrni o\'zgartiring yoki "Hammasi" ni tanlang.',
          )
        else
          AmsCard(
            padding: EdgeInsets.zero,
            child: AmsTable(
              columns: const [
                AmsColumn('Video', flex: 5),
                AmsColumn('Mavzu', flex: 2),
                AmsColumn('Davomiyligi', flex: 2),
                AmsColumn('Holat', flex: 2),
              ],
              rowKeys: [for (final i in list) ValueKey('library-${i.id}')],
              onRowTap: (i) => widget.onOpen(list[i]),
              rows: [
                for (final i in list)
                  [
                    TwoLine(i.title, i.authorName),
                    Text(i.topic.label),
                    Text('${i.durationMinutes ?? '—'} daqiqa'),
                    AmsBadge(i.status.label, tone: i.status.tone),
                  ],
              ],
            ),
          ),
      ],
    );
  }
}
