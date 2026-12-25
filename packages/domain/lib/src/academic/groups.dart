import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../lessons/lesson.dart';
import '../organization/branch.dart';
import '../organization/teacher_level.dart';
import '../performance/performance.dart';
import '../teachers/teacher_profile.dart';
import 'academic_rules.dart';
import 'curriculum.dart';

/// Guruhning haftalik jadvali: "Du, Cho, Ju 09:00", har dars 90 daqiqa.
final class WeeklySlot extends Equatable {
  const WeeklySlot({
    required this.weekdays,
    required this.startMinute,
    this.durationMinutes = 90,
  });

  /// 1 — dushanba … 7 — yakshanba, o'sish tartibida.
  final List<int> weekdays;

  /// Kun boshidan daqiqalar: 09:00 → 540.
  final int startMinute;
  final int durationMinutes;

  /// Darslar 08:00 dan 21:30 gacha bo'ladi.
  static const earliest = 8 * 60;
  static const latestEnd = 21 * 60 + 30;

  int get endMinute => startMinute + durationMinutes;

  /// Haftalik dars soati: 3 × 1,5 = 4,5.
  double get weeklyHours => weekdays.length * durationMinutes / 60;

  bool get withinDay => startMinute >= earliest && endMinute <= latestEnd;

  bool meetsOn(DateTime day) =>
      weekdays.contains(day.weekday) && day.weekday != DateTime.sunday;

  /// Bir kunda va vaqtda kesishadi.
  bool overlaps(WeeklySlot o) =>
      weekdays.any(o.weekdays.contains) &&
      startMinute < o.endMinute &&
      o.startMinute < endMinute;

  DateTime startOn(DateTime day) =>
      DateTime(day.year, day.month, day.day, 0, startMinute);

  /// [from] (kiradi) va [to] (kirmaydi) oralig'ida boshlanadigan darslar soni.
  int sessionsBetween(DateTime from, DateTime to) {
    var n = 0;
    for (
      var d = from.dateOnly;
      !d.isAfter(to);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      if (!meetsOn(d)) continue;
      final s = startOn(d);
      if (!s.isBefore(from) && s.isBefore(to)) n++;
    }
    return n;
  }

  @override
  List<Object?> get props => [weekdays, startMinute, durationMinutes];
}

final class AcademicGroup extends Equatable {
  const AcademicGroup({
    required this.id,
    required this.code,
    required this.courseId,
    required this.courseName,
    required this.teacherId,
    required this.teacherName,
    required this.branchId,
    required this.room,
    required this.slot,
    required this.startDate,
    required this.lessonsDone,
    required this.lessonsTotal,
    required this.studentCount,
    required this.attendance,
    required this.versionId,
    required this.versionLabel,
    this.attendanceHistory = const [],
  });

  final String id;

  /// "PE-11".
  final String code;
  final String courseId;
  final String courseName;
  final String teacherId;
  final String teacherName;
  final String branchId;

  /// "204-xona" yoki "Onlayn".
  final String room;
  final WeeklySlot slot;
  final DateTime startDate;

  /// Boshlangan (o'tilgan yoki ketayotgan) darslar.
  final int lessonsDone;
  final int lessonsTotal;
  final int studentCount;

  /// Oxirgi 4 hafta davomati, 0..1.
  final double attendance;

  /// Oxirgi haftalar davomati, eskisidan yangisiga.
  final List<double> attendanceHistory;

  /// Guruh boshlagan dastur versiyasi — keyingi versiyalar unga ta'sir qilmaydi.
  final String versionId;
  final String versionLabel;

  bool get isOnline => room.toLowerCase() == 'onlayn';
  bool get isFinished => lessonsDone >= lessonsTotal;
  double get progress => lessonsTotal == 0 ? 0 : lessonsDone / lessonsTotal;

  GroupAssessment assess(DateTime now) => GroupAssessment.of(this, now);

  AcademicGroup copyWith({
    String? teacherId,
    String? teacherName,
    String? room,
    WeeklySlot? slot,
  }) => AcademicGroup(
    id: id,
    code: code,
    courseId: courseId,
    courseName: courseName,
    teacherId: teacherId ?? this.teacherId,
    teacherName: teacherName ?? this.teacherName,
    branchId: branchId,
    room: room ?? this.room,
    slot: slot ?? this.slot,
    startDate: startDate,
    lessonsDone: lessonsDone,
    lessonsTotal: lessonsTotal,
    studentCount: studentCount,
    attendance: attendance,
    versionId: versionId,
    versionLabel: versionLabel,
    attendanceHistory: attendanceHistory,
  );

