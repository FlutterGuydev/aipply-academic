import 'package:domain/domain.dart';

import 'demo_store.dart';

/// "Rivojlanish" moduli uchun demo. Rejalarning o'zi [DemoTeachers] da
/// turadi; o'zgarishlar `planOverrides` ga yoziladi — shuning uchun ustoz
/// profilidagi "Rivojlanish" bo'limi ham yangilanadi.
final class DemoDevelopment {
  DemoDevelopment(this._store) {
    // Jonli ko'rinish uchun: ikki ustozda maqsad muddati o'tgan, bittasida
    // hali reja tuzilmagan.
    for (final (id, days) in const [('u_rustam', -4), ('u_kamron', -1)]) {
      final p = _store.teachers.developmentPlan(id);
      if (p == null || p.goals.length < 2) continue;
      final g = p.goals[1];
      _store.teachers.planOverrides[id] = _copy(
        p,
        goals: [
          for (final x in p.goals)
            x.id == g.id
                ? DevelopmentGoal(
                    id: g.id,
                    title: g.title,
                    evidence: g.evidence,
                    dueDate: _store.now.dateOnly.add(Duration(days: days)),
                    status: g.status,
                  )
                : x,
        ],
      );
    }
    final empty = _store.teachers.developmentPlan('u_shahzoda');
    if (empty != null) {
      _store.teachers.planOverrides['u_shahzoda'] = DevelopmentPlan(
        year: empty.year,
        quarter: empty.quarter,
        goals: const [],
        mentorName: empty.mentorName,
      );
    }
  }

  final DemoStore _store;
  var _seq = 0;

  PlanOverview? overview(String teacherId) {
    final t = _store.teachers.byId(teacherId);
    final plan = _store.teachers.developmentPlan(teacherId);
    if (t == null || plan == null) return null;
    return PlanOverview(
      teacherId: t.id,
      teacherName: t.fullName,
      initials: t.initials,
      branchId: t.branchId,
      plan: plan,
    );
  }

  /// Faol va moslashuvdagi ustozlar.
  List<PlanOverview> all() => [
    for (final t in _store.teachers.teachers)
      if (t.status == TeacherStatus.active ||
          t.status == TeacherStatus.onboarding)
        ?overview(t.id),
  ];

  PlanOverview _save(String teacherId, DevelopmentPlan plan) {
    _store.teachers.planOverrides[teacherId] = plan;
    return overview(teacherId)!;
  }

  static DevelopmentPlan _copy(
    DevelopmentPlan p, {
    List<DevelopmentGoal>? goals,
    String? mentorName,
    String? mentorNote,
    DateTime? nextMeeting,
  }) => DevelopmentPlan(
    year: p.year,
    quarter: p.quarter,
    goals: goals ?? p.goals,
    mentorName: mentorName ?? p.mentorName,
    mentorNote: mentorNote ?? p.mentorNote,
    nextMeeting: nextMeeting ?? p.nextMeeting,
  );

  Result<PlanOverview> addGoal(String teacherId, NewGoal g, AppUser by) {
    final o = overview(teacherId);
    if (o == null) return const Result.err(NotFoundFailure());
    final goal = DevelopmentGoal(
      id: 'g_new_${_seq++}_$teacherId',
      title: g.title,
      evidence: g.evidence,
      dueDate: g.dueDate,
      status: GoalStatus.notStarted,
    );
    final result = _save(
      teacherId,
      _copy(o.plan, goals: [...o.plan.goals, goal]),
    );
    _store.audit.record(
      by,
      AuditArea.growth,
      "Maqsad qo'shdi",
      o.teacherName,
      details: '${g.title}, muddat ${_date(g.dueDate)}',
    );
    _store.teachers.log(
      teacherId,
      "Rivojlanish rejasiga maqsad qo'shildi",
      '${by.fullName}: ${g.title}',
    );
    return Result.ok(result);
  }

  Result<PlanOverview> setGoalStatus(
    String teacherId,
    String goalId,
    GoalStatus next,
    String? note,
    AppUser by,
  ) {
    final o = overview(teacherId);
    if (o == null) return const Result.err(NotFoundFailure());
    final goal = o.plan.goals.where((g) => g.id == goalId).firstOrNull;
    if (goal == null) return const Result.err(NotFoundFailure());
    final result = _save(
      teacherId,
      _copy(
        o.plan,
        goals: [
          for (final g in o.plan.goals)
            g.id == goalId ? g.copyWith(status: next, evidenceNote: note) : g,
        ],
      ),
    );
    final approved = next == GoalStatus.approved;
    _store.audit.record(
      by,
      AuditArea.growth,
      approved ? 'Maqsadni tasdiqladi' : 'Maqsadni boshladi',
      o.teacherName,
      details: approved ? '${goal.title}. Dalil: $note' : goal.title,
    );
    _store.teachers.log(
      teacherId,
      approved
          ? 'Rivojlanish maqsadi tasdiqlandi'
          : 'Rivojlanish maqsadi bajarilmoqda',
      '${goal.title}, ${by.fullName}',
    );
    return Result.ok(result);
  }

  /// Ustoz dalil yubordi: maqsad "Bajarilmoqda"da qoladi, izoh saqlanadi va
  /// mentor/metodist tasdiqlaydi.
  Result<PlanOverview> submitEvidence(
    String teacherId,
    String goalId,
    String note,
    AppUser by,
  ) {
    final o = overview(teacherId);
    if (o == null) return const Result.err(NotFoundFailure());
    final goal = o.plan.goals.where((g) => g.id == goalId).firstOrNull;
    if (goal == null) return const Result.err(NotFoundFailure());
    if (goal.status != GoalStatus.inProgress) {
      return Result.err(
        InvalidTransitionFailure(goal.status, GoalStatus.approved),
      );
    }
    final result = _save(
      teacherId,
      _copy(
        o.plan,
        goals: [
          for (final g in o.plan.goals)
            g.id == goalId ? g.copyWith(evidenceNote: note) : g,
        ],
      ),
    );
    _store.audit.record(
      by,
      AuditArea.growth,
      'Maqsad dalilini yubordi',
      o.teacherName,
      details: '${goal.title}. Dalil: $note',
    );
    _store.teachers.log(
      teacherId,
      'Maqsad dalili tekshiruvga yuborildi',
      '${goal.title}: $note',
    );
    _store.staffNotifications.insert(
      0,
      AppNotification(
        id: 's_goal_${teacherId}_$goalId',
        kind: NotificationKind.application,
        title: 'Maqsad dalili yuborildi',
        body: '${o.teacherName}: ${goal.title}. Tasdiq kutmoqda.',
        createdAt: _store.now,
        isRead: false,
      ),
    );
    return Result.ok(result);
  }

  Result<PlanOverview> updateMentorNote(
    String teacherId,
    String note,
    DateTime? meeting,
    AppUser by,
  ) {
    final o = overview(teacherId);
    if (o == null) return const Result.err(NotFoundFailure());
    final result = _save(
      teacherId,
      _copy(
        o.plan,
        mentorName: o.plan.mentorName ?? by.fullName,
        mentorNote: note,
        nextMeeting: meeting,
      ),
    );
    _store.audit.record(
      by,
      AuditArea.growth,
      'Mentor izohini yangiladi',
      o.teacherName,
      details: meeting == null ? null : 'Keyingi suhbat ${_date(meeting)}',
    );
    _store.teachers.log(
      teacherId,
      'Mentor izohi yangilandi',
      [
        by.fullName,
        if (meeting != null) 'keyingi suhbat ${_date(meeting)}',
      ].join(', '),
    );
    return Result.ok(result);
  }

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}
