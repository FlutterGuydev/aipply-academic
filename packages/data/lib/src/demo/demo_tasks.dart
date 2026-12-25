import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Vazifa tafsilotlari va ish oqimi (Jarayon 02) uchun demo ma'lumot.
///
/// Vazifalar ro'yxati [DemoStore.tasks] da; bu yerda faqat har biriga
/// tegishli tavsif, materiallar va tarix saqlanadi.
final class DemoTasks {
  DemoTasks(this._store);

  final DemoStore _store;

  DateTime get _now => _store.now;
  DateTime _ago(Duration d) => _now.subtract(d);

  static const _nilufar = 'Nilufar Saidova';
  static const _sardor = 'Sardor Umarov';

  late final Map<String, _TaskMeta> _meta = {
    't_test': _TaskMeta(
      by: _nilufar,
      at: _ago(const Duration(days: 1, hours: 2)),
      description:
          "Har hafta o'tkaziladigan metodika testi. 20 ta savol, 30 daqiqa. "
          'Natijani skrinshot yoki PDF qilib biriktiring.',
      requirements: const [
        '20 ta savolning hammasiga javob bering',
        "Natija sahifasining skrinshoti yoki PDF fayli",
      ],
    ),
    't_video': _TaskMeta(
      by: _sardor,
      at: _ago(const Duration(days: 3, hours: 4)),
      description:
          "3-modul («Kontekst bilan ishlash») uchun o'quvchilarga qisqa "
          'tushuntirish videosi.',
      requirements: const [
        '5–7 daqiqa davomiylik',
        'MP4, 1080p',
        "O'zbekcha subtitr",
      ],
      materials: const [
        TaskFile('3-modul_ssenariy.docx', 48),
        TaskFile('Video_talablari.pdf', 312),
      ],
    ),
    't_rework': _TaskMeta(
      by: _nilufar,
      at: _ago(const Duration(days: 4, hours: 1)),
      description:
          "PE-11 guruhi uchun 12-darsdan keyingi uy vazifalari to'plami: "
          "6 ta topshiriq, har biriga javob namunasi.",
      requirements: const [
        '6 ta topshiriq',
        'Har biriga javob namunasi va baholash mezoni',
      ],
      materials: const [TaskFile('Uy_vazifa_shablon.docx', 36)],
    ),
    't_overdue': _TaskMeta(
      by: _sardor,
      at: _ago(const Duration(days: 5, hours: 3)),
      description:
          "SIP-24 guruhining o'rtadagi natijalari: davomat, uy vazifalari va "
          "xavf ostidagi o'quvchilar.",
      requirements: const [
        "Har bir o'quvchi bo'yicha qisqa izoh",
        "Xavf ostidagilar uchun yordam rejasi",
      ],
      materials: const [TaskFile('Oraliq_hisobot_shablon.xlsx', 22)],
    ),
    't_review': _TaskMeta(
      by: _nilufar,
      at: _ago(const Duration(days: 2, hours: 6)),
      description: "Keyingi oy ochiq dars uchun batafsil reja.",
      requirements: const [
        'Maqsad va natijalar',
        'Vaqt taqsimoti',
        'Materiallar',
      ],
    ),
    't_old': _TaskMeta(
      by: _nilufar,
      at: _ago(const Duration(days: 10)),
      description: 'Yanvar oyi uchun barcha guruhlarning dars rejasi.',
    ),
    't_offer': _TaskMeta(
      by: _sardor,
      at: _ago(const Duration(days: 14)),
      description: "Darslikning 2-bobi bo'yicha takliflar.",
    ),
  };

  late final Map<String, List<TaskEvent>> _history = {
    for (final t in _store.tasks) t.id: _seedHistory(t),
  };

  /// Tavsif: Madina vazifalari qo'lda yozilgan, qolganlari namunadan.
  _TaskMeta _metaOf(AcademicTask t) => _meta[t.id] ??= _seedMeta(t);

  String _nameOf(String teacherId) =>
      _store.teachers.byId(teacherId)?.fullName ?? teacherId;

