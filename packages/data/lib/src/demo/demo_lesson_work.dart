import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Darsga tayyorgarlik va dars hisoboti (Jarayon 03) uchun demo holat.
///
/// Bugungi darslar uchun yagona manba — [DemoStore.lessons]: holat va
/// tayyorgarlik o'sha ro'yxatda almashtiriladi, shuning uchun ustoz ilovasi,
/// admin taqvimi va boshqaruv paneli bir xil narsani ko'radi. Jadvaldan
/// hosil qilingan (boshqa kundagi) darslar o'zgarsa — [_overrides] da.
final class DemoLessonWork {
  DemoLessonWork(this._store);

  final DemoStore _store;

  final _checklists = <String, PreparationChecklist>{};
  final _reports = <String, LessonReport>{};
  final _overrides = <String, Lesson>{};

  DateTime get _now => _store.now;

  /// Ustoz ilovasidagi "Yaqin muddatlar" yozuvi → tegishli dars.
  static const deadlineLessons = {'d1': 'l_pe11_12', 'd2': 'l_sip24_9'};

  static const _names = [
    'Abdulloh Karimov',
    'Aziza Rahimova',
    'Bobur Toshpulatov',
    'Dilshoda Ergasheva',
    'Elbek Nurmatov',
    'Feruza Qosimova',
    "G'ayrat Sobirov",
    'Hilola Yusupova',
    'Islom Mahmudov',
    'Jahongir Aliyev',
    'Kamola Ismoilova',
    'Laziz Hamidov',
    'Madina Olimova',
    'Nodir Xolmatov',
    'Oydin Saidova',
    "Po'lat Rustamov",
    'Rayhona Abdullayeva',
    'Sardor Mirzayev',
    'Shahzoda Ortiqova',
    'Temur Jalilov',
    "Umida Qo'chqorova",
    'Valijon Haydarov',
    'Xurshida Nazarova',
    'Yulduz Sharipova',
    'Zafar Ubaydullayev',
  ];

  // ------------------------------------------------------------- o'qish

  /// Jadvaldan hosil qilingan dars uchun saqlangan o'zgarish (bo'lmasa — o'zi).
  Lesson apply(Lesson l) => _overrides[l.id] ?? l;

  LessonReport? reportOf(String id) => _reports[id];

  /// Ustoz ko'radigan dars: bugungi tayanch yoki jadvaldagi (`<id>_d<kun>`).
  Lesson? lesson(String id) {
    final base = _store.lessons.where((l) => l.id == id).firstOrNull;
    if (base != null) return base;
    if (_overrides[id] case final l?) return l;
    final cut = id.lastIndexOf('_d');
    if (cut < 0) return null;
    final diff = int.tryParse(id.substring(cut + 2));
    final root = _store.lessons
        .where((l) => l.id == id.substring(0, cut))
        .firstOrNull;
    if (diff == null || root == null) return null;
    final day = root.startsAt.dateOnly.add(Duration(days: diff));
    return _store.schedule
        .lessonsBetween(root.teacherId, day, day.add(const Duration(days: 1)))
        .where((l) => l.id == id)
        .firstOrNull;
  }

  PreparationChecklist checklistOf(Lesson l) =>
      _checklists[l.id] ?? _seedChecklist(l);

  /// Boshlang'ich holat [Lesson.preparation] dan: birinchi N band bajarilgan.
  PreparationChecklist _seedChecklist(Lesson l) {
    final prep = l.preparation;
    final deadline =
        prep?.deadline ?? l.startsAt.subtract(PreparationChecklist.leadTime);
    const items = PreparationChecklist.standardItems;
    final done = prep == null ? 0 : prep.done.clamp(0, items.length);
    return PreparationChecklist(
      items: items,
      deadline: deadline,
      done: {
        for (var i = 0; i < done; i++)
          items[i].id: _now.subtract(Duration(minutes: 90 - i * 20)),
      },
    );
  }

  List<String> studentsOf(Lesson l) {
    final n = l.studentCount ?? 12;
    final seed = l.groupCode.codeUnits.fold(3, (a, b) => (a * 7 + b) % 97);
    return [for (var i = 0; i < n; i++) _names[(seed + i * 4) % _names.length]];
  }

  LessonWork? work(String id) {
    final l = lesson(id);
    if (l == null) return null;
    return LessonWork(
      lesson: l,
      checklist: checklistOf(l),
      students: studentsOf(l),
      report: _reports[id],
    );
  }

  /// "Yaqin muddatlar" dagi yozuv bajarilganmi (tayyorgarlik yoki hisobot).
  bool deadlineDone(String deadlineId) {
    final id = deadlineLessons[deadlineId];
    final l = id == null ? null : lesson(id);
    if (l == null) return false;
    return switch (deadlineId) {
      'd1' => checklistOf(l).isComplete || !_preparable(l.status),
      _ => _reports.containsKey(id) || l.status == LessonStatus.finished,
    };
  }

