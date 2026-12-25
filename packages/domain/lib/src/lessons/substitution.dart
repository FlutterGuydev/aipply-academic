import 'package:equatable/equatable.dart';

import '../core/failure.dart';
import '../core/result.dart';
import '../performance/performance.dart';
import 'lesson.dart';
import 'lesson_status.dart';

/// O'rinbosar bo'lishi mumkin bo'lgan ustoz (Jarayon 06).
final class SubstituteCandidate extends Equatable {
  const SubstituteCandidate({
    required this.teacherId,
    required this.teacherName,
    required this.isFree,
    required this.workload,
  });

  final String teacherId;
  final String teacherName;

  /// Dars vaqtida boshqa darsi yo'q.
  final bool isFree;
  final Workload workload;

  /// Yuklama chegarasidan oshgan ustozga taklif yuborilmaydi.
  bool get isEligible => isFree && workload.level != WorkloadLevel.over;

  BusinessRule? get blockingRule => !isFree
      ? BusinessRule.substituteBusy
      : workload.level == WorkloadLevel.over
      ? BusinessRule.substituteOverloaded
      : null;

  @override
  List<Object?> get props => [teacherId, teacherName, isFree, workload];
}

abstract interface class SubstitutionRepository {
  Future<Result<List<SubstituteCandidate>>> candidatesFor(String lessonId);
  Future<Result<void>> sendOffer({
    required String lessonId,
    required String teacherId,
  });
}

/// Mos o'rinbosarlar: mos keladiganlar oldin, eng kam yuklangan birinchi.
final class GetSubstituteCandidates {
  const GetSubstituteCandidates(this._repo);
  final SubstitutionRepository _repo;

  Future<Result<List<SubstituteCandidate>>> call(Lesson lesson) async =>
      (await _repo.candidatesFor(lesson.id)).map(
        (list) => [...list]
          ..sort((a, b) {
            if (a.isEligible != b.isEligible) return a.isEligible ? -1 : 1;
            return a.workload.ratio.compareTo(b.workload.ratio);
          }),
      );
}

/// Taklif yuborish — qoidalar serverga bormasdan oldin tekshiriladi.
final class SendSubstituteOffer {
  const SendSubstituteOffer(this._repo);
  final SubstitutionRepository _repo;

  Future<Result<void>> call(Lesson lesson, SubstituteCandidate candidate) {
    if (lesson.status != LessonStatus.substituteNeeded) {
      return Future.value(
        const Result.err(
          BusinessRuleFailure(BusinessRule.lessonNotAwaitingSubstitute),
        ),
      );
    }
    if (candidate.blockingRule case final rule?) {
      return Future.value(Result.err(BusinessRuleFailure(rule)));
    }
    return _repo.sendOffer(lessonId: lesson.id, teacherId: candidate.teacherId);
  }
}
