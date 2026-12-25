import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Sifat nazorati: dars kuzatuvlari, natijalar va e'tirozlar (demo).
///
/// Natijalar ustozlar profilidagi baholashlardan olinadi; yangi baho va
/// e'tiroz yechimi profilga ham qaytadi ([DemoTeachers.evaluationUpdates]).
final class DemoObservations {
  DemoObservations(this._store);

  final DemoStore _store;

  DateTime get _now => _store.now;
  DateTime _day(int offset, [int hour = 0, int minute = 0]) =>
      _now.dateOnly.add(Duration(days: offset, hours: hour, minutes: minute));

  static const evaluators = [
    Evaluator(
      id: 'u_nilufar',
      name: 'Nilufar Saidova',
      role: UserRole.methodist,
    ),
    Evaluator(
      id: 'u_dilnoza',
      name: 'Dilnoza Rahimova',
      role: UserRole.methodist,
    ),
    Evaluator(
      id: 'u_shahnoza',
      name: 'Shahnoza Yusupova',
      role: UserRole.academicLead,
    ),
  ];

  static Evaluator _evaluatorNamed(String name) => evaluators.firstWhere(
    (e) => e.name == name,
    orElse: () => evaluators.first,
  );

  late final List<Observation> _items = [..._seedResults(), ..._seedQueue()];

  List<Observation> get all => List.unmodifiable(_items);

  Observation? byId(String id) => _items.where((o) => o.id == id).firstOrNull;

  // ------------------------------------------------------------ boshlang'ich

  List<Observation> _seedResults() {
    final result = <Observation>[];
    for (final t in _store.teachers.teachers) {
      if (t.status == TeacherStatus.onboarding) continue;
      for (final (i, raw) in _store.teachers.evaluations(t.id).indexed) {
        // Dashboard'dagi "Baholashga e'tiroz — PE-08, Rustam Qodirov" bilan
        // bir xil bo'lishi uchun e'tiroz bildirilgan dars PE-08 guruhida.
        final e = raw.status == EvaluationStatus.appealed && t.id == 'u_rustam'
            ? _pe08(raw)
            : raw;
        final at = e.date.add(const Duration(hours: 10));
        final ev = _evaluatorNamed(e.evaluatorName);
        final status = switch (e.status) {
          EvaluationStatus.newResult => ObservationStatus.newResult,
          EvaluationStatus.appealed => ObservationStatus.appealed,
          EvaluationStatus.finalized => ObservationStatus.finalized,
        };
        final published = at.add(const Duration(hours: 6));
        EvaluationAppeal? appeal;
        if (status == ObservationStatus.appealed) {
          final filed = published.add(const Duration(days: 1));
          final latest = _now.subtract(const Duration(hours: 2));
          appeal = EvaluationAppeal(
            reason:
                "Kuzatuv darsning faqat birinchi yarmida bo'ldi, amaliy qism "
                "ko'rilmadi. Guruh bilan ishlash bahosini qayta ko'rishni so'rayman.",
            filedAt: filed.isAfter(latest) ? latest : filed,
          );
        } else if (t.id == 'u_akmal' && i == 1) {
          // Ko'rib chiqilgan e'tiroz namunasi.
          appeal = EvaluationAppeal(
            reason:
                "Darsda proyektor ishlamadi, shuning uchun taqdimot qismi "
                "qisqardi. Bu holatni hisobga olishingizni so'rayman.",
            filedAt: published.add(const Duration(days: 1)),
            decision: AppealDecision.upheld,
            resolvedByName: 'Shahnoza Yusupova',
            resolvedAt: published.add(const Duration(days: 3)),
            comment:
                "Texnik muammo bahoga ta'sir qilmagan: vaqtni boshqarish mezoni "
                "bo'yicha baho o'zgarmaydi.",
          );
        }
        result.add(
          Observation(
            id: e.id,
            teacherId: t.id,
            teacherName: t.fullName,
            branchId: t.branchId,
            groupCode: e.groupCode,
            lessonNumber: e.lessonNumber,
            scheduledAt: at,
            evaluatorId: ev.id,
            evaluatorName: e.evaluatorName,
            status: status,
            marks: marksFor(e.score),
            score: e.score,
            comment: e.score >= 85
                ? 'Mavzu aniq tushuntirildi, amaliy qism yaxshi tashkil qilingan.'
                : "Dars tuzilishi yaxshi. Guruh bilan ishlash va vaqtni "
                      "taqsimlashga ko'proq e'tibor bering.",
            publishedAt: published,
            appeal: appeal,
          ),
        );
      }
    }
    return result;
  }

