import 'package:domain/domain.dart';

import 'demo_curricula.dart';
import 'demo_store.dart';

/// Guruhlar: 24 ta faol guruh (boshqaruv panelidagi son), 2 tasida yuqori
/// xavf — AV-03 (davomat 64%, dasturdan orqada) va SIP-19.
final class DemoGroups {
  DemoGroups(this._store, this._curricula);

  final DemoStore _store;
  final DemoCurricula _curricula;

  static const rooms = {
    'b1': ['201-xona', '202-xona', '203-xona', '204-xona', '205-xona'],
    'b2': ['301-xona', '302-xona', '303-xona', '304-xona'],
    'online': ['Onlayn'],
    'b3': ['401-xona', '402-xona'],
  };

  static const _odd = [1, 3, 5];
  static const _even = [2, 4, 6];

  /// Ustoz yuklamasiga qo'shilgan/ayrilgan soatlar (guruh almashganda).
  final _hoursDelta = <String, double>{};

  late final List<AcademicGroup> groups = [
    _g('SIP-24', 'sip', 'u_madina', 'b1', _odd, 9 * 60, '201-xona', 9, 14, .92),
    _g('PE-11', 'pe', 'u_madina', 'b1', _odd, 14 * 60, '204-xona', 11, 14, .90),
    _g(
      'AIF-07',
      'aif',
      'u_madina',
      'online',
      _odd,
      18 * 60 + 30,
      'Onlayn',
      2,
      16,
      .88,
    ),
    _g(
      'AV-03',
      'av',
      'u_madina',
      'b1',
      _even,
      10 * 60,
      '202-xona',
      8,
      12,
      .64,
      lag: 3,
      trend: .16,
    ),
    _g(
      'PE-08',
      'pe',
      'u_rustam',
      'b1',
      _even,
      11 * 60 + 30,
      '203-xona',
      4,
      15,
      .85,
    ),
    _g(
      'PE-14',
      'pe',
      'u_rustam',
      'b1',
      _odd,
      11 * 60,
      '203-xona',
      16,
      13,
      .83,
      version: 'pe_2_0',
    ),
    _g(
      'SIP-20',
      'sip',
      'u_rustam',
      'b1',
      _even,
      17 * 60,
      '205-xona',
      18,
      12,
      .79,
      lag: 2,
      version: 'sip_2_4',
    ),
    _g('PE-17', 'pe', 'u_rustam', 'b1', _odd, 16 * 60, '202-xona', 7, 14, .86),
    _g(
      'AIF-09',
      'aif',
      'u_rustam',
      'online',
      _even,
      19 * 60,
      'Onlayn',
      5,
      18,
      .81,
    ),
    _g(
      'SIP-21',
      'sip',
      'u_kamron',
      'b1',
      _even,
      15 * 60,
      '205-xona',
      13,
      14,
      .76,
    ),
    _g(
      'SIP-23',
      'sip',
      'u_kamron',
      'b2',
      _odd,
      10 * 60,
      '301-xona',
      6,
      12,
      .84,
    ),
    _g('AV-05', 'av', 'u_kamron', 'b2', _even, 11 * 60, '302-xona', 5, 11, .80),
    _g(
      'SIP-22',
      'sip',
      'u_dilnoza',
      'b1',
      _odd,
      11 * 60,
      '201-xona',
      8,
      14,
      .91,
    ),
    _g(
      'PE-12',
      'pe',
      'u_dilnoza',
      'b1',
      _even,
      14 * 60,
      '201-xona',
      11,
      15,
      .89,
    ),
    _g(
      'SIP-19',
      'sip',
      'u_dilnoza',
      'b1',
      _even,
      9 * 60,
      '204-xona',
      20,
      13,
      .68,
      trend: .12,
      version: 'sip_2_4',
    ),
    _g(
      'PE-15',
      'pe',
      'u_dilnoza',
      'b1',
      _odd,
      16 * 60 + 30,
      '203-xona',
      2,
      16,
      .94,
    ),
    _g(
      'AIF-05',
      'aif',
      'u_nilufar_t',
      'b1',
      _odd,
      9 * 60,
      '202-xona',
      10,
      15,
      .87,
    ),
    _g(
      'AIF-08',
      'aif',
      'u_nilufar_t',
      'b1',
      _even,
      14 * 60,
      '203-xona',
      2,
      14,
      .93,
    ),
    _g('AV-04', 'av', 'u_zilola', 'b2', _odd, 11 * 60, '302-xona', 9, 12, .82),
    _g('AV-06', 'av', 'u_zilola', 'b2', _even, 16 * 60, '301-xona', 3, 13, .85),
    _g('PE-16', 'pe', 'u_jasur', 'b1', _odd, 14 * 60, '205-xona', 9, 14, .84),
    _g(
      'AIF-10',
      'aif',
      'u_jasur',
      'online',
      _odd,
      19 * 60,
      'Onlayn',
      4,
      20,
      .78,
    ),
    _g(
      'SIP-25',
      'sip',
      'u_feruza',
      'b2',
      _even,
      10 * 60,
      '303-xona',
      1,
      14,
      .95,
    ),
    _g('PE-13', 'pe', 'u_jasur', 'b1', _even, 18 * 60, '202-xona', 13, 12, .81),
  ];

