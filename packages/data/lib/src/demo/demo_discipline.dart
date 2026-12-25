import 'package:domain/domain.dart';

import 'demo_store.dart';

/// "Intizom" moduli uchun demo: har xil holatdagi 7 ta ish (bittasi ustoz
/// ilovasidagi Madina Karimovaniki — qaror qabul qilingan, e'tiroz ochiq).
final class DemoDiscipline {
  DemoDiscipline(this._store);

  final DemoStore _store;
  var _seq = 0;

  DateTime get _now => _store.now;
  DateTime _ago(Duration d) => _now.subtract(d);
  DateTime _day(int offset) =>
      DateTime(_now.year, _now.month, _now.day + offset);

  static const _sardor = 'Sardor Umarov';
  static const _shahnoza = 'Shahnoza Yusupova';

  DisciplineCase _case(
    String id,
    String teacherId,
    DisciplineType type,
    DateTime incident,
    String description,
    DisciplineStatus status,
    List<DisciplineEvent> history, {
    DateTime? explanationDue,
    String? explanation,
    DisciplineMeasure? measure,
    DateTime? decidedAt,
    String? decisionNote,
    String? appealNote,
  }) {
    final t = _store.teachers.byId(teacherId)!;
    return DisciplineCase(
      id: id,
      teacherId: t.id,
      teacherName: t.fullName,
      initials: t.initials,
      branchId: t.branchId,
      type: type,
      incidentDate: incident,
      description: description,
      status: status,
      history: history,
      explanationDue: explanationDue,
      explanation: explanation,
      measure: measure,
      decidedAt: decidedAt,
      decisionNote: decisionNote,
      appealNote: appealNote,
    );
  }

  DisciplineEvent _e(
    DisciplineEventKind kind,
    DateTime at,
    String by, [
    String? comment,
  ]) => DisciplineEvent(kind: kind, at: at, byName: by, comment: comment);

