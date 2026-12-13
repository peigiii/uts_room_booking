import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';
import 'notification_repository.dart';

class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository(this._client);
  final SupabaseClient _client;
  String get _userId => _client.auth.currentUser?.id ?? (throw StateError('Please sign in again.'));

  @override
  Future<List<AppNotification>> listMyNotifications() async {
    final rows = await _client
        .from('notifications')
        .select()
        .eq('user_id', _userId)
        .order('created_at', ascending: false);
    return rows.map(AppNotification.fromJson).toList();
  }

  @override
  Future<int> unreadCount() async => (await listMyNotifications()).where((n) => !n.isRead).length;

  @override
  Future<void> markRead(String id) async {
    await _client.from('notifications').update({'is_read': true}).eq('id', id).eq('user_id', _userId);
  }

  @override
  Future<void> markAllRead() async {
    await _client.from('notifications').update({'is_read': true}).eq('user_id', _userId).eq('is_read', false);
  }

  @override
  Stream<AppNotification> get newNotifications {
    final userId = _userId;
    late RealtimeChannel channel;
    final controller = StreamController<AppNotification>();
    controller.onListen = () {
      channel = _client.channel('notification-inserts-$userId-${DateTime.now().microsecondsSinceEpoch}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
          callback: (payload) {
            if (!controller.isClosed && payload.newRecord['user_id'] == userId) {
              controller.add(AppNotification.fromJson(payload.newRecord));
            }
          },
        )
        ..subscribe();
    };
    controller.onCancel = () => _client.removeChannel(channel);
    return controller.stream;
  }

  @override
  Stream<List<AppNotification>> watchMyNotifications() {
    final userId = _userId;
    late RealtimeChannel channel;
    Timer? timer;
    final controller = StreamController<List<AppNotification>>();
    Future<void> refresh() async {
      try {
        final rows = await listMyNotifications();
        if (!controller.isClosed) controller.add(rows);
      } catch (e, s) {
        if (!controller.isClosed) controller.addError(e, s);
      }
    }

    controller.onListen = () {
      refresh();
      channel = _client.channel('notification-watch-$userId-${DateTime.now().microsecondsSinceEpoch}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
          callback: (_) => refresh(),
        )
        ..subscribe();
      timer = Timer.periodic(const Duration(seconds: 20), (_) => refresh());
    };
    controller.onCancel = () {
      timer?.cancel();
      _client.removeChannel(channel);
    };
    return controller.stream;
  }
}
