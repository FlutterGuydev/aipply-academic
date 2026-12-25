import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import 'engagement_widgets.dart';

/// Ustozning reytingi: oy tangalari, o'rni, daftar, Oy ustozi va o'quvchi
/// bahosi. Tangalar hozircha almashtirilmaydi — faqat balans (TZ 6-bo'lim).
class CoinsPage extends StatelessWidget {
  const CoinsPage({super.key});

  static Future<Result<_CoinsData>> _load(String teacherId) async {
    final (board, rating, winner) = await (
      GetIt.I<GetCoinBoard>()(),
      GetIt.I<GetTeacherRating>()(teacherId),
      GetIt.I<EngagementRepository>().latestTeacherOfMonth(),
    ).wait;
    final f =
        board.failureOrNull ?? rating.failureOrNull ?? winner.failureOrNull;
    if (f != null) return Result.err(f);
    return Result.ok((
      board: board.valueOrNull!,
      rating: rating.valueOrNull!,
      winner: winner.valueOrNull,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return EngagementScaffold(
      title: 'Reyting va tangalar',
      body: EngagementLoader<_CoinsData>(
        load: () => _load(me.id),
        builder: (context, d, _) {
          final mine = d.board.standingOf(me.id);
          final entries = d.board.entriesOf(me.id);
          final c = context.ams;
          return ListView(
            padding: const EdgeInsets.all(AmsSpace.s16),
            children: [
              if (d.winner case final w?) ...[
                AmsAlert(
                  key: const ValueKey('tom-banner'),
                  tone: AmsTone.success,
                  title:
                      'Oy ustozi (${UzFormat.monthName(w.month)}): '
                      '${w.teacherName}',
                  body: '${w.coins} tanga. Mukofot: ${w.reward}',
                ),
                const SizedBox(height: AmsSpace.s12),
              ],
              AmsCard(
                child: Column(
                  children: [
                    Text(
                      '${UzFormat.monthTitle(d.board.month)} oyi',
                      style: context.style(
                        AmsText.caption,
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AmsSpace.s8),
                    Row(
                      children: [
                        Expanded(
                          child: EngagementStat(
                            valueKey: const ValueKey('my-coins'),
                            value: '${mine?.coins ?? 0}',
                            label: 'tanga',
                          ),
                        ),
                        Expanded(
                          child: EngagementStat(
                            value: mine == null ? '—' : '${mine.rank}',
                            label: "o'rin / ${d.board.standings.length}",
                          ),
                        ),
                        Expanded(
                          child: EngagementStat(
                            value: '${mine?.onTime ?? 0}/${mine?.total ?? 0}',
                            label: "o'z vaqtida",
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AmsSpace.s12),
                    Text(
                      "Hisobot 2 soat ichida — ${d.board.rules.reportFast}, "
                      'shu kuni — ${d.board.rules.reportOnTime}; vazifa '
                      'erta — ${d.board.rules.taskEarly}, muddatida — '
                      '${d.board.rules.taskOnTime}; tayyorgarlik — '
                      '${d.board.rules.preparationDone}. Kech — 0.',
                      textAlign: TextAlign.center,
                      style: context.style(
                        AmsText.caption,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AmsSpace.s24),
              const AmsSectionHeader(title: "O'quvchilar bahosi"),
              const SizedBox(height: AmsSpace.s8),
              _RatingCard(summary: d.rating),
              const SizedBox(height: AmsSpace.s24),
              const AmsSectionHeader(title: 'Reyting'),
              const SizedBox(height: AmsSpace.s8),
              AmsCard(
                padding: const EdgeInsets.all(AmsSpace.s4),
                child: Column(
                  children: [
                    for (final s in d.board.standings.take(10))
                      AmsListRow(
                        key: ValueKey('leader-${s.teacherId}'),
                        icon: s.rank <= 3
                            ? LucideIcons.trophy
                            : LucideIcons.user,
                        iconTone: s.teacherId == me.id
                            ? AmsTone.accent
                            : s.rank <= 3
                            ? AmsTone.warning
                            : AmsTone.neutral,
                        title: '${s.rank}. ${s.name}',
                        subtitle: s.level.label,
                        badge: AmsBadge(
                          '${s.coins}',
                          icon: LucideIcons.coins,
                          tone: s.teacherId == me.id
                              ? AmsTone.accent
                              : AmsTone.neutral,
                        ),
                        dense: true,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AmsSpace.s24),
              const AmsSectionHeader(title: 'Mening daftarim'),
              const SizedBox(height: AmsSpace.s8),
              if (entries.isEmpty)
                const AmsStateView(
                  kind: AmsStateKind.empty,
                  title: "Bu oyda hali yozuv yo'q",
                  message:
                      "Hisobot va vazifalarni o'z vaqtida topshiring — tanga "
                      'shu yerda ko\'rinadi.',
                )
              else
                AmsCard(
                  padding: const EdgeInsets.all(AmsSpace.s4),
                  child: Column(
                    children: [
                      for (final e in entries)
                        AmsListRow(
                          icon: e.activity.source.icon,
                          iconTone: e.outcome.tone,
                          title: e.activity.title,
                          subtitle:
                              '${e.outcome.label} · '
                              '${UzFormat.dateTime(e.activity.doneAt)}',
                          badge: AmsBadge(
                            e.coins > 0 ? '+${e.coins}' : '0',
                            tone: e.outcome.tone,
                          ),
                          dense: true,
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

typedef _CoinsData = ({
  CoinBoard board,
  RatingSummary rating,
  TeacherOfMonth? winner,
});

class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.summary});
  final RatingSummary summary;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final s = summary;
    if (s.count == 0) {
      return const AmsStateView(
        kind: AmsStateKind.empty,
        title: "Hali baho yo'q",
        message: "O'quvchilar so'rovnomasi natijalari shu yerda ko'rinadi.",
      );
    }
    final maxCount = s.distribution.reduce((a, b) => a > b ? a : b);
    return AmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                UzFormat.fixed1(s.average),
                key: const ValueKey('my-rating'),
                style: context.style(AmsText.h1),
              ),
              const SizedBox(width: AmsSpace.s8),
              Icon(LucideIcons.star, color: c.warningText),
              const SizedBox(width: AmsSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${s.count} baho',
                      style: context.style(AmsText.label),
                    ),
                    if (s.trend case final t?)
                      Text(
                        "${UzFormat.signed((t * 10).round() / 10)} o'tgan oyga "
                        'nisbatan',
                        textAlign: TextAlign.end,
                        style: context.style(
                          AmsText.caption,
                          color: t < 0 ? c.dangerText : c.successText,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AmsSpace.s12),
          for (var score = 5; score >= 1; score--)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    child: Text(
                      '$score',
                      style: context.style(AmsText.caption),
                    ),
                  ),
                  Expanded(
                    child: AmsProgressBar(
                      value: maxCount == 0
                          ? 0
                          : s.distribution[score - 1] / maxCount,
                    ),
                  ),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${s.distribution[score - 1]}',
                      textAlign: TextAlign.end,
                      style: context.style(AmsText.caption),
                    ),
                  ),
                ],
              ),
            ),
          if (s.recentComments.isNotEmpty) ...[
            const SizedBox(height: AmsSpace.s8),
            for (final r in s.recentComments.take(3))
              Padding(
                padding: const EdgeInsets.only(top: AmsSpace.s4),
                child: Text(
                  '«${r.comment}» — ${r.groupCode}',
                  style: context.style(
                    AmsText.bodySmall,
                    color: c.textSecondary,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