  LessonEvaluation _pe08(LessonEvaluation e) {
    final fixed = LessonEvaluation(
      id: e.id,
      date: e.date,
      groupCode: 'PE-08',
      lessonNumber: 3,
      evaluatorName: e.evaluatorName,
      evaluatorRole: e.evaluatorRole,
      score: e.score,
      status: e.status,
    );
    (_store.teachers.evaluationUpdates['u_rustam'] ??= {})[e.id] = fixed;
    return fixed;
  }

  List<Observation> _seedQueue() {
    Observation queued(String id, String teacherId, DateTime at, Evaluator ev) {
      final t = _store.teachers.byId(teacherId)!;
      final g = _store.teachers.profile(teacherId)!.groups.first;
      return Observation(
        id: id,
        teacherId: t.id,
        teacherName: t.fullName,
        branchId: t.branchId,
        groupCode: g.code,
        lessonNumber: g.lessonsDone,
        scheduledAt: at,
        evaluatorId: ev.id,
        evaluatorName: ev.name,
        status: ObservationStatus.scheduled,
      );
    }

    return [
      queued('o_q1', 'u_kamron', _day(-2, 15), evaluators[0]),
      queued('o_q2', 'u_akmal', _day(-1, 10), evaluators[1]),
      queued(
        'o_q3',
        'u_malika',
        _store.at(const Duration(hours: -3)),
        evaluators[0],
      ),
      queued('o_q4', 'u_jasur', _day(1, 11), evaluators[0]),
    ];
  }

  static final _marksCache = <int, Map<ObservationCriterion, int>>{};

  /// [score] ga aniq teng bo'ladigan, imkon qadar tekis baholar.
  /// Bunday kombinatsiya bo'lmasa — bo'sh (eski tizim natijasi).
  static Map<ObservationCriterion, int> marksFor(int score) =>
      _marksCache.putIfAbsent(score, () {
        const cs = ObservationCriterion.values;
        const m = ObservationCriterion.maxMark;
        List<int>? best;
        var bestSpread = 1 << 30;
        final v = List.filled(cs.length, 1);
        // Barcha 5^5 kombinatsiya: ball = Σ v·vazn/5, tekislik = Σ (5v − Σv)².
        for (var n = 0; n < 3125; n++) {
          var k = n, sum = 0, total = 0;
          for (var i = 0; i < cs.length; i++) {
            v[i] = k % m + 1;
            k ~/= m;
            sum += v[i] * cs[i].weight;
            total += v[i];
          }
          if (sum % m != 0 || sum ~/ m != score) continue;
          var spread = 0;
          for (final x in v) {
            spread += (cs.length * x - total) * (cs.length * x - total);
          }
          if (spread < bestSpread) {
            bestSpread = spread;
            best = [...v];
          }
        }
        final b = best;
        return b == null
            ? const {}
            : {for (var i = 0; i < cs.length; i++) cs[i]: b[i]};
      });

  // ------------------------------------------------------------- amallar

  ObservationOptions options() => ObservationOptions(
    teachers: [
      for (final t in _store.teachers.teachers)
        if (t.status == TeacherStatus.active)
          if (_store.teachers.profile(t.id)?.groups case final groups?
              when groups.isNotEmpty)
            ObservableTeacher(
              id: t.id,
              name: t.fullName,
              branchId: t.branchId,
              groups: {
                for (final g in groups)
                  g.code: (g.lessonsDone + 1).clamp(1, g.lessonsTotal),
              },
            ),
    ],
    evaluators: evaluators,
  );

