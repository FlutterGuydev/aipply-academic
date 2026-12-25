import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../auth/phone_number.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../organization/branch.dart';
import '../organization/teacher_level.dart';
import 'teacher.dart';
import 'teacher_profile.dart';
import 'teacher_records.dart';

/// Formadan kelgan, hali tekshirilmagan nomzod ma'lumoti.
final class CandidateDraft extends Equatable {
  const CandidateDraft({
    this.firstName = '',
    this.lastName = '',
    this.phone = '',
    this.branchId,
    this.direction,
    this.mentorId,
    this.startDate,
  });

  final String firstName;
  final String lastName;
  final String phone;
  final String? branchId;
  final String? direction;
  final String? mentorId;
  final DateTime? startDate;

  @override
  List<Object?> get props => [
    firstName,
    lastName,
    phone,
    branchId,
    direction,
    mentorId,
    startDate,
  ];
}

/// Tekshiruvdan o'tgan nomzod — repository faqat shuni qabul qiladi.
final class NewCandidate extends Equatable {
  const NewCandidate({
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.branchId,
    required this.direction,
    required this.startDate,
    this.mentorId,
  });

  final String firstName;
  final String lastName;
  final PhoneNumber phone;
  final String branchId;
  final String direction;
  final String? mentorId;
  final DateTime startDate;

  @override
  List<Object?> get props => [
    firstName,
    lastName,
    phone,
    branchId,
    direction,
    mentorId,
    startDate,
  ];
}

/// "Profilni tahrirlash" formasi. Daraja bu yerda yo'q: u faqat ariza va
/// rahbar qarori bilan o'zgaradi.
final class ProfileChanges extends Equatable {
  const ProfileChanges({
    required this.firstName,
    required this.lastName,
    required this.branchId,
    required this.directions,
    required this.mentorId,
    required this.weeklyLimitHours,
    required this.status,
  });

  factory ProfileChanges.of(TeacherSummary t) => ProfileChanges(
    firstName: t.firstName,
    lastName: t.lastName,
    branchId: t.branchId,
    directions: t.directions,
    mentorId: t.mentorId,
    weeklyLimitHours: t.weeklyLimitHours,
    status: t.status,
  );

  final String firstName;
  final String lastName;
  final String branchId;
  final List<String> directions;
  final String? mentorId;
  final double weeklyLimitHours;
  final TeacherStatus status;

  ProfileChanges copyWith({
    String? firstName,
    String? lastName,
    String? branchId,
    List<String>? directions,
    String? Function()? mentorId,
    double? weeklyLimitHours,
    TeacherStatus? status,
  }) => ProfileChanges(
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    branchId: branchId ?? this.branchId,
    directions: directions ?? this.directions,
    mentorId: mentorId != null ? mentorId() : this.mentorId,
    weeklyLimitHours: weeklyLimitHours ?? this.weeklyLimitHours,
    status: status ?? this.status,
  );

  @override
  List<Object?> get props => [
    firstName,
    lastName,
    branchId,
    directions,
    mentorId,
    weeklyLimitHours,
    status,
  ];
}

abstract interface class TeacherRepository {
  Future<Result<List<TeacherSummary>>> teachers();
  Future<Result<TeacherProfile>> profile(String teacherId);

  /// Yo'nalishlar ro'yxati: "Prompt Engineering", "AI asoslari", …
  Future<Result<List<String>>> directions();

  /// Telefon raqami takrorlansa — [AlreadyExistsFailure] (mavjud ustoz id'si bilan).
  Future<Result<TeacherSummary>> addCandidate(
    NewCandidate candidate, {
    required AppUser by,
  });

  /// [requestedLimitHours] — chegarani o'zgartirish so'rovi: darhol qo'llanmaydi,
  /// akademik rahbar tasdig'iga yuboriladi. O'zgarish faoliyat tarixiga yoziladi.
  Future<Result<TeacherSummary>> updateProfile(
    String teacherId,
    ProfileChanges changes, {
    double? requestedLimitHours,
    required AppUser by,
  });
}

/// Profil bo'limlari uchun yozuvlar (ISP: ro'yxatdan alohida).
abstract interface class TeacherRecordsRepository {
  Future<Result<WorkloadBreakdown>> workload(String teacherId);
  Future<Result<KpiReport>> kpi(String teacherId);
  Future<Result<List<LessonEvaluation>>> evaluations(String teacherId);
  Future<Result<DevelopmentPlan>> developmentPlan(String teacherId);
  Future<Result<List<LevelMilestone>>> levelHistory(String teacherId);
  Future<Result<List<ActivityRecord>>> activity(
    String teacherId, {
    required DateTime since,
  });
}

// ---------------------------------------------------------------- use case

/// Ro'yxat manba tartibida; arxivdagilar oxirida.
final class GetTeachers {
  const GetTeachers(this._repo);
  final TeacherRepository _repo;

  Future<Result<List<TeacherSummary>>> call() async =>
      (await _repo.teachers()).map(
        (list) => [
          ...list.where((t) => t.status != TeacherStatus.archived),
          ...list.where((t) => t.status == TeacherStatus.archived),
        ],
      );
}

