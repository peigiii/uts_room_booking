import '../models/app_notification.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> listMyNotifications();
  Future<int> unreadCount();
  Future<void> markRead(String id);
  Future<void> markAllRead();
  Stream<AppNotification> get newNotifications;
  Stream<List<AppNotification>> watchMyNotifications();
}