  AcademicGroup _g(
    String code,
    String courseId,
    String teacherId,
    String branch,
    List<int> days,
    int start,
    String room,
    int done,
    int students,
    double attendance, {
    int lag = 0,
    double trend = 0,
    String? version,
  }) {
    final course = DemoCurricula.course(courseId)!;
    final v = version == null
        ? _curricula.publishedOf(courseId)!
        : _curricula.byId(version)!;
    final slot = WeeklySlot(weekdays: days, startMinute: start);
    final seed = code.codeUnits.fold(3, (a, b) => (a * 17 + b) % 997);
    return AcademicGroup(
      id: 'grp_$code',
      code: code,
      courseId: courseId,
      courseName: course.name,
      teacherId: teacherId,
      teacherName: _store.teachers.byId(teacherId)?.fullName ?? teacherId,
      branchId: branch,
      room: room,
      slot: slot,
      startDate: _startFor(slot, done + lag),
      lessonsDone: done,
      lessonsTotal: v.lessonCount,
      studentCount: students,
      attendance: attendance,
      versionId: v.id,
      versionLabel: v.version,
      attendanceHistory: [
        for (var i = 0; i < 6; i++)
          (((attendance + trend * (5 - i) / 5 + ((seed + i) % 5 - 2) * .008)
                          .clamp(0.4, 1.0)) *
                      100)
                  .roundToDouble() /
              100,
      ]..[5] = attendance,
    );
  }