  @override
  List<Object?> get props => [
    id,
    code,
    courseId,
    courseName,
    teacherId,
    teacherName,
    branchId,
    room,
    slot,
    startDate,
    lessonsDone,
    lessonsTotal,
    studentCount,
    attendance,
    versionId,
    versionLabel,
    attendanceHistory,
  ];
}

enum RiskReasonKind { lowAttendance, behindPlan }

/// Xavf sababi: "Davomat 64%" yoki "Dasturdan 3 dars orqada".
final class RiskReason extends Equatable {
  const RiskReason(this.kind, this.risk, {this.attendance, this.lag});

  final RiskReasonKind kind;
  final GroupRisk risk;
  final double? attendance;
  final int? lag;

  @override
  List<Object?> get props => [kind, risk, attendance, lag];
}

/// Guruh xavfi qoidalar bilan hisoblanadi — qo'lda qo'yilmaydi.
final class GroupAssessment extends Equatable {
  const GroupAssessment({
    required this.risk,
    required this.reasons,
    required this.expectedDone,
  });

  /// Davomat: 70% dan past — yuqori, 80% dan past — o'rta xavf.
  static const highAttendance = 0.70;
  static const mediumAttendance = 0.80;

  /// Rejadan orqada qolish: 3 dars — yuqori, 2 dars — o'rta xavf.
  static const highLag = 3;
  static const mediumLag = 2;

  final GroupRisk risk;
  final List<RiskReason> reasons;

  /// Jadval bo'yicha shu paytgacha boshlanishi kerak bo'lgan darslar.
  final int expectedDone;

  static GroupAssessment of(AcademicGroup g, DateTime now) {
    final expected = math.min(
      g.lessonsTotal,
      g.slot.sessionsBetween(g.startDate, now),
    );
    final lag = expected - g.lessonsDone;
    final reasons = [
      if (g.attendance < highAttendance)
        RiskReason(
          RiskReasonKind.lowAttendance,
          GroupRisk.high,
          attendance: g.attendance,
        )
      else if (g.attendance < mediumAttendance)
        RiskReason(
          RiskReasonKind.lowAttendance,
          GroupRisk.medium,
          attendance: g.attendance,
        ),
      if (lag >= highLag)
        RiskReason(RiskReasonKind.behindPlan, GroupRisk.high, lag: lag)
      else if (lag >= mediumLag)
        RiskReason(RiskReasonKind.behindPlan, GroupRisk.medium, lag: lag),
    ];
    final risk = reasons.any((r) => r.risk == GroupRisk.high)
        ? GroupRisk.high
        : reasons.isEmpty
        ? GroupRisk.low
        : GroupRisk.medium;
    return GroupAssessment(
      risk: risk,
      reasons: reasons,
      expectedDone: expected,
    );
  }

  @override
  List<Object?> get props => [risk, reasons, expectedDone];
}

/// Ustoz tanlash uchun: darajasi, yuklamasi va hozirgi guruhlari soni.
final class GroupTeacherOption extends Equatable {
  const GroupTeacherOption({
    required this.id,
    required this.name,
    required this.level,
    required this.isActive,
    required this.branchId,
    required this.groupCount,
    this.workload,
  });

  final String id;
  final String name;
  final TeacherLevel level;
  final bool isActive;
  final String branchId;
  final int groupCount;
  final Workload? workload;

  @override
  List<Object?> get props => [
    id,
    name,
    level,
    isActive,
    branchId,
    groupCount,
    workload,
  ];
}

/// Guruh formasi uchun tanlovlar.
final class GroupFormOptions extends Equatable {
  const GroupFormOptions({
    required this.courses,
    required this.teachers,
    required this.branches,
    required this.rooms,
  });

  final List<Course> courses;
  final List<GroupTeacherOption> teachers;
  final List<Branch> branches;

  /// Filial id → xonalar.
  final Map<String, List<String>> rooms;

  GroupTeacherOption? teacher(String? id) =>
      teachers.where((t) => t.id == id).firstOrNull;

  @override
  List<Object?> get props => [courses, teachers, branches, rooms];
}

/// Ro'yxat sahifasi: guruhlar va bugun o'rinbosar kutayotganlari.
final class GroupsOverview extends Equatable {
  const GroupsOverview({
    required this.groups,
    this.awaitingSubstitute = const {},
  });

  final List<AcademicGroup> groups;

