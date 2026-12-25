import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../lessons/calendar_lesson_drawer.dart' show showMoveLessonModal;

/// Dars tafsiloti va o'rinbosar tanlash (Jarayon 06).
Future<void> showLessonDrawer(
  BuildContext context,
  Lesson lesson,
  DateTime now,
) => showAmsDrawer<void>(
  context,
  title: '${lesson.groupCode}, ${lesson.lessonNumber}-dars',
  subtitle: lesson.topic,
  builder: (context) => _LessonDetails(lesson: lesson),
);

class _LessonDetails extends StatefulWidget {
  const _LessonDetails({required this.lesson});
  final Lesson lesson;

  @override
  State<_LessonDetails> createState() => _LessonDetailsState();
}

class _LessonDetailsState extends State<_LessonDetails> {
  late final Future<Result<List<SubstituteCandidate>>> _candidates =
      widget.lesson.status == LessonStatus.substituteNeeded
      ? GetIt.I<GetSubstituteCandidates>()(widget.lesson)
      : Future.value(const Result.ok([]));

  SubstituteCandidate? _selected;
  bool _sending = false;

  Future<void> _send() async {
    final candidate = _selected;
    if (candidate == null) return;
    final ok = await showAmsConfirm(
      context,
      title: '${candidate.teacherName}ga taklif yuborilsinmi?',
      confirmLabel: 'Taklif yuborish',
    );
    if (!ok || !mounted) return;
    setState(() => _sending = true);
    final r = await GetIt.I<SendSubstituteOffer>()(widget.lesson, candidate);
    if (!mounted) return;
    setState(() => _sending = false);
    r.fold((f) => showAmsToast(context, f.message, success: false), (_) {
      Navigator.of(context).pop();
      showAmsToast(context, 'Taklif yuborildi. Javob kelganda xabar beramiz.');
    });
  }

  /// Darsni boshqa vaqt yoki xonaga ko'chirish (Dars jadvalidagi oyna).
  Future<void> _move() async {
    final l = widget.lesson;
    final day = l.startsAt.dateOnly;
    final r = await GetIt.I<LessonCalendarRepository>().between(
      day,
      day.add(const Duration(days: 1)),
    );
    if (!mounted) return;
    final found = r.valueOrNull?.where((c) => c.lesson.id == l.id).firstOrNull;
    if (found == null) {
      showAmsToast(context, "Dars jadvalda topilmadi", success: false);
      return;
    }
    final moved = await showMoveLessonModal(context, found);
    if (moved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final l = widget.lesson;
    final needsSub = l.status == LessonStatus.substituteNeeded;

    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AmsSpace.s6),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              k,
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
          ),
          Expanded(
            child: Text(v, style: context.style(AmsText.bodySmallMedium)),
          ),
        ],
      ),
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AmsSpace.s24),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AmsBadge(l.status.label, tone: l.status.tone),
              ),
              const SizedBox(height: AmsSpace.s16),
              row(
                'Vaqt',
                '${UzFormat.date(l.startsAt)}, ${UzFormat.timeRange(l.startsAt, l.endsAt)}',
              ),
              row('Xona', l.room),
              row('Ustoz', l.teacherName),
              if (l.absenceNote != null) row('Sabab', l.absenceNote!),
              if (l.studentCount != null)
                row("O'quvchilar", '${l.studentCount} nafar'),
              if (needsSub) ...[
                const SizedBox(height: AmsSpace.s24),
                Text("Mos o'rinbosarlar", style: context.style(AmsText.h3)),
                const SizedBox(height: AmsSpace.s12),
                FutureBuilder(
                  future: _candidates,
                  builder: (context, snap) {
                    if (!snap.hasData) return const LinearProgressIndicator();
                    return snap.data!.fold(
                      (f) => AmsAlert(tone: AmsTone.danger, title: f.message),
                      (list) => Column(
                        children: [
                          for (final cand in list) ...[
                            _CandidateTile(
                              candidate: cand,
                              selected: _selected == cand,
                              onTap: cand.isEligible
                                  ? () => setState(() => _selected = cand)
                                  : null,
                            ),
                            const SizedBox(height: AmsSpace.s8),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AmsSpace.s8),
                Text(
                  'Yuklama chegarasidan oshgan ustozga taklif yuborilmaydi.',
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
              ],
            ],
          ),
        ),
        if (needsSub)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderDefault)),
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: AmsSpace.s12,
              runSpacing: AmsSpace.s8,
              children: [
                AmsButton(
                  label: "Darsni ko'chirish",
                  variant: AmsButtonVariant.secondary,
                  onPressed: _move,
                ),
                AmsButton(
                  label: 'Taklif yuborish',
                  loading: _sending,
                  onPressed: _selected == null ? null : _send,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile({
    required this.candidate,
    required this.selected,
    this.onTap,
  });

  final SubstituteCandidate candidate;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final w = candidate.workload;
    final hours =
        '${UzFormat.hours(w.bookedHours)}/${UzFormat.hours(w.limitHours)} soat';
    return AmsCard(
      onTap: onTap,
      borderColor: selected ? c.brandPrimary : null,
      color: selected ? c.brandSubtle : null,
      padding: const EdgeInsets.all(AmsSpace.s12),
      child: Row(
        children: [
          AmsAvatar(
            candidate.teacherName.split(' ').map((p) => p[0]).take(2).join(),
            size: 36,
          ),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  candidate.teacherName,
                  style: context.style(AmsText.label),
                ),
                Text(
                  candidate.isFree
                      ? "Bo'sh, yuklama $hours"
                      : 'Band, yuklama $hours',
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
              ],
            ),
          ),
          candidate.isEligible
              ? const AmsBadge('Mos', tone: AmsTone.success)
              : const AmsBadge('Chegara', tone: AmsTone.danger),
        ],
      ),
    );
  }
}
