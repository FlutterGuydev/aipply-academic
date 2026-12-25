import 'package:domain/domain.dart';

import 'demo_curricula.dart';
import 'demo_groups.dart';
import 'demo_store.dart';

/// Admin uchun darslar taqvimi. Darslar guruhlarning haftalik jadvalidan
/// quriladi; bugungi tayanch darslar [DemoStore.lessons] dan olinadi
/// (boshqaruv paneli bilan bir xil). O'zgarishlar (bekor qilish, ko'chirish,
/// eslatma, hisobotni qabul qilish) [_changed] da saqlanadi.
final class DemoCalendar {
  DemoCalendar(this._store, this._groups, this._curricula) {
    _seedConflict();
  }

  final DemoStore _store;
  final DemoGroups _groups;
  final DemoCurricula _curricula;

  /// Dars id → o'zgargan yoki qo'shimcha dars.
  final _changed = <String, CalendarLesson>{};

  DateTime get _now => _store.now;

  static String _ymd(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  static String idOf(String groupId, DateTime day) => 'L_${_ymd(day)}_$groupId';

  /// Bugungi tayanch darslar (boshqaruv paneli bilan bir xil): guruh id → dars.
  Map<String, Lesson> _storeToday() => {
    for (final l in _store.lessons)
      if (_groups.byCode(l.groupCode) case final g?) g.id: l,
  };

  /// Ertaga 14:00 da 204-xona ikki marta band: PE-11 darsi va SIP-21 ning
  /// bugungi (o'rinbosarsiz) darsi o'rniga qo'yilgan dars.
  void _seedConflict() {
    final today = _now.dateOnly;
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final pe = _groups.byCode('PE-11');
    final sip = _groups.byCode('SIP-21');
    if (pe == null || sip == null) return;
    final at = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 14);
    final store = _storeToday();
    if (!pe.slot.meetsOn(tomorrow) || pe.slot.startMinute != 14 * 60) {
      final id = 'X_${_ymd(tomorrow)}_pe11';
      _changed[id] = _make(
        pe,
        id: id,
        start: at,
        number: (store[pe.id]?.lessonNumber ?? pe.lessonsDone) + 1,
        room: '204-xona',
        status: LessonStatus.planned,
        topicPrefix: "Qo'shimcha dars: ",
      );
    }
    final regular = _generate(sip, tomorrow);
    if (regular != null) {
      _changed[regular.id] = regular.copyWith(
        lesson: Lesson(
          id: regular.id,
          groupCode: sip.code,
          lessonNumber: regular.lesson.lessonNumber,
          topic: regular.lesson.topic,
          room: '204-xona',
          startsAt: at,
          endsAt: at.add(regular.lesson.duration()),
          status: LessonStatus.planned,
          teacherId: sip.teacherId,
          teacherName: sip.teacherName,
          studentCount: sip.studentCount,
        ),
        movedFrom: regular.lesson.startsAt,
      );
    } else {
      final id = 'X_${_ymd(tomorrow)}_sip21';
      _changed[id] = _make(
        sip,
        id: id,
        start: at,
        number: store[sip.id]?.lessonNumber ?? sip.lessonsDone + 1,
        room: '204-xona',
        status: LessonStatus.planned,
        topicPrefix: "Qo'shimcha dars: ",
      );
    }
  }

  /// [from] (kiradi) — [to] (kirmaydi). [branchId] null — barcha filiallar.
  List<CalendarLesson> between(DateTime from, DateTime to, {String? branchId}) {
    final today = _now.dateOnly;
    final store = _storeToday();
    final base = <String, CalendarLesson>{};
    for (
      var day = from.dateOnly;
      day.isBefore(to);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      final isToday = day == today;
      final fixed = <CalendarLesson>[];
      final generated = <CalendarLesson>[];
      for (final g in _groups.groups) {
        if (isToday && store[g.id] != null) {
          fixed.add(
            CalendarLesson(
              lesson: store[g.id]!,
              groupId: g.id,
              branchId: g.branchId,
            ),
          );
        } else if (_generate(g, day) case final l?) {
          generated.add(l);
        }
      }
      // Bugungi tayanch darslar vaqti joriy vaqtga bog'liq: ular bilan
      // to'qnashadigan jadval darsi bugun bo'lmaydi.
      for (final l in [
        ...fixed,
        ...generated.where(
          (gl) => !fixed.any(
            (f) =>
                f.overlaps(gl) &&
                (f.lesson.teacherId == gl.lesson.teacherId ||
                    (f.lesson.room == gl.lesson.room && !f.lesson.isOnline)),
          ),
        ),
      ]) {
        base[l.id] = l;
      }
    }
    for (final id in _changed.keys) {
      base.remove(id);
    }
    final all = [
      ...base.values,
      for (final l in _changed.values)
        if (!l.lesson.startsAt.isBefore(from) && l.lesson.startsAt.isBefore(to))
          l,
    ];
    return [
      for (final l in all)
        if (branchId == null || l.branchId == branchId) _fresh(l),
    ]..sort((a, b) => a.lesson.startsAt.compareTo(b.lesson.startsAt));
  }

