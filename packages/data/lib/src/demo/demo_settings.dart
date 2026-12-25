import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Sozlamalar: filiallar va xonalar, dars qoidalari, bildirishnomalar.
final class DemoSettings {
  DemoSettings(this._store);

  final DemoStore _store;

  static List<Room> _rooms(String prefix, List<(String, int)> list) => [
    for (final (i, (name, cap)) in list.indexed)
      Room(id: '${prefix}_r$i', name: name, capacity: cap),
  ];

  late List<BranchSetup> _branches = [
    for (final b in _store.branches)
      BranchSetup(
        id: b.id,
        name: b.name,
        online: b.id == 'online',
        rooms: switch (b.id) {
          'b1' => _rooms('b1', const [
            ('201-xona', 16),
            ('202-xona', 16),
            ('203-xona', 18),
            ('204-xona', 18),
            ('205-xona', 20),
            ('301-xona', 30),
            ('302-xona', 24),
          ]),
          'b2' => _rooms('b2', const [
            ('101-xona', 14),
            ('102-xona', 14),
            ('103-xona', 20),
          ]),
          _ => const [],
        },
      ),
  ];

  LessonRules _rules = const LessonRules();

  Map<NotifyEvent, ChannelPrefs> _notifications = {
    for (final e in NotifyEvent.values)
      e: switch (e) {
        NotifyEvent.evaluationPublished ||
        NotifyEvent.announcement => const ChannelPrefs(telegram: false),
        _ => const ChannelPrefs(),
      },
  };

  AcademySettings get settings {
    final branchNames = {for (final b in _branches) b.id: b.name};
    final staff = _store.usersByPhone.values.where((u) => u.role.isStaff);
    return AcademySettings(
      branches: List.unmodifiable(_branches),
      rules: _rules,
      notifications: Map.unmodifiable(_notifications),
      staff: [
        for (final u in staff)
          StaffMember(
            id: u.id,
            name: u.fullName,
            role: u.role,
            branchNames: [for (final id in u.branchIds) ?branchNames[id]],
          ),
      ],
    );
  }

  AcademySettings addBranch(String name, AppUser by) {
    final id = 'b_x${_branches.length}';
    _branches = [..._branches, BranchSetup(id: id, name: name)];
    // Yuqori paneldagi filial tanlagichi ham yangi filialni ko'rsin.
    _store.branches.add(Branch(id: id, name: name));
    _store.audit.record(by, AuditArea.settings, "Filial qo'shdi", name);
    return settings;
  }

  AcademySettings saveRoom(
    String branchId,
    String? roomId,
    String name,
    int capacity,
    AppUser by,
  ) {
    final branch = _branches.firstWhere((b) => b.id == branchId);
    final rooms = roomId == null
        ? [
            ...branch.rooms,
            Room(
              id: '${branchId}_x${branch.rooms.length}',
              name: name,
              capacity: capacity,
            ),
          ]
        : [
            for (final r in branch.rooms)
              r.id == roomId ? r.copyWith(name: name, capacity: capacity) : r,
          ];
    _put(branch.withRooms(rooms));
    _store.audit.record(
      by,
      AuditArea.settings,
      roomId == null ? "Xona qo'shdi" : 'Xonani tahrirladi',
      '${branch.name}, $name',
      details: '$capacity o\'rin',
    );
    return settings;
  }

  AcademySettings setRoomActive(
    String branchId,
    String roomId,
    bool active,
    AppUser by,
  ) {
    final branch = _branches.firstWhere((b) => b.id == branchId);
    final room = branch.rooms.firstWhere((r) => r.id == roomId);
    _put(
      branch.withRooms([
        for (final r in branch.rooms)
          r.id == roomId ? r.copyWith(active: active) : r,
      ]),
    );
    _store.audit.record(
      by,
      AuditArea.settings,
      active ? 'Xonani faollashtirdi' : "Xonani o'chirdi",
      '${branch.name}, ${room.name}',
    );
    return settings;
  }

  void _put(BranchSetup b) =>
      _branches = [for (final x in _branches) x.id == b.id ? b : x];

  AcademySettings saveRules(LessonRules rules, AppUser by) {
    _rules = rules;
    _store.audit.record(
      by,
      AuditArea.settings,
      "Dars qoidalarini o'zgartirdi",
      'Dars qoidalari',
      details:
          'Hisobot ${rules.reportDeadlineHour}:00 gacha, '
          'xabarlar ${rules.firstAlertHours} va ${rules.secondAlertHours} '
          'soat oldin',
    );
    return settings;
  }

  AcademySettings saveNotifications(
    Map<NotifyEvent, ChannelPrefs> prefs,
    AppUser by,
  ) {
    _notifications = {..._notifications, ...prefs};
    _store.audit.record(
      by,
      AuditArea.settings,
      "Bildirishnomalarni o'zgartirdi",
      'Bildirishnoma kanallari',
    );
    return settings;
  }
}