  late final Map<String, DisciplineCase> _cases = () {
    // Tushuntirish muddati o'tgan ish: so'rov 5 kun oldin.
    final requestedLong = _ago(const Duration(days: 5));
    final requested = _ago(const Duration(days: 1, hours: 3));
    final decidedYesterday = _ago(const Duration(days: 1, hours: 2));
    final decided2 = _ago(const Duration(days: 2, hours: 4));
    final decidedOld = _ago(const Duration(days: 20));
    final list = [
      _case(
        'dc1',
        'u_jasur',
        DisciplineType.lateReport,
        _day(-1),
        'PE-17, 6-dars hisoboti 23:00 gacha topshirilmagan. Ertalab 09:30 da '
            'yuborilgan.',
        DisciplineStatus.opened,
        [
          _e(
            DisciplineEventKind.opened,
            _ago(const Duration(hours: 2)),
            _sardor,
          ),
        ],
      ),
      _case(
        'dc2',
        'u_akmal',
        DisciplineType.lateForLesson,
        _day(-6),
        "AIF-12 darsiga 25 daqiqa kechikib keldi, guruhga oldindan xabar "
            'berilmagan.',
        DisciplineStatus.explanationRequested,
        [
          _e(
            DisciplineEventKind.opened,
            requestedLong.subtract(const Duration(hours: 1)),
            _sardor,
          ),
          _e(DisciplineEventKind.explanationRequested, requestedLong, _sardor),
        ],
        explanationDue: WorkDays.deadline(
          requestedLong,
          DisciplineCase.explanationWorkDays,
        ),
      ),
      _case(
        'dc3',
        'u_kamron',
        DisciplineType.missedLesson,
        _day(-2),
        "SIP-19 darsi o'tilmadi, o'rinbosar so'nggi daqiqada topildi. Dars "
            "boshlanishidan 40 daqiqa oldin xabar berilgan.",
        DisciplineStatus.explanationReceived,
        [
          _e(
            DisciplineEventKind.opened,
            requested.subtract(const Duration(hours: 2)),
            _sardor,
          ),
          _e(DisciplineEventKind.explanationRequested, requested, _sardor),
          _e(
            DisciplineEventKind.explanationReceived,
            _ago(const Duration(hours: 5)),
            _sardor,
            'Oilaviy sabab bilan kela olmadim, menejerga darhol xabar berdim.',
          ),
        ],
        explanationDue: WorkDays.deadline(
          requested,
          DisciplineCase.explanationWorkDays,
        ),
        explanation:
            'Oilaviy sabab bilan kela olmadim, menejerga darhol xabar berdim.',
      ),
      _case(
        'dc4',
        'u_otabek',
        DisciplineType.lateReport,
        _day(-5),
        "Bir hafta ichida 3 ta dars hisoboti muddatdan keyin topshirilgan "
            '(OPE-04, OPE-05).',
        DisciplineStatus.decided,
        [
          _e(
            DisciplineEventKind.opened,
            decidedYesterday.subtract(const Duration(days: 3)),
            _sardor,
          ),
          _e(
            DisciplineEventKind.explanationRequested,
            decidedYesterday.subtract(const Duration(days: 3)),
            _sardor,
          ),
          _e(
            DisciplineEventKind.explanationReceived,
            decidedYesterday.subtract(const Duration(days: 2)),
            _sardor,
            "Onlayn platformada uzilish bo'ldi, keyin yuklashga ulgurmadim.",
          ),
          _e(
            DisciplineEventKind.decided,
            decidedYesterday,
            _sardor,
            "Og'zaki ogohlantirish. Hisobotni dars kuni 23:00 gacha yuborish "
            'eslatildi.',
          ),
        ],
        explanationDue: WorkDays.deadline(
          decidedYesterday.subtract(const Duration(days: 3)),
          DisciplineCase.explanationWorkDays,
        ),
        explanation:
            "Onlayn platformada uzilish bo'ldi, keyin yuklashga ulgurmadim.",
        measure: DisciplineMeasure.verbalWarning,
        decidedAt: decidedYesterday,
        decisionNote:
            "Og'zaki ogohlantirish. Hisobotni dars kuni 23:00 gacha yuborish "
            'eslatildi.',
      ),
      _case(
        'dc5',
        'u_gulnora',
        DisciplineType.ethics,
        _day(-9),
        "Guruh chatida o'quvchiga qo'pol javob yozilgan, ota-ona shikoyati "
            'kelgan.',
        DisciplineStatus.appealed,
        [
          _e(
            DisciplineEventKind.opened,
            decided2.subtract(const Duration(days: 5)),
            _shahnoza,
          ),
          _e(
            DisciplineEventKind.explanationRequested,
            decided2.subtract(const Duration(days: 5)),
            _shahnoza,
          ),
          _e(
            DisciplineEventKind.explanationReceived,
            decided2.subtract(const Duration(days: 4)),
            _shahnoza,
            "Xabar noto'g'ri tushunilgan, haqorat niyati bo'lmagan.",
          ),
          _e(
            DisciplineEventKind.decided,
            decided2,
            _shahnoza,
            'Yozma ogohlantirish. Muloqot odobi bo\'yicha trening belgilandi.',
          ),
          _e(
            DisciplineEventKind.appealed,
            _ago(const Duration(hours: 6)),
            _sardor,
            "Ustoz chat yozishmasining to'liq nusxasini taqdim etdi, kontekst "
            "boshqacha ekanini aytmoqda.",
          ),
        ],
        explanationDue: WorkDays.deadline(
          decided2.subtract(const Duration(days: 5)),
          DisciplineCase.explanationWorkDays,
        ),
        explanation: "Xabar noto'g'ri tushunilgan, haqorat niyati bo'lmagan.",
        measure: DisciplineMeasure.writtenWarning,
        decidedAt: decided2,
        decisionNote:
            'Yozma ogohlantirish. Muloqot odobi bo\'yicha trening belgilandi.',
        appealNote:
            "Ustoz chat yozishmasining to'liq nusxasini taqdim etdi, kontekst "
            "boshqacha ekanini aytmoqda.",
      ),
      _case(
        'dc6',
        'u_shahzoda',
        DisciplineType.lateReport,
        _day(-24),
        'AV-05, 3-dars hisoboti ertasi kuni topshirilgan.',
        DisciplineStatus.closed,
        [
          _e(
            DisciplineEventKind.opened,
            decidedOld.subtract(const Duration(days: 3)),
            _sardor,
          ),
          _e(
            DisciplineEventKind.explanationRequested,
            decidedOld.subtract(const Duration(days: 3)),
            _sardor,
          ),
          _e(
            DisciplineEventKind.explanationReceived,
            decidedOld.subtract(const Duration(days: 2)),
            _sardor,
            'Kasal edim, shifokor ma\'lumotnomasi bor.',
          ),
          _e(
            DisciplineEventKind.decided,
            decidedOld,
            _sardor,
            "Chora yo'q: sabab hujjat bilan tasdiqlangan.",
          ),
          _e(
            DisciplineEventKind.closed,
            decidedOld.add(const Duration(hours: 1)),
            _sardor,
          ),
        ],
        explanation: 'Kasal edim, shifokor ma\'lumotnomasi bor.',
        measure: DisciplineMeasure.none,
        decidedAt: decidedOld,
        decisionNote: "Chora yo'q: sabab hujjat bilan tasdiqlangan.",
      ),
      _madinaCase(),
    ];
    return {for (final c in list) c.id: c};
  }();

