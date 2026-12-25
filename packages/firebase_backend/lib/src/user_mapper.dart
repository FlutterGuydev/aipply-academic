import 'package:domain/domain.dart';

/// `users/{uid}` hujjati ↔ [AppUser]. Buzilgan hujjat — null (ilova yiqilmaydi).
abstract final class UserMapper {
  static AppUser? fromFirestore(String uid, Map<String, Object?> d) {
    final phone = PhoneNumber.parse('${d['phone'] ?? ''}').valueOrNull;
    final role = _byName(UserRole.values, d['role']);
    if (phone == null || role == null) return null;
    return AppUser(
      id: uid,
      firstName: '${d['firstName'] ?? ''}',
      lastName: '${d['lastName'] ?? ''}',
      phone: phone,
      role: role,
      level: _byName(TeacherLevel.values, d['level']),
      branchIds: [
        for (final b in (d['branchIds'] as List<Object?>? ?? const [])) '$b',
      ],
      direction: d['direction'] as String?,
    );
  }

  static T? _byName<T extends Enum>(List<T> values, Object? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }
}
