import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/failure.dart';
import '../core/result.dart';
import '../organization/teacher_level.dart';
import '../teachers/teacher_repository.dart';
import 'engagement_access.dart';
import 'engagement_repository.dart';

/// Madaniyat hujjatlari (TZ 4.3–4.4).
enum CultureKind { coreValues, ethics }

final class CultureItem extends Equatable {
  const CultureItem({required this.title, required this.body});

  final String title;
  final String body;

  @override
  List<Object?> get props => [title, body];
}

/// Versiyali hujjat: yangi versiya chiqsa, ustozlar qayta tasdiqlaydi.
final class CultureDoc extends Equatable {
  const CultureDoc({
    required this.kind,
    required this.version,
    required this.items,
    required this.publishedAt,
    required this.publishedBy,
  });

  final CultureKind kind;
  final int version;
  final List<CultureItem> items;
  final DateTime publishedAt;
  final String publishedBy;

  @override
  List<Object?> get props => [kind, version, items, publishedAt, publishedBy];
}

/// Foydalanuvchi ko'radigan holat: hujjatlar va u tasdiqlagan versiyalar.
final class CultureView extends Equatable {
  const CultureView({required this.docs, required this.acknowledged});

  final Map<CultureKind, CultureDoc> docs;

  /// Hujjat turi → foydalanuvchi tasdiqlagan versiya.
  final Map<CultureKind, int> acknowledged;

  CultureDoc doc(CultureKind k) => docs[k]!;

  bool isAcknowledged(CultureKind k) => acknowledged[k] == docs[k]?.version;

  /// Tasdiqlanmagan hujjatlar (yangi versiya chiqqan).
  List<CultureKind> get pending => [
    for (final k in CultureKind.values)
      if (!isAcknowledged(k)) k,
  ];

  @override
  List<Object?> get props => [docs, acknowledged];
}

final class GetCulture {
  const GetCulture(this._repo);

  final EngagementRepository _repo;

  Future<Result<CultureView>> call(String userId) async {
    final (docsR, acksR) = await (
      _repo.cultureDocs(),
      _repo.cultureAcks(),
    ).wait;
    final failure = docsR.failureOrNull ?? acksR.failureOrNull;
    if (failure != null) return Result.err(failure);
    return Result.ok(
      CultureView(
        docs: docsR.valueOrNull!,
        acknowledged: {
          for (final MapEntry(:key, :value) in acksR.valueOrNull!.entries)
            key: ?value[userId],
        },
      ),
    );
  }
}

/// Kim joriy versiyani tasdiqlagan / tasdiqlamagan (faol ustozlar).
final class CultureAckReport extends Equatable {
  const CultureAckReport({
    required this.doc,
    required this.acknowledged,
    required this.pending,
  });

  final CultureDoc doc;
  final List<String> acknowledged;
  final List<String> pending;

  @override
  List<Object?> get props => [doc, acknowledged, pending];
}

final class GetCultureAcks {
  const GetCultureAcks(this._repo, this._teachers);

  final EngagementRepository _repo;
  final TeacherRepository _teachers;

  Future<Result<Map<CultureKind, CultureAckReport>>> call() async {
    final (docsR, acksR, teachersR) = await (
      _repo.cultureDocs(),
      _repo.cultureAcks(),
      _teachers.teachers(),
    ).wait;
    final failure =
        docsR.failureOrNull ?? acksR.failureOrNull ?? teachersR.failureOrNull;
    if (failure != null) return Result.err(failure);
    final teachers = [
      for (final t in teachersR.valueOrNull!)
        if (t.status == TeacherStatus.active ||
            t.status == TeacherStatus.onboarding)
          t,
    ]..sort((a, b) => a.fullName.compareTo(b.fullName));
    return Result.ok({
      for (final MapEntry(key: kind, value: doc) in docsR.valueOrNull!.entries)
        kind: () {
          final acks = acksR.valueOrNull![kind] ?? const {};
          bool done(String id) => acks[id] == doc.version;
          return CultureAckReport(
            doc: doc,
            acknowledged: [
              for (final t in teachers)
                if (done(t.id)) t.fullName,
            ],
            pending: [
              for (final t in teachers)
                if (!done(t.id)) t.fullName,
            ],
          );
        }(),
    });
  }
}

/// Yangi versiyani chiqaradi (hamma qayta tasdiqlaydi).
final class PublishCultureDoc {
  const PublishCultureDoc(this._repo);

  final EngagementRepository _repo;

  static const itemsField = 'culture-items';
  static const titleMin = 3;
  static const bodyMin = 10;

