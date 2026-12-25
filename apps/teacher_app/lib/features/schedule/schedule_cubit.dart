import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class ScheduleState {
  const ScheduleState({
    this.offset = 0,
    this.week,
    this.failure,
    this.day = 0,
    this.loading = true,
  });

  /// Joriy haftaga nisbatan: −1 o'tgan, +1 keyingi.
  final int offset;
  final TeacherWeek? week;
  final Failure? failure;

  /// Tanlangan kun indeksi (0 = dushanba).
  final int day;
  final bool loading;

  ScheduleDay? get selected => week?.days[day];
}

class ScheduleCubit extends Cubit<ScheduleState> {
  ScheduleCubit(this._getWeek, this._teacherId) : super(const ScheduleState());

  final GetTeacherWeek _getWeek;
  final String _teacherId;

  /// Bir haftadan ortiq oldinga/orqaga yurish uchun chegara.
  static const maxOffset = 8;

  Future<void> load({int? offset}) async {
    final target = offset ?? state.offset;
    if (target.abs() > maxOffset) return;
    // Eski hafta ko'rinib turadi, faqat yuklanish belgisi chiqadi.
    emit(
      ScheduleState(
        offset: target,
        week: state.week,
        day: state.day,
        loading: true,
      ),
    );
    final r = await _getWeek(_teacherId, offset: target);
    if (isClosed || state.offset != target) return;
    r.fold(
      (f) => emit(ScheduleState(offset: target, failure: f, loading: false)),
      (week) => emit(
        ScheduleState(
          offset: target,
          week: week,
          day: _initialDay(week),
          loading: false,
        ),
      ),
    );
  }

  void previous() => load(offset: state.offset - 1);
  void next() => load(offset: state.offset + 1);
  void thisWeek() => load(offset: 0);

  void select(int day) => emit(
    ScheduleState(
      offset: state.offset,
      week: state.week,
      day: day,
      loading: state.loading,
    ),
  );

  /// Joriy haftada — bugun; boshqasida — birinchi darsli kun.
  static int _initialDay(TeacherWeek week) {
    if (week.indexOf(week.today) case final i?) return i;
    final first = week.days.indexWhere((d) => d.lessons.isNotEmpty);
    return first < 0 ? 0 : first;
  }
}
