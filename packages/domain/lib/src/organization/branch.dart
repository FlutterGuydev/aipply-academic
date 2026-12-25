import 'package:equatable/equatable.dart';

import '../core/result.dart';

/// Filial (1-filial, 2-filial, Onlayn).
final class Branch extends Equatable {
  const Branch({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

abstract interface class BranchRepository {
  Future<Result<List<Branch>>> branches();
}
