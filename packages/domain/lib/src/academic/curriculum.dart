import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../auth/user_role.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import 'academic_rules.dart';

/// Kurs: "Prompt Engineering", 24 dars.
final class Course extends Equatable {
  const Course({
    required this.id,
    required this.name,
    required this.prefix,
    required this.lessonCount,
    this.price,
  });

  final String id;
  final String name;

  /// Guruh kodi boshlanishi: "PE" → "PE-11".
  final String prefix;

  /// Chiqarilgan versiyadagi darslar soni.
  final int lessonCount;

  /// Kurs narxi (so'm), belgilanmagan bo'lsa null.
  final int? price;

  @override
  List<Object?> get props => [id, name, prefix, lessonCount, price];
}

/// Dastur versiyasi holatlari: Qoralama → Tekshiruvda → Chiqarilgan → Arxivda.
/// Tekshiruvdan qaytarilsa — yana qoralama.
enum VersionStatus {
  draft,
  inReview,
  published,
  archived;

  bool canTransitionTo(VersionStatus next) => switch (this) {
    draft => next == inReview,
    inReview => next == published || next == draft,
    published => next == archived,
    archived => false,
  };

  /// Qoralama va tekshiruvdagi versiya — kursning "ishchi nusxasi".
  bool get isWorking => this == draft || this == inReview;
}

/// Dastur darsi: "3. Kontekst bilan ishlash, 90 daqiqa, 4 ta material".
final class CurriculumLesson extends Equatable {
  const CurriculumLesson({
    required this.id,
    required this.title,
    this.minutes = 90,
    this.materials = 0,
  });

  final String id;
  final String title;
  final int minutes;
  final int materials;

  CurriculumLesson copyWith({String? title, int? minutes}) => CurriculumLesson(
    id: id,
    title: title ?? this.title,
    minutes: minutes ?? this.minutes,
    materials: materials,
  );

  @override
  List<Object?> get props => [id, title, minutes, materials];
}

final class CurriculumModule extends Equatable {
  const CurriculumModule({
    required this.id,
    required this.title,
    required this.lessons,
  });

  final String id;
  final String title;
  final List<CurriculumLesson> lessons;

  CurriculumModule copyWith({List<CurriculumLesson>? lessons}) =>
      CurriculumModule(id: id, title: title, lessons: lessons ?? this.lessons);

  @override
  List<Object?> get props => [id, title, lessons];
}

final class CurriculumVersion extends Equatable {
  const CurriculumVersion({
    required this.id,
    required this.courseId,
    required this.version,
    required this.status,
    required this.modules,
    required this.authorName,
    required this.updatedAt,
    this.publishedAt,
    this.changeNote,
    this.reviewNote,
  });

  final String id;
  final String courseId;

  /// "2.2.0".
  final String version;
  final VersionStatus status;
  final List<CurriculumModule> modules;
  final String authorName;
  final DateTime updatedAt;
  final DateTime? publishedAt;

  /// Muallif izohi: nima o'zgardi.
  final String? changeNote;

  /// Rahbar qaytargandagi izoh.
  final String? reviewNote;

  /// Barcha darslar tartib bilan; raqam — ro'yxatdagi o'rni + 1.
  List<CurriculumLesson> get lessons => [for (final m in modules) ...m.lessons];

  int get lessonCount => lessons.length;

  /// [n]-dars mavzusi (1 dan). Dasturda bo'lmasa — null.
  String? topicOf(int n) =>
      n >= 1 && n <= lessonCount ? lessons[n - 1].title : null;

  /// Darsning umumiy tartib raqami.
  int numberOf(String lessonId) =>
      lessons.indexWhere((l) => l.id == lessonId) + 1;

  CurriculumVersion copyWith({
    VersionStatus? status,
    List<CurriculumModule>? modules,
    DateTime? updatedAt,
    DateTime? publishedAt,
    String? Function()? changeNote,
    String? Function()? reviewNote,
  }) => CurriculumVersion(
    id: id,
    courseId: courseId,
    version: version,
    status: status ?? this.status,
    modules: modules ?? this.modules,
    authorName: authorName,
    updatedAt: updatedAt ?? this.updatedAt,
    publishedAt: publishedAt ?? this.publishedAt,
    changeNote: changeNote != null ? changeNote() : this.changeNote,
    reviewNote: reviewNote != null ? reviewNote() : this.reviewNote,
  );

  /// Keyingi kichik versiya: "2.1.0" → "2.2.0".
  static String nextMinor(String v) {
    final p = v.split('.').map(int.tryParse).toList();
    if (p.length != 3 || p.contains(null)) return '$v.1';
    return '${p[0]}.${p[1]! + 1}.0';
  }

  @override
  List<Object?> get props => [
    id,
    courseId,
    version,
    status,
    modules,
    authorName,
    updatedAt,
    publishedAt,
    changeNote,
    reviewNote,
  ];
}

/// Ro'yxatdagi kurs: chiqarilgan versiya, ishchi nusxa va guruhlar soni.
final class CourseOverview extends Equatable {
  const CourseOverview({
    required this.course,
    required this.published,
    required this.working,
    required this.groupCount,
  });