  /// Ustoz ilovasidagi demo foydalanuvchi: kechikkan hisobot uchun og'zaki
  /// ogohlantirish, kecha. E'tiroz muddati (5 ish kuni) hali ochiq.
  DisciplineCase _madinaCase() {
    final decided = _ago(const Duration(days: 1, hours: 5));
    final requested = decided.subtract(const Duration(days: 2));
    const explanation =
        "Internet uzilib qoldi, hisobotni ertalab yubordim. Keyingi safar "
        'menejerga oldindan xabar beraman.';
    const note =
        "Og'zaki ogohlantirish. Hisobot dars kuni 23:00 gacha yuborilishi "
        'eslatildi.';
    return _case(
      'dc7',
      _store.madina.id,
      DisciplineType.lateReport,
      _day(-4),
      'PE-11, 9-dars hisoboti muddatdan 10 soat kech topshirilgan.',
      DisciplineStatus.decided,
      [
        _e(
          DisciplineEventKind.opened,
          requested.subtract(const Duration(hours: 1)),
          _sardor,
        ),
        _e(DisciplineEventKind.explanationRequested, requested, _sardor),
        _e(
          DisciplineEventKind.explanationReceived,
          requested.add(const Duration(hours: 4)),
          _store.madina.fullName,
          explanation,
        ),
        _e(DisciplineEventKind.decided, decided, _sardor, note),
      ],
      explanationDue: WorkDays.deadline(
        requested,
        DisciplineCase.explanationWorkDays,
      ),
      explanation: explanation,
      measure: DisciplineMeasure.verbalWarning,
      decidedAt: decided,
      decisionNote: note,
    );
  }

  List<DisciplineCase> get all => _cases.values.toList();

  DisciplineCase? byId(String id) => _cases[id];

  static String _type(DisciplineType t) => switch (t) {
    DisciplineType.lateReport => 'Hisobot kechikdi',
    DisciplineType.lateForLesson => 'Darsga kechikdi',
    DisciplineType.missedLesson => 'Dars qoldirildi',
    DisciplineType.ethics => 'Odob-axloq',
  };

  static String _measure(DisciplineMeasure m) => switch (m) {
    DisciplineMeasure.none => "Chora yo'q",
    DisciplineMeasure.verbalWarning => "Og'zaki ogohlantirish",
    DisciplineMeasure.writtenWarning => 'Yozma ogohlantirish',
  };

