import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../growth/growth_widgets.dart';
import '../shared/load_cubit.dart';
import 'content_shared.dart';

/// "Kurslarim": o'zini o'zi rivojlantirish kurslarini taklif qilish,
/// rahbar qarorini kuzatish, progress va yakuniy xulosa.
class CoursesPage extends StatelessWidget {
  const CoursesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return BlocProvider(
      create: (_) =>
          LoadCubit<List<CourseProposal>>(() => GetIt.I<GetMyCourses>()(me))
            ..load(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Kurslarim')),
        body: LoadBuilder<List<CourseProposal>>(
          builder: (context, v) => _CoursesView(me: me, courses: v),
        ),
      ),
    );
  }
}

class _CoursesView extends StatelessWidget {
  const _CoursesView({required this.me, required this.courses});
  final AppUser me;
  final List<CourseProposal> courses;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LoadCubit<List<CourseProposal>>>();
    Future<void> run(Future<CourseProposal?> Function() sheet) async {
      if (await sheet() != null) await cubit.load(silent: true);
    }

    final canPropose = ContentAccess.proposesCourses(me);
    return GrowthList(
      onRefresh: () => cubit.load(silent: true),
      children: [
        AmsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Yangi bilim — yangi daraja",
                style: context.style(AmsText.h3),
              ),
              const SizedBox(height: AmsSpace.s4),
              Text(
                canPropose
                    ? "Foydali kurs topsangiz, taklif qiling: tekin kurs darhol "
                          "ochiladi, pullik kursni akademik rahbar ko'rib chiqadi."
                    : 'Kurs taklif qilish Assistent darajasidan boshlanadi.',
                style: context.style(
                  AmsText.bodySmall,
                  color: context.ams.textSecondary,
                ),
              ),
              if (canPropose) ...[
                growthGap,
                AmsButton(
                  key: const ValueKey('course-propose'),
                  label: 'Kurs taklif qilish',
                  icon: LucideIcons.plus,
                  expand: true,
                  density: AmsDensity.mobile,
                  onPressed: () => run(() => _showPropose(context, me)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AmsSpace.s24),
        if (courses.isEmpty)
          const AmsStateView(
            kind: AmsStateKind.empty,
            title: "Hali kurs yo'q",
            message: 'Taklif qilgan kurslaringiz shu yerda chiqadi.',
          ),
        for (final c in courses)
          ContentCard(
            key: ValueKey('my-course-${c.id}'),
            title: c.title,
            badge: AmsBadge(c.status.label, tone: c.status.tone),
            lines: [
              '${c.platform} · ${coursePriceLabel(c)} · ${c.topic}',
              if (c.decisionNote case final n?)
                '${c.decidedByName ?? 'Rahbar'}: $n',
              if (c.takeaway case final t?) 'Xulosa: $t',
            ],
            footer: c.status.learnable
                ? Padding(
                    padding: const EdgeInsets.only(top: AmsSpace.s12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: AmsProgressBar(value: c.progress / 100),
                            ),
                            const SizedBox(width: AmsSpace.s8),
                            Text(
                              '${c.progress}%',
                              key: ValueKey('course-progress-${c.id}'),
                              style: context.style(AmsText.bodySmallMedium),
                            ),
                          ],
                        ),
                        const SizedBox(height: AmsSpace.s8),
                        Row(
                          children: [
                            Expanded(
                              child: AmsButton(
                                key: ValueKey('course-update-${c.id}'),
                                label: 'Progress',
                                variant: AmsButtonVariant.secondary,
                                density: AmsDensity.mobile,
                                expand: true,
                                onPressed: () =>
                                    run(() => _showProgress(context, me, c)),
                              ),
                            ),
                            const SizedBox(width: AmsSpace.s8),
                            Expanded(
                              child: AmsButton(
                                key: ValueKey('course-complete-${c.id}'),
                                label: 'Yakunlash',
                                density: AmsDensity.mobile,
                                expand: true,
                                onPressed: () =>
                                    run(() => _showComplete(context, me, c)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : null,
          ),
      ],
    );
  }
}

Future<CourseProposal?> _showPropose(BuildContext context, AppUser me) =>
    showGrowthSheet<CourseProposal>(context, (_) => _ProposeForm(me: me));

class _ProposeForm extends StatefulWidget {
  const _ProposeForm({required this.me});
  final AppUser me;

  @override
  State<_ProposeForm> createState() => _ProposeFormState();
}

class _ProposeFormState extends State<_ProposeForm> {
  final _form = SheetForm();
  final _title = TextEditingController();
  final _platform = TextEditingController();
  final _link = TextEditingController();
  final _price = TextEditingController();
  final _topic = TextEditingController();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _form.dispose();
    for (final c in [_title, _platform, _link, _price, _topic, _reason]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final c = await _form.submit(
      () => GetIt.I<ProposeCourse>()(
        CourseDraft(
          title: _title.text,
          platform: _platform.text,
          link: _link.text,
          price: int.tryParse(_price.text.replaceAll(' ', '')),
          topic: _topic.text,
          reason: _reason.text,
        ),
        by: widget.me,
      ),
    );
    if (c == null || !mounted) return;
    Navigator.of(context).pop(c);
    showAmsToast(
      context,
      c.isFree ? 'Tekin kurs — o\'qishni boshlang' : 'Taklif yuborildi',
      success: true,
    );
  }

  Widget _field(
    String key,
    String label,
    TextEditingController c,
    String field, {
    String? hint,
    String? helper,
    int lines = 1,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AmsSpace.s12),
    child: AmsTextField(
      key: ValueKey(key),
      label: label,
      hint: hint,
      helper: helper,
      controller: c,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines + 2,
      keyboardType: keyboard,
      inputFormatters: keyboard == TextInputType.number
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
      density: AmsDensity.mobile,
      error: _form.errorOf(field),
      onChanged: (_) => _form.clear(field),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _form,
    builder: (context, _) => GrowthSheetBody(
      title: 'Kurs taklifi',
      subtitle: "Produktga qanday foyda berishini yozing",
      children: [
        _field('course-title', 'Kurs nomi', _title, ProposeCourse.titleField),
        _field(
          'course-platform',
          'Platforma',
          _platform,
          ProposeCourse.platformField,
          hint: 'Udemy, Coursera, YouTube…',
        ),
        _field(
          'course-link',
          'Havola',
          _link,
          ProposeCourse.linkField,
          hint: 'https://…',
          keyboard: TextInputType.url,
        ),
        _field(
          'course-price',
          "Narxi (so'm)",
          _price,
          ProposeCourse.priceField,
          helper: "Bo'sh qoldirsangiz — tekin",
          keyboard: TextInputType.number,
        ),
        _field(
          'course-topic',
          "Yo'nalish",
          _topic,
          ProposeCourse.topicField,
          hint: 'AI, orkestratsiya, KS…',
        ),
        _field(
          'course-reason',
          'Nega kerak',
          _reason,
          ProposeCourse.reasonField,
          lines: 3,
        ),
        SheetFailure(_form.failure),
        const SizedBox(height: AmsSpace.s4),
        AmsButton(
          key: const ValueKey('course-submit'),
          label: 'Yuborish',
          icon: LucideIcons.send,
          expand: true,
          density: AmsDensity.mobile,
          loading: _form.busy,
          onPressed: _form.busy ? null : _save,
        ),
      ],
    ),
  );
}

Future<CourseProposal?> _showProgress(
  BuildContext context,
  AppUser me,
  CourseProposal c,
) => showGrowthSheet<CourseProposal>(
  context,
  (_) => _ProgressForm(me: me, course: c),
);

class _ProgressForm extends StatefulWidget {
  const _ProgressForm({required this.me, required this.course});
  final AppUser me;
  final CourseProposal course;

  @override
  State<_ProgressForm> createState() => _ProgressFormState();
}

class _ProgressFormState extends State<_ProgressForm> {
  final _form = SheetForm();
  late double _value = widget.course.progress.toDouble();

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final c = await _form.submit(
      () => GetIt.I<UpdateCourseProgress>()(
        widget.course.id,
        _value.round(),
        by: widget.me,
      ),
    );
    if (c == null || !mounted) return;
    Navigator.of(context).pop(c);
    showAmsToast(context, 'Progress: ${c.progress}%', success: true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _form,
    builder: (context, _) => GrowthSheetBody(
      title: 'Progress',
      subtitle: widget.course.title,
      children: [
        Text(
          '${_value.round()}%',
          textAlign: TextAlign.center,
          style: context.style(AmsText.metric),
        ),
        Slider(
          key: const ValueKey('course-progress-slider'),
          value: _value,
          max: 100,
          divisions: 20,
          label: '${_value.round()}%',
          onChanged: (v) => setState(() => _value = v),
        ),
        SheetFailure(_form.failure),
        const SizedBox(height: AmsSpace.s16),
        AmsButton(
          key: const ValueKey('course-progress-save'),
          label: 'Saqlash',
          icon: LucideIcons.check,
          expand: true,
          density: AmsDensity.mobile,
          loading: _form.busy,
          onPressed: _form.busy ? null : _save,
        ),
      ],
    ),
  );
}

Future<CourseProposal?> _showComplete(
  BuildContext context,
  AppUser me,
  CourseProposal c,
) => showGrowthSheet<CourseProposal>(
  context,
  (sheet) => GrowthSheetBody(
    title: 'Kursni yakunlash',
    subtitle: c.title,
    children: [
      GrowthTextForm<CourseProposal>(
        fieldKey: 'course-takeaway',
        submitKey: 'course-complete-save',
        field: CompleteCourse.takeawayField,
        label: 'Xulosa',
        hint: "Nimani o'rgandingiz, darsga nimani qo'shasiz?",
        submitLabel: 'Yakunlash',
        submitIcon: LucideIcons.flagTriangleRight,
        submit: (text) => GetIt.I<CompleteCourse>()(c.id, text, by: me),
        onDone: (done) {
          Navigator.of(sheet).pop(done);
          showAmsToast(sheet, 'Kurs yakunlandi', success: true);
        },
      ),
    ],
  ),
);
