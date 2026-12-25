import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Uchrashuvlar: metodik kengash, mentor suhbati, trening, filial yig'ilishi.
/// Vaqtlar joriy kunga nisbatan.
final class DemoMeetings {
  DemoMeetings(this._store);

  final DemoStore _store;

  DateTime get _now => _store.now;

  /// [days] kundan keyin soat [h]:[m] da.
  DateTime _on(int days, int h, [int m = 0]) =>
      _now.dateOnly.add(Duration(days: days, hours: h, minutes: m));

  /// Xodimlar va ishlayotgan ustozlar. Nilufar Saidova ham metodist, ham
  /// ustoz — ro'yxatda bir marta (xodim sifatida) chiqadi.
  List<MeetingPerson> get people {
    final staff = [_store.sardor, _store.shahnoza, _store.nilufar];
    final staffNames = {for (final u in staff) u.fullName};
    return [
      for (final u in staff)
        MeetingPerson(id: u.id, name: u.fullName, role: u.role),
      for (final t in _store.teachers.teachers)
        if ((t.status == TeacherStatus.active ||
                t.status == TeacherStatus.onboarding) &&
            !staffNames.contains(t.fullName))
          MeetingPerson(id: t.id, name: t.fullName),
    ];
  }

  MeetingParticipant _p(String id, [Rsvp rsvp = Rsvp.accepted]) {
    final person = people.firstWhere((p) => p.id == id);
    return MeetingParticipant(id: id, name: person.name, rsvp: rsvp);
  }

  late final List<Meeting> _meetings = [
    Meeting(
      id: 'm_council',
      title: 'Haftalik metodik kengash',
      kind: MeetingKind.council,
      startsAt: _on(-2, 16),
      durationMinutes: 60,
      place: '301-xona',
      organizerId: _store.shahnoza.id,
      organizerName: _store.shahnoza.fullName,
      participants: [
        _p(_store.sardor.id),
        _p(_store.nilufar.id),
        _p('u_madina'),
        _p('u_dilnoza'),
        _p('u_rustam', Rsvp.declined),
      ],
      agenda: const [
        'Dekabr dars kuzatuvlari natijalari',
        'AV-03 guruhi davomati',
        'Ochiq darslar haftasi rejasi',
      ],
      status: MeetingStatus.completed,
      outcome: MeetingOutcome(
        decisions:
            "Amaliy qism kamida 50 daqiqa bo'lishi barcha PE guruhlarida "
            "talab qilinadi. Ochiq darslar jadvali yanvar boshida tasdiqlanadi.",
        actionItems: [
          ActionItem(
            title: 'Ochiq darslar jadvalini tuzish',
            ownerId: _store.nilufar.id,
            ownerName: _store.nilufar.fullName,
            dueDate: _on(3, 0),
          ),
          ActionItem(
            title: "AV-03 davomati bo'yicha reja",
            ownerId: 'u_madina',
            ownerName: 'Madina Karimova',
            dueDate: _on(5, 0),
          ),
        ],
        recordedBy: _store.shahnoza.fullName,
        recordedAt: _on(-2, 17, 20),
      ),
    ),
    Meeting(
      id: 'm_kpi',
      title: 'KPI vaznlarini kelishish',
      kind: MeetingKind.council,
      startsAt: _store.at(const Duration(hours: -3)),
      durationMinutes: 60,
      place: '301-xona',
      organizerId: _store.shahnoza.id,
      organizerName: _store.shahnoza.fullName,
      participants: [_p(_store.sardor.id), _p(_store.nilufar.id)],
      agenda: const [
        'Yanvar uchun KPI vaznlari',
        "Rivojlanish yo'nalishi ulushi",
      ],
    ),
    Meeting(
      id: 'm_branch',
      title: "1-filial yig'ilishi",
      kind: MeetingKind.branchMeeting,
      startsAt: _on(1, 9),
      durationMinutes: 45,
      place: '301-xona',
      organizerId: _store.sardor.id,
      organizerName: _store.sardor.fullName,
      participants: [
        _p('u_madina'),
        _p('u_dilnoza'),
        _p('u_rustam', Rsvp.pending),
        _p('u_jasur', Rsvp.pending),
      ],
      agenda: const ['Yangi yil jadvali', "Xonalar bo'yicha o'zgarishlar"],
    ),
    Meeting(
      id: 'm_training',
      title: 'Dars vaqtini rejalash treningi',
      kind: MeetingKind.training,
      startsAt: _on(2, 10),
      durationMinutes: 120,
      place: '302-xona',
      organizerId: _store.nilufar.id,
      organizerName: _store.nilufar.fullName,
      participants: [
        _p('u_madina'),
        _p('u_jasur', Rsvp.pending),
        _p('u_kamron', Rsvp.declined),
        _p('u_zilola'),
      ],
      agenda: const [
        'Dars bosqichlari va vaqt',
        'Amaliy qismni rejalash',
        'Mashq: 90 daqiqalik dars rejasi',
      ],
    ),
    Meeting(
      id: 'm_mentor',
      title: 'Mentor suhbati: Madina Karimova',
      kind: MeetingKind.oneOnOne,
      startsAt: _on(6, 17),
      durationMinutes: 45,
      place: 'https://meet.google.com/aip-ply-mnt',
      organizerId: 'u_dilnoza',
      organizerName: 'Dilnoza Rahimova',
      participants: [_p('u_madina')],
      agenda: const [
        'Rivojlanish rejasi: 3-maqsad',
        "Master arizasi bo'yicha tayyorgarlik",
      ],
    ),
    Meeting(
      id: 'm_rustam',
      title: 'Yuklama bo\'yicha suhbat: Rustam Qodirov',
      kind: MeetingKind.oneOnOne,
      startsAt: _on(1, 15),
      durationMinutes: 30,
      place: '301-xona',
      organizerId: _store.sardor.id,
      organizerName: _store.sardor.fullName,
      participants: [_p('u_rustam', Rsvp.declined)],
      agenda: const ['Haftalik yuklama 112%', 'Guruhlarni qayta taqsimlash'],
      status: MeetingStatus.cancelled,
      cancelReason: "Ustoz kasal. Suhbat keyingi haftaga ko'chiriladi.",
    ),
  ];