  Result<DisciplineCase> _update(
    String id,
    AppUser by,
    String action,
    DisciplineCase Function(DisciplineCase c) change, {
    String? details,
    String? teacherLog,
  }) {
    final c = _cases[id];
    if (c == null) return const Result.err(NotFoundFailure());
    final next = change(c);
    _cases[id] = next;
    _store.audit.record(
      by,
      AuditArea.discipline,
      action,
      '${c.teacherName}, ${_type(c.type)}',
      details: details,
    );
    if (teacherLog != null) {
      _store.teachers.log(c.teacherId, teacherLog, details ?? by.fullName);
    }
    return Result.ok(next);
  }

  Result<DisciplineCase> open(NewDisciplineCase n, AppUser by) {
    final t = _store.teachers.byId(n.teacherId!);
    if (t == null) return const Result.err(NotFoundFailure());
    final c = DisciplineCase(
      id: 'dc_new_${_seq++}',
      teacherId: t.id,
      teacherName: t.fullName,
      initials: t.initials,
      branchId: t.branchId,
      type: n.type!,
      incidentDate: n.incidentDate!,
      description: n.description,
      status: DisciplineStatus.opened,
      history: [_e(DisciplineEventKind.opened, _now, by.fullName)],
    );
    _cases[c.id] = c;
    _store.audit.record(
      by,
      AuditArea.discipline,
      'Intizom ishini ochdi',
      '${t.fullName}, ${_type(c.type)}',
      details: n.description,
    );
    _store.teachers.log(
      t.id,
      'Intizom ishi ochildi',
      '${_type(c.type)}, ${by.fullName}',
    );
    return Result.ok(c);
  }

  /// Ustoz ilovasidagi foydalanuvchiga (demo: Madina) bildirishnoma.
  void _notifyTeacher(String id, String title, String body) {
    final c = _cases[id];
    if (c == null || c.teacherId != _store.madina.id) return;
    _store.notifications.insert(
      0,
      AppNotification(
        id: 'n_dc_${id}_${_seq++}',
        kind: NotificationKind.task,
        title: title,
        body: body,
        createdAt: _now,
        isRead: false,
      ),
    );
  }

  /// Ustozning o'zi yozgan amal — admin xodimlarga bildirishnoma.
  void _notifyStaff(String id, String title, String body) {
    final c = _cases[id];
    if (c == null) return;
    _store.staffNotifications.insert(
      0,
      AppNotification(
        id: 's_dc_${id}_${_seq++}',
        kind: NotificationKind.task,
        title: title,
        body: '${c.teacherName}: $body',
        createdAt: _now,
        isRead: false,
      ),
    );
  }

  bool _byTeacher(String id, AppUser by) => _cases[id]?.teacherId == by.id;

  Result<DisciplineCase> requestExplanation(
    String id,
    DateTime due,
    AppUser by,
  ) {
    final r = _requestExplanation(id, due, by);
    if (r.valueOrNull case final c?) {
      _notifyTeacher(
        id,
        "Tushuntirish so'raldi",
        '${_type(c.type)}. Tushuntirishni ${_dt(due)} gacha yozing.',
      );
    }
    return r;
  }

  Result<DisciplineCase> _requestExplanation(
    String id,
    DateTime due,
    AppUser by,
  ) => _update(
    id,
    by,
    "Tushuntirish so'radi",
    (c) => c.copyWith(
      status: DisciplineStatus.explanationRequested,
      explanationDue: due,
      event: _e(DisciplineEventKind.explanationRequested, _now, by.fullName),
    ),
    details: 'Muddat ${_dt(due)}',
    teacherLog: "Intizom ishi bo'yicha tushuntirish so'raldi",
  );

