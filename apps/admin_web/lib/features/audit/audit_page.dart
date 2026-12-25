import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../comms_common/comms_widgets.dart';
import '../reports/reports_page.dart' show showCsvModal;

final class AuditState {
  const AuditState({
    this.loading = true,
    this.failure,
    this.all = const [],
    this.filter = const AuditFilter(),
    this.page = 0,
    required this.now,
  });

  final bool loading;
  final Failure? failure;
  final List<AuditEntry> all;
  final AuditFilter filter;
  final int page;
  final DateTime now;

  static const pageSize = 20;

  List<AuditEntry> get filtered => filter.apply(all, now);

  List<AuditEntry> get pageItems =>
      filtered.skip(page * pageSize).take(pageSize).toList();

  /// Filtr ro'yxati uchun mualliflar (alifbo bo'yicha).
  List<String> get actors =>
      {for (final e in all) e.actorName}.toList()..sort();

  AuditState copyWith({
    bool? loading,
    Failure? Function()? failure,
    List<AuditEntry>? all,
    AuditFilter? filter,
    int? page,
  }) => AuditState(
    loading: loading ?? this.loading,
    failure: failure != null ? failure() : this.failure,
    all: all ?? this.all,
    filter: filter ?? this.filter,
    page: page ?? this.page,
    now: now,
  );
}

/// Audit jurnali: filtrlar va sahifalash. Filtr qoidasi domain'da ([AuditFilter]).
class AuditCubit extends Cubit<AuditState> {
  AuditCubit(this._get, Clock clock) : super(AuditState(now: clock.now()));

  final GetAuditLog _get;

  Future<void> load() async {
    emit(state.copyWith(loading: true, failure: () => null));
    final r = await _get();
    if (isClosed) return;
    emit(
      r.fold(
        (f) => state.copyWith(loading: false, failure: () => f),
        (list) => state.copyWith(loading: false, all: list),
      ),
    );
  }

  void setFilter(AuditFilter f) => emit(state.copyWith(filter: f, page: 0));
  void clear() => setFilter(const AuditFilter());
  void setPage(int page) => emit(state.copyWith(page: page));
}

