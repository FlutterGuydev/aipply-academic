import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import 'quality_common.dart';

/// Kuzatuv: baholash formasi, natija yoki e'tirozni ko'rib chiqish.
/// Amal bajarilsa `true` qaytadi.
Future<bool?> showObservationDrawer(BuildContext context, Observation o) =>
    showAmsDrawer<bool>(
      context,
      title: '${o.groupCode}, ${o.lessonNumber}-dars',
      subtitle: o.teacherName,
      width: 560,
      builder: (_) => BlocProvider.value(
        value: context.read<SessionCubit>(),
        child: _Body(observation: o),
      ),
    );

class _Body extends StatefulWidget {
  const _Body({required this.observation});
  final Observation observation;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  final _scores = <String, int>{};
  final _comment = TextEditingController();
  final _newScore = TextEditingController();
  var _decision = AppealDecision.upheld;
  Map<String, String> _errors = const {};
  bool _busy = false;

  Observation get o => widget.observation;
  // Bir marta olinadi: chiqishda drawer yopilguncha ham xato bermaydi.
  late final AppUser _user = context.read<SessionCubit>().user!;
  DateTime get _now => GetIt.I<Clock>().now();

  @override
  void dispose() {
    _comment.dispose();
    _newScore.dispose();
    super.dispose();
  }

  void _handle<T>(Result<T> r, String success) {
    r.fold(
      (f) {
        final e = formErrors(f);
        setState(() => _errors = e.fields);
        if (e.general != null) {
          showAmsToast(context, e.general!, success: false);
        }
      },
      (_) {
        Navigator.of(context).pop(true);
        showAmsToast(context, success);
      },
    );
  }

