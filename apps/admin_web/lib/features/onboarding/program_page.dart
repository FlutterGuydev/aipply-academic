import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import 'onboarding_widgets.dart';

/// Onbording dasturini tuzish (Qator 3, 2-ekran).
class ProgramPage extends StatelessWidget {
  const ProgramPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        SectionCubit<ProgramSet>(GetIt.I<GetOnboardingProgram>().call)..load(),
    child: BlocBuilder<SectionCubit<ProgramSet>, SectionState<ProgramSet>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          const OnboardingBreadcrumb(trail: '  /  Dastur'),
          const SizedBox(height: AmsSpace.s8),
          switch (s) {
            SectionLoading() => const Column(
              children: [
                AmsSkeleton(width: 280, height: 32),
                SizedBox(height: AmsSpace.s20),
                AmsSkeleton(height: 520),
              ],
            ),
            SectionFailed(:final failure) => AmsStateView(
              kind: AmsStateKind.error,
              title: "Dastur yuklanmadi",
              message: failure.message,
              actionLabel: 'Qayta urinish',
              onAction: () => context.read<SectionCubit<ProgramSet>>().load(),
            ),
            SectionLoaded(:final value) => _Editor(
              key: ValueKey(value),
              set: value,
            ),
          },
        ],
      ),
    ),
  );
}

class _Editor extends StatefulWidget {
  const _Editor({super.key, required this.set});
  final ProgramSet set;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final OnboardingProgram _base = widget.set.editable;
  late final List<ProgramStage> _stages = [..._base.stages];
  late final _duration = TextEditingController(
    text: '${_base.settings.durationDays}',
  );
  late final _extension = TextEditingController(
    text: '${_base.settings.extensionDays}',
  );
  late final _pass = TextEditingController(
    text: '${_base.settings.testPassPercent}',
  );
  late final _attempts = TextEditingController(
    text: '${_base.settings.testAttempts}',
  );

  Map<String, String> _errors = const {};
  bool _busy = false;
  bool _dirty = false;

