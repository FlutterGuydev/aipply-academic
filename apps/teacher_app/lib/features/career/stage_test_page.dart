import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/load_cubit.dart';

/// Kunlik (kandidat) yoki haftalik test: savollar → natija. 70% dan
/// o'tiladi, bir davrga 3 ta urinish.
class StageTestPage extends StatelessWidget {
  const StageTestPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionCubit>().user!;
    return BlocProvider(
      create: (_) =>
          LoadCubit<StageTest>(() => GetIt.I<GetStageTest>()(me))..load(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Test')),
        body: LoadBuilder<StageTest>(
          builder: (context, t) => _TestView(key: ValueKey(t), test: t),
        ),
      ),
    );
  }
}

class _TestView extends StatefulWidget {
  const _TestView({super.key, required this.test});
  final StageTest test;

  @override
  State<_TestView> createState() => _TestViewState();
}

class _TestViewState extends State<_TestView> {
  final _answers = <String, int>{};
  StageTestResult? _result;
  bool _busy = false;
  String? _error;

  StageTest get t => widget.test;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final me = context.read<SessionCubit>().user!;
    final r = await GetIt.I<SubmitStageTest>()(
      me,
      t.periodKey,
      Map.of(_answers),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) => setState(() => _error = f.message), (res) {
      setState(() => _result = res);
      context.read<LoadCubit<StageTest>>().load(silent: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final shown = _result ?? (t.passed ? t.best : null);
    if (shown != null) return _ResultView(test: t, result: shown);
    if (t.attemptsLeft == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AmsSpace.s16),
          child: AmsStateView(
            kind: AmsStateKind.error,
            title: 'Urinishlar tugadi',
            message:
                'Eng yaxshi natija: ${t.best?.score ?? 0}%. '
                'Mentoringizga murojaat qiling.',
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(t.title, style: context.style(AmsText.h2)),
        const SizedBox(height: AmsSpace.s4),
        Text(
          "${t.questions.length} ta savol · o'tish chegarasi "
          '${StageCatalog.passScore}% · urinish ${t.attemptsUsed + 1}/'
          '${StageCatalog.testAttempts}',
          style: context.style(AmsText.bodySmall, color: c.textSecondary),
        ),
        const SizedBox(height: AmsSpace.s16),
        for (final (i, q) in t.questions.indexed) ...[
          AmsCard(
            key: ValueKey('test-${q.id}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${i + 1}. ${q.text}',
                  style: context.style(AmsText.label),
                ),
                const SizedBox(height: AmsSpace.s8),
                _Options(
                  questionId: q.id,
                  options: q.options,
                  selected: _answers[q.id],
                  onChanged: (o) => setState(() {
                    _answers[q.id] = o;
                    _error = null;
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: AmsSpace.s12),
        ],
        if (_error case final e?) ...[
          AmsAlert(tone: AmsTone.danger, title: e),
          const SizedBox(height: AmsSpace.s12),
        ],
        AmsButton(
          key: const ValueKey('test-submit'),
          label: 'Javoblarni yuborish',
          icon: LucideIcons.send,
          density: AmsDensity.mobile,
          expand: true,
          loading: _busy,
          onPressed: _busy ? null : _submit,
        ),
      ],
    );
  }
}

/// Javob variantlari: uzun matn qatorga o'raladi (telefon kengligi).
class _Options extends StatelessWidget {
  const _Options({
    required this.questionId,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final String questionId;
  final List<String> options;
  final int? selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, o) in options.indexed)
          InkWell(
            key: ValueKey('test-$questionId-$i'),
            onTap: () => onChanged(i),
            borderRadius: AmsRadius.all(AmsRadius.control),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    i == selected ? LucideIcons.circleDot : LucideIcons.circle,
                    size: 20,
                    color: i == selected ? c.brandPrimary : c.borderStrong,
                  ),
                  const SizedBox(width: AmsSpace.s12),
                  Expanded(child: Text(o, style: context.style(AmsText.body))),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.test, required this.result});
  final StageTest test;
  final StageTestResult result;

  @override
  Widget build(BuildContext context) {
    final passed = result.passed;
    final left = test.passed ? 0 : test.attemptsLeft;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
      children: [
        AmsStateView(
          kind: passed ? AmsStateKind.success : AmsStateKind.error,
          title: passed ? "Testdan o'tdingiz" : "Testdan o'tmadingiz",
          message:
              '${result.correct}/${result.total} to\'g\'ri — ${result.score}%',
        ),
        const SizedBox(height: AmsSpace.s16),
        if (!passed && left > 0)
          AmsButton(
            key: const ValueKey('test-retry'),
            label: 'Qayta urinish ($left ta qoldi)',
            icon: LucideIcons.rotateCcw,
            density: AmsDensity.mobile,
            expand: true,
            onPressed: () => context.read<LoadCubit<StageTest>>().load(),
          ),
        if (!passed && left == 0)
          const AmsAlert(
            tone: AmsTone.danger,
            title: 'Urinishlar tugadi. Mentoringizga murojaat qiling.',
          ),
        const SizedBox(height: AmsSpace.s12),
        AmsButton(
          label: 'Rejaga qaytish',
          variant: AmsButtonVariant.secondary,
          density: AmsDensity.mobile,
          expand: true,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}
