import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  group('PhoneNumber', () {
    test('turli yozuvlarni bir xil raqamga keltiradi', () {
      for (final input in ['+998 90 123 45 67', '901234567', '998901234567']) {
        final r = PhoneNumber.parse(input);
        expect(r.valueOrNull?.formatted, '+998 90 123 45 67', reason: input);
      }
    });

    test("bo'sh va noto'g'ri raqamni rad etadi", () {
      expect(
        PhoneNumber.parse('').failureOrNull,
        const ValidationFailure('phone', ValidationReason.empty),
      );
      expect(
        PhoneNumber.parse('+7 900 123 45 67').failureOrNull,
        const ValidationFailure('phone', ValidationReason.invalidFormat),
      );
    });

    test("to'liq bo'lmagan raqam — alohida sabab", () {
      for (final input in ['+998 90 123 45', '90 123 45']) {
        expect(
          PhoneNumber.parse(input).failureOrNull,
          const ValidationFailure('phone', ValidationReason.tooShort),
          reason: input,
        );
      }
    });

    test('maxfiy ko\'rinish', () {
      expect(
        PhoneNumber.parse('901234567').valueOrNull!.masked,
        '+998 90 *** ** 67',
      );
    });
  });

  group('LessonStatus', () {
    test('asosiy oqim ketma-ket ishlaydi', () {
      const flow = [
        LessonStatus.planned,
        LessonStatus.preparing,
        LessonStatus.inProgress,
        LessonStatus.awaitingReport,
        LessonStatus.finished,
      ];
      for (var i = 0; i < flow.length - 1; i++) {
        expect(flow[i].canTransitionTo(flow[i + 1]), isTrue);
      }
    });

    test("tugagan darsni qaytarib bo'lmaydi", () {
      for (final s in LessonStatus.values) {
        expect(LessonStatus.finished.canTransitionTo(s), isFalse);
      }
    });

    test("o'rinbosar topilsa dars yana rejalashtiriladi", () {
      expect(
        LessonStatus.substituteNeeded.canTransitionTo(LessonStatus.planned),
        isTrue,
      );
      expect(
        LessonStatus.inProgress.canTransitionTo(LessonStatus.cancelled),
        isFalse,
      );
    });
  });

  group('AcademicTask', () {
    final deadline = DateTime(2026, 12, 25, 18);
    final task = AcademicTask(
      id: 't1',
      title: '3-modul uchun qisqa video',
      deadline: deadline,
      status: TaskStatus.inProgress,
      priority: TaskPriority.medium,
      assigneeId: 'u1',
    );

    test("muddat o'tsa — Muddati o'tgan", () {
      expect(
        task.effectiveStatus(deadline.subtract(const Duration(hours: 1))),
        TaskStatus.inProgress,
      );
      expect(
        task.effectiveStatus(deadline.add(const Duration(minutes: 1))),
        TaskStatus.overdue,
      );
    });

    test("muddati o'tgan vazifani ham topshirish mumkin", () {
      final late = deadline.add(const Duration(days: 1));
      final r = task.transitionTo(TaskStatus.inReview, now: late);
      expect(r.valueOrNull?.status, TaskStatus.inReview);
    });

    test("tasdiqlangan vazifa muddat o'tsa ham tasdiqlangan qoladi", () {
      final approved = task
          .transitionTo(TaskStatus.inReview, now: deadline)
          .valueOrNull!
          .transitionTo(TaskStatus.approved, now: deadline)
          .valueOrNull!;
      expect(
        approved.effectiveStatus(deadline.add(const Duration(days: 9))),
        TaskStatus.approved,
      );
    });

    test("holatni qo'lda Muddati o'tganga o'tkazib bo'lmaydi", () {
      expect(
        task.transitionTo(TaskStatus.overdue, now: deadline).isOk,
        isFalse,
      );
    });
  });

  group('Workload va daraja', () {
    test('yuklama darajalari', () {
      expect(
        const Workload(bookedHours: 30, limitHours: 40).level,
        WorkloadLevel.normal,
      );
      expect(
        const Workload(bookedHours: 38, limitHours: 40).level,
        WorkloadLevel.high,
      );
      expect(
        const Workload(bookedHours: 44.8, limitHours: 40).level,
        WorkloadLevel.over,
      );
    });

    test('daraja guruh chegarasi', () {
      expect(TeacherLevel.assistant.canLeadGroups(3), isTrue);
      expect(TeacherLevel.assistant.canLeadGroups(4), isFalse);
      expect(TeacherLevel.teacher.canLeadGroups(6), isTrue);
      expect(TeacherLevel.teacher.canLeadGroups(7), isFalse);
      expect(TeacherLevel.dictator.next, TeacherLevel.dictatorPro);
      expect(TeacherLevel.dictatorPro.next, isNull);
      expect(TeacherLevel.candidate.next, TeacherLevel.assistant);
    });

    test('KPI vaznlari jami 100', () {
      expect(KpiComponent.values.fold<int>(0, (s, c) => s + c.weight), 100);
    });
  });

  group("O'rinbosar", () {
    final lesson = Lesson(
      id: 'l1',
      groupCode: 'SIP-21',
      lessonNumber: 14,
      topic: 'Matnni tahrirlash',
      room: '205-xona',
      startsAt: DateTime(2026, 12, 23, 15),
      endsAt: DateTime(2026, 12, 23, 16, 30),
      status: LessonStatus.substituteNeeded,
      teacherId: 'u_kamron',
      teacherName: "Kamron Yo'ldoshev",
    );
    const free = SubstituteCandidate(
      teacherId: 'a',
      teacherName: 'A',
      isFree: true,
      workload: Workload(bookedHours: 34, limitHours: 40),
    );
    const lighter = SubstituteCandidate(
      teacherId: 'b',
      teacherName: 'B',
      isFree: true,
      workload: Workload(bookedHours: 30, limitHours: 40),
    );
    const overloaded = SubstituteCandidate(
      teacherId: 'c',
      teacherName: 'C',
      isFree: true,
      workload: Workload(bookedHours: 44.8, limitHours: 40),
    );

    test('mos kelganlar oldin, eng kam yuklangan birinchi', () async {
      final repo = _StubSubs([overloaded, free, lighter]);
      final list = (await GetSubstituteCandidates(repo)(lesson)).valueOrNull!;
      expect(list.map((c) => c.teacherId), ['b', 'a', 'c']);
    });

    test("yuklamasi oshgan ustozga taklif yuborilmaydi", () async {
      final repo = _StubSubs([overloaded]);
      final r = await SendSubstituteOffer(repo)(lesson, overloaded);
      expect(
        r.failureOrNull,
        const BusinessRuleFailure(BusinessRule.substituteOverloaded),
      );
      expect(repo.offers, isEmpty);
    });

    test('mos ustozga taklif yuboriladi', () async {
      final repo = _StubSubs([free]);
      expect((await SendSubstituteOffer(repo)(lesson, free)).isOk, isTrue);
      expect(repo.offers, ['a']);
    });
  });

  group('Kod bilan kirish', () {
    final teacher = AppUser(
      id: 'u1',
      firstName: 'Madina',
      lastName: 'Karimova',
      phone: PhoneNumber.parse('901234567').valueOrNull!,
      role: UserRole.teacher,
      level: TeacherLevel.teacher,
    );

    test("noto'g'ri raqamga kod so'ralmaydi", () async {
      final auth = _StubAuth(teacher);
      final r = await RequestLoginCode(auth, audience: AppAudience.teacherApp)(
        '90 12',
      );
      expect(
        r.failureOrNull,
        const ValidationFailure('phone', ValidationReason.tooShort),
      );
      expect(auth.calls, 0);
    });

    test("kod so'rovi ilova turi bilan serverga boradi", () async {
      final auth = _StubAuth(teacher);
      final r = await RequestLoginCode(auth, audience: AppAudience.adminPanel)(
        '+998 90 123 45 67',
      );
      expect(r.valueOrNull?.phone, teacher.phone);
      expect(auth.lastAudience, AppAudience.adminPanel);
    });

    test("5 xonali kod serverga yuborilmaydi", () async {
      final auth = _StubAuth(teacher);
      final r = await VerifyLoginCode(auth, audience: AppAudience.teacherApp)(
        phone: teacher.phone,
        code: '12345',
      );
      expect(
        r.failureOrNull,
        const ValidationFailure('code', ValidationReason.invalidFormat),
      );
      expect(auth.calls, 0);
    });

    test("bo'sh joyli kod tozalanadi va ustoz kiradi", () async {
      final auth = _StubAuth(teacher);
      final r = await VerifyLoginCode(auth, audience: AppAudience.teacherApp)(
        phone: teacher.phone,
        code: '123 456',
      );
      expect(r.valueOrNull, teacher);
      expect(auth.lastCode, '123456');
    });

    test('ustoz admin panelga kira olmaydi va sessiya yopiladi', () async {
      final auth = _StubAuth(teacher);
      final r = await VerifyLoginCode(auth, audience: AppAudience.adminPanel)(
        phone: teacher.phone,
        code: '123456',
      );
      expect(r.failureOrNull, const PermissionDeniedFailure());
      expect(auth.signedOut, isTrue);
    });
  });
}