  Result<Observation> schedule(NewObservation n, AppUser by) {
    final t = n.teacher!, ev = n.evaluator!;
    final o = Observation(
      id: 'o_n${_items.length}',
      teacherId: t.id,
      teacherName: t.name,
      branchId: t.branchId,
      groupCode: n.groupCode!,
      lessonNumber: t.groups[n.groupCode] ?? 1,
      scheduledAt: n.scheduledAt!,
      evaluatorId: ev.id,
      evaluatorName: ev.name,
      status: ObservationStatus.scheduled,
    );
    _items.add(o);
    _store.teachers.log(
      t.id,
      'Dars kuzatuvi belgilandi',
      '${o.groupCode}, ${o.lessonNumber}-dars, ${ev.name}',
    );
    _store.audit.record(
      by,
      AuditArea.quality,
      'Kuzatuv belgiladi',
      '${o.groupCode}, ${o.lessonNumber}-dars',
      details: '${t.name}, baholovchi ${ev.name}',
    );
    return Result.ok(o);
  }

  Result<Observation> evaluate(
    String id,
    Map<ObservationCriterion, int> marks,
    String comment,
    AppUser by,
  ) {
    final i = _items.indexWhere((o) => o.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    final o = _items[i];
    if (o.status != ObservationStatus.scheduled) {
      return Result.err(
        InvalidTransitionFailure(o.status, ObservationStatus.newResult),
      );
    }
    final score = observationScore(marks)!;
    final updated = Observation(
      id: o.id,
      teacherId: o.teacherId,
      teacherName: o.teacherName,
      branchId: o.branchId,
      groupCode: o.groupCode,
      lessonNumber: o.lessonNumber,
      scheduledAt: o.scheduledAt,
      evaluatorId: o.evaluatorId,
      evaluatorName: o.evaluatorName,
      status: ObservationStatus.newResult,
      marks: marks,
      score: score,
      comment: comment,
      publishedAt: _now,
    );
    _items[i] = updated;
    _toProfile(updated, EvaluationStatus.newResult);
    _store.teachers.log(
      o.teacherId,
      '${o.groupCode} darsi baholandi',
      '${by.fullName}, $score ball',
    );
    if (o.teacherId == _store.madina.id) {
      _store.notifications.insert(
        0,
        AppNotification(
          id: 'n_obs_${o.id}',
          kind: NotificationKind.evaluation,
          title: 'Yangi baholash natijasi',
          body: '${o.groupCode}, ${o.lessonNumber}-dars. Natija $score ball.',
          createdAt: _now,
          isRead: false,
        ),
      );
    }
    _store.audit.record(
      by,
      AuditArea.quality,
      'Darsni baholadi',
      '${o.groupCode}, ${o.lessonNumber}-dars',
      details: '${o.teacherName}, $score ball',
    );
    return Result.ok(updated);
  }

  Result<Observation> resolveAppeal(
    String id,
    AppealDecision decision,
    int? newScore,
    String comment,
    AppUser by,
  ) {
    final i = _items.indexWhere((o) => o.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    final o = _items[i];
    final appeal = o.appeal;
    if (o.status != ObservationStatus.appealed || appeal == null) {
      return Result.err(
        InvalidTransitionFailure(o.status, ObservationStatus.finalized),
      );
    }
    final revised = decision == AppealDecision.revised;
    final updated = Observation(
      id: o.id,
      teacherId: o.teacherId,
      teacherName: o.teacherName,
      branchId: o.branchId,
      groupCode: o.groupCode,
      lessonNumber: o.lessonNumber,
      scheduledAt: o.scheduledAt,
      evaluatorId: o.evaluatorId,
      evaluatorName: o.evaluatorName,
      status: ObservationStatus.finalized,
      marks: revised ? const {} : o.marks,
      score: revised ? newScore : o.score,
      comment: o.comment,
      publishedAt: o.publishedAt,
      appeal: EvaluationAppeal(
        reason: appeal.reason,
        filedAt: appeal.filedAt,
        decision: decision,
        resolvedByName: by.fullName,
        resolvedAt: _now,
        comment: comment,
        previousScore: revised ? o.score : null,
      ),
    );
    _items[i] = updated;
    _toProfile(updated, EvaluationStatus.finalized);
    final what = revised
        ? 'ball ${o.score} dan $newScore ga o\'zgardi'
        : "ball o'z kuchida qoldi";
    _store.teachers.log(
      o.teacherId,
      "Baholashga e'tirozi ko'rib chiqildi",
      '${o.groupCode}, $what',
    );
    _store.audit.record(
      by,
      AuditArea.quality,
      revised ? "E'tirozni qabul qildi" : "E'tirozni rad etdi",
      '${o.groupCode} baholashi, ${o.teacherName}',
      details: what,
    );
    return Result.ok(updated);
  }

  // ------------------------------------------------------- ustoz tomoni

  List<Observation> ofTeacher(String teacherId) =>
      _items.where((o) => o.teacherId == teacherId).toList();

  Observation _respond(
    Observation o,
    ObservationStatus status, {
    EvaluationAppeal? appeal,
  }) => Observation(
    id: o.id,
    teacherId: o.teacherId,
    teacherName: o.teacherName,
    branchId: o.branchId,
    groupCode: o.groupCode,
    lessonNumber: o.lessonNumber,
    scheduledAt: o.scheduledAt,
    evaluatorId: o.evaluatorId,
    evaluatorName: o.evaluatorName,
    status: status,
    marks: o.marks,
    score: o.score,
    comment: o.comment,
    publishedAt: o.publishedAt,
    appeal: appeal ?? o.appeal,
  );

  Result<Observation> accept(String id, AppUser by) {
    final i = _items.indexWhere((o) => o.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    final o = _items[i];
    if (o.status != ObservationStatus.newResult) {
      return Result.err(
        InvalidTransitionFailure(o.status, ObservationStatus.finalized),
      );
    }
    final updated = _respond(o, ObservationStatus.finalized);
    _items[i] = updated;
    _toProfile(updated, EvaluationStatus.finalized);
    _store.teachers.log(
      o.teacherId,
      'Baholash natijasini qabul qildi',
      '${o.groupCode}, ${o.lessonNumber}-dars, ${o.score} ball',
    );
    _store.audit.record(
      by,
      AuditArea.quality,
      'Natijani qabul qildi',
      '${o.groupCode}, ${o.lessonNumber}-dars',
      details: '${o.teacherName}, ${o.score} ball',
    );
    return Result.ok(updated);
  }

  Result<Observation> appeal(String id, String reason, AppUser by) {
    final i = _items.indexWhere((o) => o.id == id);
    if (i < 0) return const Result.err(NotFoundFailure());
    final o = _items[i];
    if (o.status != ObservationStatus.newResult) {
      return Result.err(
        InvalidTransitionFailure(o.status, ObservationStatus.appealed),
      );
    }
    final updated = _respond(
      o,
      ObservationStatus.appealed,
      appeal: EvaluationAppeal(reason: reason, filedAt: _now),
    );
    _items[i] = updated;
    _toProfile(updated, EvaluationStatus.appealed);
    _store.teachers.log(
      o.teacherId,
      "Baholashga e'tiroz bildirdi",
      '${o.groupCode}, ${o.lessonNumber}-dars: $reason',
    );
    _store.staffNotifications.insert(
      0,
      AppNotification(
        id: 's_appeal_${o.id}',
        kind: NotificationKind.evaluation,
        title: "Baholashga e'tiroz",
        body: "${o.teacherName} ${o.groupCode} baholashiga e'tiroz bildirdi.",
        createdAt: _now,
        isRead: false,
      ),
    );
    _store.audit.record(
      by,
      AuditArea.quality,
      "Baholashga e'tiroz bildirdi",
      '${o.groupCode}, ${o.lessonNumber}-dars',
      details: reason,
    );
    return Result.ok(updated);
  }

  void _toProfile(Observation o, EvaluationStatus status) {
    final ev = evaluators.where((e) => e.id == o.evaluatorId).firstOrNull;
    (_store.teachers.evaluationUpdates[o.teacherId] ??=
        {})[o.id] = LessonEvaluation(
      id: o.id,
      date: o.scheduledAt.dateOnly,
      groupCode: o.groupCode,
      lessonNumber: o.lessonNumber,
      evaluatorName: o.evaluatorName,
      evaluatorRole: ev?.role ?? UserRole.methodist,
      score: o.score!,
      status: status,
    );
  }
}
