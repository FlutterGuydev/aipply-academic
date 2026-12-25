import 'package:app_core/app_core.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class TaskDetailState {
  const TaskDetailState({
    this.detail,
    this.loadFailure,
    this.files = const [],
    this.errors = const {},
    this.busy = false,
  });

  final TaskDetail? detail;
  final Failure? loadFailure;

  /// Topshirish uchun tanlangan, hali yuborilmagan fayllar.
  final List<TaskFile> files;

  /// Maydon → xato (topshirish formasida).
  final Map<String, ValidationReason> errors;

  /// So'rov ketmoqda — tugmalar bosilmaydi (ikki marta yuborilmaydi).
  final bool busy;

  TaskDetailState copyWith({
    TaskDetail? detail,
    Failure? loadFailure,
    List<TaskFile>? files,
    Map<String, ValidationReason>? errors,
    bool? busy,
  }) => TaskDetailState(
    detail: detail ?? this.detail,
    loadFailure: loadFailure,
    files: files ?? this.files,
    errors: errors ?? this.errors,
    busy: busy ?? this.busy,
  );
}

/// Amal natijasi: muvaffaqiyat yoki foydalanuvchiga ko'rsatiladigan xato.
typedef ActionOutcome = ({bool ok, String? message});

class TaskDetailCubit extends Cubit<TaskDetailState> {
  TaskDetailCubit({
    required this.taskId,
    required this._user,
    required this._get,
    required this._start,
    required this._submit,
    required this._picker,
  }) : super(const TaskDetailState());

  final String taskId;
  final AppUser _user;
  final GetTaskDetail _get;
  final StartTask _start;
  final SubmitTask _submit;
  final AttachmentPicker _picker;

  Future<void> load() async {
    final r = await _get(taskId);
    if (isClosed) return;
    r.fold(
      (f) => emit(TaskDetailState(loadFailure: f)),
      (d) => emit(state.copyWith(detail: d)),
    );
  }

  Future<ActionOutcome> start() async {
    final task = state.detail?.task;
    if (task == null || state.busy) return (ok: false, message: null);
    emit(state.copyWith(busy: true));
    final r = await _start(task, by: _user);
    return _apply(r);
  }

  Future<void> attach() async {
    final picked = await _picker.pick();
    if (isClosed || picked.isEmpty) return;
    final files = [
      ...state.files,
      ...picked.where((f) => !state.files.contains(f)),
    ];
    emit(state.copyWith(files: files, errors: _without(SubmitTask.filesField)));
  }

  void remove(TaskFile file) =>
      emit(state.copyWith(files: [...state.files]..remove(file)));

  void commentChanged() {
    if (state.errors.containsKey(SubmitTask.commentField)) {
      emit(state.copyWith(errors: _without(SubmitTask.commentField)));
    }
  }

  Future<ActionOutcome> submit(String comment) async {
    final task = state.detail?.task;
    if (task == null || state.busy) return (ok: false, message: null);
    emit(state.copyWith(busy: true, errors: const {}));
    final r = await _submit(
      task,
      by: _user,
      files: state.files,
      comment: comment,
    );
    if (r.failureOrNull case InvalidFormFailure(:final fields)) {
      emit(state.copyWith(busy: false, errors: fields));
      return (ok: false, message: null);
    }
    final outcome = _apply(r);
    if (outcome.ok) emit(state.copyWith(files: const []));
    return outcome;
  }

  ActionOutcome _apply(Result<TaskDetail> r) {
    if (isClosed) return (ok: false, message: null);
    return r.fold(
      (f) {
        emit(state.copyWith(busy: false));
        return (ok: false, message: f.message);
      },
      (d) {
        emit(state.copyWith(detail: d, busy: false));
        return (ok: true, message: null);
      },
    );
  }

  Map<String, ValidationReason> _without(String field) =>
      {...state.errors}..remove(field);
}
