import 'dart:async';

import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/section_loader.dart';
import '../comms_common/comms_widgets.dart';
import '../shell/shell_cubit.dart';
import 'settings_modals.dart';

typedef SettingsCubit = SectionCubit<AcademySettings>;

/// Sozlamalar: filiallar va xonalar, dars qoidalari, bildirishnomalar, rollar.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SettingsCubit(() => GetIt.I<GetSettings>()())..load(),
    child: const _View(),
  );
}

const _tabs = [
  'Filiallar va xonalar',
  'Dars qoidalari',
  'Bildirishnomalar',
  'Xodimlar va rollar',
];

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.read<SessionCubit>().user!;
    final canEdit = user.role.canEditSettings;
    return BlocBuilder<SettingsCubit, SectionState<AcademySettings>>(
      builder: (context, s) => ListView(
        padding: const EdgeInsets.all(AmsSpace.s24),
        children: [
          PageHeader(
            title: 'Sozlamalar',
            subtitle: 'Filiallar, dars qoidalari, bildirishnomalar va rollar',
            actions: [
              if (canEdit && _tab == 0 && s is SectionLoaded<AcademySettings>)
                AmsButton(
                  key: const ValueKey('branch-new'),
                  label: "Filial qo'shish",
                  icon: LucideIcons.plus,
                  onPressed: () async {
                    if (await showBranchModal(context) && context.mounted) {
                      showAmsToast(context, "Filial qo'shildi");
                      // Filial tanlagichi yangi ro'yxatni oladi.
                      unawaited(context.read<ShellCubit>().init());
                      await context.read<SettingsCubit>().load(silent: true);
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: AmsSpace.s16),
          if (!canEdit) ...[
            const AmsAlert(
              tone: AmsTone.info,
              title: "Siz faqat ko'rasiz",
              body:
                  "Sozlamalarni o'quv ishlari menejeri yoki akademik rahbar "
                  "o'zgartiradi.",
            ),
            const SizedBox(height: AmsSpace.s16),
          ],
          AmsTabBar(
            tabs: _tabs,
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: AmsSpace.s20),
          switch (s) {
            SectionLoading() => const AmsSkeleton(height: 320),
            SectionFailed(:final failure) => AmsStateView(
              kind: AmsStateKind.error,
              title: "Ma'lumot yuklanmadi",
              message: failure.message,
              actionLabel: 'Qayta urinish',
              onAction: () => context.read<SettingsCubit>().load(),
            ),
            SectionLoaded(:final value) => switch (_tab) {
              0 => _Branches(settings: value, canEdit: canEdit),
              1 => _Rules(
                key: ValueKey(value.rules),
                rules: value.rules,
                canEdit: canEdit,
              ),
              2 => _Notifications(
                key: ValueKey(value.notifications),
                prefs: value.notifications,
                canEdit: canEdit,
              ),
              _ => _Staff(staff: value.staff),
            },
          },
        ],
      ),
    );
  }
}

// --------------------------------------------------------- filiallar, xonalar

class _Branches extends StatelessWidget {
  const _Branches({required this.settings, required this.canEdit});

  final AcademySettings settings;
  final bool canEdit;

  Future<void> _room(BuildContext context, BranchSetup b, [Room? room]) async {
    if (await showRoomModal(context, b, room) && context.mounted) {
      showAmsToast(context, room == null ? "Xona qo'shildi" : 'Xona saqlandi');
      await context.read<SettingsCubit>().load(silent: true);
    }
  }

  Future<void> _toggle(BuildContext context, BranchSetup b, Room room) async {
    if (room.active) {
      final ok = await showAmsConfirm(
        context,
        title: "${room.name} o'chirilsinmi?",
        message: "Xona jadvalda tanlanmaydi. Oldingi darslar tarixi saqlanadi.",
        confirmLabel: "O'chirish",
        destructive: true,
      );
      if (!ok || !context.mounted) return;
    }
    final user = context.read<SessionCubit>().user!;
    final r = await GetIt.I<SetRoomActive>()(
      b.id,
      room.id,
      active: !room.active,
      by: user,
    );
    if (!context.mounted) return;
    r.fold((f) => showAmsToast(context, f.message, success: false), (_) {
      showAmsToast(
        context,
        room.active ? "Xona o'chirildi" : 'Xona faollashtirildi',
      );
      context.read<SettingsCubit>().load(silent: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final b in settings.branches) ...[
          TitledCard(
            key: ValueKey('branch-${b.id}'),
            title: b.name,
            trailing: Wrap(
              spacing: AmsSpace.s12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AmsBadge(
                  b.online ? 'Onlayn' : '${b.activeRooms} ta faol xona',
                  tone: b.online ? AmsTone.info : AmsTone.neutral,
                ),
                if (canEdit && !b.online)
                  AmsLinkButton(
                    key: ValueKey('room-add-${b.id}'),
                    label: "+ Xona qo'shish",
                    onPressed: () => _room(context, b),
                  ),
              ],
            ),
            child: b.online
                ? Text(
                    "Onlayn darslar havola orqali o'tadi — xona kerak emas.",
                    style: context.style(
                      AmsText.bodySmall,
                      color: c.textSecondary,
                    ),
                  )
                : b.rooms.isEmpty
                ? Text(
                    canEdit
                        ? "Hali xona yo'q. \"Xona qo'shish\" bilan boshlang."
                        : "Hali xona yo'q.",
                    style: context.style(
                      AmsText.bodySmall,
                      color: c.textSecondary,
                    ),
                  )
                : AmsTable(
                    minWidth: 520,
                    columns: [
                      const AmsColumn('Xona', flex: 3),
                      const AmsColumn("O'rin", flex: 2),
                      const AmsColumn('Holat', flex: 2),
                      if (canEdit) const AmsColumn('', flex: 3, end: true),
                    ],
                    rowKeys: [
                      for (final r in b.rooms) ValueKey('room-${r.id}'),
                    ],
                    rows: [
                      for (final r in b.rooms)
                        [
                          Text(
                            r.name,
                            style: context.style(AmsText.bodySmallMedium),
                          ),
                          Text('${r.capacity} o\'rin'),
                          AmsBadge(
                            r.active ? 'Faol' : "O'chirilgan",
                            tone: r.active ? AmsTone.success : AmsTone.neutral,
                          ),
                          if (canEdit)
                            Wrap(
                              spacing: AmsSpace.s12,
                              children: [
                                AmsLinkButton(
                                  label: 'Tahrirlash',
                                  onPressed: () => _room(context, b, r),
                                ),
                                AmsLinkButton(
                                  key: ValueKey('room-toggle-${r.id}'),
                                  label: r.active
                                      ? "O'chirish"
                                      : 'Faollashtirish',
                                  onPressed: () => _toggle(context, b, r),
                                ),
                              ],
                            ),
                        ],
                    ],
                  ),
          ),
          const SizedBox(height: AmsSpace.s16),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------ dars qoidalari

class _Rules extends StatefulWidget {
  const _Rules({super.key, required this.rules, required this.canEdit});

  final LessonRules rules;
  final bool canEdit;

  @override
  State<_Rules> createState() => _RulesState();
}

class _RulesState extends State<_Rules> {
  late final _report = TextEditingController(
    text: '${widget.rules.reportDeadlineHour}',
  );
  late final _prep = TextEditingController(
    text: '${widget.rules.preparationHoursBefore}',
  );
  late final _first = TextEditingController(
    text: '${widget.rules.firstAlertHours}',
  );
  late final _second = TextEditingController(
    text: '${widget.rules.secondAlertHours}',
  );
  late final _lesson = TextEditingController(
    text: '${widget.rules.lessonMinutes}',
  );
  Map<String, ValidationReason> _errors = const {};
  String? _failure;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_report, _prep, _first, _second, _lesson]) {
      c.dispose();
    }
    super.dispose();
  }

  int _int(TextEditingController c) => int.tryParse(c.text.trim()) ?? -1;

  String? _err(String field) {
    final r = _errors[field];
    return r == null ? null : fieldErrorText(field, r);
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    final user = context.read<SessionCubit>().user!;
    final r = await GetIt.I<SaveLessonRules>()(
      LessonRules(
        reportDeadlineHour: _int(_report),
        preparationHoursBefore: _int(_prep),
        firstAlertHours: _int(_first),
        secondAlertHours: _int(_second),
        lessonMinutes: _int(_lesson),
      ),
      by: user,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _errors = const {};
    });
    switch (r) {
      case Ok():
        showAmsToast(context, 'Dars qoidalari saqlandi');
        await context.read<SettingsCubit>().load(silent: true);
      case Err(failure: InvalidFormFailure(:final fields)):
        setState(() => _errors = fields);
      case Err(:final failure):
        setState(() => _failure = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    Widget field(
      String key,
      String label,
      TextEditingController c,
      String field,
      String helper,
    ) => AmsTextField(
      key: ValueKey(key),
      label: label,
      controller: c,
      enabled: widget.canEdit,
      keyboardType: TextInputType.number,
      inputFormatters: digits,
      helper: helper,
      error: _err(field),
    );
    const gap = SizedBox(height: AmsSpace.s16);
    String range(({int min, int max}) r, String unit) =>
        '${r.min}–${r.max} $unit';
    return pairLayout(
      TitledCard(
        title: 'Muddatlar va xabarlar',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            fieldPair(
              field(
                'rules-report',
                'Dars hisoboti, soat',
                _report,
                SaveLessonRules.reportHourField,
                'Dars kuni shu soatgacha (${range(LessonRules.reportHourRange, '')})',
              ),
              field(
                'rules-prep',
                'Tayyorgarlik, soat oldin',
                _prep,
                SaveLessonRules.preparationField,
                range(LessonRules.preparationRange, 'soat'),
              ),
            ),
            gap,
            fieldPair(
              field(
                'rules-first',
                '1-xabar, soat oldin',
                _first,
                SaveLessonRules.firstAlertField,
                "O'rinbosar topilmasa, menejerga",
              ),
              field(
                'rules-second',
                '2-xabar, soat oldin',
                _second,
                SaveLessonRules.secondAlertField,
                'Birinchisidan keyin',
              ),
            ),
            gap,
            field(
              'rules-lesson',
              'Dars davomiyligi, daqiqa',
              _lesson,
              SaveLessonRules.lessonField,
              range(LessonRules.lessonRange, 'daqiqa'),
            ),
            if (_failure != null) ...[
              gap,
              AmsAlert(tone: AmsTone.danger, title: _failure!),
            ],
            if (widget.canEdit) ...[
              gap,
              Align(
                alignment: Alignment.centerRight,
                child: AmsButton(
                  key: const ValueKey('rules-save'),
                  label: 'Saqlash',
                  loading: _busy,
                  onPressed: _save,
                ),
              ),
            ],
          ],
        ),
      ),
      const AmsAlert(
        tone: AmsTone.info,
        title: "Qoidalar keyingi darslarga qo'llanadi",
        body:
            "O'tgan darslar hisobot muddati o'zgarmaydi. O'zgarish audit "
            'jurnaliga yoziladi.',
      ),
    );
  }
}

// ---------------------------------------------------------- bildirishnomalar

class _Notifications extends StatefulWidget {
  const _Notifications({super.key, required this.prefs, required this.canEdit});

  final Map<NotifyEvent, ChannelPrefs> prefs;
  final bool canEdit;

  @override
  State<_Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends State<_Notifications> {
  late final Map<NotifyEvent, ChannelPrefs> _prefs = {...widget.prefs};
  bool _busy = false;

  bool get _dirty =>
      NotifyEvent.values.any((e) => _prefs[e] != widget.prefs[e]);

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    final user = context.read<SessionCubit>().user!;
    final r = await GetIt.I<SaveNotificationPrefs>()(_prefs, by: user);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) => showAmsToast(context, f.message, success: false), (_) {
      showAmsToast(context, 'Bildirishnomalar saqlandi');
      context.read<SettingsCubit>().load(silent: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmsCard(
          padding: EdgeInsets.zero,
          child: AmsTable(
            minWidth: 560,
            columns: const [
              AmsColumn('Hodisa', flex: 5),
              AmsColumn('Telegram', flex: 2),
              AmsColumn('Ilova', flex: 2),
            ],
            rows: [
              for (final e in NotifyEvent.values)
                [
                  TwoLine(e.label, e.recipient),
                  Checkbox(
                    key: ValueKey('notify-${e.name}-telegram'),
                    value: _prefs[e]!.telegram,
                    onChanged: widget.canEdit
                        ? (v) => setState(
                            () => _prefs[e] = _prefs[e]!.copyWith(
                              telegram: v ?? false,
                            ),
                          )
                        : null,
                  ),
                  Checkbox(
                    key: ValueKey('notify-${e.name}-app'),
                    value: _prefs[e]!.app,
                    onChanged: widget.canEdit
                        ? (v) => setState(
                            () => _prefs[e] = _prefs[e]!.copyWith(
                              app: v ?? false,
                            ),
                          )
                        : null,
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: AmsSpace.s16),
        Row(
          children: [
            const Expanded(
              child: AmsAlert(
                tone: AmsTone.info,
                title: "O'rinbosar topilmagani haqidagi xabar o'chirilmaydi",
                body: 'Kamida bitta kanal yoqilgan bo\'lishi kerak.',
              ),
            ),
            if (widget.canEdit) ...[
              const SizedBox(width: AmsSpace.s16),
              AmsButton(
                key: const ValueKey('notify-save'),
                label: 'Saqlash',
                loading: _busy,
                onPressed: _dirty ? _save : null,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

// -------------------------------------------------------------------- xodimlar

class _Staff extends StatelessWidget {
  const _Staff({required this.staff});
  final List<StaffMember> staff;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsCard(
        padding: EdgeInsets.zero,
        child: AmsTable(
          minWidth: 560,
          columns: const [
            AmsColumn('Xodim', flex: 3),
            AmsColumn('Lavozim', flex: 3),
            AmsColumn('Filiallar', flex: 4),
          ],
          rows: [
            for (final s in staff)
              [
                Row(
                  children: [
                    AmsAvatar(
                      s.name.split(' ').map((p) => p[0]).take(2).join(),
                      size: 32,
                    ),
                    const SizedBox(width: AmsSpace.s12),
                    Expanded(
                      child: Text(
                        s.name,
                        style: context.style(AmsText.bodySmallMedium),
                      ),
                    ),
                  ],
                ),
                AmsBadge(s.role.label, tone: AmsTone.brand),
                Text(s.branchNames.join(', ')),
              ],
          ],
        ),
      ),
      const SizedBox(height: AmsSpace.s16),
      const AmsAlert(
        tone: AmsTone.info,
        title: 'Ustoz admin panelga kira olmaydi',
        body:
            "Ustoz faqat mobil ilovadan foydalanadi. Rollarni tizim "
            "administratori o'zgartiradi.",
      ),
    ],
  );
}