  /// Boshqa ustozlarga berilgan vazifalar uchun tavsif (demo).
  _TaskMeta _seedMeta(AcademicTask t) {
    final latest = _ago(const Duration(days: 3, hours: 1));
    final byDeadline = t.deadline.subtract(const Duration(days: 4));
    return _TaskMeta(
      by: t.id.hashCode.isEven ? _sardor : _nilufar,
      at: byDeadline.isBefore(latest) ? byDeadline : latest,
      description:
          '«${t.title}» bo\'yicha topshiriq. Natijani fayl qilib '
          'biriktiring.',
      requirements: const [
        'Fayl ko\'rinishida topshiring',
        'Muddatga rioya qiling',
      ],
    );
  }

  List<TaskEvent> _seedHistory(AcademicTask t) {
    if (t.assigneeId != _store.madina.id) return _seedOtherHistory(t);
    final meta = _metaOf(t);
    final me = _store.madina.fullName;
    final events = [
      TaskEvent(kind: TaskEventKind.assigned, byName: meta.by, at: meta.at),
    ];
    void add(
      TaskEventKind kind,
      Duration ago, {
      String? by,
      String? comment,
      List<TaskFile> files = const [],
    }) => events.add(
      TaskEvent(
        kind: kind,
        byName: by ?? me,
        at: _ago(ago),
        comment: comment,
        files: files,
      ),
    );

    switch (t.id) {
      case 't_video':
        add(TaskEventKind.started, const Duration(days: 2, hours: 5));
      case 't_rework':
        add(TaskEventKind.started, const Duration(days: 4));
        add(
          TaskEventKind.submitted,
          const Duration(days: 2, hours: 3),
          files: const [TaskFile('PE-11_uy_vazifa.docx', 64)],
        );
        add(
          TaskEventKind.returned,
          const Duration(days: 1, hours: 1),
          by: _nilufar,
          comment:
              "3- va 5-topshiriqlarda javob namunasi yo'q. Har bir topshiriqqa "
              'baholash mezonini ham qo\'shing.',
        );
      case 't_overdue':
        add(TaskEventKind.started, const Duration(days: 3, hours: 2));
      case 't_review':
        add(TaskEventKind.started, const Duration(days: 2));
        add(
          TaskEventKind.submitted,
          const Duration(hours: 5),
          comment: "Reja 90 daqiqaga mo'ljallangan.",
          files: const [TaskFile('Ochiq_dars_reja.pdf', 220)],
        );
      case 't_old':
        add(TaskEventKind.started, const Duration(days: 8));
        add(
          TaskEventKind.submitted,
          const Duration(days: 4),
          files: const [TaskFile('Yanvar_dars_rejasi.xlsx', 58)],
        );
        add(
          TaskEventKind.approved,
          const Duration(days: 3),
          by: _nilufar,
          comment: 'Yaxshi tuzilgan, rahmat.',
        );
      case 't_offer':
        add(TaskEventKind.started, const Duration(days: 13));
        add(
          TaskEventKind.submitted,
          const Duration(days: 10),
          files: const [TaskFile('Darslik_takliflar.docx', 40)],
        );
        add(TaskEventKind.approved, const Duration(days: 9), by: _sardor);
    }
    return events;
  }

  /// Madinadan boshqa ustozlar: holatga mos qisqa tarix.
  List<TaskEvent> _seedOtherHistory(AcademicTask t) {
    final meta = _metaOf(t);
    final name = _nameOf(t.assigneeId);
    final file = [TaskFile('${t.title.replaceAll(' ', '_')}.pdf', 180)];
    DateTime after(int hours) => meta.at.add(Duration(hours: hours));
    final s = t.status;
    return [
      TaskEvent(kind: TaskEventKind.assigned, byName: meta.by, at: meta.at),
      if (s != TaskStatus.newTask)
        TaskEvent(kind: TaskEventKind.started, byName: name, at: after(20)),
      if (s == TaskStatus.inReview)
        TaskEvent(
          kind: TaskEventKind.submitted,
          byName: name,
          at: _ago(Duration(hours: 4 + t.id.length % 20)),
          files: file,
        ),
      if (s == TaskStatus.rework || s == TaskStatus.approved)
        TaskEvent(
          kind: TaskEventKind.submitted,
          byName: name,
          at: after(44),
          files: file,
        ),
      if (s == TaskStatus.rework)
        TaskEvent(
          kind: TaskEventKind.returned,
          byName: meta.by,
          at: after(60),
          comment:
              "Talablarning ikkinchi bandi bajarilmagan. Qayta ko'rib chiqing.",
        ),
      if (s == TaskStatus.approved)
        TaskEvent(kind: TaskEventKind.approved, byName: meta.by, at: after(66)),
    ];
  }