class AuditPage extends StatelessWidget {
  const AuditPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AuditCubit(GetIt.I(), GetIt.I())..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) => BlocBuilder<AuditCubit, AuditState>(
    builder: (context, s) {
      final cubit = context.read<AuditCubit>();
      final items = s.filtered;
      return ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          PageHeader(
            title: 'Audit jurnali',
            subtitle: s.loading && s.all.isEmpty
                ? 'Yuklanmoqda…'
                : 'Kim, nima, qachon — ${items.length} ta yozuv '
                      '(${s.filter.period.label.toLowerCase()})',
            actions: [
              if (items.isNotEmpty)
                AmsButton(
                  key: const ValueKey('audit-csv'),
                  label: 'CSV',
                  icon: LucideIcons.download,
                  variant: AmsButtonVariant.secondary,
                  onPressed: () => showCsvModal(
                    context,
                    title: 'Audit jurnali',
                    rows: items.length,
                    csv: Csv.encode([
                      const [
                        'Vaqt',
                        'Muallif',
                        "Bo'lim",
                        'Harakat',
                        'Obyekt',
                        'Tafsilot',
                      ],
                      for (final e in items)
                        [
                          UzFormat.dateTime(e.at),
                          e.actorName,
                          e.area.label,
                          e.action,
                          e.target,
                          e.details ?? '',
                        ],
                    ]),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AmsSpace.s16),
          const AmsAlert(
            tone: AmsTone.info,
            title: "Jurnal o'zgartirilmaydi",
            body:
                "Har bir o'zgarish muallifi va vaqti bilan yoziladi. "
                "Yozuvni tahrirlab yoki o'chirib bo'lmaydi.",
          ),
          const SizedBox(height: AmsSpace.s16),
          if (s.loading && s.all.isEmpty)
            const AmsSkeleton(height: 320)
          else if (s.failure != null)
            AmsStateView(
              kind: AmsStateKind.error,
              title: "Ma'lumot yuklanmadi",
              message: s.failure!.message,
              actionLabel: 'Qayta urinish',
              onAction: cubit.load,
            )
          else ...[
            _Filters(state: s),
            const SizedBox(height: AmsSpace.s16),
            if (items.isEmpty)
              AmsStateView(
                kind: AmsStateKind.empty,
                title: 'Yozuv topilmadi',
                message: "Davrni kengaytiring yoki filtrlarni tozalang.",
                actionLabel: 'Filtrlarni tozalash',
                onAction: cubit.clear,
              )
            else ...[
              AmsCard(
                padding: EdgeInsets.zero,
                child: AmsTable(
                  columns: const [
                    AmsColumn('Vaqt', flex: 2),
                    AmsColumn('Muallif', flex: 3),
                    AmsColumn("Bo'lim", flex: 2),
                    AmsColumn('Harakat', flex: 3),
                    AmsColumn('Obyekt', flex: 3),
                  ],
                  rowKeys: [
                    for (final e in s.pageItems) ValueKey('audit-${e.id}'),
                  ],
                  onRowTap: (i) => _open(context, s.pageItems[i], s.now),
                  rows: [
                    for (final e in s.pageItems)
                      [
                        Text(UzFormat.stamp(s.now, e.at)),
                        TwoLine(e.actorName, e.actorRole?.label),
                        AmsBadge(e.area.label, icon: e.area.icon),
                        Text(
                          e.action,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        TwoLine(e.target, e.details),
                      ],
                  ],
                ),
              ),
              const SizedBox(height: AmsSpace.s12),
              PagerRow(
                total: items.length,
                page: s.page,
                pageSize: AuditState.pageSize,
                onPage: cubit.setPage,
              ),
            ],
          ],
        ],
      );
    },
  );

  static Future<void> _open(BuildContext context, AuditEntry e, DateTime now) =>
      showAmsDrawer<void>(
        context,
        title: e.action,
        subtitle: e.target,
        builder: (context) => ListView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: AmsBadge(e.area.label, icon: e.area.icon),
            ),
            const SizedBox(height: AmsSpace.s16),
            KvRow('Vaqt', UzFormat.dateTime(e.at)),
            KvRow('Muallif', e.actorName),
            if (e.actorRole != null) KvRow('Lavozim', e.actorRole!.label),
            KvRow("Bo'lim", e.area.label),
            KvRow('Harakat', e.action),
            KvRow('Obyekt', e.target),
            if (e.details != null) KvRow('Tafsilot', e.details!),
            KvRow('Yozuv raqami', e.id),
          ],
        ),
      );
}

class _Filters extends StatefulWidget {
  const _Filters({required this.state});
  final AuditState state;

  @override
  State<_Filters> createState() => _FiltersState();
}

class _FiltersState extends State<_Filters> {
  late final _search = TextEditingController(text: widget.state.filter.query);

  @override
  void didUpdateWidget(_Filters old) {
    super.didUpdateWidget(old);
    if (widget.state.filter.query != _search.text) {
      _search.text = widget.state.filter.query;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AuditCubit>();
    final f = widget.state.filter;
    return Wrap(
      spacing: AmsSpace.s12,
      runSpacing: AmsSpace.s12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 300,
          child: AmsTextField(
            key: const ValueKey('audit-search'),
            label: 'Qidiruv',
            controller: _search,
            hint: 'Muallif, harakat yoki obyekt',
            prefixIcon: LucideIcons.search,
            onChanged: (q) => cubit.setFilter(f.copyWith(query: q)),
          ),
        ),
        AmsMenuButton<AuditArea>(
          label: "Bo'lim",
          value: f.area,
          options: AuditArea.values,
          optionLabel: (a) => a.label,
          onChanged: (a) => cubit.setFilter(f.copyWith(area: () => a)),
        ),
        AmsMenuButton<String>(
          label: 'Muallif',
          value: f.actor,
          options: widget.state.actors,
          optionLabel: (a) => a,
          onChanged: (a) => cubit.setFilter(f.copyWith(actor: () => a)),
        ),
        AmsMenuButton<AuditPeriod>(
          label: 'Davr',
          value: f.period == AuditPeriod.all ? null : f.period,
          options: const [
            AuditPeriod.today,
            AuditPeriod.week,
            AuditPeriod.month,
          ],
          optionLabel: (p) => p.label.toLowerCase(),
          allLabel: 'hammasi',
          onChanged: (p) =>
              cubit.setFilter(f.copyWith(period: p ?? AuditPeriod.all)),
        ),
        if (!f.isEmpty)
          AmsLinkButton(label: 'Tozalash', onPressed: cubit.clear),
      ],
    );
  }
}
