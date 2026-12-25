import 'package:domain/domain.dart';

import 'demo_store.dart';

/// Demo audit jurnali: har bir modul o'zgarishni shu yerga yozadi
/// (`store.audit.record(...)`). Boshlang'ich yozuvlar joriy vaqtga nisbatan.
final class DemoAudit {
  DemoAudit(this._store);

  final DemoStore _store;

  late final List<AuditEntry> _entries = [
    _seed(
      -8,
      'Dilnoza Rahimova',
      UserRole.teacher,
      AuditArea.lessons,
      'Hisobot yubordi',
      'SIP-22, 8-dars',
    ),
    _seed(
      -90,
      'Nilufar Saidova',
      UserRole.methodist,
      AuditArea.quality,
      'Baholashni yakunladi',
      'PE-11, 11-dars',
      '86 ball',
    ),
    _seed(
      -115,
      'Sardor Umarov',
      UserRole.manager,
      AuditArea.schedule,
      "Xonani o'zgartirdi",
      'SIP-20',
      '201-xonadan 205-xonaga',
    ),
    _seed(
      -160,
      'Sardor Umarov',
      UserRole.manager,
      AuditArea.tasks,
      'Vazifa berdi',
      'Haftalik bilim testi',
      '16 ustoz',
    ),
    _seed(
      -60 * 26,
      'Madina Karimova',
      UserRole.teacher,
      AuditArea.promotion,
      'Ariza topshirdi',
      "Master darajasi",
      '7 ta dalil',
    ),
    _seed(
      -60 * 30,
      'Shahnoza Yusupova',
      UserRole.academicLead,
      AuditArea.curricula,
      'Versiyani tekshiruvga oldi',
      'Prompt Engineering 2.2.0',
    ),
    _seed(
      -60 * 50,
      'Sardor Umarov',
      UserRole.manager,
      AuditArea.teachers,
      'Nomzod qo\'shdi',
      'Bekzod Aliyev',
      '1-filial, Prompt Engineering',
    ),
    _seed(
      -60 * 75,
      'Rustam Qodirov',
      UserRole.teacher,
      AuditArea.quality,
      "E'tiroz bildirdi",
      'PE-08 baholashi',
    ),
    _seed(
      -60 * 98,
      'Shahnoza Yusupova',
      UserRole.academicLead,
      AuditArea.settings,
      "KPI vaznlarini ko'rib chiqdi",
      'Yanvar uchun',
    ),
    _seed(
      -60 * 120,
      'Sardor Umarov',
      UserRole.manager,
      AuditArea.meetings,
      'Uchrashuv natijasini yozdi',
      'Haftalik metodik kengash',
    ),
  ];

  AuditEntry _seed(
    int minutes,
    String actor,
    UserRole role,
    AuditArea area,
    String action,
    String target, [
    String? details,
  ]) => AuditEntry(
    id: 'au_${minutes.abs()}',
    at: _store.at(Duration(minutes: minutes)),
    actorName: actor,
    actorRole: role,
    area: area,
    action: action,
    target: target,
    details: details,
  );

  /// Yangisidan eskisiga.
  /// Bir xil vaqtdagi yozuvlarda keyin qo'shilgani birinchi.
  List<AuditEntry> get entries {
    final indexed = _entries.indexed.toList()
      ..sort((a, b) {
        final byTime = b.$2.at.compareTo(a.$2.at);
        return byTime != 0 ? byTime : b.$1.compareTo(a.$1);
      });
    return [for (final (_, e) in indexed) e];
  }

  /// O'zgarishni jurnalga yozadi. Vaqt — joriy (soat), muallif — [by].
  AuditEntry record(
    AppUser by,
    AuditArea area,
    String action,
    String target, {
    String? details,
  }) {
    final e = AuditEntry(
      id: 'au_x${_entries.length}',
      at: _store.now,
      actorName: by.fullName,
      actorRole: by.role,
      area: area,
      action: action,
      target: target,
      details: details,
    );
    _entries.add(e);
    return e;
  }
}