final class GetTeacherProfile {
  const GetTeacherProfile(this._repo);
  final TeacherRepository _repo;

  Future<Result<TeacherProfile>> call(String teacherId) =>
      _repo.profile(teacherId);
}

/// Mentor tanlovidagi variant: "Dilnoza Rahimova — hozir 1 nomzodi bor".
final class MentorOption extends Equatable {
  const MentorOption({
    required this.id,
    required this.name,
    required this.candidateCount,
  });

  final String id;
  final String name;
  final int candidateCount;

  @override
  List<Object?> get props => [id, name, candidateCount];
}

final class TeacherFormOptions extends Equatable {
  const TeacherFormOptions({
    required this.branches,
    required this.directions,
    required this.mentors,
  });

  final List<Branch> branches;
  final List<String> directions;
  final List<MentorOption> mentors;

  @override
  List<Object?> get props => [branches, directions, mentors];
}

/// Forma tanlovlari. Mentor — faol, kamida "Master" darajasidagi ustoz.
final class GetTeacherFormOptions {
  const GetTeacherFormOptions(this._teachers, this._branches);

  final TeacherRepository _teachers;
  final BranchRepository _branches;

  static const mentorMinLevel = TeacherLevel.master;

  Future<Result<TeacherFormOptions>> call() async {
    final (t, b, d) = await (
      _teachers.teachers(),
      _branches.branches(),
      _teachers.directions(),
    ).wait;
    final failure = t.failureOrNull ?? b.failureOrNull ?? d.failureOrNull;
    if (failure != null) return Result.err(failure);
    final all = t.valueOrNull!;
    return Result.ok(
      TeacherFormOptions(
        branches: b.valueOrNull!,
        directions: d.valueOrNull!,
        mentors: mentorsFrom(all),
      ),
    );
  }

  static List<MentorOption> mentorsFrom(List<TeacherSummary> all) => [
    for (final m in all)
      if (m.status == TeacherStatus.active &&
          m.level.rank >= mentorMinLevel.rank)
        MentorOption(
          id: m.id,
          name: m.fullName,
          candidateCount: all
              .where(
                (c) =>
                    c.mentorId == m.id && c.status == TeacherStatus.onboarding,
              )
              .length,
        ),
  ];
}

/// Nomzod qo'shish (Qator 2, 3–4-ekran). Saqlangach onbording dasturi ochiladi.
final class AddCandidate {
  const AddCandidate(this._repo, this._clock);

  final TeacherRepository _repo;
  final Clock _clock;

  static const firstNameField = 'firstName';
  static const lastNameField = 'lastName';
  static const phoneField = PhoneNumber.fieldName;
  static const branchField = 'branch';
  static const directionField = 'direction';
  static const startDateField = 'startDate';

  /// Onbording dasturi davomiyligi.
  static const programDays = 14;

  /// Maydon → xato. Bo'sh bo'lsa — forma to'g'ri.
  Map<String, ValidationReason> validate(CandidateDraft d) {
    final errors = <String, ValidationReason>{};
    if (d.firstName.trim().isEmpty) {
      errors[firstNameField] = ValidationReason.empty;
    }
    if (d.lastName.trim().isEmpty) {
      errors[lastNameField] = ValidationReason.empty;
    }
    if (PhoneNumber.parse(d.phone).failureOrNull case ValidationFailure(
      :final reason,
    )) {
      errors[phoneField] = reason;
    }
    if (d.branchId == null) errors[branchField] = ValidationReason.empty;
    if (d.direction == null) errors[directionField] = ValidationReason.empty;
    final start = d.startDate;
    if (start == null) {
      errors[startDateField] = ValidationReason.empty;
    } else if (start.dateOnly.isBefore(_clock.now().dateOnly)) {
      errors[startDateField] = ValidationReason.inPast;
    }
    return errors;
  }

  Future<Result<TeacherSummary>> call(
    CandidateDraft d, {
    required AppUser by,
  }) async {
    if (!by.role.canManageTeachers) {
      return const Result.err(PermissionDeniedFailure());
    }
    final errors = validate(d);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.addCandidate(
      NewCandidate(
        firstName: d.firstName.trim(),
        lastName: d.lastName.trim(),
        phone: PhoneNumber.parse(d.phone).valueOrNull!,
        branchId: d.branchId!,
        direction: d.direction!,
        mentorId: d.mentorId,
        startDate: d.startDate!.dateOnly,
      ),
      by: by,
    );
  }
}

final class ProfileUpdate extends Equatable {
  const ProfileUpdate({
    required this.teacher,
    required this.limitPendingApproval,
  });

  final TeacherSummary teacher;

  /// Haftalik chegara darhol o'zgarmadi — akademik rahbar tasdig'ini kutadi.
  final bool limitPendingApproval;

  @override
  List<Object?> get props => [teacher, limitPendingApproval];
}

/// Profilni tahrirlash (Qator 2, 12-ekran).
final class UpdateTeacherProfile {
  const UpdateTeacherProfile(this._repo);
  final TeacherRepository _repo;