  /// Jadval bo'yicha [sessions] ta dars shu paytgacha boshlangan bo'lishi
  /// uchun guruh qaysi kuni boshlangan.
  DateTime _startFor(WeeklySlot slot, int sessions) {
    final now = _store.now;
    var day = now.dateOnly;
    var count = 0;
    for (var i = 0; i < 400; i++) {
      if (slot.meetsOn(day) && slot.startOn(day).isBefore(now)) {
        count++;
        if (count >= sessions) return day;
      }
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return day;
  }

  AcademicGroup? byId(String id) => groups.where((g) => g.id == id).firstOrNull;

  AcademicGroup? byCode(String code) =>
      groups.where((g) => g.code == code).firstOrNull;

  /// Ustozning joriy yuklamasi (guruh almashuvlari hisobga olingan).
  Workload? workloadOf(String teacherId) {
    final w = _store.teachers.byId(teacherId)?.workload;
    if (w == null) return null;
    return Workload(
      bookedHours: w.bookedHours + (_hoursDelta[teacherId] ?? 0),
      limitHours: w.limitHours,
    );
  }

  List<GroupTeacherOption> teacherOptions() => [
    for (final t in _store.teachers.teachers)
      if (t.status != TeacherStatus.archived &&
          t.level != TeacherLevel.candidate)
        GroupTeacherOption(
          id: t.id,
          name: t.fullName,
          level: t.level,
          isActive: t.status == TeacherStatus.active,
          branchId: t.branchId,
          groupCount: groups.where((g) => g.teacherId == t.id).length,
          workload:
              workloadOf(t.id) ??
              Workload(bookedHours: 0, limitHours: t.weeklyLimitHours),
        ),
  ];

  GroupFormOptions formOptions() => GroupFormOptions(
    courses: [
      for (final c in DemoCurricula.courses)
        Course(
          id: c.id,
          name: c.name,
          prefix: c.prefix,
          lessonCount: _curricula.publishedOf(c.id)?.lessonCount ?? 0,
          price: c.price,
        ),
    ],
    teachers: teacherOptions(),
    branches: _store.branches,
    rooms: rooms,
  );

  Result<AcademicGroup> create(NewGroup n, AppUser by) {
    if (groups.any((g) => g.code == n.code)) {
      return const Result.err(RuleFailure(AcademicRule.groupCodeTaken));
    }
    final teacher = _store.teachers.byId(n.teacherId);
    final course = DemoCurricula.course(n.courseId);
    final version = _curricula.publishedOf(n.courseId);
    if (teacher == null || course == null || version == null) {
      return const Result.err(NotFoundFailure());
    }
    final g = AcademicGroup(
      id: 'grp_${n.code}',
      code: n.code,
      courseId: course.id,
      courseName: course.name,
      teacherId: teacher.id,
      teacherName: teacher.fullName,
      branchId: n.branchId,
      room: n.room,
      slot: n.slot,
      startDate: n.startDate,
      lessonsDone: 0,
      lessonsTotal: version.lessonCount,
      studentCount: n.studentCount,
      attendance: 1,
      versionId: version.id,
      versionLabel: version.version,
    );
    groups.add(g);
    _addHours(teacher.id, n.slot.weeklyHours);
    _store.audit.record(
      by,
      AuditArea.groups,
      'Guruh yaratdi',
      g.code,
      details: '${course.name}, ${teacher.fullName}',
    );
    return Result.ok(g);
  }

  Result<AcademicGroup> changeTeacher(
    String groupId,
    String teacherId,
    AppUser by,
  ) {
    final i = groups.indexWhere((g) => g.id == groupId);
    final teacher = _store.teachers.byId(teacherId);
    if (i < 0 || teacher == null) return const Result.err(NotFoundFailure());
    final old = groups[i];
    final g = old.copyWith(
      teacherId: teacher.id,
      teacherName: teacher.fullName,
    );
    groups[i] = g;
    _addHours(old.teacherId, -old.slot.weeklyHours);
    _addHours(teacher.id, old.slot.weeklyHours);
    _store.audit.record(
      by,
      AuditArea.groups,
      'Ustozni almashtirdi',
      g.code,
      details: '${old.teacherName} → ${teacher.fullName}',
    );
    _store.teachers.log(
      teacher.id,
      '${g.code} guruhiga biriktirildi',
      '${by.fullName}, oldingi ustoz: ${old.teacherName}',
    );
    return Result.ok(g);
  }

  Result<AcademicGroup> reschedule(
    String groupId,
    WeeklySlot slot,
    String room,
    AppUser by,
  ) {
    final i = groups.indexWhere((g) => g.id == groupId);
    if (i < 0) return const Result.err(NotFoundFailure());
    final old = groups[i];
    final g = old.copyWith(slot: slot, room: room);
    groups[i] = g;
    String fmt(AcademicGroup x) =>
        '${x.slot.weekdays.map((d) => _days[d - 1]).join(', ')} '
        '${_hhmm(x.slot.startMinute)}, ${x.room}';
    _store.audit.record(
      by,
      AuditArea.groups,
      "Jadvalni o'zgartirdi",
      g.code,
      details: '${fmt(old)} → ${fmt(g)}',
    );
    return Result.ok(g);
  }

  void _addHours(String teacherId, double h) =>
      _hoursDelta[teacherId] = (_hoursDelta[teacherId] ?? 0) + h;

  static const _days = ['Du', 'Se', 'Cho', 'Pa', 'Ju', 'Sha', 'Ya'];

  static String _hhmm(int m) =>
      '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}
