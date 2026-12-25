import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class HomeState {
  const HomeState();
}

final class HomeLoading extends HomeState {
  const HomeLoading();
}

final class HomeLoaded extends HomeState {
  const HomeLoaded(this.home, this.now);
  final TeacherHome home;
  final DateTime now;
}

final class HomeFailed extends HomeState {
  const HomeFailed(this.failure);
  final Failure failure;
}

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._getHome, this._clock, this._user)
    : super(const HomeLoading());

  final GetTeacherHome _getHome;
  final Clock _clock;
  final AppUser _user;

  Future<void> load() async {
    if (state is! HomeLoaded) emit(const HomeLoading());
    final result = await _getHome(_user);
    if (isClosed) return;
    emit(result.fold(HomeFailed.new, (home) => HomeLoaded(home, _clock.now())));
  }
}
