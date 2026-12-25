import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/admin_modules.dart';

final class ShellState {
  const ShellState({
    this.branches = const [],
    this.branchId,
    this.badges = const {},
    this.unread = 0,
  });

  final List<Branch> branches;

  /// null — "Barcha filiallar".
  final String? branchId;
  final Map<AdminModule, int> badges;
  final int unread;

  String get branchLabel =>
      branches.where((b) => b.id == branchId).firstOrNull?.name ??
      'Barcha filiallar';

  ShellState copyWith({
    List<Branch>? branches,
    String? Function()? branchId,
    Map<AdminModule, int>? badges,
    int? unread,
  }) => ShellState(
    branches: branches ?? this.branches,
    branchId: branchId != null ? branchId() : this.branchId,
    badges: badges ?? this.badges,
    unread: unread ?? this.unread,
  );
}

/// Butun panel uchun umumiy holat: tanlangan filial, menyu raqamlari.
class ShellCubit extends Cubit<ShellState> {
  ShellCubit(this._branches, this._dashboard, this._notifications, this._userId)
    : super(const ShellState());

  final BranchRepository _branches;
  final GetAdminDashboard _dashboard;
  final GetNotifications _notifications;
  final String _userId;

  Future<void> init() async {
    final branches = await _branches.branches();
    if (isClosed) return;
    emit(state.copyWith(branches: branches.valueOrNull ?? const []));
    await refreshCounters();
  }

  Future<void> selectBranch(String? id) async {
    emit(state.copyWith(branchId: () => id));
    await refreshCounters();
  }

  Future<void> refreshCounters() async {
    final (d, n) = await (
      _dashboard(branchId: state.branchId),
      _notifications(_userId),
    ).wait;
    if (isClosed) return;
    final m = d.valueOrNull?.metrics;
    emit(
      state.copyWith(
        badges: m == null
            ? const {}
            : {
                AdminModule.tasks: m.overdueTasks,
                AdminModule.quality: m.reviewQueue,
                AdminModule.promotion: m.levelApplications,
              },
        unread: n.valueOrNull?.where((x) => !x.isRead).length ?? 0,
      ),
    );
  }
}