  /// Bugun darsi "O'rinbosar kerak" holatidagi guruh id'lari.
  final Set<String> awaitingSubstitute;

  @override
  List<Object?> get props => [groups, awaitingSubstitute];
}

final class GroupDetail extends Equatable {
  const GroupDetail({
    required this.group,
    required this.upcoming,
    this.teacher,
  });

  final AcademicGroup group;

  /// Keyingi darslar, vaqt bo'yicha.
  final List<Lesson> upcoming;
  final GroupTeacherOption? teacher;

  @override
  List<Object?> get props => [group, upcoming, teacher];
}

/// Ro'yxat filtri. Qidiruv guruh kodi yoki ustoz ismi bo'yicha.
final class GroupFilter extends Equatable {
  const GroupFilter({
    this.query = '',
    this.courseId,
    this.risk,
    this.teacherId,
    this.branchId,
  });

  final String query;
  final String? courseId;
  final GroupRisk? risk;
  final String? teacherId;

  /// Yuqori paneldagi filial. [isEmpty] ga kirmaydi.
  final String? branchId;

  bool get isEmpty =>
      query.trim().isEmpty &&
      courseId == null &&
      risk == null &&
      teacherId == null;

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp('[ʻʼ‘’`\']'), "'");

  bool matches(AcademicGroup g, DateTime now) {
    if (branchId != null && g.branchId != branchId) return false;
    if (courseId != null && g.courseId != courseId) return false;
    if (teacherId != null && g.teacherId != teacherId) return false;
    if (risk != null && g.assess(now).risk != risk) return false;
    final q = _norm(query.trim());
    if (q.isEmpty) return true;
    return _norm(g.code).contains(q) || _norm(g.teacherName).contains(q);
  }

  List<AcademicGroup> apply(Iterable<AcademicGroup> all, DateTime now) =>
      all.where((g) => matches(g, now)).toList();

  GroupFilter cleared() => GroupFilter(branchId: branchId);

  GroupFilter copyWith({
    String? query,
    String? Function()? courseId,
    GroupRisk? Function()? risk,
    String? Function()? teacherId,
    String? Function()? branchId,
  }) => GroupFilter(
    query: query ?? this.query,
    courseId: courseId != null ? courseId() : this.courseId,
    risk: risk != null ? risk() : this.risk,
    teacherId: teacherId != null ? teacherId() : this.teacherId,
    branchId: branchId != null ? branchId() : this.branchId,
  );

  @override
  List<Object?> get props => [query, courseId, risk, teacherId, branchId];
}

/// Guruh, ustoz va xona qoidalari — sof funksiyalar, server ham shularni
/// qayta tekshiradi.
abstract final class GroupRules {
  /// Ustozni guruhga biriktirish mumkinmi. [excludeGroupId] — o'zgartirilayotgan
  /// guruh (o'z jadvali bilan "band" hisoblanmaydi).
  static AcademicRule? teacher({
    required GroupTeacherOption teacher,
    required WeeklySlot slot,
    required Iterable<AcademicGroup> groups,
    String? excludeGroupId,
  }) {
    if (!teacher.isActive) return AcademicRule.teacherInactive;
    final own = groups.where(
      (g) => g.teacherId == teacher.id && g.id != excludeGroupId,
    );
    if (own.length >= teacher.level.maxGroups) {
      return AcademicRule.teacherAtGroupLimit;
    }
    final w = teacher.workload;
    if (w != null &&
        Workload(
              bookedHours: w.bookedHours + slot.weeklyHours,
              limitHours: w.limitHours,
            ).level ==
            WorkloadLevel.over) {
      return AcademicRule.teacherOverloaded;
    }
    if (own.any((g) => g.slot.overlaps(slot))) return AcademicRule.teacherBusy;
    return null;
  }

  /// Xona shu vaqtda bo'shmi. Onlayn dars xona band qilmaydi.
  static AcademicGroup? roomClash({
    required String room,
    required String branchId,
    required WeeklySlot slot,
    required Iterable<AcademicGroup> groups,
    String? excludeGroupId,
  }) {
    if (room.toLowerCase() == 'onlayn') return null;
    return groups
        .where(
          (g) =>
              g.id != excludeGroupId &&
              g.branchId == branchId &&
              g.room == room &&
              g.slot.overlaps(slot),
        )
        .firstOrNull;
  }

  static final codePattern = RegExp(r'^[A-Z]{2,4}-\d{1,3}$');
}

