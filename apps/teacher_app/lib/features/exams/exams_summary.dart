import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes/exams_routes.dart';

/// Bosh sahifa va profil uchun: ustoz holatini yuklaydi.
/// Imtihonsiz etapda (NotFound) — null.
mixin _ExamStatusLoader<T extends StatefulWidget> on State<T> {
  TeacherExamStatus? status;
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final user = context.read<SessionCubit>().user;
    if (user == null || user.role != UserRole.teacher) return;
    final r = await GetIt.I<GetTeacherExamStatus>()(user.id);
    if (!mounted) return;
    setState(() {
      status = r.valueOrNull;
      loaded = true;
    });
  }

  Future<void> open() async {
    await context.push(ExamsRoutes.exams);
    if (mounted) await load();
  }
}

/// Bosh sahifadagi eslatma: yaqin imtihon, topshirish mumkin, loyiha holati.
class ExamsHomeCard extends StatefulWidget {
  const ExamsHomeCard({super.key});

  @override
  State<ExamsHomeCard> createState() => _ExamsHomeCardState();
}

class _ExamsHomeCardState extends State<ExamsHomeCard> with _ExamStatusLoader {
  /// Eslatma: sarlavha, izoh, belgi va rang. Muhim narsa bo'lmasa — null.
  (String, String, String, AmsTone)? _line(TeacherExamStatus s, DateTime now) {
    final el = s.eligibility;
    final p = s.project;
    if (s.upcoming case final e?
        when e.scheduledAt.difference(now).inDays <= 14) {
      return (
        'Imtihon: ${UzFormat.dateTime(e.scheduledAt)}',
        '${e.format.label}, ${el.attemptsLabel}',
        UzFormat.dueBadge(now, e.scheduledAt),
        AmsTone.warning,
      );
    }
    if (el.canTakeNow) {
      return (
        'Imtihon topshirish mumkin',
        el.summary,
        el.attemptsLabel,
        AmsTone.brand,
      );
    }
    if (p != null) {
      return switch (p.status) {
        ProjectStatus.returned => (
          'Loyiha qaytarildi',
          p.reviewComment ?? p.title,
          'Tuzatish',
          AmsTone.danger,
        ),
        ProjectStatus.inProgress when p.deadline != null => (
          'Loyiha: ${p.title}',
          'Bosqichlar ${p.milestonesDone}/${p.milestones.length}',
          UzFormat.dueBadge(now, p.deadline!),
          p.overdue(now) ? AmsTone.danger : AmsTone.neutral,
        ),
        ProjectStatus.submitted => (
          'Loyiha tekshiruvda',
          p.title,
          p.status.label,
          AmsTone.accent,
        ),
        _ => null,
      };
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = status;
    if (!loaded || s == null) return const SizedBox.shrink();
    final line = _line(s, GetIt.I<Clock>().now());
    if (line == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AmsSpace.s12),
      child: AmsCard(
        key: const ValueKey('home-exams'),
        onTap: open,
        padding: const EdgeInsets.symmetric(
          horizontal: AmsSpace.s4,
          vertical: AmsSpace.s2,
        ),
        child: AmsListRow(
          icon: LucideIcons.fileCheck,
          title: line.$1,
          subtitle: line.$2,
          badge: AmsBadge(line.$3, tone: line.$4),
          dense: true,
          onTap: open,
        ),
      ),
    );
  }
}

/// Profil kartasidagi "Imtihon va loyiha" qatori.
class ExamsProfileRow extends StatefulWidget {
  const ExamsProfileRow({super.key});

  @override
  State<ExamsProfileRow> createState() => _ExamsProfileRowState();
}

class _ExamsProfileRowState extends State<ExamsProfileRow>
    with _ExamStatusLoader {
  @override
  Widget build(BuildContext context) {
    final user = context.read<SessionCubit>().user;
    if (user == null || user.role != UserRole.teacher) {
      return const SizedBox.shrink();
    }
    final s = status;
    return AmsListRow(
      key: const ValueKey('profile-exams'),
      icon: LucideIcons.fileCheck,
      title: 'Imtihon va loyiha',
      subtitle: !loaded
          ? '…'
          : s == null
          ? "O'qituvchi etapidan boshlab har 2 oyda"
          : s.eligibility.summary,
      onTap: open,
    );
  }
}
