import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../comms_common/comms_widgets.dart';
import 'content_common.dart';

/// Material/video tafsiloti. Tekshiruvchi uchun — andragogika mezonlari va
/// qaror (qabul, qaytarish, o'zi tuzatish). Natija: o'zgardimi.
Future<bool?> showContentDrawer(BuildContext context, ContentItem item) {
  final user = context.read<SessionCubit>().user!;
  final canReview =
      item.status == ContentStatus.submitted &&
      ContentAccess.reviewsContent(user) &&
      item.authorId != user.id;
  final form = _ReviewForm(item);
  return showAmsDrawer<bool>(
    context,
    title: item.title,
    subtitle: '${item.kind.label} · ${item.authorName}',
    width: 560,
    builder: (_) => _Body(item: item, form: canReview ? form : null),
    footerBuilder: canReview
        ? (context) => ListenableBuilder(
            listenable: form,
            builder: (context, _) => ModalActions(
              label: 'Qarorni saqlash',
              busy: form.busy,
              saveKey: const ValueKey('review-save'),
              onPressed: () async {
                final r = await form.submit(
                  () => GetIt.I<ReviewContentItem>()(
                    item.id,
                    form.input,
                    by: user,
                  ),
                );
                if (r != null && context.mounted) {
                  showAmsToast(context, switch (form.outcome) {
                    ContentReviewOutcome.approve => 'Qabul qilindi',
                    ContentReviewOutcome.returnForRework =>
                      'Qayta ishlashga qaytarildi',
                    ContentReviewOutcome.rewrite =>
                      'Tuzatildi va qabul qilindi',
                  });
                  Navigator.of(context).pop(true);
                }
              },
            ),
          )
        : null,
  );
}

class _ReviewForm extends ContentFormState {
  _ReviewForm(ContentItem item)
    : summary = TextEditingController(text: item.summary),
      link = TextEditingController(text: item.link);

  var outcome = ContentReviewOutcome.approve;
  final met = <AndragogyCriterion>{};
  final comment = TextEditingController();
  final TextEditingController summary;
  final TextEditingController link;

  ContentReviewInput get input => ContentReviewInput(
    outcome: outcome,
    met: met,
    comment: comment.text,
    summary: outcome == ContentReviewOutcome.rewrite ? summary.text : null,
    link: outcome == ContentReviewOutcome.rewrite ? link.text : null,
  );
}

class _Body extends StatelessWidget {
  const _Body({required this.item, required this.form});

  final ContentItem item;
  final _ReviewForm? form;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AmsSpace.s8,
          children: [
            AmsBadge(item.status.label, tone: item.status.tone),
            if (item.late)
              const AmsBadge('Muddatdan keyin', tone: AmsTone.warning),
          ],
        ),
        const SizedBox(height: AmsSpace.s12),
        KvRow('Mavzu', item.topic.label),
        KvRow('Muallif', item.authorName),
        KvRow(
          'Hafta',
          UzFormat.weekRange(
            item.weekStart,
            item.weekStart.add(const Duration(days: 6)),
          ),
        ),
        if (item.durationMinutes case final m?)
          KvRow('Davomiyligi', '$m daqiqa'),
        if (item.submittedAt case final at?)
          KvRow('Yuborilgan', UzFormat.dateTime(at)),
        KvRow('Havola', item.link),
        const SizedBox(height: AmsSpace.s12),
        Text('Qisqa mazmun', style: context.style(AmsText.h3)),
        const SizedBox(height: AmsSpace.s6),
        Text(item.summary, style: context.style(AmsText.bodySmall)),
        if (item.reviews.isNotEmpty) ...[
          const SizedBox(height: AmsSpace.s20),
          Text('Tekshiruvlar tarixi', style: context.style(AmsText.h3)),
          const SizedBox(height: AmsSpace.s8),
          for (final r in item.reviews)
            Padding(
              padding: const EdgeInsets.only(bottom: AmsSpace.s8),
              child: AmsCard(
                padding: const EdgeInsets.all(AmsSpace.s12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r.reviewerName} · ${UzFormat.dateTime(r.at)}',
                      style: context.style(AmsText.bodySmallMedium),
                    ),
                    Text(
                      '${r.outcome.label} · mezonlar '
                      '${r.met.length}/${AndragogyCriterion.values.length}',
                      style: context.style(
                        AmsText.caption,
                        color: c.textSecondary,
                      ),
                    ),
                    if (r.comment.isNotEmpty) ...[
                      const SizedBox(height: AmsSpace.s4),
                      Text(r.comment, style: context.style(AmsText.bodySmall)),
                    ],
                  ],
                ),
              ),
            ),
        ],
        if (form case final f?) ...[
          const SizedBox(height: AmsSpace.s20),
          _ReviewFields(form: f),
        ],
      ],
    );
  }
}

class _ReviewFields extends StatelessWidget {
  const _ReviewFields({required this.form});
  final _ReviewForm form;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: form,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Andragogika mezonlari', style: context.style(AmsText.h3)),
        const SizedBox(height: AmsSpace.s8),
        for (final cr in AndragogyCriterion.values)
          AmsCheckbox(
            key: ValueKey('review-criterion-${cr.name}'),
            label: cr.label,
            value: form.met.contains(cr),
            onChanged: (v) => form.set(() {
              if (v) {
                form.met.add(cr);
              } else {
                form.met.remove(cr);
              }
            }),
          ),
        const SizedBox(height: AmsSpace.s16),
        Text('Qaror', style: context.style(AmsText.h3)),
        const SizedBox(height: AmsSpace.s8),
        AmsRadioGroup<ContentReviewOutcome>(
          value: form.outcome,
          options: ContentReviewOutcome.values,
          optionLabel: (o) => o.label,
          onChanged: (o) => form.set(() {
            form.outcome = o;
            form.errors = const {};
            form.failure = null;
          }),
        ),
        if (form.outcome != ContentReviewOutcome.approve) ...[
          const SizedBox(height: AmsSpace.s12),
          AmsTextField(
            key: const ValueKey('review-comment'),
            label: 'Izoh',
            hint: 'Nimani tuzatish kerak yoki nimani tuzatdingiz',
            controller: form.comment,
            minLines: 2,
            maxLines: 4,
            error: form.errorOf(ReviewContentItem.commentField),
          ),
        ],
        if (form.outcome == ContentReviewOutcome.rewrite) ...[
          const SizedBox(height: AmsSpace.s12),
          AmsTextField(
            key: const ValueKey('review-summary'),
            label: 'Tuzatilgan mazmun',
            controller: form.summary,
            minLines: 2,
            maxLines: 5,
            error: form.errorOf(ReviewContentItem.summaryField),
          ),
          const SizedBox(height: AmsSpace.s12),
          AmsTextField(
            key: const ValueKey('review-link'),
            label: 'Tuzatilgan havola',
            controller: form.link,
            error: form.errorOf(ReviewContentItem.linkField),
          ),
        ],
        formFailure(form.failure),
      ],
    ),
  );
}