  @override
  void dispose() {
    for (final c in [_duration, _extension, _pass, _attempts]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _canEdit => context.read<SessionCubit>().user!.role.canEditProgram;

  OnboardingProgram get _program => _base.copyWith(
    stages: _stages,
    settings: _base.settings.copyWith(
      durationDays: int.tryParse(_duration.text) ?? 0,
      extensionDays: int.tryParse(_extension.text) ?? -1,
      testPassPercent: int.tryParse(_pass.text) ?? 0,
      testAttempts: int.tryParse(_attempts.text) ?? 0,
    ),
  );

  void _changed(VoidCallback f) => setState(() {
    f();
    _dirty = true;
  });

  /// Qoralamani saqlaydi. Muvaffaqiyatli bo'lsa — yangi to'plam.
  Future<ProgramSet?> _save() async {
    final r = await GetIt.I<SaveProgramDraft>()(
      widget.set,
      _program,
      by: context.read<SessionCubit>().user!,
    );
    if (!mounted) return null;
    return r.fold((f) {
      final e = formErrors(f);
      setState(() => _errors = e.fields);
      showAmsToast(context, e.general ?? f.message, success: false);
      return null;
    }, (set) => set);
  }

  Future<void> _saveDraft() async {
    setState(() => _busy = true);
    final set = await _save();
    if (!mounted) return;
    setState(() => _busy = false);
    if (set == null) return;
    showAmsToast(context, '${set.draft!.version} qoralamasi saqlandi');
    await context.read<SectionCubit<ProgramSet>>().load(silent: true);
  }

  Future<void> _publish() async {
    final version = _base.version;
    final ok = await showAmsConfirm(
      context,
      title: '$version versiyasini chiqarasizmi?',
      message:
          'Yangi nomzodlar shu versiyada boshlaydi. Boshlagan nomzodlar '
          '${widget.set.published.version} versiyasida davom etadi.',
      confirmLabel: 'Chiqarish',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    var set = widget.set;
    if (_dirty || set.draft == null) {
      final saved = await _save();
      if (saved == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      set = saved;
    }
    if (!mounted) return;
    final r = await GetIt.I<PublishProgram>()(
      set,
      by: context.read<SessionCubit>().user!,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold(
      (f) => showAmsToast(context, f.message, success: false),
      (set) => showAmsToast(
        context,
        '${set.published.version} versiyasi chiqarildi',
      ),
    );
    await context.read<SectionCubit<ProgramSet>>().load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final hasDraft = widget.set.draft != null;
    final caption = hasDraft || _dirty
        ? 'Versiya ${_base.version}, qoralama'
        : 'Versiya ${widget.set.published.version}, chiqarilgan. '
              "O'zgartirsangiz ${_base.version} qoralamasi ochiladi";
    final canEdit = _canEdit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: AmsSpace.s12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Onbording dasturi', style: context.style(AmsText.h1)),
                Text(
                  caption,
                  style: context.style(
                    AmsText.bodySmall,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
            if (canEdit)
              Wrap(
                spacing: AmsSpace.s12,
                children: [
                  AmsButton(
                    key: const ValueKey('program-save'),
                    label: 'Qoralama saqlash',
                    variant: AmsButtonVariant.secondary,
                    onPressed: _busy ? null : _saveDraft,
                  ),
                  AmsButton(
                    key: const ValueKey('program-publish'),
                    label: 'Versiyani chiqarish',
                    loading: _busy,
                    onPressed: _publish,
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: AmsSpace.s20),
        pairLayout(
          _stagesPanel(context, canEdit),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _settingsPanel(context, canEdit),
              gap,
              AmsAlert(
                tone: AmsTone.info,
                title: 'Faqat yangi nomzodlarga',
                body:
                    'Boshlagan nomzodlar ${widget.set.published.version}-'
                    'versiyada davom etadi.',
              ),
              if (!canEdit) ...[
                gap,
                const AmsAlert(
                  tone: AmsTone.neutral,
                  title: "Faqat ko'rish",
                  body: 'Dasturni akademik rahbar yoki menejer o\'zgartiradi.',
                ),
              ],
            ],
          ),
          flexA: 3,
          flexB: 2,
        ),
      ],
    );
  }

  Widget _stagesPanel(BuildContext context, bool canEdit) {
    final program = _program;
    final stagesError = _errors[SaveProgramDraft.stagesField];
    return OnbPanel(
      title: 'Bosqichlar',
      padding: const EdgeInsets.only(bottom: AmsSpace.s8),
      trailing: canEdit
          ? AmsLinkButton(
              key: const ValueKey('stage-add'),
              label: "+ Bosqich qo'shish",
              arrow: false,
              onPressed: () => _editStage(null),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stagesError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: AmsAlert(tone: AmsTone.danger, title: stagesError),
            ),
          for (final (i, s) in _stages.indexed)
            _StageRow(
              order: i + 1,
              stage: s,
              note: program.noteFor(s),
              last: i == _stages.length - 1,
              menu: canEdit ? _menu(i) : null,
            ),
        ],
      ),
    );
  }

  Widget _menu(int i) {
    final s = _stages[i];
    final isDecision = s.type == StageType.decision;
    // Yakuniy tasdiq doim oxirida qoladi.
    final canUp = i > 0 && !isDecision;
    final canDown = i < _stages.length - 2;
    return PopupMenuButton<String>(
      tooltip: 'Amallar',
      icon: Icon(
        LucideIcons.ellipsis,
        size: 18,
        color: context.ams.textSecondary,
      ),
      onSelected: (a) => switch (a) {
        'edit' => _editStage(i),
        'up' => _changed(() => _stages.insert(i - 1, _stages.removeAt(i))),
        'down' => _changed(() => _stages.insert(i + 1, _stages.removeAt(i))),
        'delete' => _changed(() => _stages.removeAt(i)),
        _ => null,
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'edit', child: Text('Tahrirlash')),
        PopupMenuItem(
          value: 'up',
          enabled: canUp,
          child: const Text('Yuqoriga'),
        ),
        PopupMenuItem(
          value: 'down',
          enabled: canDown,
          child: const Text('Pastga'),
        ),
        PopupMenuItem(
          value: 'delete',
          enabled: s.kind != StageKind.strict && !isDecision,
          child: Text(
            s.kind == StageKind.strict ? "O'chirish (istisnosiz)" : "O'chirish",
          ),
        ),
      ],
    );
  }

  Future<void> _editStage(int? index) async {
    final existing = index == null ? null : _stages[index];
    final result = await showAmsModal<ProgramStage>(
      context,
      title: existing == null ? "Bosqich qo'shish" : 'Bosqichni tahrirlash',
      subtitle: 'Versiya ${_base.version}',
      width: 480,
      builder: (_) => _StageForm(
        stage: existing,
        maxDay: int.tryParse(_duration.text) ?? 14,
      ),
    );
    if (result == null || !mounted) return;
    _changed(() {
      if (index != null) {
        _stages[index] = result;
        return;
      }
      // Yangi bosqich kuniga mos joyga, yakuniy tasdiqdan oldin.
      final last = _stages.length - 1;
      var at = last;
      for (var i = 0; i < last; i++) {
        if (_stages[i].day > result.day) {
          at = i;
          break;
        }
      }
      _stages.insert(at, result);
    });
  }

  Widget _settingsPanel(BuildContext context, bool canEdit) {
    Widget field(
      String label,
      TextEditingController ctrl,
      String unit,
      String errorKey, {
      String? helper,
    }) => AmsTextField(
      key: ValueKey('setting-$errorKey'),
      label: label,
      controller: ctrl,
      enabled: canEdit,
      helper: helper,
      error: _errors[errorKey],
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(3),
      ],
      onChanged: (_) => _changed(() {}),
      suffix: unitSuffix(context, unit),
    );

    final s = _base.settings;
    return OnbPanel(
      title: 'Sozlamalar',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          field(
            'Davomiyligi',
            _duration,
            'kun',
            SaveProgramDraft.durationField,
          ),
          gap,
          field(
            'Uzaytirish',
            _extension,
            'kungacha, ${s.extensionCount} marta',
            SaveProgramDraft.extensionField,
          ),
          gap,
          field('Test o\'tish bali', _pass, '%', SaveProgramDraft.passField),
          gap,
          field(
            'Urinishlar soni',
            _attempts,
            'ta',
            SaveProgramDraft.attemptsField,
            helper: 'Oralig\'i ${s.attemptGapHours} soat',
          ),
        ],
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.order,
    required this.stage,
    required this.note,
    required this.last,
    required this.menu,
  });

