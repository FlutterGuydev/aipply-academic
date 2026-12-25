import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../../widgets/section_loader.dart';
import '../groups/academic_ui.dart';

/// Kurs dasturi: modullar va darslar, versiyalar, tahrirlash va qaror.
class CoursePage extends StatelessWidget {
  const CoursePage({super.key, required this.courseId});

  final String courseId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(courseId),
    create: (_) =>
        SectionCubit<CourseDetail>(() => GetIt.I<GetCourseDetail>()(courseId))
          ..load(),
    child: BlocBuilder<SectionCubit<CourseDetail>, SectionState<CourseDetail>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          Breadcrumb(
            parent: "O'quv dasturlari",
            path: AdminModule.curricula.path,
            current: switch (s) {
              SectionLoaded(:final value) => value.course.name,
              _ => 'Kurs',
            },
          ),
          const SizedBox(height: AmsSpace.s8),
          ...switch (s) {
            SectionLoading() => const [
              AmsSkeleton(height: 40, width: 260),
              SizedBox(height: AmsSpace.s16),
              AmsSkeleton(height: 420),
            ],
            SectionFailed(:final failure) => [
              failureView(
                failure,
                notFoundTitle: 'Kurs topilmadi',
                onRetry: context.read<SectionCubit<CourseDetail>>().load,
              ),
            ],
            SectionLoaded(:final value) => [_Body(detail: value)],
          },
        ],
      ),
    ),
  );
}

class _Body extends StatefulWidget {
  const _Body({required this.detail});
  final CourseDetail detail;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  String? _selectedId;
  bool _busy = false;

  CourseDetail get d => widget.detail;

  CurriculumVersion get _selected =>
      d.byId(_selectedId ?? '') ?? d.working ?? d.published ?? d.versions.first;

  AppUser get _user => context.read<SessionCubit>().user!;

  Future<void> _reload() =>
      context.read<SectionCubit<CourseDetail>>().load(silent: true);

