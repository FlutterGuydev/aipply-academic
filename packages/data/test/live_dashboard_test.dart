import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

/// Boshqaruv paneli modullardan hisoblanadi: o'zgarish darhol raqamga tushadi.
void main() {
  final now = DateTime(2026, 12, 23, 11, 50);
  late DemoBackend backend;
  late GetAdminDashboard get;

  final lead = AppUser(
    id: 'u_shahnoza',
    firstName: 'Shahnoza',
    lastName: 'Yusupova',
    phone: PhoneNumber.parse('909990011').valueOrNull!,
    role: UserRole.academicLead,
  );

  setUp(() {
    backend = DemoBackend(clock: FixedClock(now));
    get = GetAdminDashboard(backend.dashboard, FixedClock(now));
  });

  test('dizayndagi asosiy raqamlar modullardan chiqadi', () async {
    final d = (await get()).valueOrNull!;
    final m = d.metrics;
    expect(m.lessonsToday, d.todayLessons.length);
    expect(m.overdueTasks, 6);
    expect(m.overdueMoreThanDay, 4);
    expect(m.reviewQueue, 3);
    expect(m.levelApplications, 2);
    expect(m.applicationsAtFinalDecision, 1);
    expect(m.activeTeachers, 16);
    expect(m.activeGroups, 24);
    expect(m.highRiskGroups, 2);
    expect(m.pendingTasks, 18);
    expect(m.tasksDueToday, 7);
    expect(d.urgentAlerts.single.lesson.groupCode, 'SIP-21');
    expect(
      d.pendingDecisions.map((x) => x.kind),
      containsAll([
        DecisionKind.levelApplication,
        DecisionKind.curriculumVersion,
        DecisionKind.appeal,
        DecisionKind.kpiSettings,
      ]),
    );
    expect(
      d.warnings.map((w) => w.title),
      containsAll([
        '204-xona ikki marta band',
        'Rustam Qodirov yuklamasi 112%',
        'AV-03 dasturdan orqada',
      ]),
    );
    // Audit jurnalining oxirgi yozuvlari.
    expect(d.recentActivity, hasLength(4));
  });

  test(
    'darsni bekor qilish va arizaga qaror raqamlarni o\'zgartiradi',
    () async {
      final before = (await get()).valueOrNull!;
      final lesson = before.todayLessons.firstWhere(
        (l) => l.status == LessonStatus.planned,
      );
      final cancelled = await backend.academic.calendar.cancel(
        lesson.id,
        reason: 'Xona ta\'mirlanmoqda, dars ko\'chiriladi',
        by: lead,
      );
      expect(cancelled.failureOrNull, isNull);

      final decided = await backend.growth.promotion.decide(
        'app_madina',
        approve: true,
        note: 'Barcha talablar bajarilgan, ikki ijobiy tavsiya bor.',
        by: lead,
      );
      expect(decided.failureOrNull, isNull);

      final after = (await get()).valueOrNull!;
      expect(after.metrics.lessonsToday, before.metrics.lessonsToday - 1);
      expect(after.todayLessons.map((l) => l.id), isNot(contains(lesson.id)));
      expect(after.metrics.levelApplications, 1);
      expect(after.metrics.applicationsAtFinalDecision, 0);
      expect(
        after.pendingDecisions.where(
          (x) => x.kind == DecisionKind.levelApplication,
        ),
        isEmpty,
      );
      // Qaror audit jurnaliga yozildi va "So'nggi harakatlar"da ko'rinadi.
      expect(after.recentActivity.first.title, startsWith('Shahnoza Yusupova'));
    },
  );

  test("yangi filial bo'sh", () async {
    expect((await get(branchId: 'b3')).valueOrNull!.isEmpty, isTrue);
  });
}
