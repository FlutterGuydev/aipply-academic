import 'package:equatable/equatable.dart';

import '../core/result.dart';

enum NotificationKind {
  preparation,
  evaluation,
  task,
  application,
  schedule,
  announcement,
}

final class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;

  AppNotification markRead() => AppNotification(
    id: id,
    kind: kind,
    title: title,
    body: body,
    createdAt: createdAt,
    isRead: true,
  );

  @override
  List<Object?> get props => [id, kind, title, body, createdAt, isRead];
}

/// E'lon: "O'qidim deb tasdiqlang, 25.12.2026 gacha".
final class Announcement extends Equatable {
  const Announcement({
    required this.id,
    required this.title,
    required this.confirmBy,
    required this.isAcknowledged,
    this.body,
  });

  final String id;
  final String title;

  /// To'liq matn (ilovada e'lon ochilganda).
  final String? body;
  final DateTime? confirmBy;
  final bool isAcknowledged;

  @override
  List<Object?> get props => [id, title, body, confirmBy, isAcknowledged];
}

abstract interface class NotificationRepository {
  Future<Result<List<AppNotification>>> notificationsFor(String userId);
  Future<Result<void>> markRead(String userId, String notificationId);
}

abstract interface class AnnouncementRepository {
  /// Ustozga yuborilgan, arxivlanmagan e'lonlar.
  Future<Result<List<Announcement>>> announcementsFor(String userId);

  /// "O'qidim" — ustoz e'lonni tasdiqlaydi (admin panelda hisoblanadi).
  Future<Result<void>> acknowledge(String userId, String announcementId);
}
