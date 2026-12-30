import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/features/booking/bloc/booking_bloc.dart';

class MockBookingRepository extends Mock implements BookingRepository {}

Booking sampleBooking(DateTime start, {String status = 'pending'}) => Booking(
  id: 'booking-1',
  userId: 'user-1',
  roomId: 'R001',
  roomName: 'Room 1',
  building: 'Main',
  start: start,
  end: start.add(const Duration(hours: 1)),
  purpose: 'Study',
  attendees: 2,
  status: status,
  qrToken: 'token-1',
  createdAt: start.subtract(const Duration(days: 1)),
);

void main() {
  final now = DateTime(2026, 11, 25, 10);
  const rules = BookingRules(maxHours: 3, maxDaysAhead: 30, maxActive: 3);
  test('rules reject expired, long, distant, and excess active bookings', () {
    expect(rules.validate(start: now, end: now.add(const Duration(hours: 1)), activeCount: 0, now: now), isNotNull);
    expect(
      rules.validate(
        start: now.add(const Duration(hours: 1)),
        end: now.add(const Duration(hours: 5)),
        activeCount: 0,
        now: now,
      ),
      contains('3.0 hours'),
    );
    expect(
      rules.validate(
        start: now.add(const Duration(days: 31)),
        end: now.add(const Duration(days: 31, hours: 1)),
        activeCount: 0,
        now: now,
      ),
      contains('30 days'),
    );
    expect(
      rules.validate(
        start: now.add(const Duration(hours: 1)),
        end: now.add(const Duration(hours: 2)),
        activeCount: 3,
        now: now,
      ),
      contains('3 active'),
    );
    expect(
      rules.validate(
        start: now.add(const Duration(hours: 1)),
        end: now.add(const Duration(hours: 2)),
        activeCount: 2,
        now: now,
      ),
      isNull,
    );
  });

  test('check-in and checkout windows are bounded and once only', () {
    final start = now.add(const Duration(hours: 2));
    final booking = sampleBooking(start, status: 'approved');
    expect(booking.canCheckInAt(start.subtract(const Duration(minutes: 31))), isFalse);
    expect(booking.canCheckInAt(start.subtract(const Duration(minutes: 30))), isTrue);
    expect(booking.canCheckInAt(booking.end), isTrue);
    expect(booking.canCheckInAt(booking.end.add(const Duration(seconds: 1))), isFalse);
    final checkedIn = Booking(
      id: booking.id,
      userId: booking.userId,
      roomId: booking.roomId,
      roomName: booking.roomName,
      building: booking.building,
      start: booking.start,
      end: booking.end,
      purpose: booking.purpose,
      attendees: booking.attendees,
      status: booking.status,
      qrToken: booking.qrToken,
      createdAt: booking.createdAt,
      checkedInAt: start,
    );
    expect(checkedIn.canCheckInAt(start), isFalse);
    expect(checkedIn.canCheckOutAt(booking.end.add(const Duration(minutes: 30))), isTrue);
    expect(checkedIn.canCheckOutAt(booking.end.add(const Duration(minutes: 31))), isFalse);
    // The phone clock can be a few seconds behind the server time stored at check-in.
    final slowClock = start.subtract(const Duration(seconds: 5));
    expect(checkedIn.canCheckOutAt(slowClock), isTrue);
    expect(checkedIn.actionGuidanceAt(slowClock), 'You are checked in. Check out when you leave the room.');
  });

  test('load rules and reject duplicate without creating another booking', () async {
    final repo = MockBookingRepository();
    final start = DateTime.now().add(const Duration(days: 1));
    when(() => repo.getRules()).thenAnswer((_) async => rules);
    when(() => repo.listMyBookings()).thenAnswer((_) async => [sampleBooking(start)]);
    final cubit = BookingCubit(repo);
    await cubit.loadRules();
    expect(cubit.state.rules, rules);
    await cubit.create(
      roomId: 'R001',
      start: start,
      end: start.add(const Duration(hours: 1)),
      purpose: 'Study',
      attendees: 2,
      files: const [],
    );
    expect(cubit.state.phase, BookingPhase.failure);
    expect(cubit.state.message, contains('already booked'));
    verifyNever(
      () => repo.createBooking(
        roomId: any(named: 'roomId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
        purpose: any(named: 'purpose'),
        attendees: any(named: 'attendees'),
      ),
    );
    await cubit.close();
  });

  test('failed upload retains booking and retry does not create again', () async {
    final repo = MockBookingRepository();
    final start = DateTime.now().add(const Duration(days: 1));
    final booking = sampleBooking(start);
    const file = BookingFile(path: 'paper.pdf', name: 'paper.pdf', size: 12);
    when(() => repo.getRules()).thenAnswer((_) async => rules);
    when(() => repo.listMyBookings()).thenAnswer((_) async => []);
    when(
      () => repo.createBooking(
        roomId: 'R001',
        start: start,
        end: start.add(const Duration(hours: 1)),
        purpose: 'Study',
        attendees: 2,
      ),
    ).thenAnswer((_) async => booking);
    var attempts = 0;
    when(() => repo.uploadDocument(booking, file)).thenAnswer((_) async {
      attempts++;
      if (attempts == 1) throw Exception('network');
      return const BookingDocument(
        id: 'doc-1',
        bookingId: 'booking-1',
        filePath: 'path',
        fileName: 'paper.pdf',
        size: 12,
      );
    });
    when(() => repo.getBooking('booking-1')).thenAnswer((_) async => booking);
    final cubit = BookingCubit(repo);
    await cubit.loadRules();
    await cubit.create(
      roomId: 'R001',
      start: start,
      end: start.add(const Duration(hours: 1)),
      purpose: 'Study',
      attendees: 2,
      files: const [file],
    );
    expect(cubit.state.phase, BookingPhase.uploadedWithErrors);
    expect(cubit.state.current?.id, 'booking-1');
    await cubit.uploadRemaining(const [file]);
    expect(cubit.state.phase, BookingPhase.ready);
    verify(
      () => repo.createBooking(
        roomId: 'R001',
        start: start,
        end: start.add(const Duration(hours: 1)),
        purpose: 'Study',
        attendees: 2,
      ),
    ).called(1);
    expect(attempts, 2);
    await cubit.close();
  });
}