  /// Admin ro'yxati uchun qator.
  TaskRow row(AcademicTask t) {
    final meta = _metaOf(t);
    final teacher = _store.teachers.byId(t.assigneeId);
    return TaskRow(
      task: t,
      assigneeName: teacher?.fullName ?? t.assigneeId,
      branchId: teacher?.branchId ?? 'b1',
      assignedByName: meta.by,
      assignedAt: meta.at,
    );
  }

  /// Yangi vazifa: ro'yxatga, tavsif va "Berildi" voqeasi bilan.
  AcademicTask add(
    AcademicTask task, {
    required AppUser by,
    required List<String> requirements,
  }) {
    _store.tasks.add(task);
    _meta[task.id] = _TaskMeta(
      by: by.fullName,
      at: _now,
      description: task.description ?? '',
      requirements: requirements,
    );
    _history[task.id] = [
      TaskEvent(kind: TaskEventKind.assigned, byName: by.fullName, at: _now),
    ];
    return task;
  }

  /// Muddatni o'zgartiradi (holat o'zgarmaydi).
  Result<TaskDetail> setDeadline(String id, DateTime deadline) {
    final i = _store.tasks.indexWhere((t) => t.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    final t = _store.tasks[i];
    _store.tasks[i] = AcademicTask(
      id: t.id,
      title: t.title,
      description: t.description,
      deadline: deadline,
      status: t.status,
      priority: t.priority,
      assigneeId: t.assigneeId,
    );
    return Result.ok(detail(id)!);
  }

  TaskDetail? detail(String id) {
    final task = _store.tasks.where((t) => t.id == id).firstOrNull;
    if (task == null) return null;
    final meta = _metaOf(task);
    return TaskDetail(
      task: AcademicTask(
        id: task.id,
        title: task.title,
        description: task.description ?? meta.description,
        deadline: task.deadline,
        status: task.status,
        priority: task.priority,
        assigneeId: task.assigneeId,
      ),
      assignedByName: meta.by,
      assignedAt: meta.at,
      requirements: meta.requirements,
      materials: meta.materials,
      history: List.unmodifiable(_history[id] ??= _seedHistory(task)),
    );
  }

  /// Holatni o'zgartiradi. Ruxsat etilmagan o'tish (masalan, ikkinchi marta
  /// topshirish) — xato, tarix o'zgarmaydi.
  Result<TaskDetail> transition(String id, TaskStatus next, TaskEvent event) {
    final i = _store.tasks.indexWhere((t) => t.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    return _store.tasks[i].transitionTo(next, now: _now).map((updated) {
      _store.tasks[i] = updated;
      (_history[id] ??= _seedHistory(updated)).add(event);
      final log = switch (event.kind) {
        TaskEventKind.submitted => 'Vazifani topshirdi',
        TaskEventKind.approved => 'Vazifasi tasdiqlandi',
        TaskEventKind.returned => 'Vazifasi qayta ishlashga qaytarildi',
        _ => null,
      };
      if (log != null) {
        _store.teachers.log(updated.assigneeId, log, updated.title);
      }
      return detail(id)!;
    });
  }
}

final class _TaskMeta {
  const _TaskMeta({
    required this.by,
    required this.at,
    required this.description,
    this.requirements = const [],
    this.materials = const [],
  });

  final String by;
  final DateTime at;
  final String description;
  final List<String> requirements;
  final List<TaskFile> materials;
}
