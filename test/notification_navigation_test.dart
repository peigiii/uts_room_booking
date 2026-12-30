import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/models/app_notification.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/cache/cache_json.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/notification_repository.dart';
import 'package:uts_room_booking/features/notifications/screens/notifications_screen.dart';
import 'package:uts_room_booking/features/notifications/services/notification_destination.dart';

class MockNotifications extends Mock implements NotificationRepository {}

class MockBookings extends Mock implements BookingRepository {}

AppNotification notice({String? bookingId}) => AppNotification(
  id: 'notice',
  userId: 'user',
  title: 'Booking approved',
  body: 'Your room request is approved.',
  type: 'booking_status',
  createdAt: DateTime.now(),
  isRead: false,
  bookingId: bookingId,
);

void main() {
  test('notification links survive cache storage and marking read; old rows still decode', () {
    final linked = notice(bookingId: 'booking');
    expect(AppNotification.fromJson(notificationJson(linked)).bookingId, 'booking');
    expect(linked.read().bookingId, 'booking');
    final old = notificationJson(linked)..remove('booking_id');
    expect(AppNotification.fromJson(old).bookingId, isNull);
  });

  test('system payload routes only for its owner and recognizes old reminders for cleanup', () {
    const target = NotificationDestination(bookingId: 'booking', userId: 'user');
    final payload = target.encode();
    expect(NotificationDestination.bookingFor(payload, userId: 'user'), 'booking');
    expect(NotificationDestination.bookingFor(payload, userId: 'other-user'), isNull);
    expect(NotificationDestination.bookingFor(payload, userId: null), isNull);
    expect(NotificationDestination.bookingFor('notifications', userId: 'user'), isNull);
    expect(NotificationDestination.decode('{bad json'), isNull);
    final reminder = NotificationDestination(bookingId: 'booking', userId: 'user', reminderAt: DateTime.utc(2027));
    expect(NotificationDestination.isReminder(reminder.encode()), isTrue);
    expect(NotificationDestination.isReminder('booking-reminder:booking:old-date'), isTrue);
    expect(NotificationDestination.isReminder(payload), isFalse);
  });

  for (final linked in [true, false]) {
    testWidgets(
      linked
          ? 'linked notification opens the specific booking'
          : 'legacy booking_status notification offers the booking list',
      (tester) async {
        final notifications = MockNotifications(), bookings = MockBookings();
        final item = notice(bookingId: linked ? 'booking' : null);
        when(() => notifications.watchMyNotifications()).thenAnswer((_) => Stream.value([item]));
        when(() => notifications.markRead('notice')).thenAnswer((_) async {});
        when(() => bookings.watchMyBookings()).thenAnswer((_) => const Stream.empty());
        when(() => bookings.listMyBookings()).thenAnswer((_) async => []);
        when(() => bookings.getBooking('booking')).thenAnswer(
          (_) async => Booking(
            id: 'booking',
            userId: 'user',
            roomId: 'room',
            roomName: 'The linked seminar room',
            building: 'Main',
            start: DateTime.now().add(const Duration(days: 1)),
            end: DateTime.now().add(const Duration(days: 1, hours: 1)),
            purpose: 'Study',
            attendees: 2,
            status: 'approved',
            qrToken: 'code',
            createdAt: DateTime.now(),
          ),
        );
        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: [
              RepositoryProvider<NotificationRepository>.value(value: notifications),
              RepositoryProvider<BookingRepository>.value(value: bookings),
            ],
            child: const MaterialApp(home: NotificationsScreen()),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Booking approved'));
        await tester.pumpAndSettle();
        if (linked) {
          expect(find.text('Booking details'), findsOneWidget);
          expect(find.text('The linked seminar room'), findsOneWidget);
          verify(() => bookings.getBooking('booking')).called(1);
        } else {
          expect(find.text('Open bookings'), findsOneWidget);
          await tester.tap(find.text('Open bookings'));
          await tester.pumpAndSettle();
          expect(find.text('Active'), findsOneWidget);
        }
        verify(() => notifications.markRead('notice')).called(1);
      },
    );
  }
}