/// Yangi guruh formasi.
final class GroupDraft {
  const GroupDraft({
    this.code = '',
    this.courseId,
    this.teacherId,
    this.branchId,
    this.room,
    this.weekdays = const [],
    this.startMinute,
    this.startDate,
    this.studentCount = 0,
  });

  final String code;
  final String? courseId;
  final String? teacherId;
  final String? branchId;
  final String? room;
  final List<int> weekdays;
  final int? startMinute;
  final DateTime? startDate;
  final int studentCount;

  GroupDraft copyWith({
    String? code,
    String? courseId,
    String? teacherId,
    String? branchId,
    String? Function()? room,
    List<int>? weekdays,
    int? startMinute,
    DateTime? startDate,
    int? studentCount,
  }) => GroupDraft(
    code: code ?? this.code,
    courseId: courseId ?? this.courseId,
    teacherId: teacherId ?? this.teacherId,
    branchId: branchId ?? this.branchId,
    room: room != null ? room() : this.room,
    weekdays: weekdays ?? this.weekdays,
    startMinute: startMinute ?? this.startMinute,
    startDate: startDate ?? this.startDate,
    studentCount: studentCount ?? this.studentCount,
  );
}

/// Tekshirilgan, saqlashga tayyor guruh.
final class NewGroup extends Equatable {
  const NewGroup({
    required this.code,
    required this.courseId,
    required this.teacherId,
    required this.branchId,
    required this.room,
    required this.slot,
    required this.startDate,
    required this.studentCount,
  });

  final String code;
  final String courseId;
  final String teacherId;
  final String branchId;
  final String room;
  final WeeklySlot slot;
  final DateTime startDate;
  final int studentCount;

  @override
  List<Object?> get props => [
    code,
    courseId,
    teacherId,
    branchId,
    room,
    slot,
    startDate,
    studentCount,
  ];
}

abstract interface class GroupRepository {
  Future<Result<GroupsOverview>> groups();
  Future<Result<GroupDetail>> group(String id);
  Future<Result<GroupFormOptions>> formOptions();
  Future<Result<AcademicGroup>> create(NewGroup group, {required AppUser by});
  Future<Result<AcademicGroup>> changeTeacher(
    String groupId,
    String teacherId, {
    required AppUser by,
  });
  Future<Result<AcademicGroup>> reschedule(
    String groupId, {
    required WeeklySlot slot,
    required String room,
    required AppUser by,
  });
}

final class GetGroups {
  const GetGroups(this._repo);
  final GroupRepository _repo;

  Future<Result<GroupsOverview>> call() => _repo.groups();
}

final class GetGroupDetail {
  const GetGroupDetail(this._repo);
  final GroupRepository _repo;

  Future<Result<GroupDetail>> call(String id) => _repo.group(id);
}

final class GetGroupFormOptions {
  const GetGroupFormOptions(this._repo);
  final GroupRepository _repo;

  Future<Result<GroupFormOptions>> call() => _repo.formOptions();
}

/// Guruh yaratish (o'quv ishlari menejeri).
final class CreateGroup {
  const CreateGroup(this._repo, this._clock);
  final GroupRepository _repo;
  final Clock _clock;

  static const codeField = 'groupCode';
  static const courseField = 'groupCourse';
  static const teacherField = 'groupTeacher';
  static const branchField = 'groupBranch';
  static const roomField = 'groupRoom';
  static const daysField = 'groupDays';
  static const timeField = 'groupTime';
  static const startField = 'groupStart';
  static const studentsField = 'groupStudents';
  static const studentsRange = (min: 5, max: 30);

  Map<String, ValidationReason> validate(GroupDraft d) {
    final e = <String, ValidationReason>{};
    final code = d.code.trim().toUpperCase();
    if (code.isEmpty) {
      e[codeField] = ValidationReason.empty;
    } else if (!GroupRules.codePattern.hasMatch(code)) {
      e[codeField] = ValidationReason.invalidFormat;
    }
    if (d.courseId == null) e[courseField] = ValidationReason.empty;
    if (d.teacherId == null) e[teacherField] = ValidationReason.empty;
    if (d.branchId == null) e[branchField] = ValidationReason.empty;
    if (d.room == null || d.room!.trim().isEmpty) {
      e[roomField] = ValidationReason.empty;
    }
    if (d.weekdays.isEmpty) e[daysField] = ValidationReason.empty;
    final t = d.startMinute;
    if (t == null) {
      e[timeField] = ValidationReason.empty;
    } else if (!WeeklySlot(weekdays: const [1], startMinute: t).withinDay) {
      e[timeField] = ValidationReason.invalidFormat;
    }
    final start = d.startDate;
    if (start == null) {
      e[startField] = ValidationReason.empty;
    } else if (start.dateOnly.isBefore(_clock.now().dateOnly)) {
      e[startField] = ValidationReason.inPast;
    }
    if (d.studentCount < studentsRange.min ||
        d.studentCount > studentsRange.max) {
      e[studentsField] = ValidationReason.invalidFormat;
    }
    return e;
  }

