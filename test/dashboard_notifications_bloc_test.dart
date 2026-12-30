import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/models/app_notification.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/notification_repository.dart';
import 'package:uts_room_booking/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:uts_room_booking/features/notifications/bloc/notifications_bloc.dart';

class MockBookings extends Mock implements BookingRepository {}

class MockNotifications extends Mock implements NotificationRepository {}

void main() {
  late MockBookings bookings;
  late MockNotifications notifications;
  late StreamController<List<Booking>> bookingRows;
  late StreamController<List<AppNotification>> notificationRows;
  final start = DateTime.now().add(const Duration(days: 1));
  final booking = Booking(
    id: 'b1',
    userId: 'u1',
    roomId: 'R001',
    roomName: 'Room',
    building: 'Main',
    start: start,
    end: start.add(const Duration(hours: 1)),
    purpose: 'Study',
    attendees: 2,
    status: 'approved',
    qrToken: 'q',
    createdAt: DateTime.now(),
  );
  final notification = AppNotification(
    id: 'n1',
    userId: 'u1',
    title: 'Approved',
    body: 'Room approved',
    type: 'booking_status',
    createdAt: DateTime.now(),
    isRead: false,
  );

  setUp(() {
    bookings = MockBookings();
    notifications = MockNotifications();
    bookingRows = StreamController<List<Booking>>.broadcast();
    notificationRows = StreamController<List<AppNotification>>.broadcast();
    when(() => bookings.watchMyBookings()).thenAnswer((_) => bookingRows.stream);
    when(() => notifications.watchMyNotifications()).thenAnswer((_) => notificationRows.stream);
  });
  tearDown(() async {
    await bookingRows.close();
    await notificationRows.close();
  });

  test('dashboard loads and updates counts from repository streams', () async {
    final bloc = DashboardBloc(bookings, notifications)..add(const DashboardStarted());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.phase, DashboardPhase.loading);
    bookingRows.add([booking]);
    notificationRows.add([]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.phase, DashboardPhase.ready);
    expect(bloc.state.approvedCount, 1);
    expect(bloc.state.upcomingCount, 1);
    notificationRows.add([notification]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.unreadCount, 1);
    await bloc.close();
  });

  test('notifications loads realtime item and marks it read', () async {
    when(() => notifications.markRead('n1')).thenAnswer((_) async {});
    final bloc = NotificationsBloc(notifications)..add(const NotificationsStarted());
    await Future<void>.delayed(Duration.zero);
    notificationRows.add([]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.phase, NotificationsPhase.ready);
    notificationRows.add([notification]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.unreadCount, 1);
    bloc.add(const NotificationMarkRead('n1'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.unreadCount, 0);
    verify(() => notifications.markRead('n1')).called(1);
    await bloc.close();
  });
  test('new notifications stay unread while mark-all is in flight', () async {
    final saved = Completer<void>();
    when(() => notifications.markAllRead()).thenAnswer((_) => saved.future);
    final bloc = NotificationsBloc(notifications)..add(const NotificationsStarted());
    await Future<void>.delayed(Duration.zero);
    notificationRows.add([notification]);
    await Future<void>.delayed(Duration.zero);
    bloc.add(const NotificationsMarkAllRead());
    await Future<void>.delayed(Duration.zero);
    final incoming = AppNotification(
      id: 'n2',
      userId: 'u1',
      title: 'New',
      body: 'New',
      type: 'booking_status',
      createdAt: DateTime.now(),
      isRead: false,
    );
    notificationRows.add([notification, incoming]);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.busy, isTrue);
    bloc.add(const NotificationsMarkAllRead());
    await Future<void>.delayed(Duration.zero);
    verify(() => notifications.markAllRead()).called(1);
    saved.complete();
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.items.first.isRead, isTrue);
    expect(bloc.state.items.last.isRead, isFalse);
    await bloc.close();
  });
}
