import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../growth/growth_widgets.dart';
import 'content_shared.dart';

/// Material yoki video: qo'shish / tuzatish oynasi. Natija — saqlangan ish.
Future<ContentItem?> showContentForm(
  BuildContext context, {
  required AppUser me,
  required ContentKind kind,
  required List<ContentTopic> topics,
  ContentItem? item,
}) => showGrowthSheet<ContentItem>(
  context,
  (_) => _ContentForm(me: me, kind: kind, topics: topics, item: item),
);

class _ContentForm extends StatefulWidget {
  const _ContentForm({
    required this.me,
    required this.kind,
    required this.topics,
    this.item,
  });

  final AppUser me;
  final ContentKind kind;
  final List<ContentTopic> topics;
  final ContentItem? item;

  @override
  State<_ContentForm> createState() => _ContentFormState();
}

class _ContentFormState extends State<_ContentForm> {
  final _form = SheetForm();
  late final _title = TextEditingController(text: widget.item?.title);
  late final _summary = TextEditingController(text: widget.item?.summary);
  late final _link = TextEditingController(text: widget.item?.link);
  late final _duration = TextEditingController(
    text: widget.item?.durationMinutes?.toString(),
  );
  late ContentTopic? _topic = widget.item?.topic;

  bool get _video => widget.kind == ContentKind.video;

  @override
  void dispose() {
    _form.dispose();
    _title.dispose();
    _summary.dispose();
    _link.dispose();
    _duration.dispose();
    super.dispose();
  }

  ContentDraft get _draft => ContentDraft(
    id: widget.item?.id,
    kind: widget.kind,
    topic: _topic,
    title: _title.text,
    summary: _summary.text,
    link: _link.text,
    durationMinutes: _video ? int.tryParse(_duration.text.trim()) : null,
  );

  Future<void> _save({required bool send}) async {
    final sl = GetIt.I;
    final saved = await _form.submit<ContentItem>(() async {
      final r = await sl<SaveContentItem>()(_draft, by: widget.me);
      if (!send || r.failureOrNull != null) return r;
      return sl<SubmitContentItem>()(r.valueOrNull!.id, by: widget.me);
    });
    if (saved == null || !mounted) return;
    Navigator.of(context).pop(saved);
    showAmsToast(
      context,
      send ? 'Tekshiruvga yuborildi' : 'Qoralama saqlandi',
      success: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = {...widget.topics, ?widget.item?.topic}.toList();
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) => GrowthSheetBody(
        title: widget.item == null
            ? '${widget.kind.label} qo\'shish'
            : '${widget.kind.label}ni tuzatish',
        subtitle: _video
            ? '5–10 daqiqalik video, havola orqali'
            : "Andragogikaga bog'langan dars materiali",
        children: [
          if (widget.item?.lastReview case final r?
              when widget.item!.status == ContentStatus.returned) ...[
            AmsAlert(
              tone: AmsTone.warning,
              title: '${r.reviewerName}: ${r.comment}',
            ),
            sheetGap,
          ],
          AmsSelectField<ContentTopic>(
            key: const ValueKey('content-topic'),
            label: 'Mavzu',
            value: _topic,
            options: options,
            optionLabel: (t) => t.label,
            helper: 'Shu hafta sizga berilgan mavzulardan',
            error: _form.errorOf(SaveContentItem.topicField),
            onChanged: (t) {
              setState(() => _topic = t);
              _form.clear(SaveContentItem.topicField);
            },
          ),
          sheetGap,
          AmsTextField(
            key: const ValueKey('content-title'),
            label: 'Sarlavha',
            controller: _title,
            density: AmsDensity.mobile,
            error: _form.errorOf(SaveContentItem.titleField),
            onChanged: (_) => _form.clear(SaveContentItem.titleField),
          ),
          sheetGap,
          AmsTextField(
            key: const ValueKey('content-summary'),
            label: 'Qisqa mazmun',
            hint: "Kattalar uchun qanday foyda: hayotiy vazifa, amaliyot…",
            controller: _summary,
            minLines: 3,
            maxLines: 6,
            density: AmsDensity.mobile,
            error: _form.errorOf(SaveContentItem.summaryField),
            onChanged: (_) => _form.clear(SaveContentItem.summaryField),
          ),
          sheetGap,
          AmsTextField(
            key: const ValueKey('content-link'),
            label: _video ? 'Video havolasi' : 'Hujjat havolasi',
            hint: 'https://…',
            controller: _link,
            keyboardType: TextInputType.url,
            density: AmsDensity.mobile,
            error: _form.errorOf(SaveContentItem.linkField),
            onChanged: (_) => _form.clear(SaveContentItem.linkField),
          ),
          if (_video) ...[
            sheetGap,
            AmsTextField(
              key: const ValueKey('content-duration'),
              label: 'Davomiyligi (daqiqa)',
              controller: _duration,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              density: AmsDensity.mobile,
              error: _form.errorOf(SaveContentItem.durationField),
              onChanged: (_) => _form.clear(SaveContentItem.durationField),
            ),
          ],
          SheetFailure(_form.failure),
          const SizedBox(height: AmsSpace.s16),
          AmsButton(
            key: const ValueKey('content-submit'),
            label: 'Tekshiruvga yuborish',
            icon: LucideIcons.send,
            expand: true,
            density: AmsDensity.mobile,
            loading: _form.busy,
            onPressed: _form.busy ? null : () => _save(send: true),
          ),
          const SizedBox(height: AmsSpace.s8),
          AmsButton(
            key: const ValueKey('content-draft'),
            label: 'Qoralama saqlash',
            variant: AmsButtonVariant.secondary,
            expand: true,
            density: AmsDensity.mobile,
            onPressed: _form.busy ? null : () => _save(send: false),
          ),
        ],
      ),
    );
  }
}