  /// Shu hafta ustoz topshirgan hisobotlar (haftalik natija uchun).
  int reportsSubmittedBy(String teacherId) => _reports.keys
      .map(lesson)
      .where((l) => l != null && l.teacherId == teacherId)
      .length;

  static bool _preparable(LessonStatus s) =>
      s == LessonStatus.planned || s == LessonStatus.preparing;

  // ------------------------------------------------------------ yozish

  String _target(Lesson l) => '${l.groupCode}, ${l.lessonNumber}-dars';

  /// Darsni yagona manbada almashtiradi.
  void _put(Lesson l) {
    final i = _store.lessons.indexWhere((x) => x.id == l.id);
    if (i >= 0) {
      _store.lessons[i] = l;
    } else {
      _overrides[l.id] = l;
    }
  }

  /// Admin taqvimidagi o'zgarish (bekor qilish, ko'chirish) ustozga ham
  /// ko'rinsin: bugungi tayanch dars bo'lsa, o'sha yerda almashtiriladi.
  void syncFromCalendar(Lesson l) {
    final i = _store.lessons.indexWhere((x) => x.id == l.id);
    if (i >= 0) _store.lessons[i] = l;
  }

  Result<LessonWork> start(String id, AppUser by) {
    final l = lesson(id);
    if (l == null) return const Result.err(NotFoundFailure());
    if (l.teacherId != by.id) {
      return const Result.err(PermissionDeniedFailure());
    }
    final next = l.transitionTo(LessonStatus.preparing);
    final moved = next.valueOrNull;
    if (moved == null) return Result.err(next.failureOrNull!);
    final checklist = checklistOf(l);
    _checklists[id] = checklist;
    _put(moved.copyWith(preparation: checklist.summary));
    _store.audit.record(
      by,
      AuditArea.lessons,
      'Tayyorgarlikni boshladi',
      _target(l),
    );
    return Result.ok(work(id)!);
  }

  Result<LessonWork> setItem(
    String id,
    String itemId, {
    required bool done,
    required AppUser by,
  }) {
    var l = lesson(id);
    if (l == null) return const Result.err(NotFoundFailure());
    if (l.teacherId != by.id) {
      return const Result.err(PermissionDeniedFailure());
    }
    if (!_preparable(l.status)) {
      return Result.err(
        InvalidTransitionFailure(l.status, LessonStatus.preparing),
      );
    }
    if (l.status == LessonStatus.planned) {
      final started = start(id, by);
      if (started.failureOrNull case final f?) return Result.err(f);
      l = lesson(id)!;
    }
    final before = checklistOf(l);
    final checklist = before.withItem(itemId, done: done, at: _now);
    _checklists[id] = checklist;
    _put(l.copyWith(preparation: checklist.summary));
    if (checklist.isComplete && !before.isComplete) {
      _store.audit.record(
        by,
        AuditArea.lessons,
        'Darsga tayyorgarlikni yakunladi',
        _target(l),
        details: checklist.anyLate ? 'Muddatdan keyin' : null,
      );
    }
    return Result.ok(work(id)!);
  }

  Result<LessonWork> submit(String id, LessonReportInput input, AppUser by) {
    final l = lesson(id);
    if (l == null) return const Result.err(NotFoundFailure());
    if (l.teacherId != by.id) {
      return const Result.err(PermissionDeniedFailure());
    }
    // Ikkinchi yuborish: holat allaqachon "Tugadi" — rad etiladi.
    final next = l.transitionTo(LessonStatus.finished);
    final finished = next.valueOrNull;
    if (finished == null) return Result.err(next.failureOrNull!);
    final report = LessonReport(
      attended: input.attended,
      total: studentsOf(l).length,
      coveredTopic: input.coveredTopic,
      homework: input.homework,
      note: input.note,
      submittedAt: _now,
    );
    _reports[id] = report;
    _put(finished);
    final late = report.isLate(l.reportDeadline);
    final details =
        'Davomat ${report.attended}/${report.total}${late ? ', kechikkan' : ''}';
    _store.audit.record(
      by,
      AuditArea.lessons,
      'Hisobot yubordi',
      _target(l),
      details: details,
    );
    _store.teachers.log(
      l.teacherId,
      'Dars hisobotini topshirdi',
      '${_target(l)}. $details',
    );
    return Result.ok(work(id)!);
  }

  /// Admin qabul qilgan hisobot.
  void accept(String id) {
    final r = _reports[id];
    if (r != null) _reports[id] = r.accept();
  }
}
