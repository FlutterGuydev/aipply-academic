import 'package:domain/domain.dart';

/// Dars tayyorgarligi va hisoboti (Jarayon 03): forma xatolari.
String? lessonFieldError(String field, ValidationReason reason) =>
    switch ((field, reason)) {
      (SubmitLessonReport.topicField, ValidationReason.empty) =>
        "O'tilgan mavzuni yozing.",
      (SubmitLessonReport.topicField, _) =>
        'Mavzu ${SubmitLessonReport.topicMax} belgidan oshmasin.',
      (SubmitLessonReport.homeworkField, _) =>
        'Uy vazifasi ${SubmitLessonReport.homeworkMax} belgidan oshmasin.',
      (SubmitLessonReport.noteField, ValidationReason.empty) =>
        "Davomat past yoki mavzu o'zgargan — sababini yozing.",
      (SubmitLessonReport.noteField, ValidationReason.tooShort) =>
        'Kamida ${SubmitLessonReport.noteMin} belgi yozing.',
      (SubmitLessonReport.noteField, _) =>
        'Izoh ${SubmitLessonReport.noteMax} belgidan oshmasin.',
      (SubmitLessonReport.attendanceField, _) => "Davomatni to'g'ri belgilang.",
      _ => null,
    };
