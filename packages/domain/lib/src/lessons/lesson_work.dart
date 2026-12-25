import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import 'lesson.dart';
import 'lesson_report.dart';
import 'lesson_status.dart';

// ----------------------------------------------------------- tayyorgarlik

/// Tayyorgarlik bandi (Jarayon 03).
final class PrepItem extends Equatable {
  const PrepItem({required this.id, required this.title, required this.hint});

  final String id;
  final String title;
  final String hint;

  @override
  List<Object?> get props => [id, title, hint];
}

/// Darsga tayyorgarlik ro'yxati. Muddat — darsdan [leadTime] oldin; muddatdan
/// keyin ham belgilash mumkin, lekin band "kech" deb ko'rsatiladi.
final class PreparationChecklist extends Equatable {
  const PreparationChecklist({
    required this.items,
    required this.deadline,
    this.done = const {},
  });

  /// Darsdan necha soat oldin tayyor bo'lishi kerak.
  static const leadTime = Duration(hours: 2);

  static const standardItems = [
    PrepItem(
      id: 'plan',
      title: "Dars rejasini ko'rib chiqish",
      hint: "Mavzu, maqsad va vaqt taqsimoti",
    ),
    PrepItem(
      id: 'materials',
      title: 'Materiallar va taqdimot',
      hint: 'Slaydlar, misollar, tarqatma',
    ),
    PrepItem(
      id: 'practice',
      title: 'Amaliy topshiriq',
      hint: "Kamida 50 daqiqalik amaliy qism",
    ),
    PrepItem(
      id: 'homework',
      title: 'Uy vazifasi',
      hint: "Topshiriq va baholash mezoni",
    ),
    PrepItem(
      id: 'tech',
      title: 'Texnik tayyorgarlik',
      hint: 'Xona, proyektor, internet yoki onlayn havola',
    ),
  ];

  final List<PrepItem> items;
  final DateTime deadline;

  /// Band id → qachon belgilangan.
  final Map<String, DateTime> done;

  int get doneCount => items.where((i) => done.containsKey(i.id)).length;
  int get total => items.length;
  bool get isComplete => doneCount >= total;
  bool isDone(String id) => done.containsKey(id);

  /// Muddatdan keyin belgilangan band.
  bool isLate(String id) => done[id]?.isAfter(deadline) ?? false;
  bool get anyLate => items.any((i) => isLate(i.id));

  /// Ro'yxatlarda ko'rinadigan qisqa ko'rinishi: "5 banddan 3 tasi".
  LessonPreparation get summary =>
      LessonPreparation(done: doneCount, total: total, deadline: deadline);

  PreparationChecklist withItem(String id, {required bool done, DateTime? at}) {
    final next = {...this.done};
    if (done) {
      next[id] = this.done[id] ?? at!;
    } else {
      next.remove(id);
    }
    return PreparationChecklist(items: items, deadline: deadline, done: next);
  }

  @override
  List<Object?> get props => [items, deadline, done];
}

// --------------------------------------------------------------- dars ishi

/// Ustozning bitta dars bo'yicha ishi: tayyorgarlik, davomat va hisobot.
final class LessonWork extends Equatable {
  const LessonWork({
    required this.lesson,
    required this.checklist,
    required this.students,
    this.report,
  });

  final Lesson lesson;
  final PreparationChecklist checklist;

  /// Guruh o'quvchilari (davomat uchun), [Lesson.studentCount] ta.
  final List<String> students;
  final LessonReport? report;

  LessonStatus get status => lesson.status;

  /// Tayyorgarlikni boshlash yoki davom ettirish mumkin.
  bool get canPrepare =>
      status == LessonStatus.planned || status == LessonStatus.preparing;

  /// Davomatni dars paytida ham belgilash mumkin (qoralama sifatida).
  bool get canMarkAttendance =>
      status == LessonStatus.inProgress ||
      status == LessonStatus.awaitingReport;

  /// Hisobot faqat dars tugagach yuboriladi.
  bool get canSubmitReport => status == LessonStatus.awaitingReport;