/// Ish tafsiloti: holat, tekshiruv tarixi, tuzatish/yuborish.
/// Natija — o'zgargan bo'lsa true.
Future<bool?> showContentDetails(
  BuildContext context, {
  required AppUser me,
  required ContentItem item,
  required List<ContentTopic> topics,
}) => showGrowthSheet<bool>(
  context,
  (sheet) => GrowthSheetBody(
    title: item.title,
    subtitle: '${item.kind.label} · ${item.topic.label}',
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: AmsBadge(item.status.label, tone: item.status.tone),
      ),
      sheetGap,
      InfoLine('Muallif', item.authorName),
      InfoLine('Mazmun', item.summary),
      InfoLine('Havola', item.link),
      if (item.durationMinutes case final d?) InfoLine('Davomiyligi', '$d daq'),
      InfoLine('Muddat', UzFormat.dateTime(item.deadline)),
      if (item.submittedAt case final s?)
        InfoLine('Yuborilgan', UzFormat.dateTime(s)),
      if (item.late) ...[
        sheetGap,
        const AmsAlert(
          tone: AmsTone.warning,
          title: 'Muddatdan keyin yuborilgan',
        ),
      ],
      if (item.reviews.isNotEmpty) ...[
        const SizedBox(height: AmsSpace.s16),
        Text('Tekshiruv tarixi', style: sheet.style(AmsText.label)),
        for (final r in item.reviews.reversed)
          Padding(
            padding: const EdgeInsets.only(top: AmsSpace.s8),
            child: AmsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${r.outcome.label} · ${r.reviewerName}',
                    style: sheet.style(AmsText.bodySmallMedium),
                  ),
                  Text(
                    UzFormat.dateTime(r.at),
                    style: sheet.style(
                      AmsText.caption,
                      color: sheet.ams.textSecondary,
                    ),
                  ),
                  if (r.comment.isNotEmpty) ...[
                    const SizedBox(height: AmsSpace.s4),
                    Text(r.comment, style: sheet.style(AmsText.bodySmall)),
                  ],
                  if (r.met.length < AndragogyCriterion.values.length) ...[
                    const SizedBox(height: AmsSpace.s4),
                    Text(
                      'Bajarilmagan: ${[for (final c in AndragogyCriterion.values)
                        if (!r.met.contains(c)) c.label].join(', ')}',
                      style: sheet.style(
                        AmsText.caption,
                        color: sheet.ams.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
      if (item.authorId == me.id && item.status.editable) ...[
        const SizedBox(height: AmsSpace.s16),
        AmsButton(
          key: const ValueKey('content-edit'),
          label: item.status == ContentStatus.returned
              ? 'Tuzatib qayta yuborish'
              : 'Tahrirlash',
          icon: LucideIcons.pencil,
          expand: true,
          density: AmsDensity.mobile,
          onPressed: () async {
            final saved = await showContentForm(
              sheet,
              me: me,
              kind: item.kind,
              topics: topics,
              item: item,
            );
            if (saved != null && sheet.mounted) Navigator.of(sheet).pop(true);
          },
        ),
      ],
    ],
  ),
);