  List<Meeting> get meetings => List.unmodifiable(_meetings);

  Meeting? byId(String id) => _meetings.where((m) => m.id == id).firstOrNull;

  Meeting _replace(Meeting m) {
    _meetings[_meetings.indexWhere((x) => x.id == m.id)] = m;
    return m;
  }

  Result<Meeting> create(MeetingDraft d, AppUser by) {
    final all = {for (final p in people) p.id: p};
    if (!d.participantIds.every(all.containsKey)) {
      return const Result.err(NotFoundFailure());
    }
    final m = Meeting(
      id: 'm_x${_meetings.length}',
      title: d.title.trim(),
      kind: d.kind!,
      startsAt: d.startsAt!,
      durationMinutes: d.durationMinutes,
      place: d.place.trim(),
      organizerId: by.id,
      organizerName: by.fullName,
      participants: [
        for (final id in d.participantIds)
          MeetingParticipant(id: id, name: all[id]!.name),
      ],
      agenda: d.cleanAgenda,
    );
    _meetings.add(m);
    _store.audit.record(
      by,
      AuditArea.meetings,
      'Uchrashuv belgiladi',
      m.title,
      details: '${m.participants.length} ishtirokchi',
    );
    return Result.ok(m);
  }

  Result<Meeting> reschedule(
    String id,
    DateTime startsAt,
    int minutes,
    AppUser by,
  ) {
    final m = byId(id);
    if (m == null) return const Result.err(NotFoundFailure());
    _store.audit.record(
      by,
      AuditArea.meetings,
      "Uchrashuvni ko'chirdi",
      m.title,
      details: _stamp(startsAt),
    );
    return Result.ok(
      _replace(m.copyWith(startsAt: startsAt, durationMinutes: minutes)),
    );
  }

  Result<Meeting> cancel(String id, String reason, AppUser by) {
    final m = byId(id);
    if (m == null) return const Result.err(NotFoundFailure());
    _store.audit.record(
      by,
      AuditArea.meetings,
      'Uchrashuvni bekor qildi',
      m.title,
      details: reason,
    );
    return Result.ok(
      _replace(
        m.copyWith(status: MeetingStatus.cancelled, cancelReason: reason),
      ),
    );
  }

  Result<Meeting> recordOutcome(String id, OutcomeDraft o, AppUser by) {
    final m = byId(id);
    if (m == null) return const Result.err(NotFoundFailure());
    _store.audit.record(
      by,
      AuditArea.meetings,
      'Uchrashuv natijasini yozdi',
      m.title,
      details: o.actionItems.isEmpty
          ? null
          : '${o.actionItems.length} ta topshiriq',
    );
    return Result.ok(
      _replace(
        m.copyWith(
          status: MeetingStatus.completed,
          outcome: MeetingOutcome(
            decisions: o.decisions,
            actionItems: o.actionItems,
            recordedBy: by.fullName,
            recordedAt: _now,
          ),
        ),
      ),
    );
  }

  static String _pad(int n) => n.toString().padLeft(2, '0');
  static String _stamp(DateTime d) =>
      '${_pad(d.day)}.${_pad(d.month)}.${d.year}, ${_pad(d.hour)}:${_pad(d.minute)}';
}
