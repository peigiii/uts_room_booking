import '../../../data/models/app_notification.dart';

/// Emits newly seen unread notifications after the first list.
///
/// The first list sets the baseline. Later lists are compared by ID,
/// so a refresh can find updates missed during a connection gap.
/// Background delivery still depends on when the stream refreshes.
Stream<AppNotification> unseenNotifications(Stream<List<AppNotification>> lists) {
  Set<String>? known;
  return lists.expand((items) {
    final seen = known;
    known = {...?seen, for (final item in items) item.id};
    if (seen == null) return const <AppNotification>[];
    // Lists are newest first; alert in the order the updates happened.
    return items.where((item) => !item.isRead && !seen.contains(item.id)).toList().reversed;
  });
}