/// Master tekshiruvi: andragogika mezonlari va qaror.
Future<ContentItem?> showContentReview(
  BuildContext context, {
  required AppUser me,
  required ContentItem item,
}) => showGrowthSheet<ContentItem>(
  context,
  (_) => _ReviewForm(me: me, item: item),
);

class _ReviewForm extends StatefulWidget {
  const _ReviewForm({required this.me, required this.item});
  final AppUser me;
  final ContentItem item;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  final _form = SheetForm();
  final _met = <AndragogyCriterion>{};
  var _outcome = ContentReviewOutcome.approve;
  final _comment = TextEditingController();
  late final _summary = TextEditingController(text: widget.item.summary);
  late final _link = TextEditingController(text: widget.item.link);

  @override
  void dispose() {
    _form.dispose();
    _comment.dispose();
    _summary.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final rewrite = _outcome == ContentReviewOutcome.rewrite;
    final r = await _form.submit(
      () => GetIt.I<ReviewContentItem>()(
        widget.item.id,
        ContentReviewInput(
          outcome: _outcome,
          met: {..._met},
          comment: _comment.text,
          summary: rewrite ? _summary.text : null,
          link: rewrite ? _link.text : null,
        ),
        by: widget.me,
      ),
    );
    if (r == null || !mounted) return;
    Navigator.of(context).pop(r);
    showAmsToast(context, switch (_outcome) {
      ContentReviewOutcome.approve => 'Qabul qilindi',
      ContentReviewOutcome.returnForRework => 'Qayta ishlashga qaytarildi',
      ContentReviewOutcome.rewrite => 'Tuzatildi va qabul qilindi',
    }, success: true);
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.item;
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) => GrowthSheetBody(
        title: 'Tekshiruv',
        subtitle: '${i.authorName} · ${i.kind.label} · ${i.topic.label}',
        children: [
          Text(i.title, style: context.style(AmsText.label)),
          InfoLine('Mazmun', i.summary),
          InfoLine('Havola', i.link),
          if (i.durationMinutes case final d?)
            InfoLine('Davomiyligi', '$d daq'),
          const SizedBox(height: AmsSpace.s12),
          Text('Andragogika mezonlari', style: context.style(AmsText.label)),
          for (final c in AndragogyCriterion.values)
            AmsCheckbox(
              key: ValueKey('review-criterion-${c.name}'),
              label: c.label,
              value: _met.contains(c),
              onChanged: (v) =>
                  setState(() => v ? _met.add(c) : _met.remove(c)),
            ),
          const SizedBox(height: AmsSpace.s12),
          AmsRadioGroup<ContentReviewOutcome>(
            value: _outcome,
            options: ContentReviewOutcome.values,
            optionLabel: (o) => o.label,
            onChanged: (o) => setState(() => _outcome = o),
          ),
          if (_outcome != ContentReviewOutcome.approve) ...[
            sheetGap,
            AmsTextField(
              key: const ValueKey('review-comment'),
              label: 'Izoh',
              controller: _comment,
              minLines: 2,
              maxLines: 5,
              density: AmsDensity.mobile,
              error: _form.errorOf(ReviewContentItem.commentField),
              onChanged: (_) => _form.clear(ReviewContentItem.commentField),
            ),
          ],
          if (_outcome == ContentReviewOutcome.rewrite) ...[
            sheetGap,
            AmsTextField(
              key: const ValueKey('review-summary'),
              label: 'Yangi mazmun',
              controller: _summary,
              minLines: 3,
              maxLines: 6,
              density: AmsDensity.mobile,
              error: _form.errorOf(ReviewContentItem.summaryField),
            ),
            sheetGap,
            AmsTextField(
              key: const ValueKey('review-link'),
              label: 'Yangi havola',
              controller: _link,
              density: AmsDensity.mobile,
              error: _form.errorOf(ReviewContentItem.linkField),
            ),
          ],
          SheetFailure(_form.failure),
          const SizedBox(height: AmsSpace.s16),
          AmsButton(
            key: const ValueKey('review-save'),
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
}
