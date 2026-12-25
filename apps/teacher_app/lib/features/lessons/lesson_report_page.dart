import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'lesson_parts.dart';
import 'lesson_work_cubit.dart';

/// Davomat va dars hisoboti (Jarayon 03). Muddat — dars kuni 23:00;
/// kech yuborish mumkin, lekin "Kechikkan" deb belgilanadi.
class LessonReportPage extends StatelessWidget {
  const LessonReportPage({super.key, required this.lessonId});

  final String lessonId;

  @override
  Widget build(BuildContext context) => LessonWorkScaffold(
    lessonId: lessonId,
    title: 'Davomat va hisobot',
    builder: (context, state, work, now) =>
        _ReportContent(state: state, work: work, now: now),
  );
}

class _ReportContent extends StatelessWidget {
  const _ReportContent({
    required this.state,
    required this.work,
    required this.now,
  });

  final LessonWorkState state;
  final LessonWork work;
  final DateTime now;

  static const _gap = SizedBox(height: AmsSpace.s16);

  @override
  Widget build(BuildContext context) {
    final lesson = work.lesson;
    final report = work.report;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AmsSpace.s16,
        AmsSpace.s8,
        AmsSpace.s16,
        AmsSpace.s32,
      ),
      children: [
        LessonHeader(lesson: lesson),
        const SizedBox(height: AmsSpace.s12),
        LessonLine(
          icon: LucideIcons.clock,
          text:
              'Hisobot muddati: ${UzFormat.until(now, lesson.reportDeadline)}',
        ),
        if (_alert() case final alert?) ...[_gap, alert],
        if (report != null) ...[
          _gap,
          _ReportSummary(report: report, deadline: lesson.reportDeadline),
        ] else if (work.canMarkAttendance) ...[
          _gap,
          _ReportForm(
            // Qoralama tiklangach maydonlar qayta to'ldiriladi.
            key: ValueKey('report-form-${work.lesson.id}'),
            state: state,
            work: work,
          ),
        ],
      ],
    );
  }

  Widget? _alert() {
    final lesson = work.lesson;
    if (work.report != null) return null;
    return switch (lesson.status) {
      LessonStatus.inProgress => const AmsAlert(
        tone: AmsTone.info,
        title: 'Dars davom etmoqda',
        body:
            'Davomatni hozir belgilashingiz mumkin — qoralama saqlanadi. '
            'Hisobot dars tugagach yuboriladi.',
      ),
      LessonStatus.awaitingReport when now.isAfter(lesson.reportDeadline) =>
        AmsAlert(
          key: const ValueKey('report-late'),
          tone: AmsTone.danger,
          title: 'Kechikkan',
          body:
              'Muddat ${UzFormat.dateTime(lesson.reportDeadline)} edi. '
              'Hisobotni hali yuborish mumkin, u "Kechikkan" deb belgilanadi.',
        ),
      LessonStatus.awaitingReport => const AmsAlert(
        tone: AmsTone.warning,
        title: 'Hisobot kutilmoqda',
        body: "Davomat, o'tilgan mavzu va uy vazifasini kiriting.",
      ),
      LessonStatus.planned || LessonStatus.preparing => const AmsAlert(
        tone: AmsTone.info,
        title: 'Dars hali boshlanmagan',
        body: 'Davomat dars boshlangach belgilanadi.',
      ),
      LessonStatus.finished => const AmsAlert(
        tone: AmsTone.neutral,
        title: 'Hisobot topilmadi',
        body: 'Bu dars uchun tizimda hisobot saqlanmagan.',
      ),
      _ => const AmsAlert(
        tone: AmsTone.neutral,
        title: 'Hisobot talab qilinmaydi',
        body: "Dars bekor qilingan yoki o'rinbosar kutilmoqda.",
      ),
    };
  }
}

class _ReportForm extends StatefulWidget {
  const _ReportForm({super.key, required this.state, required this.work});

  final LessonWorkState state;
  final LessonWork work;

  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  late final _topic = TextEditingController(
    text: widget.state.draft.coveredTopic ?? widget.work.lesson.topic,
  );
  late final _homework = TextEditingController(
    text: widget.state.draft.homework,
  );
  late final _note = TextEditingController(text: widget.state.draft.note);

  @override
  void dispose() {
    _topic.dispose();
    _homework.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final r = await context.read<LessonWorkCubit>().submit();
    if (!mounted) return;
    if (r.ok) {
      showAmsToast(context, 'Hisobot yuborildi');
    } else if (r.message case final m?) {
      showAmsToast(context, m, success: false);
    }
  }

