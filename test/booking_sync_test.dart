import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/features/booking/bloc/booking_bloc.dart';

class MockBookings extends Mock implements BookingRepository {}

Booking booking(String status, {bool checkedIn = false}) {
  final now = DateTime.now();
  return Booking(
    id: 'booking',
    userId: 'user',
    roomId: 'room',
    roomName: 'Seminar room',
    building: 'Main',
    start: now.add(const Duration(minutes: 20)),
    end: now.add(const Duration(minutes: 80)),
    purpose: 'Revision',
    attendees: 2,
    status: status,
    qrToken: 'code',
    createdAt: now,
    checkedInAt: checkedIn ? now : null,
    adminNote: status == 'rejected' ? 'Choose another time.' : null,
  );
}

void main() {
  late MockBookings repository;
  late StreamController<List<Booking>> updates;
  setUp(() {
    repository = MockBookings();
    updates = StreamController<List<Booking>>.broadcast();
    when(() => repository.watchMyBookings()).thenAnswer((_) => updates.stream);
  });
  tearDown(() async => updates.close());

  test('approval and rejection update an open detail without another read', () async {
    when(() => repository.getBooking('booking')).thenAnswer((_) async => booking('pending'));
    final cubit = BookingCubit(repository);
    await cubit.loadOne('booking');
    cubit.watch();
    updates.add([booking('approved')]);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.current?.status, 'approved');
    updates.add([booking('rejected')]);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.current?.adminNote, 'Choose another time.');
    verify(() => repository.getBooking('booking')).called(1);
    await cubit.close();
    expect(updates.hasListener, isFalse);
  });

  test('a slow initial read cannot overwrite a newer approval event', () async {
    final initial = Completer<Booking?>();
    when(() => repository.getBooking('booking')).thenAnswer((_) => initial.future);
    final cubit = BookingCubit(repository);
    final load = cubit.loadOne('booking');
    cubit.watch();
    updates.add([booking('approved')]);
    await Future<void>.delayed(Duration.zero);
    initial.complete(booking('pending'));
    await load;
    expect(cubit.state.current?.status, 'approved');
    await cubit.close();
  });

  test('a missing booking clears a previous detail', () async {
    Booking? current = booking('pending');
    when(() => repository.getBooking('booking')).thenAnswer((_) async => current);
    final cubit = BookingCubit(repository);
    await cubit.loadOne('booking');
    current = null;
    await cubit.loadOne('booking');
    expect(cubit.state.current, isNull);
    await cubit.close();
  });

  test('live events cannot re-enable a pending check-in or submit it twice', () async {
    var current = booking('approved');
    final operation = Completer<Booking>();
    when(() => repository.getBooking('booking')).thenAnswer((_) async => current);
    when(() => repository.listMyBookings()).thenAnswer((_) async => [current]);
    when(() => repository.checkIn('booking')).thenAnswer((_) => operation.future);
    final cubit = BookingCubit(repository);
    await cubit.loadOne('booking');
    cubit.watch();
    final first = cubit.checkIn('booking');
    await cubit.checkIn('booking');
    updates.add([current]);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.phase, BookingPhase.submitting);
    current = booking('approved', checkedIn: true);
    operation.complete(current);
    await first;
    expect(cubit.state.current?.displayStatus, 'checked_in');
    verify(() => repository.checkIn('booking')).called(1);
    await cubit.close();
  });

  test('leaving while a detail is loading ignores its late response', () async {
    final pending = Completer<Booking?>();
    when(() => repository.getBooking('booking')).thenAnswer((_) => pending.future);
    final cubit = BookingCubit(repository);
    final read = cubit.loadOne('booking');
    await cubit.close();
    pending.complete(booking('pending'));
    await read;
    expect(cubit.isClosed, isTrue);
  });

  test('a successful check-in remains successful when refreshing the list fails', () async {
    final saved = booking('approved', checkedIn: true);
    when(() => repository.getBooking('booking')).thenAnswer((_) async => booking('approved'));
    when(() => repository.checkIn('booking')).thenAnswer((_) async => saved);
    when(() => repository.listMyBookings()).thenThrow(Exception('network'));
    final cubit = BookingCubit(repository);
    await cubit.loadOne('booking');
    await cubit.checkIn('booking');
    expect(cubit.state.phase, BookingPhase.ready);
    expect(cubit.state.current?.displayStatus, 'checked_in');
    expect(cubit.state.message, startsWith('Checked in.'));
    await cubit.close();
  });
}