  Future<void> _evaluate() async {
    setState(() => _busy = true);
    final r = await GetIt.I<EvaluateLesson>()(
      o,
      marks: scoresToMarks(_scores),
      comment: _comment.text,
      by: _user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    _handle(r, "Natija e'lon qilindi. Ustozga xabar boradi");
  }

  Future<void> _resolve() async {
    final revised = _decision == AppealDecision.revised;
    final ok = await showAmsConfirm(
      context,
      title: revised
          ? "Ball o'zgartirilsinmi?"
          : "Ball o'z kuchida qoldirilsinmi?",
      message:
          "Qaror yakuniy: ustozga xabar boradi va audit jurnaliga yoziladi.",
      confirmLabel: 'Qarorni saqlash',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final r = await GetIt.I<ResolveEvaluationAppeal>()(
      o,
      decision: _decision,
      newScore: revised ? int.tryParse(_newScore.text.trim()) : null,
      comment: _comment.text,
      by: _user,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    _handle(r, "E'tiroz ko'rib chiqildi");
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    final now = _now;
    final scheduled = o.status == ObservationStatus.scheduled;
    final canEvaluate =
        scheduled && o.isHeld(now) && EvaluateLesson.canEvaluate(o, _user);
    final appeal = o.appeal;
    final canResolve =
        o.status == ObservationStatus.appealed &&
        ResolveEvaluationAppeal.canResolve(o, _user);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Wrap(
          spacing: AmsSpace.s8,
          children: [
            AmsBadge(
              o.status.label,
              tone: o.status.tone,
              key: const ValueKey('obs-status'),
            ),
          ],
        ),
        const SizedBox(height: AmsSpace.s8),
        KeyValueRow('Dars vaqti', UzFormat.dateTime(o.scheduledAt)),
        KeyValueRow('Ustoz', o.teacherName),
        KeyValueRow('Guruh', '${o.groupCode}, ${o.lessonNumber}-dars'),
        KeyValueRow('Baholovchi', o.evaluatorName),
        if (scheduled) ...[
          gap,
          if (!o.isHeld(now))
            AmsAlert(
              tone: AmsTone.info,
              title: 'Dars hali o\'tmagan',
              body:
                  '${UzFormat.dateTime(o.scheduledAt)} dagi darsdan keyin '
                  'mezonlar bo\'yicha baholanadi.',
            )
          else if (!canEvaluate)
            AmsAlert(
              tone: AmsTone.warning,
              title: 'Baho kutilmoqda',
              body:
                  '${o.evaluatorName} baholaydi. Kerak bo\'lsa akademik rahbar '
                  'ham baholashi mumkin.',
            ),
          if (canEvaluate) ...[
            const DrawerSection('Baholash mezonlari'),
            CriteriaScores(
              criteria: observationCriteria,
              scores: _scores,
              error: _errors[EvaluateLesson.marksField],
              onChanged: (id, v) => setState(() {
                _scores[id] = v;
                _errors = {..._errors}..remove(EvaluateLesson.marksField);
              }),
            ),
            gap,
            AmsTextField(
              key: const ValueKey('obs-comment'),
              label: 'Xulosa va tavsiya',
              controller: _comment,
              minLines: 3,
              maxLines: 6,
              helper:
                  'Majburiy, kamida $qualityCommentMin belgi. Ustozga ko\'rinadi',
              error: _errors[EvaluateLesson.commentField],
            ),
            const SizedBox(height: AmsSpace.s20),
            AmsButton(
              key: const ValueKey('obs-publish'),
              label: "Natijani e'lon qilish",
              loading: _busy,
              expand: true,
              onPressed: _busy ? null : _evaluate,
            ),
          ],
        ] else ...[
          const DrawerSection('Natija'),
          Row(
            children: [
              AmsRing(
                value: (o.score ?? 0) / 100,
                size: 88,
                stroke: 8,
                label: '${o.score ?? '–'}',
                tone: (o.score ?? 0) >= 85
                    ? AmsTone.success
                    : (o.score ?? 0) >= 75
                    ? AmsTone.info
                    : AmsTone.warning,
              ),
              const SizedBox(width: AmsSpace.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (o.publishedAt != null)
                      Text(
                        "E'lon qilingan: ${UzFormat.dateTime(o.publishedAt!)}",
                        style: context.style(
                          AmsText.caption,
                          color: c.textSecondary,
                        ),
                      ),
                    if (o.comment != null) ...[
                      const SizedBox(height: AmsSpace.s4),
                      Text(o.comment!, style: context.style(AmsText.bodySmall)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (o.marks.isNotEmpty) ...[
            const DrawerSection('Mezonlar'),
            CriteriaScores(
              criteria: observationCriteria,
              scores: marksToScores(o.marks),
            ),
          ],
          if (appeal != null) ...[
            const DrawerSection("E'tiroz"),
            Text(
              'Topshirilgan: ${UzFormat.dateTime(appeal.filedAt)}',
              style: context.style(AmsText.caption, color: c.textSecondary),
            ),
            const SizedBox(height: AmsSpace.s4),
            Text('«${appeal.reason}»', style: context.style(AmsText.bodySmall)),
            gap,
            if (!appeal.isOpen)
              AmsAlert(
                tone: AmsTone.success,
                title: appeal.decision == AppealDecision.revised
                    ? 'Ball ${appeal.previousScore} dan ${o.score} ga o\'zgardi'
                    : "Ball o'z kuchida qoldi",
                body:
                    '${appeal.resolvedByName}, '
                    '${UzFormat.dateTime(appeal.resolvedAt!)}. ${appeal.comment}',
              )
            else if (!canResolve)
              AmsAlert(
                tone: AmsTone.warning,
                title: 'Qaror kutilmoqda',
                body: o.evaluatorId == _user.id
                    ? "Siz baholagansiz — e'tirozni boshqa metodist yoki "
                          'akademik rahbar ko\'rib chiqadi.'
                    : "E'tirozni metodist yoki akademik rahbar ko'rib chiqadi.",
              )
            else ...[
              AmsRadioGroup<AppealDecision>(
                value: _decision,
                options: AppealDecision.values,
                optionLabel: (d) => d.label,
                onChanged: (d) => setState(() => _decision = d),
              ),
              if (_decision == AppealDecision.revised) ...[
                const SizedBox(height: AmsSpace.s8),
                AmsTextField(
                  key: const ValueKey('appeal-score'),
                  label: 'Yangi ball',
                  controller: _newScore,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  helper: 'Hozirgi ball: ${o.score}',
                  error: _errors[ResolveEvaluationAppeal.scoreField],
                ),
              ],
              gap,
              AmsTextField(
                key: const ValueKey('appeal-comment'),
                label: 'Qaror izohi',
                controller: _comment,
                minLines: 3,
                maxLines: 6,
                helper:
                    'Majburiy, kamida $qualityCommentMin belgi. Ustozga ko\'rinadi',
                error: _errors[ResolveEvaluationAppeal.commentField],
              ),
              const SizedBox(height: AmsSpace.s20),
              AmsButton(
                key: const ValueKey('appeal-save'),
                label: 'Qarorni saqlash',
                loading: _busy,
                expand: true,
                onPressed: _busy ? null : _resolve,
              ),
            ],
          ],
        ],
      ],
    );
  }
}
