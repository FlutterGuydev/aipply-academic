import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../growth/growth_widgets.dart' show PageHeader;
import '../onboarding/onboarding_widgets.dart' show formErrors;
import '../shell/shell_cubit.dart';
import 'engagement_widgets.dart';

/// Reyting va tangalar (TZ 4.6–4.7): tanga reytingi va "Oy ustozi",
/// o'quvchi baholari, tanga qoidalari.
class RatingPage extends StatefulWidget {
  const RatingPage({super.key});

  @override
  State<RatingPage> createState() => _RatingPageState();
}

class _RatingPageState extends State<RatingPage> {
  var _tab = 0;

  /// Baho kiritilgach "O'quvchi bahosi" tabi qayta yuklanadi.
  var _ratingsVersion = 0;

  Future<void> _addRatings() async {
    final n = await showAddRatingsModal(context);
    if (n == null || !mounted) return;
    showAmsToast(context, '$n ta baho qo\'shildi');
    setState(() {
      _ratingsVersion++;
      _tab = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final role = context.read<SessionCubit>().user!.role;
    final branchId = context.watch<ShellCubit>().state.branchId;
    // Column: tablar aylantirilganda ham daraxtda qoladi.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AmsSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Reyting va tangalar',
            subtitle:
                "Dedlaynni o'z vaqtida bajarganga tanga, o'quvchi bahosi va "
                'Oy ustozi',
            actions: [
              if (role.canEnterRatings)
                AmsButton(
                  key: const ValueKey('rating-add'),
                  label: 'Baho kiritish',
                  icon: LucideIcons.star,
                  variant: AmsButtonVariant.secondary,
                  onPressed: _addRatings,
                ),
            ],
          ),
          const SizedBox(height: AmsSpace.s16),
          AmsTabBar(
            tabs: const ['Tangalar', "O'quvchi bahosi", 'Tanga qoidalari'],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: AmsSpace.s16),
          switch (_tab) {
            0 => _CoinsTab(
              key: ValueKey('coins-$branchId'),
              branchId: branchId,
            ),
            1 => _RatingsTab(
              key: ValueKey('ratings-$branchId-$_ratingsVersion'),
              branchId: branchId,
            ),
            _ => const _RulesTab(),
          },
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ tangalar

class _CoinsTab extends StatefulWidget {
  const _CoinsTab({super.key, this.branchId});
  final String? branchId;

  @override
  State<_CoinsTab> createState() => _CoinsTabState();
}

class _CoinsTabState extends State<_CoinsTab> {
  late DateTime _month = EngagementDates.monthOf(GetIt.I<Clock>().now());
  late Future<Result<CoinBoard>> Function() _load = _loader();

  Future<Result<CoinBoard>> Function() _loader() {
    final month = _month;
    return () =>
        GetIt.I<GetCoinBoard>()(month: month, branchId: widget.branchId);
  }

  void _setMonth(DateTime m) => setState(() {
    _month = m;
    _load = _loader();
  });

  Future<void> _confirm(CoinBoard b, VoidCallback reload) async {
    final leader = b.leader!;
    final ok = await showAmsConfirm(
      context,
      title:
          '${leader.name}ni ${UzFormat.monthName(b.month)} oyi ustozi deb '
          'tasdiqlaysizmi?',
      message:
          '${leader.coins} tanga, ${leader.onTime} ta ish o\'z vaqtida. '
          'Mukofot: ${TeacherOfMonth.defaultReward}. Audit jurnaliga yoziladi.',
      confirmLabel: 'Tasdiqlash',
    );
    if (!ok || !mounted) return;
    final r = await GetIt.I<ConfirmTeacherOfMonth>()(
      b,
      by: context.read<SessionCubit>().user!,
    );
    if (!mounted) return;
    r.fold(
      (f) => showAmsToast(context, f.message, success: false),
      (w) => showAmsToast(context, '${w.teacherName} — Oy ustozi'),
    );
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final now = GetIt.I<Clock>().now();
    final canManage = context
        .read<SessionCubit>()
        .user!
        .role
        .canManageEngagement;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: MonthSwitcher(
            month: _month,
            canGoNext: EngagementDates.next(_month).isBefore(now),
            onChanged: _setMonth,
          ),
        ),
        const SizedBox(height: AmsSpace.s8),
        EngagementLoader<CoinBoard>(
          load: _load,
          builder: (context, b, reload) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TeacherOfMonthCard(
                board: b,
                onConfirm: canManage && b.canConfirm
                    ? () => _confirm(b, reload)
                    : null,
              ),
              const SizedBox(height: AmsSpace.s16),
              AmsCard(
                padding: EdgeInsets.zero,
                child: AmsTable(
                  columns: const [
                    AmsColumn('#', width: 48),
                    AmsColumn('Ustoz', flex: 3),
                    AmsColumn('Etap', flex: 2),
                    AmsColumn('Tanga', end: true),
                    AmsColumn("O'z vaqtida", end: true),
                    AmsColumn('Kech', end: true),
                  ],
                  rowKeys: [
                    for (final s in b.standings)
                      ValueKey('coin-row-${s.teacherId}'),
                  ],
                  rows: [
                    for (final s in b.standings)
                      [
                        Text('${s.rank}'),
                        Row(
                          children: [
                            AmsAvatar(s.initials, size: 28),
                            const SizedBox(width: AmsSpace.s8),
                            Flexible(
                              child: Text(
                                s.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        Text(s.level.label),
                        Text(
                          '${s.coins}',
                          style: context.style(AmsText.bodySmallMedium),
                        ),
                        Text('${s.onTime}'),
                        Text(
                          '${s.late}',
                          style: context.style(
                            AmsText.bodySmall,
                            color: s.late > 0 ? context.ams.dangerText : null,
                          ),
                        ),
                      ],
                  ],
                  onRowTap: (i) => _showLedger(context, b, b.standings[i]),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TeacherOfMonthCard extends StatelessWidget {
  const _TeacherOfMonthCard({required this.board, this.onConfirm});

  final CoinBoard board;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final b = board;
    final month = UzFormat.monthName(b.month);
    if (b.teacherOfMonth case final w?) {
      return AmsAlert(
        key: const ValueKey('tom-confirmed'),
        tone: AmsTone.success,
        title: 'Oy ustozi ($month): ${w.teacherName}',
        body:
            '${w.coins} tanga. Mukofot: ${w.reward}. Tasdiqladi: '
            '${w.confirmedBy}, ${UzFormat.date(w.confirmedAt)}.',
      );
    }
    final leader = b.leader;
    if (leader == null) {
      return AmsAlert(
        tone: AmsTone.info,
        title: "$month oyida hali hech kim tanga yig'magan",
      );
    }
    return AmsCard(
      child: Row(
        children: [
          const AmsRingIcon(),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.monthFinished
                      ? 'Oy ustozi nomzodi: ${leader.name}'
                      : 'Hozirgi yetakchi: ${leader.name}',
                  style: context.style(AmsText.h3),
                ),
                Text(
                  b.monthFinished
                      ? '${leader.coins} tanga. Tasdiqlang — ustoz ilovasida '
                            "e'lon qilinadi."
                      : '${leader.coins} tanga. Oy ustozi oy yakunida '
                            'tasdiqlanadi.',
                  style: context.style(
                    AmsText.bodySmall,
                    color: context.ams.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (onConfirm != null)
            AmsButton(
              key: const ValueKey('tom-confirm'),
              label: 'Oy ustozi deb tasdiqlash',
              icon: LucideIcons.trophy,
              onPressed: onConfirm,
            ),
        ],
      ),
    );
  }
}

/// Kubok belgisi (aksent fonda).
class AmsRingIcon extends StatelessWidget {
  const AmsRingIcon({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: context.ams.accentSubtle,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Icon(LucideIcons.trophy, color: context.ams.brandText),
  );
}

Future<void> _showLedger(
  BuildContext context,
  CoinBoard b,
  CoinStanding s,
) => showAmsDrawer<void>(
  context,
  title: s.name,
  subtitle:
      '${UzFormat.monthTitle(b.month)}: ${s.coins} tanga, ${s.rank}-o\'rin',
  builder: (context) {
    final entries = b.entriesOf(s.teacherId);
    if (entries.isEmpty) {
      return const AmsStateView(
        kind: AmsStateKind.empty,
        title: "Bu oyda yozuv yo'q",
        message: 'Hisobot, vazifa va tayyorgarlik shu yerda ko\'rinadi.',
      );
    }
    return Column(
      children: [
        for (final e in entries)
          AmsListRow(
            icon: e.activity.source.icon,
            iconTone: e.outcome.tone,
            title: e.activity.title,
            subtitle:
                '${e.activity.source.label} · ${UzFormat.dateTime(e.activity.doneAt)}'
                ' · muddat ${UzFormat.dateTime(e.activity.deadline)}',
            badge: AmsBadge(
              e.coins > 0 ? '+${e.coins}' : e.outcome.label,
              tone: e.outcome.tone,
            ),
          ),
      ],
    );
  },
);

// ----------------------------------------------------------- o'quvchi bahosi

class _RatingsTab extends StatelessWidget {
  const _RatingsTab({super.key, this.branchId});
  final String? branchId;

  @override
  Widget build(BuildContext context) => EngagementLoader<RatingBoard>(
    load: () => GetIt.I<GetRatingBoard>()(branchId: branchId),
    builder: (context, b, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final a in b.alerts) ...[
          AmsAlert(
            key: ValueKey('rating-alert-${a.teacherId}'),
            tone: AmsTone.warning,
            title:
                "${a.name}: o'rtacha baho ${UzFormat.fixed1(a.summary.average)}"
                ' (${a.summary.count} baho)',
            body:
                "${UzFormat.fixed1(RatingSummary.lowThreshold)} dan past. Dars "
                "kuzatuvi yoki suhbat rejalashtiring.",
          ),
          const SizedBox(height: AmsSpace.s12),
        ],
        Text(
          "Jami ${b.total} ta baho. O'quvchi anonim baholaydi (1–5); hozircha "
          "so'rovnoma natijalari admin tomonidan kiritiladi.",
          style: context.style(
            AmsText.bodySmall,
            color: context.ams.textSecondary,
          ),
        ),
        const SizedBox(height: AmsSpace.s12),
        AmsCard(
          padding: EdgeInsets.zero,
          child: AmsTable(
            columns: const [
              AmsColumn('Ustoz', flex: 3),
              AmsColumn("O'rtacha", end: true),
              AmsColumn('Baholar', end: true),
              AmsColumn('Oy trendi', end: true),
              AmsColumn('Oxirgi izoh', flex: 3),
            ],
            rows: [
              for (final r in b.rows)
                [
                  Text(r.name, overflow: TextOverflow.ellipsis),
                  Text(
                    r.summary.count == 0
                        ? '—'
                        : UzFormat.fixed1(r.summary.average),
                    style: context.style(
                      AmsText.bodySmallMedium,
                      color: r.summary.isLow ? context.ams.dangerText : null,
                    ),
                  ),
                  Text('${r.summary.count}'),
                  Text(
                    r.summary.trend == null
                        ? '—'
                        : UzFormat.signed((r.summary.trend! * 10).round() / 10),
                  ),
                  Text(
                    r.summary.recentComments.firstOrNull?.comment ?? '—',
                    overflow: TextOverflow.ellipsis,
                    style: context.style(
                      AmsText.bodySmall,
                      color: context.ams.textSecondary,
                    ),
                  ),
                ],
            ],
          ),
        ),
      ],
    ),
  );
}

/// "Baho kiritish": guruh so'rovnomasi natijasi. Natija — kiritilgan baholar soni.
Future<int?> showAddRatingsModal(BuildContext context) {
  final user = context.read<SessionCubit>().user!;
  return showAmsModal<int>(
    context,
    title: "O'quvchi baholarini kiritish",
    subtitle: "So'rovnoma natijasi: har bir o'quvchi bahosi 1–5, anonim",
    barrierDismissible: false,
    builder: (_) => _AddRatingsForm(user: user),
  );
}

class _AddRatingsForm extends StatefulWidget {
  const _AddRatingsForm({required this.user});
  final AppUser user;

  @override
  State<_AddRatingsForm> createState() => _AddRatingsFormState();
}

class _AddRatingsFormState extends State<_AddRatingsForm> {
  late final _teachers = GetIt.I<GetTeachers>()();
  final _group = TextEditingController();
  final _scores = TextEditingController();
  final _comment = TextEditingController();
  TeacherSummary? _teacher;
  Map<String, String> _errors = const {};
  String? _general;
  bool _busy = false;

  @override
  void dispose() {
    _group.dispose();
    _scores.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final parts = _scores.text
        .split(RegExp(r'[\s,;]+'))
        .where((p) => p.isNotEmpty)
        .map((p) => int.tryParse(p) ?? 0)
        .toList();
    final r = await GetIt.I<AddStudentRatings>()(
      NewRatingBatch(
        teacherId: _teacher?.id,
        groupCode: _group.text,
        scores: parts,
        comment: _comment.text,
      ),
      by: widget.user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      final e = formErrors(f);
      setState(() {
        _errors = e.fields;
        _general = e.general;
      });
    }, (list) => Navigator.of(context).pop(list.length));
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Result<List<TeacherSummary>>>(
        future: _teachers,
        builder: (context, snap) {
          final list = snap.data?.valueOrNull;
          if (list == null) return const AmsSkeleton(height: 200);
          final active = [
            for (final t in list)
              if (t.status == TeacherStatus.active) t,
          ]..sort((a, b) => a.fullName.compareTo(b.fullName));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AmsSelectField<TeacherSummary>(
                key: const ValueKey('rating-teacher'),
                label: 'Ustoz',
                value: _teacher,
                options: active,
                optionLabel: (t) => t.fullName,
                error: _errors[AddStudentRatings.teacherField],
                onChanged: (t) => setState(() => _teacher = t),
              ),
              const SizedBox(height: AmsSpace.s12),
              AmsTextField(
                key: const ValueKey('rating-group'),
                label: 'Guruh',
                hint: 'Masalan: PE-11',
                controller: _group,
                error: _errors[AddStudentRatings.groupField],
              ),
              const SizedBox(height: AmsSpace.s12),
              AmsTextField(
                key: const ValueKey('rating-scores'),
                label: 'Baholar',
                hint: '5, 4, 5, 5, 3',
                helper: "Har bir o'quvchi bahosi vergul bilan",
                controller: _scores,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,;\s]')),
                ],
                error: _errors[AddStudentRatings.scoresField],
              ),
              const SizedBox(height: AmsSpace.s12),
              AmsTextField(
                key: const ValueKey('rating-comment'),
                label: 'Izoh (ixtiyoriy)',
                controller: _comment,
                maxLines: 3,
                error: _errors[AddStudentRatings.commentField],
              ),
              if (_general != null) ...[
                const SizedBox(height: AmsSpace.s12),
                AmsAlert(tone: AmsTone.danger, title: _general!),
              ],
              const SizedBox(height: AmsSpace.s20),
              Align(
                alignment: Alignment.centerRight,
                child: AmsButton(
                  key: const ValueKey('rating-save'),
                  label: 'Saqlash',
                  loading: _busy,
                  onPressed: _busy ? null : _submit,
                ),
              ),
            ],
          );
        },
      );
}

// ------------------------------------------------------------ tanga qoidalari

class _RulesTab extends StatelessWidget {
  const _RulesTab();

  @override
  Widget build(BuildContext context) => EngagementLoader<CoinRules>(
    load: GetIt.I<EngagementRepository>().coinRules,
    builder: (context, rules, reload) =>
        _RulesForm(rules: rules, onSaved: reload),
  );
}

class _RulesForm extends StatefulWidget {
  const _RulesForm({required this.rules, required this.onSaved});
  final CoinRules rules;
  final VoidCallback onSaved;

  @override
  State<_RulesForm> createState() => _RulesFormState();
}

class _RulesFormState extends State<_RulesForm> {
  late final _fields = {
    for (final e in widget.rules.asMap.entries)
      e.key: TextEditingController(text: '${e.value}'),
  };
  Map<String, String> _errors = const {};
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final r = await GetIt.I<SaveCoinRules>()({
      for (final e in _fields.entries) e.key: int.tryParse(e.value.text.trim()),
    }, by: context.read<SessionCubit>().user!);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold(
      (f) {
        final e = formErrors(f);
        setState(() => _errors = e.fields);
        if (e.general case final g?) showAmsToast(context, g, success: false);
      },
      (_) {
        setState(() => _errors = const {});
        showAmsToast(context, 'Tanga qoidalari saqlandi');
        widget.onSaved();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = context.read<SessionCubit>().user!.role.canManageEngagement;
    return AmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Kech topshirilgan ish tanga bermaydi. Tangalar hozircha '
            "almashtirilmaydi — reyting va Oy ustozi uchun.",
            style: context.style(
              AmsText.bodySmall,
              color: context.ams.textSecondary,
            ),
          ),
          const SizedBox(height: AmsSpace.s16),
          for (final e in _fields.entries) ...[
            AmsTextField(
              key: ValueKey('coin-${e.key}'),
              label: coinRuleLabel(e.key),
              controller: e.value,
              enabled: canEdit,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              suffix: const Text('tanga'),
              error: _errors[e.key],
            ),
            const SizedBox(height: AmsSpace.s12),
          ],
          if (canEdit)
            Align(
              alignment: Alignment.centerRight,
              child: AmsButton(
                key: const ValueKey('coins-save'),
                label: 'Saqlash',
                loading: _busy,
                onPressed: _busy ? null : _save,
              ),
            ),
        ],
      ),
    );
  }
}