  /// Bugungi tayanch dars uchun yagona manba — [DemoStore.lessons] (ustoz
  /// tayyorgarligi va hisoboti shu yerda); hisobot — [DemoStore.lessonWork].
  CalendarLesson _fresh(CalendarLesson l) {
    final stored = _store.lessons.where((x) => x.id == l.id).firstOrNull;
    final report = _store.lessonWork.reportOf(l.id);
    if (stored == null && report == null) return l;
    return l.copyWith(lesson: stored, report: report);
  }

  /// Guruhning shu kundagi darsi (jadval bo'yicha), bo'lmasa — null.
  /// Bugun tayanch darsi bor guruhda raqamlar shu darsdan hisoblanadi.
  CalendarLesson? _generate(AcademicGroup g, DateTime day) {
    if (!g.slot.meetsOn(day) || day.isBefore(g.startDate)) return null;
    final today = _now.dateOnly;
    final anchor = _storeToday()[g.id];
    if (anchor != null && day == today) return null;
    final start = g.slot.startOn(day);
    final now = _now;
    final int number;
    if (anchor != null) {
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      number = day.isAfter(today)
          ? anchor.lessonNumber +
                g.slot.sessionsBetween(
                  tomorrow,
                  start.add(const Duration(minutes: 1)),
                )
          : anchor.lessonNumber - g.slot.sessionsBetween(start, today);
    } else {
      number = start.isBefore(now)
          ? g.lessonsDone -
                g.slot.sessionsBetween(
                  start.add(const Duration(minutes: 1)),
                  now,
                )
          : g.lessonsDone + 1 + g.slot.sessionsBetween(now, start);
    }
    if (number < 1 || number > g.lessonsTotal) return null;
    final end = start.add(Duration(minutes: g.slot.durationMinutes));
    final id = idOf(g.id, day);
    // Har o'ninchi o'tgan darsning hisoboti hali yo'q; yaqinda tugagan
    // darsning hisoboti esa hali yozilmoqda.
    final seed = _seedOf(id);
    final reportAt = _reportAt(end, seed);
    final status = !now.isBefore(end)
        ? (seed % 10 == 0 || reportAt.isAfter(now)
              ? LessonStatus.awaitingReport
              : LessonStatus.finished)
        : !now.isBefore(start)
        ? LessonStatus.inProgress
        : start.difference(now) <= const Duration(hours: 4)
        ? LessonStatus.preparing
        : LessonStatus.planned;
    return _make(g, id: id, start: start, number: number, status: status);
  }

  static int _seedOf(String id) =>
      id.codeUnits.fold(5, (a, b) => (a * 13 + b) % 1009);

  /// Hisobot topshirilgan vaqt: odatda darsdan 20–110 daqiqa keyin,
  /// har o'ninchisi ertasi kuni ertalab (muddat — 23:00, "Kechikkan").
  DateTime _reportAt(DateTime end, int seed) => seed % 10 == 1
      ? DateTime(end.year, end.month, end.day + 1, 9, seed % 50)
      : end.add(Duration(minutes: 20 + seed % 90));

  CalendarLesson _make(
    AcademicGroup g, {
    required String id,
    required DateTime start,
    required int number,
    required LessonStatus status,
    String? room,
    String topicPrefix = '',
  }) {
    final end = start.add(Duration(minutes: g.slot.durationMinutes));
    final topic =
        _curricula.byId(g.versionId)?.topicOf(number) ??
        '${g.courseName}: $number-dars';
    final seed = _seedOf(id);
    final today = _now.dateOnly;
    return CalendarLesson(
      lesson: Lesson(
        id: id,
        groupCode: g.code,
        lessonNumber: number,
        topic: '$topicPrefix$topic',
        room: room ?? g.room,
        startsAt: start,
        endsAt: end,
        status: status,
        teacherId: g.teacherId,
        teacherName: g.teacherName,
        studentCount: g.studentCount,
        preparation: status == LessonStatus.preparing
            ? LessonPreparation(
                done: 3 + seed % 3,
                total: 5,
                deadline: start.subtract(const Duration(hours: 2)),
              )
            : null,
      ),
      groupId: g.id,
      branchId: g.branchId,
      report: status == LessonStatus.finished
          ? LessonReport(
              attended:
                  (g.studentCount * g.attendance).round() - (seed % 3 - 1),
              total: g.studentCount,
              coveredTopic: topic,
              submittedAt: _reportAt(end, seed),
              note: seed % 4 == 0
                  ? "Uy vazifasi berildi, 2 o'quvchi kechikdi."
                  : null,
              accepted: start.dateOnly.isBefore(
                DateTime(today.year, today.month, today.day - 1),
              ),
            )
          : null,
    );
  }

