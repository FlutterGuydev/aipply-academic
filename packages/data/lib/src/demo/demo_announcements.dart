import 'package:domain/domain.dart';

import 'demo_store.dart';

/// E'lonlar taxtasi. Admin chiqargan e'lon shu yerdan ustoz ilovasiga ham
/// boradi ([forTeacher]); ustoz tasdiqlasa — admin panelda hisoblanadi.
final class DemoAnnouncements {
  DemoAnnouncements(this._store);

  final DemoStore _store;

  DateTime get _now => _store.now;
  DateTime _day(int offset) => _now.dateOnly.add(Duration(days: offset));

  List<TeacherSummary> get _teachers => _store.teachers.teachers;

  /// Auditoriyadagi ustozlar; [acked] — kim qachon tasdiqlagan.
  List<AnnouncementRecipient> _recipients(
    AnnouncementAudience a,
    DateTime? Function(int index, TeacherSummary t) acked,
  ) => [
    for (final (i, t) in announcementRecipients(a, _teachers).indexed)
      AnnouncementRecipient(
        id: t.id,
        name: t.fullName,
        acknowledgedAt: acked(i, t),
      ),
  ];

  late final List<AnnouncementPost> _posts = [
    AnnouncementPost(
      id: 'a1',
      title: 'Yangi yil dam olish kunlari',
      body:
          "1–2 yanvar kunlari darslar bo'lmaydi. 31 dekabrdagi darslar "
          "jadval bo'yicha 18:00 gacha o'tadi. Ko'chirilgan darslar "
          "3 yanvardan boshlab guruh bilan kelishib belgilanadi.",
      audience: const AnnouncementAudience.all(),
      createdAt: _store.at(const Duration(days: -1, hours: -2)),
      authorName: 'Sardor Umarov',
      confirmBy: _day(2),
      // Madina hali tasdiqlamagan — ustoz ilovasida "Yangi" bo'lib turadi.
      recipients: _recipients(
        const AnnouncementAudience.all(),
        (i, t) => t.id == 'u_madina' || i % 3 == 2
            ? null
            : _store.at(Duration(hours: -20 + i)),
      ),
    ),
    AnnouncementPost(
      id: 'a2',
      title: 'Ochiq darslar haftasi',
      body:
          "Yanvarning ikkinchi haftasida har bir o'qituvchi bitta ochiq dars "
          "o'tadi. Mavzu va vaqtni metodistga 30 dekabrgacha yuboring.",
      audience: const AnnouncementAudience.branch('b1'),
      createdAt: _store.at(const Duration(days: -3)),
      authorName: 'Shahnoza Yusupova',
      confirmBy: _day(5),
      recipients: _recipients(
        const AnnouncementAudience.branch('b1'),
        (i, t) => i.isEven || t.id == 'u_madina'
            ? _store.at(Duration(days: -2, hours: i))
            : null,
      ),
    ),
    AnnouncementPost(
      id: 'a3',
      title: 'Dars kuzatuvi mezonlari yangilandi',
      body:
          "Dekabrdan boshlab kuzatuvda \"Vaqtni boshqarish\" mezoni alohida "
          "baholanadi. Yangi shakl metodika bo'limida.",
      audience: const AnnouncementAudience.all(),
      createdAt: _store.at(const Duration(days: -12)),
      authorName: 'Nilufar Saidova',
      confirmBy: _day(-5),
      recipients: _recipients(
        const AnnouncementAudience.all(),
        (i, t) => i % 7 == 6 ? null : _store.at(Duration(days: -11, hours: i)),
      ),
    ),
    AnnouncementPost(
      id: 'a4',
      title: 'Kuzgi semestr jadvali',
      body:
          "Kuzgi semestr jadvali tasdiqlandi. O'zgarishlar bo'yicha "
          "menejerga murojaat qiling.",
      audience: const AnnouncementAudience.all(),
      createdAt: _store.at(const Duration(days: -95)),
      authorName: 'Sardor Umarov',
      requiresConfirmation: false,
      archived: true,
      recipients: _recipients(const AnnouncementAudience.all(), (i, t) => null),
    ),
  ];

  List<AnnouncementPost> get posts => List.unmodifiable(_posts);

  AnnouncementPost? byId(String id) =>
      _posts.where((p) => p.id == id).firstOrNull;

  void _replace(AnnouncementPost p) =>
      _posts[_posts.indexWhere((x) => x.id == p.id)] = p;

  /// Ustoz ilovasi: unga yuborilgan, arxivlanmagan va muddati o'tmagan e'lonlar.
  List<Announcement> forTeacher(String userId) => [
    for (final p in _posts.reversed)
      if (p.isFor(userId) && p.stateAt(_now) == AnnouncementState.active)
        Announcement(
          id: p.id,
          title: p.title,
          body: p.body,
          confirmBy: p.requiresConfirmation ? p.confirmBy : null,
          isAcknowledged: !p.requiresConfirmation || p.acknowledgedBy(userId),
        ),
  ];

  Result<void> acknowledge(String userId, String id) {
    final p = byId(id);
    if (p == null || !p.isFor(userId)) {
      return const Result.err(NotFoundFailure());
    }
    _replace(
      p.copyWith(
        recipients: [
          for (final r in p.recipients)
            r.id == userId && !r.acknowledged ? r.acknowledge(_now) : r,
        ],
      ),
    );
    return const Result.ok(null);
  }

  Result<AnnouncementPost> create(AnnouncementDraft d, AppUser by) {
    final audience = d.audience!;
    final recipients = _recipients(audience, (_, _) => null);
    if (recipients.isEmpty) {
      return const Result.err(RuleFailure(AnnouncementRule.noRecipients));
    }
    final p = AnnouncementPost(
      id: 'a_x${_posts.length}',
      title: d.title.trim(),
      body: d.body.trim(),
      audience: audience,
      createdAt: _now,
      authorName: by.fullName,
      requiresConfirmation: d.requiresConfirmation,
      confirmBy: d.requiresConfirmation ? d.confirmBy?.dateOnly : null,
      recipients: recipients,
    );
    _posts.add(p);
    // Ustoz ilovasidagi bildirishnoma (demo'da faqat Madina uchun yuritiladi).
    if (p.isFor(_store.madina.id)) {
      _store.notifications.insert(
        0,
        AppNotification(
          id: 'n_${p.id}',
          kind: NotificationKind.announcement,
          title: "Yangi e'lon",
          body: p.title,
          createdAt: _now,
          isRead: false,
        ),
      );
    }
    _store.audit.record(
      by,
      AuditArea.announcements,
      "E'lon chiqardi",
      p.title,
      details: '${recipients.length} ta ustozga',
    );
    return Result.ok(p);
  }

  Result<AnnouncementPost> remind(String id, AppUser by) {
    final p = byId(id);
    if (p == null) return const Result.err(NotFoundFailure());
    final updated = p.copyWith(lastReminderAt: _now);
    _replace(updated);
    _store.audit.record(
      by,
      AuditArea.announcements,
      'Eslatma yubordi',
      p.title,
      details: '${p.pending.length} ta ustozga',
    );
    return Result.ok(updated);
  }

  Result<AnnouncementPost> archive(String id, AppUser by) {
    final p = byId(id);
    if (p == null) return const Result.err(NotFoundFailure());
    final updated = p.copyWith(archived: true);
    _replace(updated);
    _store.audit.record(by, AuditArea.announcements, 'Arxivladi', p.title);
    return Result.ok(updated);
  }
}