  Future<Result<CultureDoc>> call(
    CultureKind kind,
    List<CultureItem> items, {
    required AppUser by,
  }) async {
    if (!by.role.canManageEngagement) {
      return const Result.err(PermissionDeniedFailure());
    }
    final clean = [
      for (final i in items)
        if (i.title.trim().isNotEmpty || i.body.trim().isNotEmpty)
          CultureItem(title: i.title.trim(), body: i.body.trim()),
    ];
    if (clean.isEmpty) {
      return const Result.err(
        ValidationFailure(itemsField, ValidationReason.empty),
      );
    }
    if (clean.any(
      (i) => i.title.length < titleMin || i.body.length < bodyMin,
    )) {
      return const Result.err(
        ValidationFailure(itemsField, ValidationReason.tooShort),
      );
    }
    return _repo.publishCulture(kind, clean, by: by);
  }
}

/// Ustoz joriy versiya bilan tanishganini tasdiqlaydi.
final class AcknowledgeCulture {
  const AcknowledgeCulture(this._repo);

  final EngagementRepository _repo;

  Future<Result<CultureView>> call(
    CultureKind kind, {
    required AppUser by,
  }) async {
    if (by.role.isStaff) {
      return const Result.err(RuleFailure(EngagementRule.teachersOnly));
    }
    final view = await GetCulture(_repo)(by.id);
    final v = view.valueOrNull;
    if (v == null) return view;
    if (v.isAcknowledged(kind)) {
      return const Result.err(RuleFailure(EngagementRule.alreadyAcknowledged));
    }
    final r = await _repo.acknowledgeCulture(kind, v.doc(kind).version, by: by);
    if (r.failureOrNull case final f?) return Result.err(f);
    return GetCulture(_repo)(by.id);
  }
}

// ------------------------------------------------------------- networking

/// Networking kartasi (TZ 4.5): kim kim, qaysi lavozimda, vazifasi nima.
/// Yozishma Telegramda qoladi — ilovada chat yo'q.
final class StaffProfile extends Equatable {
  const StaffProfile({
    required this.id,
    required this.name,
    required this.initials,
    required this.position,
    required this.duties,
    required this.branchNames,
    required this.isTeacher,
    this.telegram,
    this.photoUrl,
  });

  final String id;
  final String name;
  final String initials;

  /// "O'quv ishlari menejeri", "O'qituvchi · Prompt Engineering".
  final String position;
  final String duties;
  final List<String> branchNames;
  final bool isTeacher;

  /// "@madina_k" (Telegram), bo'lmasa null.
  final String? telegram;
  final String? photoUrl;

  String? get telegramUrl =>
      telegram == null ? null : 'https://t.me/${telegram!.substring(1)}';

  StaffProfile copyWith({
    required String position,
    required String duties,
    required String? telegram,
  }) => StaffProfile(
    id: id,
    name: name,
    initials: initials,
    position: position,
    duties: duties,
    branchNames: branchNames,
    isTeacher: isTeacher,
    telegram: telegram,
    photoUrl: photoUrl,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    initials,
    position,
    duties,
    branchNames,
    isTeacher,
    telegram,
    photoUrl,
  ];
}

final class GetStaffDirectory {
  const GetStaffDirectory(this._repo);

  final EngagementRepository _repo;

  /// [query] — ism, lavozim yoki vazifa bo'yicha.
  Future<Result<List<StaffProfile>>> call({String query = ''}) async {
    final q = query.trim().toLowerCase();
    return (await _repo.staffDirectory()).map(
      (all) => [
        for (final p in all)
          if (q.isEmpty ||
              '${p.name} ${p.position} ${p.duties}'.toLowerCase().contains(q))
            p,
      ],
    );
  }
}

final class UpdateStaffProfile {
  const UpdateStaffProfile(this._repo);

  final EngagementRepository _repo;

  static const positionField = 'staff-position';
  static const dutiesField = 'staff-duties';
  static const telegramField = 'staff-telegram';
  static const dutiesMin = 10;
  static final _telegram = RegExp(r'^@[A-Za-z][A-Za-z0-9_]{4,31}$');

  Future<Result<StaffProfile>> call(
    String id, {
    required String position,
    required String duties,
    required String telegram,
    required AppUser by,
  }) async {
    if (!by.role.canManageEngagement) {
      return const Result.err(PermissionDeniedFailure());
    }
    var tg = telegram.trim();
    if (tg.isNotEmpty && !tg.startsWith('@')) tg = '@$tg';
    final errors = <String, ValidationReason>{
      if (position.trim().length < 2) positionField: ValidationReason.empty,
      if (duties.trim().isEmpty)
        dutiesField: ValidationReason.empty
      else if (duties.trim().length < dutiesMin)
        dutiesField: ValidationReason.tooShort,
      if (tg.isNotEmpty && !_telegram.hasMatch(tg))
        telegramField: ValidationReason.invalidFormat,
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    return _repo.updateStaff(
      id,
      position: position.trim(),
      duties: duties.trim(),
      telegram: tg.isEmpty ? null : tg,
      by: by,
    );
  }
}