  String? _error(String field) => switch (widget.state.errors[field]) {
    final reason? => fieldErrorText(field, reason),
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final w = widget.work;
    final c = context.ams;
    final cubit = context.read<LessonWorkCubit>();
    final total = w.students.length;
    final attended = s.draft.attendedOf(total);
    final noteRequired = SubmitLessonReport.noteRequired(w, s.draft);
    final low =
        SubmitLessonReport.attendanceOf(w, s.draft) <
        SubmitLessonReport.lowAttendance;
    final canSubmit = w.canSubmitReport;
    final editable = !s.busy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LessonSection(
          title: 'Davomat',
          trailing: AmsBadge(
            '$attended/$total',
            tone: low ? AmsTone.warning : AmsTone.success,
            key: const ValueKey('report-attendance'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Kelmagan o'quvchining belgisini olib tashlang.",
                style: context.style(AmsText.caption, color: c.textSecondary),
              ),
              const SizedBox(height: AmsSpace.s8),
              for (final (i, name) in w.students.indexed)
                AmsCheckbox(
                  key: ValueKey('student-$i'),
                  label: '${i + 1}. $name',
                  value: !s.draft.absent.contains(i),
                  onChanged: (_) {
                    if (editable) cubit.toggleAbsent(i);
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: AmsSpace.s16),
        LessonSection(
          title: 'Hisobot',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AmsTextField(
                key: const ValueKey('report-topic'),
                label: "O'tilgan mavzu",
                controller: _topic,
                maxLength: SubmitLessonReport.topicMax,
                density: AmsDensity.mobile,
                enabled: editable,
                onChanged: cubit.topicChanged,
                helper: SubmitLessonReport.topicChanged(w, s.draft)
                    ? 'Rejadagi mavzu: ${w.lesson.topic}'
                    : null,
                error: _error(SubmitLessonReport.topicField),
              ),
              const SizedBox(height: AmsSpace.s12),
              AmsTextField(
                key: const ValueKey('report-homework'),
                label: 'Uy vazifasi',
                hint: 'Masalan: 4-bob, 1–5-mashqlar',
                controller: _homework,
                maxLines: 3,
                minLines: 2,
                maxLength: SubmitLessonReport.homeworkMax,
                density: AmsDensity.mobile,
                enabled: editable,
                onChanged: cubit.homeworkChanged,
                error: _error(SubmitLessonReport.homeworkField),
              ),
              const SizedBox(height: AmsSpace.s12),
              AmsTextField(
                key: const ValueKey('report-note'),
                label: noteRequired ? 'Izoh (majburiy)' : 'Izoh (ixtiyoriy)',
                hint: noteRequired
                    ? 'Nega davomat past yoki mavzu o\'zgardi?'
                    : 'Metodist uchun qisqa izoh',
                helper: noteRequired
                    ? "Davomat ${(SubmitLessonReport.lowAttendance * 100).round()}% "
                          "dan past yoki mavzu o'zgargan — kamida "
                          '${SubmitLessonReport.noteMin} belgi.'
                    : null,
                controller: _note,
                maxLines: 4,
                minLines: 2,
                maxLength: SubmitLessonReport.noteMax,
                density: AmsDensity.mobile,
                enabled: editable,
                onChanged: cubit.noteChanged,
                error: _error(SubmitLessonReport.noteField),
              ),
            ],
          ),
        ),
        if (s.syncFailure != null) ...[
          const SizedBox(height: AmsSpace.s16),
          AmsAlert(
            key: const ValueKey('report-failed'),
            tone: AmsTone.warning,
            title: 'Hisobot yuborilmadi',
            body:
                "Qoralama telefonda saqlandi — hech narsa yo'qolmaydi. "
                "Internetni tekshirib, qayta urinib ko'ring.",
            actionLabel: 'Qayta yuborish',
            onAction: _submit,
          ),
        ],
        const SizedBox(height: AmsSpace.s12),
        if (s.draftSaved) const DraftSavedHint(),
        const SizedBox(height: AmsSpace.s12),
        AmsButton(
          key: const ValueKey('report-submit'),
          label: 'Hisobotni yuborish',
          icon: LucideIcons.send,
          expand: true,
          density: AmsDensity.mobile,
          loading: s.busy,
          onPressed: canSubmit && !s.busy ? _submit : null,
        ),
        if (!canSubmit) ...[
          const SizedBox(height: AmsSpace.s6),
          Text(
            'Hisobot dars tugagach yuboriladi.',
            textAlign: TextAlign.center,
            style: context.style(AmsText.caption, color: c.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _ReportSummary extends StatelessWidget {
  const _ReportSummary({required this.report, required this.deadline});

  final LessonReport report;
  final DateTime deadline;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final late = report.isLate(deadline);
    return LessonSection(
      key: const ValueKey('report-summary'),
      title: 'Yuborilgan hisobot',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AmsSpace.s8,
            runSpacing: AmsSpace.s6,
            children: [
              AmsBadge(
                report.accepted ? 'Qabul qilindi' : "Ko'rib chiqilmoqda",
                tone: report.accepted ? AmsTone.success : AmsTone.info,
              ),
              if (late) const AmsBadge('Kechikkan', tone: AmsTone.danger),
            ],
          ),
          const SizedBox(height: AmsSpace.s12),
          LessonLine(
            icon: LucideIcons.users,
            text:
                'Davomat: ${report.attended}/${report.total} '
                '(${(report.attendance * 100).round()}%)',
            color: c.textPrimary,
          ),
          const SizedBox(height: AmsSpace.s6),
          LessonLine(
            icon: LucideIcons.bookOpen,
            text: 'Mavzu: ${report.coveredTopic}',
            color: c.textPrimary,
          ),
          if (report.homework case final h?) ...[
            const SizedBox(height: AmsSpace.s6),
            LessonLine(
              icon: LucideIcons.house,
              text: 'Uy vazifasi: $h',
              color: c.textPrimary,
            ),
          ],
          if (report.note case final n?) ...[
            const SizedBox(height: AmsSpace.s6),
            LessonLine(
              icon: LucideIcons.messageSquare,
              text: 'Izoh: $n',
              color: c.textPrimary,
            ),
          ],
          const SizedBox(height: AmsSpace.s6),
          LessonLine(
            icon: LucideIcons.send,
            text: 'Yuborildi: ${UzFormat.dateTime(report.submittedAt)}',
          ),
        ],
      ),
    );
  }
}
