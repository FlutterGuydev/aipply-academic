import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

sealed class SessionState {
  const SessionState();
}

final class SessionUnknown extends SessionState {
  const SessionUnknown();
}

final class SessionAuthenticated extends SessionState {
  const SessionAuthenticated(this.user);
  final AppUser user;
}

final class SessionUnauthenticated extends SessionState {
  const SessionUnauthenticated();
}

/// Sessiya holati — router shunga qarab login yoki ilovani ochadi.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit(this._auth, this._signOut, {required this.audience})
    : super(const SessionUnknown()) {
    _sub = _auth.watchSession().listen((user) {
      emit(
        user != null && user.role.canAccess(audience)
            ? SessionAuthenticated(user)
            : const SessionUnauthenticated(),
      );
    });
  }

  final AuthRepository _auth;
  final SignOut _signOut;
  final AppAudience audience;
  late final StreamSubscription<AppUser?> _sub;

  AppUser? get user => switch (state) {
    SessionAuthenticated(:final user) => user,
    _ => null,
  };

  Future<void> signOut() => _signOut();

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}

/// go_router'ning refreshListenable'i uchun: cubit holati o'zgarsa router qayta tekshiradi.
class CubitListenable extends ChangeNotifier {
  CubitListenable(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