  Result<DisciplineCase> recordExplanation(String id, String text, AppUser by) {
    final own = _byTeacher(id, by);
    final r = _recordExplanation(id, text, by, own: own);
    if (own && r.isOk) {
      _notifyStaff(id, 'Tushuntirish olindi', text);
    }
    return r;
  }

  Result<DisciplineCase> _recordExplanation(
    String id,
    String text,
    AppUser by, {
    required bool own,
  }) => _update(
    id,
    by,
    own ? 'Tushuntirish yubordi' : 'Tushuntirishni qayd etdi',
    (c) => c.copyWith(
      status: DisciplineStatus.explanationReceived,
      explanation: text,
      event: _e(
        DisciplineEventKind.explanationReceived,
        _now,
        by.fullName,
        text,
      ),
    ),
    details: text,
    teacherLog: own ? "Intizom ishi bo'yicha tushuntirish yuborildi" : null,
  );

  Result<DisciplineCase> decide(
    String id,
    DisciplineMeasure m,
    String note,
    AppUser by,
  ) {
    final r = _decide(id, m, note, by);
    if (r.isOk) {
      _notifyTeacher(
        id,
        "Intizom ishi bo'yicha qaror",
        m == DisciplineMeasure.none
            ? "${_measure(m)}. Ish yopilishi mumkin."
            : "${_measure(m)}. E'tiroz ${DisciplineCase.appealWorkDays} ish "
                  'kuni ichida bildiriladi.',
      );
    }
    return r;
  }

  Result<DisciplineCase> _decide(
    String id,
    DisciplineMeasure m,
    String note,
    AppUser by,
  ) => _update(
    id,
    by,
    'Qaror qabul qildi',
    (c) => c.copyWith(
      status: DisciplineStatus.decided,
      measure: m,
      decidedAt: _now,
      decisionNote: note,
      event: _e(
        DisciplineEventKind.decided,
        _now,
        by.fullName,
        '${_measure(m)}. $note',
      ),
    ),
    details: '${_measure(m)}. $note',
    teacherLog: 'Intizom ishi bo\'yicha qaror: ${_measure(m)}',
  );

  Result<DisciplineCase> appeal(String id, String note, AppUser by) {
    final own = _byTeacher(id, by);
    final r = _appeal(id, note, by, own: own);
    if (own && r.isOk) _notifyStaff(id, "Intizom qaroriga e'tiroz", note);
    return r;
  }

  Result<DisciplineCase> _appeal(
    String id,
    String note,
    AppUser by, {
    required bool own,
  }) => _update(
    id,
    by,
    own ? "E'tiroz bildirdi" : "E'tirozni qayd etdi",
    (c) => c.copyWith(
      status: DisciplineStatus.appealed,
      appealNote: note,
      event: _e(DisciplineEventKind.appealed, _now, by.fullName, note),
    ),
    details: note,
    teacherLog: "Intizom qaroriga e'tiroz bildirildi",
  );

  Result<DisciplineCase> resolveAppeal(
    String id,
    bool keep,
    String note,
    AppUser by,
  ) => _update(
    id,
    by,
    keep ? "E'tirozni rad etdi" : 'Chorani bekor qildi',
    (c) => c.copyWith(
      status: DisciplineStatus.closed,
      measureCancelled: !keep,
      event: _e(
        keep
            ? DisciplineEventKind.appealKept
            : DisciplineEventKind.appealCancelled,
        _now,
        by.fullName,
        note,
      ),
    ),
    details: note,
    teacherLog: keep
        ? "E'tiroz ko'rib chiqildi: chora kuchda"
        : "E'tiroz qabul qilindi: chora bekor qilindi",
  );

  Result<DisciplineCase> close(String id, AppUser by) => _update(
    id,
    by,
    'Intizom ishini yopdi',
    (c) => c.copyWith(
      status: DisciplineStatus.closed,
      event: _e(DisciplineEventKind.closed, _now, by.fullName),
    ),
  );

  static String _dt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}, '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
