import 'package:equatable/equatable.dart';

import '../organization/teacher_level.dart';
import 'phone_number.dart';
import 'user_role.dart';

final class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.role,
    this.level,
    this.branchIds = const [],
    this.direction,
  });

  final String id;
  final String firstName;
  final String lastName;
  final PhoneNumber phone;
  final UserRole role;

  /// Faqat ustozlar uchun.
  final TeacherLevel? level;
  final List<String> branchIds;

  /// Yo'nalish, masalan "Prompt Engineering".
  final String? direction;

  String get fullName => '$firstName $lastName';

  String get initials =>
      '${firstName.isEmpty ? '' : firstName[0]}'
              '${lastName.isEmpty ? '' : lastName[0]}'
          .toUpperCase();

  @override
  List<Object?> get props => [
    id,
    firstName,
    lastName,
    phone,
    role,
    level,
    branchIds,
    direction,
  ];
}
