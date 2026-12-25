import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../../widgets/section_loader.dart';
import '../groups/academic_ui.dart';

String coursePath(String id) => '${AdminModule.curricula.path}/$id';

/// O'quv dasturlari: kurslar, chiqarilgan va ishchi versiyalar.
class CurriculaPage extends StatelessWidget {
  const CurriculaPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        SectionCubit<List<CourseOverview>>(() => GetIt.I<GetCourses>()())
          ..load(),
    child:
        BlocBuilder<
          SectionCubit<List<CourseOverview>>,
          SectionState<List<CourseOverview>>
        >(
          builder: (context, s) {
            final list = switch (s) {
              SectionLoaded(:final value) => value,
              _ => const <CourseOverview>[],
            };
            final inReview = list
                .where((c) => c.working?.status == VersionStatus.inReview)
                .length;
            return ListView(
              padding: const EdgeInsets.all(AmsSpace.s24),
              children: [
                PageHeader(
                  title: "O'quv dasturlari",
                  subtitle: s is SectionLoading
                      ? 'Yuklanmoqda…'
                      : '${list.length} ta kurs'
                            '${inReview > 0 ? ', $inReview ta versiya tekshiruvda' : ''}',
                ),
                const SizedBox(height: AmsSpace.s20),
                ...switch (s) {
                  SectionLoading() => const [ListSkeletonBlock(rows: 5)],
                  SectionFailed(:final failure) => [
                    failureView(
                      failure,
                      onRetry: context
                          .read<SectionCubit<List<CourseOverview>>>()
                          .load,
                    ),
                  ],
                  SectionLoaded() => [
                    _Cards(list: list),
                    const SizedBox(height: AmsSpace.s20),
                    _Table(list: list),
                    const SizedBox(height: AmsSpace.s16),
                    const AmsAlert(
                      tone: AmsTone.info,
                      title: 'Boshlagan guruhlar o\'z versiyasida qoladi',
                      body:
                          'Yangi versiya chiqarilganda faqat yangi guruhlar '
                          'unga o\'tadi. Versiya: Qoralama → Tekshiruvda → '
                          'Chiqarilgan → Arxivda.',
                    ),
                  ],
                },
              ],
            );
          },
        ),
  );
}

class _Cards extends StatelessWidget {
  const _Cards({required this.list});
  final List<CourseOverview> list;

  @override
  Widget build(BuildContext context) {
    final review = list
        .where((c) => c.working?.status == VersionStatus.inReview)
        .toList();
    final drafts = list
        .where((c) => c.working?.status == VersionStatus.draft)
        .toList();
    return cardRow([
      AmsKpiCard(
        label: 'Kurslar',
        value: '${list.length}',
        caption:
            '${list.fold(0, (n, c) => n + c.course.lessonCount)} ta dars jami',
        icon: LucideIcons.bookOpen,
      ),
      AmsKpiCard(
        label: 'Tekshiruvda',
        value: '${review.length}',
        caption: review.isEmpty
            ? 'Qaror kutayotgan versiya yo\'q'
            : review
                  .map((c) => '${c.course.name} ${c.working!.version}')
                  .join(', '),
        icon: LucideIcons.fileSearch,
        tone: review.isEmpty ? AmsTone.neutral : AmsTone.warning,
        actionLabel: review.isEmpty ? null : 'Ochish',
        onAction: review.isEmpty
            ? null
            : () => context.go(coursePath(review.first.course.id)),
      ),
      AmsKpiCard(
        label: 'Qoralamalar',
        value: '${drafts.length}',
        caption: drafts.isEmpty
            ? "Ochiq qoralama yo'q"
            : drafts
                  .map((c) => '${c.course.name} ${c.working!.version}')
                  .join(', '),
        icon: LucideIcons.filePen,
      ),
      AmsKpiCard(
        label: 'Guruhlar',
        value: '${list.fold(0, (n, c) => n + c.groupCount)}',
        caption: 'Shu dasturlar bo\'yicha o\'qiydi',
        icon: LucideIcons.boxes,
        actionLabel: 'Guruhlar',
        onAction: () => context.go(AdminModule.groups.path),
      ),
    ]);
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.list});
  final List<CourseOverview> list;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return TableCard(
      child: AmsTable(
        minWidth: 900,
        columns: const [
          AmsColumn('Kurs', flex: 3),
          AmsColumn('Chiqarilgan versiya', flex: 2),
          AmsColumn('Darslar', width: 90),
          AmsColumn('Guruhlar', width: 90),
          AmsColumn('Ishchi nusxa', flex: 3),
          AmsColumn('', width: 70, end: true),
        ],
        rowKeys: [for (final o in list) ValueKey('course-${o.course.id}')],
        onRowTap: (i) => context.go(coursePath(list[i].course.id)),
        rows: [
          for (final o in list)
            [
              Text(o.course.name, style: context.style(AmsText.label)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    o.published?.version ?? '–',
                    style: context.style(AmsText.bodySmallMedium),
                  ),
                  if (o.published?.publishedAt case final at?)
                    Text(
                      UzFormat.date(at),
                      style: context.style(
                        AmsText.caption,
                        color: c.textSecondary,
                      ),
                    ),
                ],
              ),
              Text('${o.course.lessonCount}'),
              Text('${o.groupCount}'),
              o.working == null
                  ? Text(
                      '–',
                      style: context.style(
                        AmsText.bodySmall,
                        color: c.textSecondary,
                      ),
                    )
                  : AmsBadge(
                      '${o.working!.version} · ${o.working!.status.label}',
                      tone: o.working!.status.tone,
                    ),
              Text(
                'Ochish',
                style: context.style(AmsText.label, color: c.brandText),
              ),
            ],
        ],
      ),
    );
  }
}