  @override
  List<Object?> get props => [lesson, checklist, students, report];
}

/// Hisobot qoralamasi: telefonda saqlanadi, yuborilgach o'chiriladi.
final class ReportDraft extends Equatable {
  const ReportDraft({
    this.absent = const {},
    this.coveredTopic,
    this.homework = '',
    this.note = '',
  });

  /// Kelmagan o'quvchilar (ro'yxatdagi tartib raqami).
  final Set<int> absent;

  /// null — dars mavzusi (o'zgartirilmagan).
  final String? coveredTopic;
  final String homework;
  final String note;

  int attendedOf(int total) => total - absent.where((i) => i < total).length;

  ReportDraft copyWith({
    Set<int>? absent,
    String? coveredTopic,
    String? homework,
    String? note,
  }) => ReportDraft(
    absent: absent ?? this.absent,
    coveredTopic: coveredTopic ?? this.coveredTopic,
    homework: homework ?? this.homework,
    note: note ?? this.note,
  );

  Map<String, Object?> toJson() => {
    'absent': absent.toList()..sort(),
    'coveredTopic': coveredTopic,
    'homework': homework,
    'note': note,
  };

  static ReportDraft fromJson(Map<String, Object?> json) => ReportDraft(
    absent: {
      for (final v in (json['absent'] as List<Object?>? ?? const []))
        if (v is int) v,
    },
    coveredTopic: json['coveredTopic'] as String?,
    homework: json['homework'] as String? ?? '',
    note: json['note'] as String? ?? '',
  );

  @override
  List<Object?> get props => [absent, coveredTopic, homework, note];
}

/// Serverga yuboriladigan, tekshirilgan hisobot.
final class LessonReportInput extends Equatable {
  const LessonReportInput({
    required this.attended,
    required this.coveredTopic,
    this.homework,
    this.note,
  });

  final int attended;
  final String coveredTopic;
  final String? homework;
  final String? note;

  @override
  List<Object?> get props => [attended, coveredTopic, homework, note];
}

abstract interface class LessonWorkRepository {
  Future<Result<LessonWork>> work(String lessonId);

  /// Rejalashtirilgan → Tayyorlanmoqda.
  Future<Result<LessonWork>> startPreparation(
    String lessonId, {
    required AppUser by,
  });

  /// Bandni belgilaydi yoki belgini olib tashlaydi. Dars hali
  /// "Rejalashtirilgan" bo'lsa, tayyorgarlik shu bilan boshlanadi.
  Future<Result<LessonWork>> setPreparationItem(
    String lessonId,
    String itemId, {
    required bool done,
    required AppUser by,
  });

  /// Hisobot → dars "Tugadi". Server holatni qayta tekshiradi: ikkinchi
  /// yuborish rad etiladi.
  Future<Result<LessonWork>> submitReport(
    String lessonId,
    LessonReportInput input, {
    required AppUser by,
  });
}

// --------------------------------------------------------------- use case

Result<LessonWork> _own(Result<LessonWork> r, AppUser by) => r.fold(
  Result.err,
  (w) => w.lesson.teacherId == by.id
      ? Result.ok(w)
      : const Result.err(PermissionDeniedFailure()),
);

final class GetLessonWork {
  const GetLessonWork(this._repo);
  final LessonWorkRepository _repo;

  Future<Result<LessonWork>> call(
    String lessonId, {
    required AppUser by,
  }) async => _own(await _repo.work(lessonId), by);
}

final class StartPreparation {
  const StartPreparation(this._repo);
  final LessonWorkRepository _repo;

  Future<Result<LessonWork>> call(
    String lessonId, {
    required AppUser by,
  }) async {
    final current = _own(await _repo.work(lessonId), by);
    final w = current.valueOrNull;
    if (w == null) return current;
    if (!w.status.canTransitionTo(LessonStatus.preparing)) {
      return Result.err(
        InvalidTransitionFailure(w.status, LessonStatus.preparing),
      );
    }
    return _repo.startPreparation(lessonId, by: by);
  }
}

