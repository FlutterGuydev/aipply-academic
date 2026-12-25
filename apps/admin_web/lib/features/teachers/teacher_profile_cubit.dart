import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class TeacherProfileState {
  const TeacherProfileState();
}

final class ProfileLoading extends TeacherProfileState {
  const ProfileLoading();
}

final class ProfileLoaded extends TeacherProfileState {
  const ProfileLoaded(this.profile);
  final TeacherProfile profile;
}

final class ProfileFailed extends TeacherProfileState {
  const ProfileFailed(this.failure);
  final Failure failure;
}

class TeacherProfileCubit extends Cubit<TeacherProfileState> {
  TeacherProfileCubit(this._get, this.teacherId)
    : super(const ProfileLoading());

  final GetTeacherProfile _get;
  final String teacherId;

  /// [silent] — tahrirdan keyin: eski profil ekranda qoladi.
  Future<void> load({bool silent = false}) async {
    if (!silent) emit(const ProfileLoading());
    final r = await _get(teacherId);
    if (isClosed) return;
    emit(r.fold(ProfileFailed.new, ProfileLoaded.new));
  }
}
