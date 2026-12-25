import 'package:domain/domain.dart';

import 'demo_announcements.dart';
import 'demo_audit.dart';
import 'demo_lesson_work.dart';
import 'demo_onboarding.dart';
import 'demo_schedule.dart';
import 'demo_tasks.dart';
import 'demo_teachers.dart';

/// Demo ma'lumotlar manbai. Barcha vaqtlar joriy vaqtga nisbatan qurilgan,
/// shuning uchun ilova istalgan paytda dizayndagidek "jonli" ko'rinadi.
///
/// Haqiqiy backend (Firebase) ulanganda bu sinf ishlatilmaydi — faqat
/// repository implementatsiyalari almashadi (OCP/DIP).
final class DemoStore {
  DemoStore(this._clock) {
    final now = _clock.now();
    // 10 daqiqaga yaxlitlangan tayanch vaqt. Kechqurun darslar yarim tundan
    // oshib ketmasligi uchun tayanch 15:20 dan keyin surilmaydi.
    final rounded = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute - now.minute % 10,
    );
    final latest = DateTime(now.year, now.month, now.day, 15, 20);
    anchor = rounded.isAfter(latest) ? latest : rounded;
  }

  final Clock _clock;
  late final DateTime anchor;

  DateTime get now => _clock.now();

  /// Demo rejimda Telegram yo'q — kirish kodi doim shu.
  static const loginCode = '123456';
  static const latency = Duration(milliseconds: 350);

  DateTime at(Duration offset) => anchor.add(offset);

  /// Audit jurnali: har bir modul o'zgarishni shu yerga yozadi.
  late final audit = DemoAudit(this);

  /// Ustozlar moduli ma'lumoti.
  late final teachers = DemoTeachers(this);

  /// Onbording moduli ma'lumoti.
  late final onboarding = DemoOnboarding(this);

  // ---------------------------------------------------------------- users
  late final Map<String, AppUser> usersByPhone = {
    for (final u in [madina, bekzod, sardor, nilufar, shahnoza]) u.phone.digits: u,
  };

  late final madina = AppUser(
    id: 'u_madina',
    firstName: 'Madina',
    lastName: 'Karimova',
    phone: _phone('901234567'),
    role: UserRole.teacher,
    level: TeacherLevel.teacher,
    branchIds: const ['b1'],
    direction: 'Prompt Engineering',
  );

  /// Kandidat (sinov muddati): ustoz ilovasida 14 kunlik dasturni ko'radi.
  late final bekzod = AppUser(
    id: 'u_bekzod',
    firstName: 'Bekzod',
    lastName: 'Aliyev',
    phone: _phone('901110008'),
    role: UserRole.teacher,
    level: TeacherLevel.candidate,
    branchIds: const ['b1'],
    direction: 'AI vositalari',
  );

  late final sardor = AppUser(
    id: 'u_sardor',
    firstName: 'Sardor',
    lastName: 'Umarov',
    phone: _phone('907654321'),
    role: UserRole.manager,
    branchIds: const ['b1', 'b2', 'online'],
  );

  late final nilufar = AppUser(
    id: 'u_nilufar',
    firstName: 'Nilufar',
    lastName: 'Saidova',
    phone: _phone('935550011'),
    role: UserRole.methodist,
    branchIds: const ['b1', 'b2'],
  );

  late final shahnoza = AppUser(
    id: 'u_shahnoza',
    firstName: 'Shahnoza',
    lastName: 'Yusupova',
    phone: _phone('909990011'),
    role: UserRole.academicLead,
    branchIds: const ['b1', 'b2', 'online'],
  );

  static PhoneNumber _phone(String d) => PhoneNumber.parse(d).valueOrNull!;

  // -------------------------------------------------------------- branches
  /// Sozlamalarda yangi filial qo'shilsa, shu ro'yxatga ham tushadi.
  final List<Branch> branches = [
    const Branch(id: 'b1', name: '1-filial'),
    const Branch(id: 'b2', name: '2-filial'),
    const Branch(id: 'online', name: 'Onlayn'),
    const Branch(id: 'b3', name: '3-filial (yangi)'),
  ];

  // --------------------------------------------------------------- lessons
  Lesson _lesson({
    required String id,
    required String group,
    required int number,
    required String topic,
    required String room,
    required Duration start,
    required LessonStatus status,
    String teacherId = 'u_madina',
    String teacherName = 'Madina Karimova',
    LessonPreparation? preparation,
    String? absenceNote,
  }) => Lesson(
    id: id,
    groupCode: group,
    lessonNumber: number,
    topic: topic,
    room: room,
    startsAt: at(start),
    endsAt: at(start + const Duration(minutes: 90)),
    status: status,
    teacherId: teacherId,
    teacherName: teacherName,
    preparation: preparation,
    studentCount: 14,
    absenceNote: absenceNote,
  );

  late final List<Lesson> lessons = [
    _lesson(
      id: 'l_sip24_9',
      group: 'SIP-24',
      number: 9,
      topic: "Promptni bosqichlarga bo'lish",
      room: '201-xona',
      start: const Duration(hours: -5),
      status: LessonStatus.awaitingReport,
    ),
    _lesson(
      id: 'l_pe08_4',
      group: 'PE-08',
      number: 4,
      topic: 'Rol va vazifa berish',
      room: '203-xona',
      start: const Duration(hours: -2, minutes: -30),
      status: LessonStatus.inProgress,
      teacherId: 'u_rustam',
      teacherName: 'Rustam Qodirov',
    ),
    _lesson(
      id: 'l_pe11_12',
      group: 'PE-11',
      number: 12,
      topic: 'Kontekst bilan ishlash',
      room: '204-xona',
      start: const Duration(hours: 2, minutes: 10),
      status: LessonStatus.preparing,
      preparation: LessonPreparation(
        done: 3,
        total: 5,
        deadline: at(const Duration(minutes: 10)),
      ),
    ),
    _lesson(
      id: 'l_sip21_14',
      group: 'SIP-21',
      number: 14,
      topic: 'Matnni tahrirlash',
      room: '205-xona',
      start: const Duration(hours: 3, minutes: 10),
      status: LessonStatus.substituteNeeded,
      teacherId: 'u_kamron',
      teacherName: "Kamron Yo'ldoshev",
      absenceNote:
          'Kelolmaydi, ${_hhmm(at(const Duration(hours: -3, minutes: -10)))} da xabar bergan',
    ),
    _lesson(
      id: 'l_aif07_3',
      group: 'AIF-07',
      number: 3,
      topic: 'AI modellarining cheklovlari',
      room: 'Onlayn',
      start: const Duration(hours: 6, minutes: 40),
      status: LessonStatus.planned,
    ),
  ];

  // ---------------------------------------------------------- substitutes
  final substituteCandidates = const [
    SubstituteCandidate(
      teacherId: 'u_nilufar_t',
      teacherName: 'Nilufar Saidova',
      isFree: true,
      workload: Workload(bookedHours: 30, limitHours: 40),
    ),
    SubstituteCandidate(
      teacherId: 'u_dilnoza',
      teacherName: 'Dilnoza Rahimova',
      isFree: true,
      workload: Workload(bookedHours: 34, limitHours: 40),
    ),
    SubstituteCandidate(
      teacherId: 'u_rustam',
      teacherName: 'Rustam Qodirov',
      isFree: true,
      workload: Workload(bookedHours: 44.8, limitHours: 40),
    ),
  ];

  /// Yuborilgan takliflar: darsId → ustozId.
  final offers = <String, String>{};

  // ----------------------------------------------------------------- tasks
  late final List<AcademicTask> tasks = [
    AcademicTask(
      id: 't_test',
      title: 'Haftalik bilim testi',
      deadline: at(const Duration(hours: 8, minutes: 30)),
      status: TaskStatus.newTask,
      priority: TaskPriority.high,
      assigneeId: 'u_madina',
    ),
    AcademicTask(
      id: 't_video',
      title: '3-modul uchun qisqa video',
      deadline: at(const Duration(days: 2, hours: 6)),
      status: TaskStatus.inProgress,
      priority: TaskPriority.medium,
      assigneeId: 'u_madina',
    ),
    AcademicTask(
      id: 't_rework',
      title: "PE-11 uchun uy vazifalari to'plami",
      deadline: at(const Duration(days: 1, hours: 3)),
      status: TaskStatus.rework,
      priority: TaskPriority.high,
      assigneeId: 'u_madina',
    ),
    AcademicTask(
      id: 't_overdue',
      title: 'SIP-24 oraliq hisoboti',
      deadline: at(const Duration(days: -1, hours: -2)),
      status: TaskStatus.inProgress,
      priority: TaskPriority.medium,
      assigneeId: 'u_madina',
    ),
    AcademicTask(
      id: 't_review',
      title: 'Ochiq dars uchun reja',
      deadline: at(const Duration(days: 3)),
      status: TaskStatus.inReview,
      priority: TaskPriority.medium,
      assigneeId: 'u_madina',
    ),
    AcademicTask(
      id: 't_old',
      title: 'Oylik dars rejasi',
      deadline: at(const Duration(days: -3)),
      status: TaskStatus.approved,
      priority: TaskPriority.medium,
      assigneeId: 'u_madina',
    ),
    AcademicTask(
      id: 't_offer',
      title: "Darslik bo'yicha takliflar",
      deadline: at(const Duration(days: -9)),
      status: TaskStatus.approved,
      priority: TaskPriority.low,
      assigneeId: 'u_madina',
    ),
    // Boshqa ustozlar: dashboard raqamlariga mos (muddati o'tgan 6 ta, 4 tasi
    // 24 soatdan oshgan; kutilayotgan 18 ta, 7 tasi bugun tugaydi).
    ..._otherTasks,
  ];

  AcademicTask _task(
    String id,
    String title,
    String teacher,
    Duration deadline,
    TaskStatus status, [
    TaskPriority priority = TaskPriority.medium,
  ]) => AcademicTask(
    id: id,
    title: title,
    deadline: at(deadline),
    status: status,
    priority: priority,
    assigneeId: teacher,
  );

  late final List<AcademicTask> _otherTasks = [
    _task(
      't_x1',
      'SIP-21 oraliq hisoboti',
      'u_kamron',
      const Duration(days: -2),
      TaskStatus.inProgress,
      TaskPriority.high,
    ),
    _task(
      't_x2',
      'AV-03 uchun test savollari',
      'u_akmal',
      const Duration(days: -1, hours: -5),
      TaskStatus.newTask,
    ),
    _task(
      't_x3',
      'Ochiq dars uchun reja',
      'u_rustam',
      const Duration(hours: -30),
      TaskStatus.rework,
      TaskPriority.high,
    ),
    _task(
      't_x4',
      'Guruh davomati tahlili',
      'u_otabek',
      const Duration(hours: -3),
      TaskStatus.inProgress,
    ),
    _task(
      't_x5',
      "Dars hisobotlarini to'ldirish",
      'u_malika',
      const Duration(hours: -6),
      TaskStatus.newTask,
      TaskPriority.high,
    ),
    _task(
      't_x6',
      'Haftalik bilim testi',
      'u_rustam',
      const Duration(hours: 8, minutes: 30),
      TaskStatus.newTask,
      TaskPriority.high,
    ),
    _task(
      't_x7',
      'Haftalik bilim testi',
      'u_dilnoza',
      const Duration(hours: 8, minutes: 30),
      TaskStatus.inProgress,
      TaskPriority.high,
    ),
    _task(
      't_x8',
      'Haftalik bilim testi',
      'u_jasur',
      const Duration(hours: 8, minutes: 30),
      TaskStatus.newTask,
      TaskPriority.high,
    ),
    _task(
      't_x9',
      'Haftalik bilim testi',
      'u_gulnora',
      const Duration(hours: 8, minutes: 30),
      TaskStatus.newTask,
      TaskPriority.high,
    ),
    _task(
      't_x10',
      'PE-08 uy vazifalari',
      'u_rustam',
      const Duration(hours: 5),
      TaskStatus.inReview,
    ),
    _task(
      't_x11',
      'Mentorlik hisoboti',
      'u_feruza',
      const Duration(hours: 3),
      TaskStatus.inReview,
    ),
    _task(
      't_x12',
      '4-modul taqdimoti',
      'u_kamola',
      const Duration(days: 2),
      TaskStatus.inReview,
    ),
    _task(
      't_x13',
      "Yangi o'quvchilar uchun qo'llanma",
      'u_zilola',
      const Duration(days: 3),
      TaskStatus.inProgress,
      TaskPriority.low,
    ),
    _task(
      't_x14',
      'Amaliy loyiha mezonlari',
      'u_doniyor',
      const Duration(days: 4),
      TaskStatus.newTask,
    ),
    _task(
      't_x15',
      'Dars kuzatuvi hisoboti',
      'u_sanjar',
      const Duration(days: 1, hours: 6),
      TaskStatus.inProgress,
    ),
    _task(
      't_x16',
      'AIF guruhi uchun qisqa video',
      'u_nilufar_t',
      const Duration(days: 5),
      TaskStatus.newTask,
      TaskPriority.low,
    ),
    _task(
      't_x17',
      "Darslik bo'yicha takliflar",
      'u_shahzoda',
      const Duration(days: 2),
      TaskStatus.rework,
    ),
    _task(
      't_x18',
      "Ota-onalar yig'ilishiga taqdimot",
      'u_akmal',
      const Duration(days: 6),
      TaskStatus.newTask,
      TaskPriority.low,
    ),
    _task(
      't_x19',
      "Mavzu bo'yicha test",
      'u_otabek',
      const Duration(days: 2),
      TaskStatus.newTask,
    ),
    _task(
      't_x20',
      'Oylik dars rejasi',
      'u_dilnoza',
      const Duration(days: -5),
      TaskStatus.approved,
    ),
    _task(
      't_x21',
      'Mentorlik hisoboti',
      'u_feruza',
      const Duration(days: -7),
      TaskStatus.approved,
      TaskPriority.low,
    ),
  ];

  /// Vazifa tafsilotlari va tarixi.
  late final taskBook = DemoTasks(this);

  /// Haftalik jadval.
  late final schedule = DemoSchedule(this);

  /// Darsga tayyorgarlik va dars hisobotlari (ustoz ilovasi va admin uchun umumiy).
  late final lessonWork = DemoLessonWork(this);

  // --------------------------------------------------------- notifications
  late final List<AppNotification> notifications = [
    AppNotification(
      id: 'n1',
      kind: NotificationKind.preparation,
      title: 'Darsga tayyorgarlik',
      body: 'PE-11 darsiga 2 band qoldi. Muddat 12:00.',
      createdAt: at(const Duration(minutes: -5)),
      isRead: false,
    ),
    AppNotification(
      id: 'n2',
      kind: NotificationKind.evaluation,
      title: 'Yangi baholash natijasi',
      body: 'PE-11, 11-dars. Natija 86 ball.',
      createdAt: at(const Duration(hours: -1, minutes: -30)),
      isRead: false,
    ),
    AppNotification(
      id: 'n3',
      kind: NotificationKind.task,
      title: 'Yangi vazifa',
      body: 'Haftalik bilim testi, bugun 20:00 gacha.',
      createdAt: at(const Duration(hours: -2, minutes: -40)),
      isRead: false,
    ),
    AppNotification(
      id: 'n4',
      kind: NotificationKind.application,
      title: 'Ariza qabul qilindi',
      body: "Master arizangiz ko'rib chiqilmoqda.",
      createdAt: at(const Duration(days: -2)),
      isRead: true,
    ),
    AppNotification(
      id: 'n5',
      kind: NotificationKind.schedule,
      title: "Jadval o'zgardi",
      body: "SIP-24 darsi 201-xonaga ko'chdi.",
      createdAt: at(const Duration(days: -3)),
      isRead: true,
    ),
  ];

  /// Admin xodimlar uchun bildirishnomalar.
  late final List<AppNotification> staffNotifications = [
    AppNotification(
      id: 's1',
      kind: NotificationKind.schedule,
      title: "O'rinbosar topilmagan",
      body: 'SIP-21, bugun ${_hhmm(lessons[3].startsAt)} dagi dars ustozsiz.',
      createdAt: at(const Duration(minutes: -50)),
      isRead: false,
    ),
    AppNotification(
      id: 's2',
      kind: NotificationKind.application,
      title: 'Yakuniy tasdiq kerak',
      body: 'Zarina Holmatova 11-bosqichni tugatdi.',
      createdAt: at(const Duration(hours: -1, minutes: -5)),
      isRead: false,
    ),
    AppNotification(
      id: 's3',
      kind: NotificationKind.evaluation,
      title: "Baholashga e'tiroz",
      body: "Rustam Qodirov PE-08 baholashiga e'tiroz bildirdi.",
      createdAt: at(const Duration(hours: -2, minutes: -20)),
      isRead: true,
    ),
    AppNotification(
      id: 's4',
      kind: NotificationKind.application,
      title: 'Ariza kutmoqda',
      body: "Madina Karimova, Master darajasi.",
      createdAt: at(const Duration(days: -2)),
      isRead: true,
    ),
  ];

  List<AppNotification> notificationsOf(String userId) =>
      userId == madina.id ? notifications : staffNotifications;

  /// E'lonlar: admin panel chiqaradi, ustoz ilovasi ko'radi va tasdiqlaydi.
  late final announcementBoard = DemoAnnouncements(this);

  // ----------------------------------------------------------- performance
  final weekly = const WeeklySummary(
    lessonsDone: 4,
    lessonsTotal: 6,
    reportsDone: 3,
    reportsTotal: 4,
    tasksDone: 4,
    tasksTotal: 5,
  );

  final workload = const Workload(bookedHours: 38, limitHours: 40);

  final levelProgress = const LevelProgress(
    current: TeacherLevel.teacher,
    application: LevelApplicationStatus.underReview,
  );

  late final List<UpcomingDeadline> deadlines = [
    UpcomingDeadline(
      id: 'd1',
      kind: DeadlineKind.preparation,
      title: 'PE-11 darsiga tayyorgarlik',
      dueAt: at(const Duration(minutes: 10)),
      targetId: 'l_pe11_12',
    ),
    UpcomingDeadline(
      id: 'd2',
      kind: DeadlineKind.report,
      title: 'SIP-24 dars hisoboti',
      dueAt: lessons.first.reportDeadline,
      targetId: lessons.first.id,
    ),
    UpcomingDeadline(
      id: 'd3',
      kind: DeadlineKind.development,
      title: 'Rivojlanish rejasi, 2-qadam',
      dueAt: at(const Duration(days: 5)),
    ),
  ];

  // -------------------------------------------------------------- dashboard
  AdminDashboard dashboard({String? branchId}) {
    if (branchId == 'b3') {
      return AdminDashboard(
        generatedAt: _clock.now(),
        metrics: const DashboardMetrics(
          lessonsToday: 0,
          lessonsFinished: 0,
          lessonsInProgress: 0,
          overdueTasks: 0,
          overdueMoreThanDay: 0,
          reviewQueue: 0,
          oldestReviewWaitingDays: 0,
          levelApplications: 0,
          applicationsAtFinalDecision: 0,
          activeTeachers: 0,
          teachersOnLeave: 0,
          activeGroups: 0,
          highRiskGroups: 0,
          pendingTasks: 0,
          tasksDueToday: 0,
          reportsSubmitted: 0,
          reportsExpected: 0,
        ),
        urgentAlerts: const [],
        todayLessons: const [],
        pendingDecisions: const [],
        workloads: const [],
        warnings: const [],
        recentActivity: const [],
      );
    }
    return AdminDashboard(
      generatedAt: _clock.now(),
      metrics: const DashboardMetrics(
        lessonsToday: 14,
        lessonsFinished: 5,
        lessonsInProgress: 1,
        overdueTasks: 6,
        overdueMoreThanDay: 4,
        reviewQueue: 3,
        oldestReviewWaitingDays: 2,
        levelApplications: 2,
        applicationsAtFinalDecision: 1,
        activeTeachers: 16,
        teachersOnLeave: 1,
        activeGroups: 24,
        highRiskGroups: 2,
        pendingTasks: 18,
        tasksDueToday: 7,
        reportsSubmitted: 135,
        reportsExpected: 152,
      ),
      urgentAlerts: [UrgentAlert(lesson: lessons[3])],
      todayLessons: lessons,
      pendingDecisions: [
        PendingDecision(
          id: 'pd1',
          kind: DecisionKind.levelApplication,
          title: 'Madina Karimova',
          subtitle: "Master darajasiga ariza",
          createdAt: at(const Duration(days: -2)),
        ),
        PendingDecision(
          id: 'pd2',
          kind: DecisionKind.onboarding,
          title: 'Zarina Holmatova',
          subtitle: 'Onbording, 12 bosqichdan 11 tasi',
          createdAt: at(const Duration(hours: -3)),
        ),
        PendingDecision(
          id: 'pd3',
          kind: DecisionKind.curriculumVersion,
          title: 'Prompt Engineering 2.2.0',
          subtitle: "O'quv dasturi versiyasi",
          createdAt: at(const Duration(hours: -5)),
        ),
        PendingDecision(
          id: 'pd4',
          kind: DecisionKind.appeal,
          title: "Baholashga e'tiroz",
          subtitle: 'PE-08, Rustam Qodirov',
          createdAt: at(const Duration(days: -4)),
          dueAt: at(const Duration(hours: 6)),
        ),
        PendingDecision(
          id: 'pd5',
          kind: DecisionKind.kpiSettings,
          title: 'KPI sozlamasi',
          subtitle: 'Keyingi oy uchun vaznlar',
          createdAt: at(const Duration(days: -1)),
          dueAt: at(const Duration(days: 5)),
        ),
      ],
      workloads: const [
        TeacherWorkload(
          teacherId: 'u_nilufar_t',
          teacherName: 'Nilufar Saidova',
          workload: Workload(bookedHours: 30, limitHours: 40),
        ),
        TeacherWorkload(
          teacherId: 'u_rustam',
          teacherName: 'Rustam Qodirov',
          workload: Workload(bookedHours: 44.8, limitHours: 40),
        ),
        TeacherWorkload(
          teacherId: 'u_kamron',
          teacherName: "Kamron Yo'ldoshev",
          workload: Workload(bookedHours: 24, limitHours: 40),
        ),
        TeacherWorkload(
          teacherId: 'u_madina',
          teacherName: 'Madina Karimova',
          workload: Workload(bookedHours: 38, limitHours: 40),
        ),
      ],
      warnings: [
        AcademicWarning(
          id: 'w1',
          kind: WarningKind.roomConflict,
          title: '204-xona ikki marta band',
          subtitle:
              '${_ddmmyyyy(at(const Duration(days: 1)))}, 14:00, '
              'SIP-21 va PE-11',
          severity: WarningSeverity.high,
        ),
        const AcademicWarning(
          id: 'w2',
          kind: WarningKind.overload,
          title: 'Rustam Qodirov yuklamasi 112%',
          subtitle: 'Haftalik chegaradan yuqori',
          severity: WarningSeverity.high,
        ),
        const AcademicWarning(
          id: 'w3',
          kind: WarningKind.curriculumBehind,
          title: 'AV-03 dasturdan orqada',
          subtitle: 'Davomat 64%',
          severity: WarningSeverity.medium,
        ),
      ],
      recentActivity: [
        ActivityEntry(
          id: 'ac1',
          at: at(const Duration(minutes: -8)),
          title: 'Dilnoza Rahimova hisobot yubordi',
          subtitle: 'SIP-22, 8-dars',
        ),
        ActivityEntry(
          id: 'ac2',
          at: at(const Duration(hours: -1, minutes: -30)),
          title: 'Nilufar Saidova baholashni yakunladi',
          subtitle: 'PE-11, 11-dars, 86 ball',
        ),
        ActivityEntry(
          id: 'ac3',
          at: at(const Duration(hours: -1, minutes: -55)),
          title: "SIP-20 xonasi o'zgardi",
          subtitle: '201-xonadan 205-xonaga',
        ),
        ActivityEntry(
          id: 'ac4',
          at: at(const Duration(hours: -2, minutes: -40)),
          title: 'Sardor Umarov vazifa berdi',
          subtitle: 'Haftalik bilim testi, 16 ustoz',
        ),
      ],
    );
  }

  static String _hhmm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static String _ddmmyyyy(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}