  final int order;
  final ProgramStage stage;
  final String? note;
  final bool last;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Container(
      key: ValueKey('stage-${stage.id}'),
      padding: const EdgeInsets.symmetric(
        horizontal: AmsSpace.s12,
        vertical: AmsSpace.s8,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.borderDefault)),
      ),
      child: Row(
        children: [
          SizedBox(width: 40, child: menu),
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.bgSubtle,
              shape: BoxShape.circle,
            ),
            child: Text('$order', style: context.style(AmsText.captionStrong)),
          ),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stage.title, style: context.style(AmsText.label)),
                Text(
                  ['${stage.day}-kun', ?note].join(', '),
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
              ],
            ),
          ),
          AmsBadge(stage.kind.label, tone: stage.kind.tone),
        ],
      ),
    );
  }
}

class _StageForm extends StatefulWidget {
  const _StageForm({required this.stage, required this.maxDay});
  final ProgramStage? stage;
  final int maxDay;

  @override
  State<_StageForm> createState() => _StageFormState();
}

class _StageFormState extends State<_StageForm> {
  late final _title = TextEditingController(text: widget.stage?.title);
  late final _day = TextEditingController(
    text: widget.stage == null ? '' : '${widget.stage!.day}',
  );
  late StageKind _kind = widget.stage?.kind ?? StageKind.mandatory;
  String? _titleError;
  String? _dayError;

  @override
  void dispose() {
    _title.dispose();
    _day.dispose();
    super.dispose();
  }

  void _submit() {
    final day = int.tryParse(_day.text);
    setState(() {
      _titleError = _title.text.trim().isEmpty ? 'Nomini kiriting.' : null;
      _dayError = day == null || day < 1 || day > widget.maxDay
          ? '1 dan ${widget.maxDay} gacha kiriting.'
          : null;
    });
    if (_titleError != null || _dayError != null) return;
    final s = widget.stage;
    Navigator.of(context).pop(
      s == null
          ? ProgramStage(
              id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
              title: _title.text.trim(),
              day: day!,
              type: StageType.info,
              kind: _kind,
            )
          : s.copyWith(title: _title.text.trim(), day: day, kind: _kind),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Yakuniy tasdiq va demo dars doim istisnosiz.
    final fixedKind =
        widget.stage?.type == StageType.decision ||
        widget.stage?.type == StageType.demoLesson;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmsTextField(
          key: const ValueKey('stage-title'),
          label: 'Nomi',
          controller: _title,
          error: _titleError,
          autofocus: true,
        ),
        gap,
        AmsTextField(
          key: const ValueKey('stage-day'),
          label: 'Qaysi kunda',
          controller: _day,
          error: _dayError,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          suffix: unitSuffix(context, '-kun'),
        ),
        gap,
        if (!fixedKind) Text('Turi', style: context.style(AmsText.label)),
        if (!fixedKind)
          AmsRadioGroup<StageKind>(
            value: _kind,
            options: StageKind.values,
            optionLabel: (k) => k.label,
            onChanged: (k) => setState(() => _kind = k),
          ),
        const SizedBox(height: AmsSpace.s20),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AmsButton(
              label: 'Bekor qilish',
              variant: AmsButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: AmsSpace.s12),
            AmsButton(
              key: const ValueKey('stage-save'),
              label: 'Saqlash',
              onPressed: _submit,
            ),
          ],
        ),
      ],
    );
  }
}
