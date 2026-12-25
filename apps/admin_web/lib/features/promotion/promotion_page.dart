import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../growth/growth_widgets.dart';
import '../shell/shell_cubit.dart';

typedef PromotionBoardCubit = SectionCubit<PromotionBoard>;

/// "Daraja oshirish": arizalar, baholovchilar va qaror (Jarayon 05).
class PromotionPage extends StatelessWidget {
  const PromotionPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        PromotionBoardCubit(() => GetIt.I<GetPromotionBoard>()())..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  /// null — birinchi yuklashda: qaror kutayotgan bo'lsa shu bo'lim ochiladi.
  int? _tab;

  @override
  Widget build(BuildContext context) {
    final branchId = context.select((ShellCubit c) => c.state.branchId);
    return BlocBuilder<PromotionBoardCubit, SectionState<PromotionBoard>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          const PageHeader(
            title: 'Daraja oshirish',
            subtitle: 'Ariza, baholovchilar tavsiyasi va rahbar qarori',
          ),
          const SizedBox(height: AmsSpace.s20),
          sectionBody(
            context,
            s,
            builder: (all) {
              final b = all.forBranch(branchId);
              final awaiting = b.of(PromotionStage.awaitingDecision);
              final tab = _tab ?? (awaiting.isNotEmpty ? 1 : 0);
              return _Content(
                board: b,
                tab: tab,
                onTab: (i) => setState(() => _tab = i),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.board, required this.tab, required this.onTab});

  final PromotionBoard board;
  final int tab;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final now = GetIt.I<Clock>().now();
    final review = board.of(PromotionStage.review);
    final awaiting = board.of(PromotionStage.awaitingDecision);
    final finished = board.finished;
    final approvedThisYear = board
        .of(PromotionStage.approved)
        .where((a) => a.decidedAt?.year == now.year)
        .length;
    final rejected = board.of(PromotionStage.rejected).length;
    final shown = switch (tab) {
      0 => review,
      1 => awaiting,
      _ => finished,
    };
    final pendingRecs = review.fold(
      0,
      (s, a) =>
          s +
          a.evaluators
              .where((e) => e.verdict == RecommendationVerdict.pending)
              .length,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cardRow([
          AmsKpiCard(
            label: "Ko'rilmoqda",
            value: '${review.length}',
            caption: pendingRecs == 0
                ? 'Tavsiya kutilmayapti'
                : '$pendingRecs ta tavsiya kutilmoqda',
            icon: LucideIcons.fileSearch,
            tone: AmsTone.warning,
            actionLabel: "Arizalarni ko'rish",
            onAction: () => onTab(0),
          ),
          AmsKpiCard(
            label: 'Qaror kutmoqda',
            value: '${awaiting.length}',
            caption: 'Akademik rahbar qarori kerak',
            icon: LucideIcons.gavel,
            tone: AmsTone.accent,
            actionLabel: 'Qarorga o\'tish',
            onAction: () => onTab(1),
          ),
          AmsKpiCard(
            label: 'Shu yil tasdiqlangan',
            value: '$approvedThisYear',
            caption: 'Yangi darajaga o\'tganlar',
            icon: LucideIcons.award,
            tone: AmsTone.success,
          ),
          AmsKpiCard(
            label: 'Rad etilgan',
            value: '$rejected',
            caption:
                'Qayta ariza ${PromotionApplication.reapplyAfterDays} kundan '
                'keyin',
            icon: LucideIcons.circleX,
            tone: AmsTone.neutral,
          ),
        ]),
        gap,
        AmsTabBar(
          tabs: [
            "Ko'rilmoqda · ${review.length}",
            'Qaror kutmoqda · ${awaiting.length}',
            'Yakunlangan · ${finished.length}',
          ],
          index: tab,
          onChanged: onTab,
        ),
        const SizedBox(height: AmsSpace.s16),
        if (shown.isEmpty)
          AmsStateView(
            kind: AmsStateKind.empty,
            title: switch (tab) {
              0 => "Ko'rilayotgan ariza yo'q",
              1 => "Qaror kutayotgan ariza yo'q",
              _ => "Yakunlangan ariza yo'q",
            },
            message: tab == 1
                ? 'Ikkala tavsiya olingan arizalar shu yerda chiqadi.'
                : "Ustoz ilovada ariza topshirgach, u shu ro'yxatga tushadi.",
          )
        else
          AmsCard(
            padding: EdgeInsets.zero,
            child: AmsTable(
              columns: const [
                AmsColumn('Ustoz', flex: 3),
                AmsColumn('Daraja', flex: 3),
                AmsColumn('Topshirilgan', flex: 2),
                AmsColumn('Tavsiyalar', flex: 2),
                AmsColumn('Talablar', flex: 2),
                AmsColumn('Holat', flex: 2),
                AmsColumn('', width: 70, end: true),
              ],
              rowKeys: [for (final a in shown) ValueKey('application-${a.id}')],
              onRowTap: (i) => context.go(GrowthPaths.application(shown[i].id)),
              rows: [
                for (final a in shown)
                  [
                    PersonCell(initials: a.initials, name: a.teacherName),
                    Text(
                      '${a.from.label} → ${a.target.label}',
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(UzFormat.date(a.submittedAt)),
                    Text(
                      '${a.positive}/'
                      '${PromotionApplication.requiredRecommendations}',
                    ),
                    Text('${a.requirementsMet}/${a.requirements.length}'),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AmsBadge(a.stage.label, tone: a.stage.tone),
                    ),
                    Text(
                      'Ochish',
                      style: context.style(
                        AmsText.bodySmallMedium,
                        color: context.ams.brandText,
                      ),
                    ),
                  ],
              ],
            ),
          ),
        gap,
        const AmsAlert(
          tone: AmsTone.info,
          title: "Daraja faqat ariza va rahbar qarori bilan o'zgaradi",
          body:
              'Tizim o\'zi daraja bermaydi. Kamida 2 ta ijobiy tavsiya va '
              'barcha talablar bajarilgach, akademik rahbar qaror qiladi.',
        ),
      ],
    );
  }
}