  Future<void> _apply(
    Future<Result<CurriculumVersion>> Function() call,
    String success,
  ) async {
    setState(() => _busy = true);
    final r = await call();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok(:final value):
        _selectedId = value.id;
        showAmsToast(context, success);
        await _reload();
      case Err(:final failure):
        showAmsToast(context, failure.message, success: false);
    }
  }

  Future<void> _newDraft() => _apply(
    () => GetIt.I<CreateCurriculumDraft>()(d, by: _user),
    'Qoralama ochildi',
  );

  Future<void> _submit(CurriculumVersion v) async {
    final note = await _askText(
      context,
      title: 'Tekshiruvga yuborish',
      subtitle: '${d.course.name} ${v.version}',
      label: "Nima o'zgardi",
      helper:
          'Majburiy, kamida ${SubmitCurriculumForReview.noteMin} belgi. '
          'Akademik rahbar ko\'radi',
      confirm: 'Yuborish',
      field: SubmitCurriculumForReview.noteField,
      initial: v.changeNote ?? '',
      run: (text) => GetIt.I<SubmitCurriculumForReview>()(v, text, by: _user),
    );
    if (note != null && mounted) {
      showAmsToast(context, 'Versiya tekshiruvga yuborildi');
      await _reload();
    }
  }

  Future<void> _sendBack(CurriculumVersion v) async {
    final r = await _askText(
      context,
      title: 'Qayta ishlashga qaytarish',
      subtitle: '${d.course.name} ${v.version}',
      label: 'Nimani tuzatish kerak',
      helper:
          'Majburiy, kamida ${ReviewCurriculumVersion.commentMin} belgi. '
          'Muallifga ko\'rinadi',
      confirm: 'Qaytarish',
      field: ReviewCurriculumVersion.commentField,
      run: (text) =>
          GetIt.I<ReviewCurriculumVersion>().sendBack(v, text, by: _user),
    );
    if (r != null && mounted) {
      showAmsToast(context, 'Versiya qaytarildi');
      await _reload();
    }
  }

  Future<void> _publish(CurriculumVersion v) async {
    final running = d.published == null
        ? 0
        : (d.groupsByVersion[d.published!.id] ?? const []).length;
    final ok = await showAmsConfirm(
      context,
      title: '${d.course.name} ${v.version} chiqarilsinmi?',
      message:
          'Yangi guruhlar shu versiya bilan boshlanadi. '
          '${running > 0 ? '$running ta guruh ${d.published!.version} da davom etadi. ' : ''}'
          'Qaror audit jurnaliga yoziladi.',
      confirmLabel: 'Chiqarish',
    );
    if (!ok || !mounted) return;
    await _apply(
      () => GetIt.I<ReviewCurriculumVersion>().publish(v, by: _user),
      'Versiya chiqarildi',
    );
  }

  Future<void> _editLesson(
    CurriculumVersion v, {
    CurriculumModule? module,
    CurriculumLesson? lesson,
  }) async {
    final r = await _showLessonModal(
      context,
      version: v,
      module: module,
      lesson: lesson,
      user: _user,
    );
    if (r != null && mounted) {
      showAmsToast(
        context,
        lesson == null ? "Dars qo'shildi" : 'Dars saqlandi',
      );
      await _reload();
    }
  }

  Future<void> _removeLesson(CurriculumVersion v, CurriculumLesson l) async {
    final ok = await showAmsConfirm(
      context,
      title: '"${l.title}" olib tashlansinmi?',
      message: "Dars faqat shu qoralamadan olib tashlanadi.",
      confirmLabel: 'Olib tashlash',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _apply(
      () =>
          GetIt.I<EditCurriculumDraft>()(v, RemoveLessonEdit(l.id), by: _user),
      'Dars olib tashlandi',
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = _user.role;
    final v = _selected;
    final editable = v.status == VersionStatus.draft && role.canEditCurriculum;
    final publishedTitles = {...?d.published?.lessons.map((l) => l.title)};
    final compare = v.status.isWorking && d.published != null;
    final added = compare
        ? v.lessons.where((l) => !publishedTitles.contains(l.title)).length
        : 0;
    final removed = compare
        ? d.published!.lessons
              .where((p) => v.lessons.every((l) => l.title != p.title))
              .length
        : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: d.course.name,
          subtitle:
              '${d.published == null ? "Chiqarilgan versiya yo'q" : 'Chiqarilgan: ${d.published!.version}, ${d.published!.lessonCount} dars'} · '
              '${d.groupsByVersion.values.fold(0, (n, g) => n + g.length)} ta guruh',
          actions: [
            if (role.canEditCurriculum && d.working == null)
              AmsButton(
                key: const ValueKey('curriculum-new-draft'),
                label: 'Yangi qoralama',
                icon: LucideIcons.filePlus,
                loading: _busy,
                onPressed: _busy ? null : _newDraft,
              ),
            if (v.status == VersionStatus.draft && role.canEditCurriculum)
              AmsButton(
                key: const ValueKey('curriculum-submit'),
                label: 'Tekshiruvga yuborish',
                icon: LucideIcons.send,
                onPressed: _busy ? null : () => _submit(v),
              ),
            if (v.status == VersionStatus.inReview &&
                role.canPublishCurriculum) ...[
              AmsButton(
                key: const ValueKey('curriculum-return'),
                label: 'Qaytarish',
                variant: AmsButtonVariant.secondary,
                onPressed: _busy ? null : () => _sendBack(v),
              ),
              AmsButton(
                key: const ValueKey('curriculum-publish'),
                label: 'Chiqarish',
                icon: LucideIcons.rocket,
                loading: _busy,
                onPressed: _busy ? null : () => _publish(v),
              ),
            ],
          ],
        ),
        const SizedBox(height: AmsSpace.s16),
        AmsTabBar(
          tabs: [
            for (final x in d.versions) '${x.version} · ${x.status.label}',
          ],
          index: d.versions.indexOf(v),
          onChanged: (i) => setState(() => _selectedId = d.versions[i].id),
        ),
        const SizedBox(height: AmsSpace.s20),
        pairLayout(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (v.reviewNote != null && v.status == VersionStatus.draft) ...[
                AmsAlert(
                  tone: AmsTone.warning,
                  title: 'Rahbar qaytargan',
                  body: v.reviewNote,
                ),
                gap,
              ],
              for (var mi = 0; mi < v.modules.length; mi++) ...[
                _ModuleCard(
                  index: mi + 1,
                  module: v.modules[mi],
                  version: v,
                  editable: editable,
                  newTitles: compare
                      ? {
                          for (final l in v.modules[mi].lessons)
                            if (!publishedTitles.contains(l.title)) l.title,
                        }
                      : const {},
                  onAdd: () => _editLesson(v, module: v.modules[mi]),
                  onEdit: (l) => _editLesson(v, lesson: l),
                  onRemove: (l) => _removeLesson(v, l),
                ),
                gap,
              ],
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TitledCard(
                title: 'Versiya ${v.version}',
                trailing: AmsBadge(v.status.label, tone: v.status.tone),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KeyValue('Muallif', v.authorName, keyWidth: 110),
                    KeyValue(
                      'Yangilangan',
                      UzFormat.dateTime(v.updatedAt),
                      keyWidth: 110,
                    ),
                    if (v.publishedAt != null)
                      KeyValue(
                        'Chiqarilgan',
                        UzFormat.date(v.publishedAt!),
                        keyWidth: 110,
                      ),
                    KeyValue(
                      'Darslar',
                      '${v.lessonCount} ta, ${v.modules.length} modul',
                      keyWidth: 110,
                    ),
                    if (compare)
                      KeyValue(
                        'Farq',
                        '+$added / −$removed dars (${d.published!.version} ga nisbatan)',
                        keyWidth: 110,
                      ),
                    if (v.changeNote != null) ...[
                      const SizedBox(height: AmsSpace.s8),
                      Text(
                        v.changeNote!,
                        style: context.style(
                          AmsText.bodySmall,
                          color: context.ams.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              gap,
              TitledCard(
                title: 'Guruhlar',
                child: Builder(
                  builder: (context) {
                    final codes = d.groupsByVersion[v.id] ?? const [];
                    if (codes.isEmpty) {
                      return Text(
                        v.status.isWorking
                            ? 'Chiqarilgach, yangi guruhlar shu versiya bilan boshlanadi.'
                            : "Bu versiyada guruh yo'q.",
                        style: context.style(
                          AmsText.bodySmall,
                          color: context.ams.textSecondary,
                        ),
                      );
                    }
                    return Wrap(
                      spacing: AmsSpace.s8,
                      runSpacing: AmsSpace.s8,
                      children: [
                        for (final code in codes)
                          AmsBadge(code, tone: AmsTone.brand),
                      ],
                    );
                  },
                ),
              ),
              gap,
              TitledCard(
                title: 'Versiyalar tarixi',
                child: Column(
                  children: [
                    for (final x in d.versions)
                      AmsListRow(
                        dense: true,
                        icon: x.status == VersionStatus.published
                            ? LucideIcons.badgeCheck
                            : x.status.isWorking
                            ? LucideIcons.filePen
                            : LucideIcons.archive,
                        iconTone: x.status.tone,
                        title: '${x.version} · ${x.authorName}',
                        subtitle:
                            '${(d.groupsByVersion[x.id] ?? const []).length} ta guruh · '
                            '${UzFormat.date(x.updatedAt)}',
                        badge: AmsBadge(x.status.label, tone: x.status.tone),
                        onTap: () => setState(() => _selectedId = x.id),
                      ),
                  ],
                ),
              ),
              gap,
              const AmsAlert(
                tone: AmsTone.info,
                title: 'Boshlagan guruhlar o\'z versiyasida qoladi',
                body:
                    "Metodist qoralamani tahrirlaydi va tekshiruvga yuboradi. "
                    "Akademik rahbar chiqaradi yoki izoh bilan qaytaradi.",
              ),
            ],
          ),
          flexA: 3,
          flexB: 2,
        ),
      ],
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.index,
    required this.module,
    required this.version,
    required this.editable,
    required this.newTitles,
    required this.onAdd,
    required this.onEdit,
    required this.onRemove,
  });

  final int index;
  final CurriculumModule module;
  final CurriculumVersion version;
  final bool editable;
  final Set<String> newTitles;
  final VoidCallback onAdd;
  final ValueChanged<CurriculumLesson> onEdit;
  final ValueChanged<CurriculumLesson> onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return TitledCard(
      title: '$index-modul. ${module.title}',
      trailing: editable
          ? AmsLinkButton(
              key: ValueKey('module-add-${module.id}'),
              label: "+ Dars qo'shish",
              onPressed: onAdd,
            )
          : Text(
              '${module.lessons.length} dars',
              style: context.style(AmsText.caption, color: c.textSecondary),
            ),
      child: Column(
        children: [
          for (final l in module.lessons)
            Container(
              key: ValueKey('curriculum-lesson-${l.id}'),
              padding: const EdgeInsets.symmetric(vertical: AmsSpace.s8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.borderDefault)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 36,
                    child: Text(
                      '${version.numberOf(l.id)}.',
                      style: context.style(
                        AmsText.bodySmallMedium,
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      l.title,
                      style: context.style(AmsText.bodySmallMedium),
                    ),
                  ),
                  if (newTitles.contains(l.title)) ...[
                    const AmsBadge('Yangi', tone: AmsTone.info),
                    const SizedBox(width: AmsSpace.s8),
                  ],
                  SizedBox(
                    width: 80,
                    child: Text(
                      '${l.minutes} daq.',
                      style: context.style(
                        AmsText.caption,
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 90,
                    child: Text(
                      '${l.materials} material',
                      style: context.style(
                        AmsText.caption,
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  if (editable) ...[
                    IconButton(
                      key: ValueKey('lesson-edit-${l.id}'),
                      tooltip: "O'zgartirish",
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        LucideIcons.pencil,
                        size: 16,
                        color: c.textSecondary,
                      ),
                      onPressed: () => onEdit(l),
                    ),
                    IconButton(
                      key: ValueKey('lesson-remove-${l.id}'),
                      tooltip: 'Olib tashlash',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        LucideIcons.trash2,
                        size: 16,
                        color: c.dangerText,
                      ),
                      onPressed: () => onRemove(l),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Dars qo'shish yoki o'zgartirish oynasi.
Future<CurriculumVersion?> _showLessonModal(
  BuildContext context, {
  required CurriculumVersion version,
  required AppUser user,
  CurriculumModule? module,
  CurriculumLesson? lesson,
}) async {
  final title = TextEditingController(text: lesson?.title ?? '');
  final minutes = TextEditingController(text: '${lesson?.minutes ?? 90}');
  var errors = const <String, ValidationReason>{};
  var busy = false;
  final tick = ValueNotifier(0);
  return showAmsModal<CurriculumVersion>(
    context,
    title: lesson == null ? "Dars qo'shish" : "Darsni o'zgartirish",
    subtitle: lesson == null
        ? '${module!.title} moduli, ${version.version} qoralama'
        : '${version.numberOf(lesson.id)}-dars, ${version.version} qoralama',
    builder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsTextField(
            key: const ValueKey('lesson-title'),
            label: 'Mavzu',
            controller: title,
            error: errorOf(errors, EditCurriculumDraft.titleField),
          ),
          const SizedBox(height: AmsSpace.s16),
          SizedBox(
            width: 200,
            child: AmsTextField(
              label: 'Davomiyligi, daqiqa',
              controller: minutes,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              helper:
                  '${EditCurriculumDraft.minutesRange.min}–${EditCurriculumDraft.minutesRange.max} daqiqa',
              error: errorOf(errors, EditCurriculumDraft.minutesField),
            ),
          ),
        ],
      ),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AmsButton(
            label: 'Bekor qilish',
            variant: AmsButtonVariant.secondary,
            onPressed: busy ? null : () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: AmsSpace.s12),
          AmsButton(
            key: const ValueKey('lesson-save'),
            label: 'Saqlash',
            loading: busy,
            onPressed: () async {
              busy = true;
              tick.value++;
              final m = int.tryParse(minutes.text.trim()) ?? 0;
              final r = await GetIt.I<EditCurriculumDraft>()(
                version,
                lesson == null
                    ? AddLessonEdit(
                        moduleId: module!.id,
                        title: title.text,
                        minutes: m,
                      )
                    : RenameLessonEdit(
                        lessonId: lesson.id,
                        title: title.text,
                        minutes: m,
                      ),
                by: user,
              );
              busy = false;
              if (!context.mounted) return;
              switch (r) {
                case Ok(:final value):
                  Navigator.of(context).pop(value);
                case Err(failure: InvalidFormFailure(:final fields)):
                  errors = fields;
                case Err(:final failure):
                  showAmsToast(context, failure.message, success: false);
              }
              tick.value++;
            },
          ),
        ],
      ),
    ),
  );
}

/// Matn so'raydigan oyna (tekshiruvga yuborish, qaytarish). [run] muvaffaqiyatli
/// bo'lsa — natija, bekor qilinsa — null.
Future<CurriculumVersion?> _askText(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String label,
  required String helper,
  required String confirm,
  required String field,
  required Future<Result<CurriculumVersion>> Function(String) run,
  String initial = '',
}) async {
  final text = TextEditingController(text: initial);
  var errors = const <String, ValidationReason>{};
  var busy = false;
  final tick = ValueNotifier(0);
  return showAmsModal<CurriculumVersion>(
    context,
    title: title,
    subtitle: subtitle,
    builder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) => AmsTextField(
        key: const ValueKey('curriculum-text'),
        label: label,
        controller: text,
        maxLines: 4,
        minLines: 3,
        helper: helper,
        error: errorOf(errors, field),
      ),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: tick,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AmsButton(
            label: 'Bekor qilish',
            variant: AmsButtonVariant.secondary,
            onPressed: busy ? null : () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: AmsSpace.s12),
          AmsButton(
            key: const ValueKey('curriculum-text-confirm'),
            label: confirm,
            loading: busy,
            onPressed: () async {
              busy = true;
              tick.value++;
              final r = await run(text.text);
              busy = false;
              if (!context.mounted) return;
              switch (r) {
                case Ok(:final value):
                  Navigator.of(context).pop(value);
                case Err(failure: InvalidFormFailure(:final fields)):
                  errors = fields;
                case Err(:final failure):
                  showAmsToast(context, failure.message, success: false);
              }
              tick.value++;
            },
          ),
        ],
      ),
    ),
  );
}