  /// Id bo'yicha dars (o'zgargan, bugungi tayanch yoki jadvaldan).
  CalendarLesson? find(String id) {
    final l = _find(id);
    return l == null ? null : _fresh(l);
  }

  CalendarLesson? _find(String id) {
    if (_changed[id] case final l?) return l;
    final storeLesson = _store.lessons.where((l) => l.id == id).firstOrNull;
    if (storeLesson != null) {
      final g = _groups.byCode(storeLesson.groupCode);
      if (g == null) return null;
      return CalendarLesson(
        lesson: storeLesson,
        groupId: g.id,
        branchId: g.branchId,
      );
    }
    final parts = id.split('_');
    if (parts.length < 3 || parts.first != 'L') return null;
    final ymd = parts[1];
    if (ymd.length != 8) return null;
    final day = DateTime(
      int.parse(ymd.substring(0, 4)),
      int.parse(ymd.substring(4, 6)),
      int.parse(ymd.substring(6)),
    );
    final g = _groups.byId(parts.skip(2).join('_'));
    return g == null ? null : _generate(g, day);
  }

  String _target(CalendarLesson l) =>
      '${l.lesson.groupCode}, ${l.lesson.lessonNumber}-dars';

  Result<CalendarLesson> _update(
    String id,
    CalendarLesson Function(CalendarLesson) change,
  ) {
    final l = find(id);
    if (l == null) return const Result.err(NotFoundFailure());
    final next = change(l);
    _changed[id] = next;
    // Ustoz ilovasi ham shu o'zgarishni ko'rsin (bugungi tayanch dars).
    _store.lessonWork.syncFromCalendar(next.lesson);
    return Result.ok(find(id)!);
  }

  Result<CalendarLesson> cancel(String id, String reason, AppUser by) {
    final l = find(id);
    if (l == null) return const Result.err(NotFoundFailure());
    if (!l.status.canTransitionTo(LessonStatus.cancelled)) {
      return Result.err(
        InvalidTransitionFailure(l.status, LessonStatus.cancelled),
      );
    }
    _store.audit.record(
      by,
      AuditArea.lessons,
      'Darsni bekor qildi',
      _target(l),
      details: reason,
    );
    return _update(
      id,
      (l) => l.copyWith(
        lesson: l.lesson.copyWith(status: LessonStatus.cancelled),
        cancelReason: reason,
      ),
    );
  }

  Result<CalendarLesson> remind(String id, AppUser by) {
    final l = find(id);
    if (l == null) return const Result.err(NotFoundFailure());
    if (l.status != LessonStatus.awaitingReport) {
      return const Result.err(RuleFailure(AcademicRule.reportNotAwaited));
    }
    _store.audit.record(
      by,
      AuditArea.lessons,
      'Hisobot eslatmasi yubordi',
      _target(l),
      details: l.lesson.teacherName,
    );
    return _update(id, (l) => l.copyWith(reminderAt: _now));
  }

  Result<CalendarLesson> accept(String id, AppUser by) {
    final l = find(id);
    final report = l?.report;
    if (l == null) return const Result.err(NotFoundFailure());
    if (report == null || report.accepted) {
      return const Result.err(RuleFailure(AcademicRule.reportNotPending));
    }
    _store.audit.record(
      by,
      AuditArea.lessons,
      'Hisobotni qabul qildi',
      _target(l),
      details: 'Davomat ${report.attended}/${report.total}',
    );
    // Ustoz ilovasidan kelgan hisobot umumiy manbada qabul qilinadi.
    _store.lessonWork.accept(id);
    return _update(id, (l) => l.copyWith(report: report.accept()));
  }

  Result<CalendarLesson> move(String id, LessonMove to, AppUser by) {
    final l = find(id);
    if (l == null) return const Result.err(NotFoundFailure());
    if (!MoveLesson.canMove(l.status)) {
      return Result.err(
        InvalidTransitionFailure(l.status, LessonStatus.planned),
      );
    }
    final start = to.startsAt;
    final old = l.lesson;
    final moved = Lesson(
      id: old.id,
      groupCode: old.groupCode,
      lessonNumber: old.lessonNumber,
      topic: old.topic,
      room: to.room,
      startsAt: start,
      endsAt: start.add(old.duration()),
      // O'rinbosar kerak bo'lgan dars ustoz kela oladigan vaqtga ko'chiriladi.
      status: old.status == LessonStatus.substituteNeeded
          ? LessonStatus.planned
          : old.status,
      teacherId: old.teacherId,
      teacherName: old.teacherName,
      preparation: old.preparation,
      studentCount: old.studentCount,
    );
    String fmt(DateTime d, String room) =>
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}, $room';
    _store.audit.record(
      by,
      AuditArea.schedule,
      "Darsni ko'chirdi",
      _target(l),
      details: '${fmt(old.startsAt, old.room)} → ${fmt(start, to.room)}',
    );
    return _update(
      id,
      (l) => l.copyWith(lesson: moved, movedFrom: l.movedFrom ?? old.startsAt),
    );
  }
}