  static const firstNameField = AddCandidate.firstNameField;
  static const lastNameField = AddCandidate.lastNameField;
  static const directionsField = 'directions';
  static const weeklyLimitField = 'weeklyLimit';

  /// Haftalik chegara chegaralari, soat.
  static const minLimit = 4.0;
  static const maxLimit = 60.0;

  Map<String, ValidationReason> validate(ProfileChanges c) => {
    if (c.firstName.trim().isEmpty) firstNameField: ValidationReason.empty,
    if (c.lastName.trim().isEmpty) lastNameField: ValidationReason.empty,
    if (c.directions.isEmpty) directionsField: ValidationReason.empty,
    if (c.weeklyLimitHours < minLimit || c.weeklyLimitHours > maxLimit)
      weeklyLimitField: ValidationReason.invalidFormat,
  };

  Future<Result<ProfileUpdate>> call(
    TeacherSummary current,
    ProfileChanges changes, {
    required AppUser by,
  }) async {
    if (!by.role.canManageTeachers) {
      return const Result.err(PermissionDeniedFailure());
    }
    // "Moslashuvda" holati faqat onbording orqali o'zgaradi.
    final fromOnboarding = current.status == TeacherStatus.onboarding;
    final toOnboarding = changes.status == TeacherStatus.onboarding;
    if (fromOnboarding != toOnboarding) {
      return Result.err(
        InvalidTransitionFailure(current.status, changes.status),
      );
    }
    final errors = validate(changes);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));

    final limitChanged = changes.weeklyLimitHours != current.weeklyLimitHours;
    final r = await _repo.updateProfile(
      current.id,
      changes.copyWith(
        firstName: changes.firstName.trim(),
        lastName: changes.lastName.trim(),
        // Chegara tasdiqqacha eskicha qoladi.
        weeklyLimitHours: current.weeklyLimitHours,
      ),
      requestedLimitHours: limitChanged ? changes.weeklyLimitHours : null,
      by: by,
    );
    return r.map(
      (t) => ProfileUpdate(teacher: t, limitPendingApproval: limitChanged),
    );
  }
}

final class GetTeacherWorkload {
  const GetTeacherWorkload(this._repo);
  final TeacherRecordsRepository _repo;

  /// Darslar hafta kuni va vaqt bo'yicha tartiblangan.
  Future<Result<WorkloadBreakdown>> call(String teacherId) async =>
      (await _repo.workload(teacherId)).map(
        (w) => WorkloadBreakdown(
          workload: w.workload,
          parts: w.parts,
          history: [...w.history]
            ..sort((a, b) => a.weekStart.compareTo(b.weekStart)),
          lessons: [...w.lessons]
            ..sort(
              (a, b) => a.weekday != b.weekday
                  ? a.weekday.compareTo(b.weekday)
                  : a.startMinute.compareTo(b.startMinute),
            ),
        ),
      );
}

final class GetTeacherKpi {
  const GetTeacherKpi(this._repo);
  final TeacherRecordsRepository _repo;

  Future<Result<KpiReport>> call(String teacherId) => _repo.kpi(teacherId);
}

final class GetTeacherEvaluations {
  const GetTeacherEvaluations(this._repo);
  final TeacherRecordsRepository _repo;

  /// Eng yangisi tepada.
  Future<Result<List<LessonEvaluation>>> call(String teacherId) async =>
      (await _repo.evaluations(teacherId))
          .map((l) => [...l]..sort((a, b) => b.date.compareTo(a.date)));
}

final class GetDevelopmentPlan {
  const GetDevelopmentPlan(this._repo);
  final TeacherRecordsRepository _repo;

  /// Maqsadlar muddati bo'yicha.
  Future<Result<DevelopmentPlan>> call(String teacherId) async =>
      (await _repo.developmentPlan(teacherId)).map(
        (p) => DevelopmentPlan(
          year: p.year,
          quarter: p.quarter,
          goals: [...p.goals]..sort((a, b) => a.dueDate.compareTo(b.dueDate)),
          mentorName: p.mentorName,
          mentorNote: p.mentorNote,
          nextMeeting: p.nextMeeting,
        ),
      );
}

final class GetLevelPath {
  const GetLevelPath(this._repo);
  final TeacherRecordsRepository _repo;

  Future<Result<List<LevelStep>>> call(TeacherProfile profile) async =>
      (await _repo.levelHistory(profile.id)).map(
        (milestones) => LevelPath.build(
          current: profile.summary.level,
          milestones: milestones,
          application: profile.application,
        ),
      );
}

final class GetTeacherActivity {
  const GetTeacherActivity(this._repo, this._clock);
  final TeacherRecordsRepository _repo;
  final Clock _clock;

  /// Tanlangan davr ichidagi yozuvlar, eng yangisi tepada.
  Future<Result<List<ActivityRecord>>> call(
    String teacherId,
    ActivityPeriod period,
  ) async {
    final since = _clock.now().subtract(Duration(days: period.days));
    return (await _repo.activity(teacherId, since: since)).map(
      (l) =>
          l.where((a) => !a.at.isBefore(since)).toList()
            ..sort((a, b) => b.at.compareTo(a.at)),
    );
  }
}