  Future<Result<AcademicGroup>> call(
    GroupDraft d, {
    required AppUser by,
    required GroupFormOptions options,
    required List<AcademicGroup> groups,
  }) async {
    if (!by.role.canManageGroups) {
      return const Result.err(PermissionDeniedFailure());
    }
    final errors = validate(d);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final code = d.code.trim().toUpperCase();
    if (groups.any((g) => g.code == code)) {
      return const Result.err(RuleFailure(AcademicRule.groupCodeTaken));
    }
    final slot = WeeklySlot(
      weekdays: [...d.weekdays]..sort(),
      startMinute: d.startMinute!,
    );
    final teacher = options.teacher(d.teacherId);
    if (teacher == null) return const Result.err(NotFoundFailure());
    if (GroupRules.teacher(teacher: teacher, slot: slot, groups: groups)
        case final rule?) {
      return Result.err(RuleFailure(rule));
    }
    if (GroupRules.roomClash(
          room: d.room!.trim(),
          branchId: d.branchId!,
          slot: slot,
          groups: groups,
        ) !=
        null) {
      return const Result.err(RuleFailure(AcademicRule.roomBusy));
    }
    return _repo.create(
      NewGroup(
        code: code,
        courseId: d.courseId!,
        teacherId: teacher.id,
        branchId: d.branchId!,
        room: d.room!.trim(),
        slot: slot,
        startDate: d.startDate!.dateOnly,
        studentCount: d.studentCount,
      ),
      by: by,
    );
  }
}

/// Guruh ustozini almashtirish: daraja limiti, yuklama va bandlik tekshiriladi.
final class ChangeGroupTeacher {
  const ChangeGroupTeacher(this._repo);
  final GroupRepository _repo;

  Future<Result<AcademicGroup>> call(
    AcademicGroup group,
    GroupTeacherOption teacher, {
    required AppUser by,
    required List<AcademicGroup> groups,
  }) async {
    if (!by.role.canManageGroups) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (teacher.id == group.teacherId) {
      return const Result.err(RuleFailure(AcademicRule.sameTeacher));
    }
    if (GroupRules.teacher(
          teacher: teacher,
          slot: group.slot,
          groups: groups,
          excludeGroupId: group.id,
        )
        case final rule?) {
      return Result.err(RuleFailure(rule));
    }
    return _repo.changeTeacher(group.id, teacher.id, by: by);
  }
}

/// Guruh jadvali yoki xonasini o'zgartirish.
final class RescheduleGroup {
  const RescheduleGroup(this._repo);
  final GroupRepository _repo;

  static const daysField = CreateGroup.daysField;
  static const timeField = CreateGroup.timeField;
  static const roomField = CreateGroup.roomField;

  Future<Result<AcademicGroup>> call(
    AcademicGroup group, {
    required List<int> weekdays,
    required int startMinute,
    required String room,
    required AppUser by,
    required List<AcademicGroup> groups,
  }) async {
    if (!by.role.canManageGroups) {
      return const Result.err(PermissionDeniedFailure());
    }
    final slot = WeeklySlot(
      weekdays: [...weekdays]..sort(),
      startMinute: startMinute,
      durationMinutes: group.slot.durationMinutes,
    );
    final errors = {
      if (weekdays.isEmpty) daysField: ValidationReason.empty,
      if (!slot.withinDay) timeField: ValidationReason.invalidFormat,
      if (room.trim().isEmpty) roomField: ValidationReason.empty,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    if (GroupRules.roomClash(
          room: room.trim(),
          branchId: group.branchId,
          slot: slot,
          groups: groups,
          excludeGroupId: group.id,
        ) !=
        null) {
      return const Result.err(RuleFailure(AcademicRule.roomBusy));
    }
    final busy = groups.any(
      (g) =>
          g.id != group.id &&
          g.teacherId == group.teacherId &&
          g.slot.overlaps(slot),
    );
    if (busy) return const Result.err(RuleFailure(AcademicRule.teacherBusy));
    return _repo.reschedule(group.id, slot: slot, room: room.trim(), by: by);
  }
}