class _StubAuth implements AuthRepository {
  _StubAuth(this.user);
  final AppUser user;
  int calls = 0;
  bool signedOut = false;
  AppAudience? lastAudience;
  String? lastCode;

  @override
  AppUser? get currentUser => signedOut ? null : user;

  @override
  Future<Result<LoginCodeChallenge>> requestLoginCode({
    required PhoneNumber phone,
    required AppAudience audience,
  }) async {
    calls++;
    lastAudience = audience;
    final now = DateTime(2026, 12, 23, 10);
    return Result.ok(
      LoginCodeChallenge(
        phone: phone,
        expiresAt: now.add(const Duration(minutes: 5)),
        resendAt: now.add(const Duration(minutes: 1)),
      ),
    );
  }

  @override
  Future<Result<AppUser>> verifyLoginCode({
    required PhoneNumber phone,
    required String code,
    required AppAudience audience,
  }) async {
    calls++;
    lastCode = code;
    return Result.ok(user);
  }

  @override
  Future<void> signOut() async => signedOut = true;

  @override
  Stream<AppUser?> watchSession() => const Stream.empty();
}

class _StubSubs implements SubstitutionRepository {
  _StubSubs(this.list);
  final List<SubstituteCandidate> list;
  final offers = <String>[];

  @override
  Future<Result<List<SubstituteCandidate>>> candidatesFor(
    String lessonId,
  ) async => Result.ok(list);

  @override
  Future<Result<void>> sendOffer({
    required String lessonId,
    required String teacherId,
  }) async {
    offers.add(teacherId);
    return const Result.ok(null);
  }
}
