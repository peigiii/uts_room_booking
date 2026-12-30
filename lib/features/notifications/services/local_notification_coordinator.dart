import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../data/models/app_notification.dart';
import '../../../data/models/booking.dart';
import '../../../core/widgets/notification_text.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../data/repositories/notification_repository.dart';
import 'notification_destination.dart';
import 'unseen_notifications.dart';

class LocalNotificationCoordinator {
  LocalNotificationCoordinator(
    this._notifications,
    this._bookings,
    this.openNotifications, {
    this.userId,
    this.openBooking,
  });
  final String? userId;
  final void Function(String id)? openBooking;
  final NotificationRepository _notifications;
  final BookingRepository _bookings;
  final void Function() openNotifications;
  final _plugin = FlutterLocalNotificationsPlugin();
  StreamSubscription? _notificationSub, _bookingSub;
  final _ready = Completer<void>();
  bool _enabled = false;
  bool _stopped = false;
  Future<void> _reminders = Future.value();
  static const _channel = AndroidNotificationDetails(
    'booking_updates',
    'Booking updates',
    channelDescription: 'Booking status updates and start reminders',
    importance: Importance.high,
    priority: Priority.high,
  );

  void _open(String? payload) {
    if (_stopped) return;
    final bookingId = NotificationDestination.bookingFor(payload, userId: userId);
    if (bookingId != null && openBooking != null) {
      openBooking!(bookingId);
    } else {
      openNotifications();
    }
  }

  Future<void> start() async {
    if (!Platform.isAndroid) return;
    try {
      // Subscribe before plugin setup to capture the initial notification list.
      // Later lists may include missed updates. Display waits for plugin readiness.
      _notificationSub = unseenNotifications(_notifications.watchMyNotifications())
          .listen(_showUpdate, onError: (Object _) {});
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('ic_stat_smartroom')),
        onDidReceiveNotificationResponse: (response) => _open(response.payload),
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        Future.microtask(() => _open(launch?.notificationResponse?.payload));
      }
      _enabled =
          await _plugin
              .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
      if (_stopped) return;
      _bookingSub = _bookings.watchMyBookings().listen((bookings) {
        _reminders = _reminders.then((_) => _syncReminders(bookings)).catchError((Object _) {});
      }, onError: (Object _) {});
    } catch (_) {
      // Keep the app usable if notification setup fails.
    } finally {
      _ready.complete();
    }
  }

  Future<void> _showUpdate(AppNotification item) async {
    await _ready.future;
    if (!_enabled || _stopped) return;
    try {
      await _plugin.show(
        id: _id(item.id),
        title: notificationText(item.title),
        body: notificationText(item.body),
        notificationDetails: const NotificationDetails(android: _channel),
        payload: item.bookingId == null
            ? 'notifications'
            : NotificationDestination(bookingId: item.bookingId!, userId: item.userId).encode(),
      );
    } catch (_) {
      // Keep processing updates if the notification cannot be shown.
    }
  }

  int _id(String value) {
    var hash = 0x811c9dc5;
    for (final code in value.codeUnits) {
      hash = ((hash ^ code) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  Future<void> _syncReminders(List<Booking> bookings) async {
    if (!_enabled || _stopped) return;
    final desired = {
      for (final b in bookings)
        if (b.status == 'approved' &&
            b.checkedInAt == null &&
            b.checkedOutAt == null &&
            b.start.subtract(const Duration(minutes: 15)).isAfter(DateTime.now()))
          b.id: b.start.subtract(const Duration(minutes: 15)),
    };
    final desiredPayloads = {
      for (final b in bookings)
        if (desired[b.id] case final scheduledAt?)
          NotificationDestination(bookingId: b.id, userId: b.userId, reminderAt: scheduledAt).encode(),
    };
    final pending = await _plugin.pendingNotificationRequests();
    if (_stopped) return;
    final scheduled = <String>{};
    for (final request in pending) {
      final payload = request.payload ?? '';
      if (!NotificationDestination.isReminder(payload)) continue;
      if (!desiredPayloads.contains(payload)) {
        await _plugin.cancel(id: request.id);
      } else {
        scheduled.add(payload);
      }
    }
    for (final b in bookings) {
      final when = desired[b.id];
      if (when == null) continue;
      if (_stopped) return;
      final payload = NotificationDestination(bookingId: b.id, userId: b.userId, reminderAt: when).encode();
      if (scheduled.contains(payload)) continue;
      await _plugin.zonedSchedule(
        id: _id(b.id),
        title: 'Room booking starts in 15 minutes',
        body: '${b.roomName} starts soon.',
        scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
        notificationDetails: const NotificationDetails(android: _channel),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    }
  }

  Future<void> stop({bool cancelReminders = true}) async {
    _stopped = true;
    await _notificationSub?.cancel();
    await _bookingSub?.cancel();
    await _reminders;
    if (cancelReminders) {
      for (final request in await _plugin.pendingNotificationRequests()) {
        if (NotificationDestination.isReminder(request.payload ?? '')) {
          await _plugin.cancel(id: request.id);
        }
      }
    }
  }
}
