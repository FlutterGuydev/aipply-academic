import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes/career_routes.dart';

/// Reja bandini bosganda: belgilash, testni ochish yoki o'z bo'limiga o'tish.
/// [onChanged] — reja o'zgargandan keyin (qayta yuklash).
Future<void> openAgendaItem(
  BuildContext context,
  StageAgenda agenda,
  AgendaItem item, {
  required VoidCallback onChanged,
}) async {
  if (item.isTest) {
    await context.push(CareerRoutes.test);
    onChanged();
    return;
  }
  if (!item.agreed) {
    showAmsToast(context, 'Bu vazifa hali kelishilmoqda', success: false);
    return;
  }
  if (item.completedElsewhere) {
    await _showElsewhere(context, item);
    return;
  }
  if (item.isDone) {
    showAmsToast(context, 'Bu band bajarilgan');
    return;
  }
  if (item.kind == AgendaKind.attendLesson) {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.ams.bgSurface,
      builder: (_) => ObservationSheet(
        me: context.read<SessionCubit>().user!,
        agenda: agenda,
        item: item,
      ),
    );
    if (ok == true && context.mounted) {
      showAmsToast(context, 'Darsga kirish saqlandi');
      onChanged();
    }
    return;
  }
  final ok = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.ams.bgSurface,
    builder: (_) => _MarkSheet(item: item),
  );
  if (ok != true || !context.mounted) return;
  final me = context.read<SessionCubit>().user!;
  final r = await GetIt.I<CompleteAgendaItem>()(me, agenda.teacherId, item.id);
  if (!context.mounted) return;
  r.fold((f) => showAmsToast(context, f.message, success: false), (_) {
    showAmsToast(context, 'Bajarildi');
    onChanged();
  });
}

Future<void> _showElsewhere(BuildContext context, AgendaItem item) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.ams.bgSurface,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(item.title, style: sheet.style(AmsText.h3)),
            const SizedBox(height: AmsSpace.s8),
            Text(item.detail, style: sheet.style(AmsText.body)),
            const SizedBox(height: AmsSpace.s12),
            AmsAlert(
              tone: AmsTone.info,
              title: 'Haftalik kvota: ${item.statusLabel}',
              body:
                  "Bu ish o'z bo'limida topshiriladi va reja o'zi yangilanadi.",
            ),
            if (item.link case final link?) ...[
              const SizedBox(height: AmsSpace.s16),
              AmsButton(
                key: const ValueKey('agenda-open-link'),
                label: "Bo'limni ochish",
                icon: LucideIcons.arrowRight,
                density: AmsDensity.mobile,
                expand: true,
                onPressed: () {
                  Navigator.of(sheet).pop();
                  context.push(link);
                },
              ),
            ],
          ],
        ),
      ),
    );

/// B bandi: "Darsga keldim", kuzatish chek-listi va eng foydali usul.
class ObservationSheet extends StatefulWidget {
  const ObservationSheet({
    super.key,
    required this.me,
    required this.agenda,
    required this.item,
  });

  final AppUser me;
  final StageAgenda agenda;
  final AgendaItem item;

  @override
  State<ObservationSheet> createState() => _ObservationSheetState();
}

class _ObservationSheetState extends State<ObservationSheet> {
  final _note = TextEditingController();
  final _covered = <int>{};
  var _checkedIn = false;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await GetIt.I<SubmitLessonObservation>()(
      widget.me,
      widget.agenda.teacherId,
      widget.item.id,
      LessonObservation(
        checkedIn: _checkedIn,
        covered: {..._covered},
        note: _note.text,
      ),
    );
    if (!mounted) return;
    r.fold(
      (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final c = context.ams;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(item.kind.icon, color: c.brandPrimary),
                const SizedBox(width: AmsSpace.s8),
                Expanded(
                  child: Text(item.title, style: context.style(AmsText.h3)),
                ),
              ],
            ),
            const SizedBox(height: AmsSpace.s4),
            Text(
              item.detail,
              style: context.style(AmsText.bodySmall, color: c.textSecondary),
            ),
            const SizedBox(height: AmsSpace.s12),
            AmsCheckbox(
              key: const ValueKey('observe-checkin'),
              label: 'Darsga keldim',
              value: _checkedIn,
              onChanged: (v) => setState(() => _checkedIn = v),
            ),
            const SizedBox(height: AmsSpace.s8),
            Text(
              'Darsda nimalarni kuzatdingiz?',
              style: context.style(AmsText.label, color: c.textSecondary),
            ),
            for (final (i, label) in StageCatalog.observationChecklist.indexed)
              AmsCheckbox(
                key: ValueKey('observe-item-$i'),
                label: label,
                value: _covered.contains(i),
                onChanged: (v) =>
                    setState(() => v ? _covered.add(i) : _covered.remove(i)),
              ),
            const SizedBox(height: AmsSpace.s12),
            AmsTextField(
              key: const ValueKey('observe-note'),
              label: "Bugun o'rgangan eng foydali usul",
              controller: _note,
              density: AmsDensity.mobile,
              maxLines: 3,
              minLines: 2,
            ),
            if (_error case final e?) ...[
              const SizedBox(height: AmsSpace.s12),
              AmsAlert(tone: AmsTone.danger, title: e),
            ],
            const SizedBox(height: AmsSpace.s16),
            AmsButton(
              key: const ValueKey('observe-submit'),
              label: 'Saqlash',
              icon: LucideIcons.check,
              density: AmsDensity.mobile,
              expand: true,
              loading: _busy,
              onPressed: _busy ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _MarkSheet extends StatelessWidget {
  const _MarkSheet({required this.item});
  final AgendaItem item;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(item.kind.icon, color: context.ams.brandPrimary),
            const SizedBox(width: AmsSpace.s8),
            Expanded(child: Text(item.title, style: context.style(AmsText.h3))),
          ],
        ),
        const SizedBox(height: AmsSpace.s8),
        Text(item.detail, style: context.style(AmsText.body)),
        if (item.quota case final q? when q > 1) ...[
          const SizedBox(height: AmsSpace.s8),
          Text(
            'Bu hafta: ${item.done}/$q',
            style: context.style(
              AmsText.bodySmall,
              color: context.ams.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: AmsSpace.s16),
        AmsButton(
          key: const ValueKey('agenda-mark-done'),
          label: 'Bajarildi deb belgilash',
          icon: LucideIcons.check,
          density: AmsDensity.mobile,
          expand: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
  );
}

/// Reja bandi qatori.
class AgendaRow extends StatelessWidget {
  const AgendaRow({super.key, required this.item, required this.onTap});

  final AgendaItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AmsListRow(
    key: ValueKey('agenda-${item.id}'),
    icon: item.isDone ? LucideIcons.circleCheck : item.kind.icon,
    iconTone: item.isDone ? AmsTone.success : AmsTone.brand,
    title: item.title,
    subtitle: item.detail,
    badge: AmsBadge(item.statusLabel, tone: item.tone),
    onTap: onTap,
  );
}

/// Ogohlantirishlar (KS orqada, kechikkan bandlar, etap muddati).
class CareerWarnings extends StatelessWidget {
  const CareerWarnings({super.key, required this.warnings});
  final List<CareerWarning> warnings;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final w in warnings) ...[
        AmsAlert(tone: w.tone, title: w.text),
        const SizedBox(height: AmsSpace.s8),
      ],
    ],
  );
}