final class TogglePreparationItem {
  const TogglePreparationItem(this._repo);
  final LessonWorkRepository _repo;

  Future<Result<LessonWork>> call(
    String lessonId,
    String itemId, {
    required bool done,
    required AppUser by,
  }) async {
    final current = _own(await _repo.work(lessonId), by);
    final w = current.valueOrNull;
    if (w == null) return current;
    if (!w.canPrepare) {
      return Result.err(
        InvalidTransitionFailure(w.status, LessonStatus.preparing),
      );
    }
    if (!w.checklist.items.any((i) => i.id == itemId)) {
      return const Result.err(NotFoundFailure());
    }
    return _repo.setPreparationItem(lessonId, itemId, done: done, by: by);
  }
}

final class SubmitLessonReport {
  const SubmitLessonReport(this._repo, this._clock);

  final LessonWorkRepository _repo;
  final Clock _clock;

  static const attendanceField = 'reportAttendance';
  static const topicField = 'reportTopic';
  static const homeworkField = 'reportHomework';
  static const noteField = 'reportNote';

  static const noteMin = 10;
  static const noteMax = 1000;
  static const homeworkMax = 500;
  static const topicMax = 200;

  /// Davomat shundan past bo'lsa, izoh majburiy.
  static const lowAttendance = 0.7;

  static String topicOf(LessonWork w, ReportDraft d) =>
      (d.coveredTopic ?? w.lesson.topic).trim();

  static bool topicChanged(LessonWork w, ReportDraft d) =>
      topicOf(w, d).toLowerCase() != w.lesson.topic.trim().toLowerCase();

  static double attendanceOf(LessonWork w, ReportDraft d) {
    final total = w.students.length;
    return total == 0 ? 1 : d.attendedOf(total) / total;
  }

  /// Izoh majburiymi: davomat past yoki mavzu rejadagidan boshqa.
  static bool noteRequired(LessonWork w, ReportDraft d) =>
      attendanceOf(w, d) < lowAttendance || topicChanged(w, d);

  static Map<String, ValidationReason> validate(LessonWork w, ReportDraft d) {
    final errors = <String, ValidationReason>{};
    final topic = topicOf(w, d);
    if (topic.isEmpty) {
      errors[topicField] = ValidationReason.empty;
    } else if (topic.length > topicMax) {
      errors[topicField] = ValidationReason.invalidFormat;
    }
    if (d.homework.trim().length > homeworkMax) {
      errors[homeworkField] = ValidationReason.invalidFormat;
    }
    final note = d.note.trim();
    if (note.length > noteMax) {
      errors[noteField] = ValidationReason.invalidFormat;
    } else if (noteRequired(w, d)) {
      if (note.isEmpty) {
        errors[noteField] = ValidationReason.empty;
      } else if (note.length < noteMin) {
        errors[noteField] = ValidationReason.tooShort;
      }
    }
    final attended = d.attendedOf(w.students.length);
    if (attended < 0 || attended > w.students.length) {
      errors[attendanceField] = ValidationReason.invalidFormat;
    }
    return errors;
  }

  /// Muddatdan keyin yuborilsa — "Kechikkan" bo'ladi.
  bool isLate(LessonWork w) => _clock.now().isAfter(w.lesson.reportDeadline);

  Future<Result<LessonWork>> call(
    String lessonId,
    ReportDraft draft, {
    required AppUser by,
  }) async {
    final current = _own(await _repo.work(lessonId), by);
    final w = current.valueOrNull;
    if (w == null) return current;
    if (!w.canSubmitReport) {
      return Result.err(
        InvalidTransitionFailure(w.status, LessonStatus.finished),
      );
    }
    final errors = validate(w, draft);
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    final homework = draft.homework.trim();
    final note = draft.note.trim();
    return _repo.submitReport(
      lessonId,
      LessonReportInput(
        attended: draft.attendedOf(w.students.length),
        coveredTopic: topicOf(w, draft),
        homework: homework.isEmpty ? null : homework,
        note: note.isEmpty ? null : note,
      ),
      by: by,
    );
  }
}
