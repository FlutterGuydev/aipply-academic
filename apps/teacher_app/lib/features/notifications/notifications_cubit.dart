import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class NotificationsState {
  const NotificationsState({this.items, this.failure, this.now});

  final List<AppNotification>? items;
  final Failure? failure;
  final DateTime? now;

  bool get loading => items == null && failure == null;
}

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._get, this._markRead, this._clock, this._userId)
    : super(const NotificationsState());

  final GetNotifications _get;
  final MarkNotificationRead _markRead;
  final Clock _clock;
  final String _userId;

  Future<void> load() async {
    final r = await _get(_userId);
    if (isClosed) return;
    emit(
      r.fold(
        (f) => NotificationsState(failure: f),
        (items) => NotificationsState(items: items, now: _clock.now()),
      ),
    );
  }

  /// Darhol o'qilgan qilib ko'rsatadi (optimistik), keyin serverga yozadi.
  Future<void> open(AppNotification n) async {
    if (n.isRead || state.items == null) return;
    emit(
      NotificationsState(
        items: [for (final i in state.items!) i.id == n.id ? i.markRead() : i],
        now: state.now,
      ),
    );
    await _markRead(_userId, n.id);
  }
}
