import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/load_cubit.dart';
import 'lesson_work_cubit.dart';

/// Tayyorgarlik va hisobot sahifalari uchun umumiy ramka: kubit, yuklanish,
/// xato va tayyor kontent.
class LessonWorkScaffold extends StatelessWidget {
  const LessonWorkScaffold({
    super.key,
    required this.lessonId,
    required this.title,
    required this.builder,
  });

  final String lessonId;
  final String title;
  final Widget Function(
    BuildContext context,
    LessonWorkState state,
    LessonWork work,
    DateTime now,
  )
  builder;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LessonWorkCubit(
      lessonId: lessonId,
      user: context.read<SessionCubit>().user!,
      get: GetIt.I(),
      start: GetIt.I(),
      toggle: GetIt.I(),
      submit: GetIt.I(),
      drafts: GetIt.I(),
    )..load(),
    child: Scaffold(
      appBar: AppBar(title: Text(title)),
      body: BlocBuilder<LessonWorkCubit, LessonWorkState>(
        builder: (context, state) {
          if (state.loadFailure case final f?) {
            return FailureView(
              failure: f,
              onRetry: () => context.read<LessonWorkCubit>().load(),
            );
          }
          final work = state.work;
          if (work == null) return const ListSkeleton(count: 3);
          return builder(context, state, work, GetIt.I<Clock>().now());
        },
      ),
    ),
  );
}

/// Sahifa tepasidagi dars ma'lumoti.
class LessonHeader extends StatelessWidget {
  const LessonHeader({super.key, required this.lesson});

  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AmsBadge(
          lesson.status.label,
          tone: lesson.status.tone,
          key: const ValueKey('lesson-status'),
        ),
        const SizedBox(height: AmsSpace.s8),
        Text(lesson.topic, style: context.style(AmsText.h2)),
        const SizedBox(height: AmsSpace.s4),
        Text(
          '${lesson.groupCode}, ${lesson.lessonNumber}-dars · '
          '${UzFormat.dayHeader(lesson.startsAt)}, '
          '${UzFormat.timeRange(lesson.startsAt, lesson.endsAt)}',
          style: context.style(AmsText.bodySmall, color: c.textSecondary),
        ),
      ],
    );
  }
}

/// Sarlavhali karta.
class LessonSection extends StatelessWidget {
  const LessonSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => AmsCard(
    padding: const EdgeInsets.all(AmsSpace.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: context.style(AmsText.h3))),
            ?trailing,
          ],
        ),
        const SizedBox(height: AmsSpace.s12),
        child,
      ],
    ),
  );
}

/// "Qoralama saqlandi" — telefonda saqlangani haqida kichik belgi.
class DraftSavedHint extends StatelessWidget {
  const DraftSavedHint({super.key, this.text = 'Qoralama saqlandi'});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Row(
      key: const ValueKey('draft-saved'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.cloudOff, size: 14, color: c.textSecondary),
        const SizedBox(width: AmsSpace.s6),
        Flexible(
          child: Text(
            text,
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Kichik belgi + matn qatori.
class LessonLine extends StatelessWidget {
  const LessonLine({
    super.key,
    required this.icon,
    required this.text,
    this.color,
  });

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.ams.textSecondary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: fg),
        ),
        const SizedBox(width: AmsSpace.s8),
        Expanded(
          child: Text(text, style: context.style(AmsText.bodySmall, color: fg)),
        ),
      ],
    );
  }
}