  final Course course;
  final CurriculumVersion? published;

  /// Qoralama yoki tekshiruvdagi versiya.
  final CurriculumVersion? working;
  final int groupCount;

  @override
  List<Object?> get props => [course, published, working, groupCount];
}

/// Kurs sahifasi: barcha versiyalar va qaysi guruh qaysi versiyada.
final class CourseDetail extends Equatable {
  const CourseDetail({
    required this.course,
    required this.versions,
    required this.groupsByVersion,
  });

  final Course course;

  /// Yangisidan eskisiga.
  final List<CurriculumVersion> versions;

  /// Versiya id → guruh kodlari. Boshlagan guruh o'z versiyasida qoladi.
  final Map<String, List<String>> groupsByVersion;

  CurriculumVersion? get published =>
      versions.where((v) => v.status == VersionStatus.published).firstOrNull;

  CurriculumVersion? get working =>
      versions.where((v) => v.status.isWorking).firstOrNull;

  CurriculumVersion? byId(String id) =>
      versions.where((v) => v.id == id).firstOrNull;

  @override
  List<Object?> get props => [course, versions, groupsByVersion];
}

/// Qoralamadagi o'zgarish.
sealed class DraftEdit {
  const DraftEdit();
}

final class AddLessonEdit extends DraftEdit {
  const AddLessonEdit({
    required this.moduleId,
    required this.title,
    required this.minutes,
  });
  final String moduleId;
  final String title;
  final int minutes;
}

final class RenameLessonEdit extends DraftEdit {
  const RenameLessonEdit({
    required this.lessonId,
    required this.title,
    required this.minutes,
  });
  final String lessonId;
  final String title;
  final int minutes;
}

final class RemoveLessonEdit extends DraftEdit {
  const RemoveLessonEdit(this.lessonId);
  final String lessonId;
}

abstract interface class CurriculumRepository {
  Future<Result<List<CourseOverview>>> courses();
  Future<Result<CourseDetail>> course(String courseId);

  /// Chiqarilgan versiyadan yangi qoralama ochadi.
  Future<Result<CurriculumVersion>> createDraft(
    String courseId, {
    required AppUser by,
  });

  /// Versiyaning yangi holati (modullar, holat, izohlar) saqlanadi.
  Future<Result<CurriculumVersion>> save(
    CurriculumVersion version, {
    required AppUser by,
    required String action,
  });
}

extension CurriculumAccess on UserRole {
  /// Qoralama ochish, tahrirlash, tekshiruvga yuborish — metodist, rahbar.
  bool get canEditCurriculum =>
      this == UserRole.methodist || this == UserRole.academicLead;

  /// Chiqarish yoki qaytarish — faqat akademik rahbar.
  bool get canPublishCurriculum => this == UserRole.academicLead;
}

final class GetCourses {
  const GetCourses(this._repo);
  final CurriculumRepository _repo;

  Future<Result<List<CourseOverview>>> call() => _repo.courses();
}

final class GetCourseDetail {
  const GetCourseDetail(this._repo);
  final CurriculumRepository _repo;

  Future<Result<CourseDetail>> call(String courseId) => _repo.course(courseId);
}

/// Yangi qoralama: kursda ishchi nusxa bo'lmasa.
final class CreateCurriculumDraft {
  const CreateCurriculumDraft(this._repo);
  final CurriculumRepository _repo;

  Future<Result<CurriculumVersion>> call(
    CourseDetail course, {
    required AppUser by,
  }) async {
    if (!by.role.canEditCurriculum) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (course.working != null) {
      return const Result.err(RuleFailure(AcademicRule.draftExists));
    }
    return _repo.createDraft(course.course.id, by: by);
  }
}

/// Qoralamaga dars qo'shish, nomini o'zgartirish yoki olib tashlash.
final class EditCurriculumDraft {
  const EditCurriculumDraft(this._repo);
  final CurriculumRepository _repo;

  static const titleField = 'lessonTitle';
  static const minutesField = 'lessonMinutes';
  static const titleMin = 3;
  static const minutesRange = (min: 30, max: 180);

  static Map<String, ValidationReason> validate(String title, int minutes) {
    final errors = <String, ValidationReason>{};
    final t = title.trim();
    if (t.isEmpty) {
      errors[titleField] = ValidationReason.empty;
    } else if (t.length < titleMin) {
      errors[titleField] = ValidationReason.tooShort;
    }
    if (minutes < minutesRange.min || minutes > minutesRange.max) {
      errors[minutesField] = ValidationReason.invalidFormat;
    }
    return errors;
  }

  Future<Result<CurriculumVersion>> call(
    CurriculumVersion draft,
    DraftEdit edit, {
    required AppUser by,
  }) async {
    if (!by.role.canEditCurriculum) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (draft.status != VersionStatus.draft) {
      return const Result.err(RuleFailure(AcademicRule.versionNotEditable));
    }
    final Map<String, ValidationReason> errors;
    final List<CurriculumModule> modules;
    final String action;
    switch (edit) {
      case AddLessonEdit(:final moduleId, :final title, :final minutes):
        errors = validate(title, minutes);
        modules = _add(draft, moduleId, title.trim(), minutes);
        action = "Dars qo'shdi";
      case RenameLessonEdit(:final lessonId, :final title, :final minutes):
        errors = validate(title, minutes);
        modules = _map(
          draft,
          lessonId,
          (l) => l.copyWith(title: title.trim(), minutes: minutes),
        );
        action = "Darsni o'zgartirdi";
      case RemoveLessonEdit(:final lessonId):
        errors = const {};
        modules = _map(draft, lessonId, (_) => null);
        action = 'Darsni olib tashladi';
    }
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    if (identical(modules, draft.modules)) {
      return const Result.err(NotFoundFailure());
    }
    if (modules.every((m) => m.lessons.isEmpty)) {
      return const Result.err(RuleFailure(AcademicRule.curriculumEmpty));
    }
    return _repo.save(
      draft.copyWith(modules: modules),
      by: by,
      action: action,
    );
  }

  static List<CurriculumModule> _add(
    CurriculumVersion v,
    String moduleId,
    String title,
    int minutes,
  ) => v.modules.every((m) => m.id != moduleId)
      ? v.modules
      : [
          for (final m in v.modules)
            m.id == moduleId
                ? m.copyWith(
                    lessons: [
                      ...m.lessons,
                      CurriculumLesson(
                        id: '${v.id}_n${v.lessonCount + 1}_${title.hashCode.abs()}',
                        title: title,
                        minutes: minutes,
                      ),
                    ],
                  )
                : m,
        ];

  /// [f] null qaytarsa — dars olib tashlanadi. Dars topilmasa — o'sha ro'yxat.
  static List<CurriculumModule> _map(
    CurriculumVersion v,
    String lessonId,
    CurriculumLesson? Function(CurriculumLesson) f,
  ) {
    if (v.lessons.every((l) => l.id != lessonId)) return v.modules;
    return [
      for (final m in v.modules)
        m.copyWith(
          lessons: [
            for (final l in m.lessons)
              if (l.id != lessonId) l else ?f(l),
          ],
        ),
    ];
  }
}

/// Qoralamani tekshiruvga yuborish: nima o'zgarganini yozish majburiy.
final class SubmitCurriculumForReview {
  const SubmitCurriculumForReview(this._repo, this._clock);
  final CurriculumRepository _repo;
  final Clock _clock;

  static const noteField = 'changeNote';
  static const noteMin = 10;

  Future<Result<CurriculumVersion>> call(
    CurriculumVersion draft,
    String note, {
    required AppUser by,
  }) async {
    if (!by.role.canEditCurriculum) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (!draft.status.canTransitionTo(VersionStatus.inReview)) {
      return Result.err(
        InvalidTransitionFailure(draft.status, VersionStatus.inReview),
      );
    }
    final n = note.trim();
    if (n.length < noteMin) {
      return Result.err(
        InvalidFormFailure({
          noteField: n.isEmpty
              ? ValidationReason.empty
              : ValidationReason.tooShort,
        }),
      );
    }
    return _repo.save(
      draft.copyWith(
        status: VersionStatus.inReview,
        updatedAt: _clock.now(),
        changeNote: () => n,
        reviewNote: () => null,
      ),
      by: by,
      action: 'Tekshiruvga yubordi',
    );
  }
}

/// Rahbar qarori: chiqarish yoki izoh bilan qaytarish. Chiqarilganda oldingi
/// versiya arxivga o'tadi, lekin boshlagan guruhlar o'z versiyasida qoladi.
final class ReviewCurriculumVersion {
  const ReviewCurriculumVersion(this._repo, this._clock);
  final CurriculumRepository _repo;
  final Clock _clock;

  static const commentField = 'reviewComment';
  static const commentMin = 20;

  Future<Result<CurriculumVersion>> publish(
    CurriculumVersion version, {
    required AppUser by,
  }) async {
    if (!by.role.canPublishCurriculum) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (version.status != VersionStatus.inReview) {
      return const Result.err(RuleFailure(AcademicRule.reviewRequired));
    }
    final now = _clock.now();
    return _repo.save(
      version.copyWith(
        status: VersionStatus.published,
        updatedAt: now,
        publishedAt: now,
      ),
      by: by,
      action: 'Versiyani chiqardi',
    );
  }

  Future<Result<CurriculumVersion>> sendBack(
    CurriculumVersion version,
    String comment, {
    required AppUser by,
  }) async {
    if (!by.role.canPublishCurriculum) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (!version.status.canTransitionTo(VersionStatus.draft)) {
      return Result.err(
        InvalidTransitionFailure(version.status, VersionStatus.draft),
      );
    }
    final c = comment.trim();
    if (c.length < commentMin) {
      return Result.err(
        InvalidFormFailure({
          commentField: c.isEmpty
              ? ValidationReason.empty
              : ValidationReason.tooShort,
        }),
      );
    }
    return _repo.save(
      version.copyWith(
        status: VersionStatus.draft,
        updatedAt: _clock.now(),
        reviewNote: () => c,
      ),
      by: by,
      action: 'Versiyani qaytardi',
    );
  }
}
