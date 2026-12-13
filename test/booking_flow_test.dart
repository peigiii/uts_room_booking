import 'package:uts_room_booking/core/campus_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/booking/screens/room_availability_screen.dart';
import 'package:uts_room_booking/features/booking/screens/room_booking_screen.dart';
import 'package:uts_room_booking/features/rooms/screens/browse_rooms_screen.dart';
import 'package:uts_room_booking/features/location/location_bloc.dart';
import 'package:uts_room_booking/features/location/location_service.dart';
import 'package:uts_room_booking/features/rooms/models/room_search_criteria.dart';

class MockBookings extends Mock implements BookingRepository {}

class MockRooms extends Mock implements RoomRepository {}

class DeniedLocation implements LocationService {
  @override
  Future<LocationPermissionState> requestAccess() async => LocationPermissionState.denied;
  @override
  Future<CampusPosition> currentPosition() async => const CampusPosition(0, 0);
  @override
  Future<void> openSettings() async {}
}

const room = RoomModel(
  id: 'room',
  name: 'Study Room',
  buildingId: 'main',
  building: 'Main',
  type: 'Study',
  capacity: 10,
  facilities: [],
  isActive: true,
);

void main() {
  late MockBookings bookings;
  late MockRooms rooms;
  final tomorrow = campusDateTime(
    campusTime(DateTime.now()).year,
    campusTime(DateTime.now()).month,
    campusTime(DateTime.now()).day + 1,
  );
  DateTime at(int hour, [int minute = 0]) => tomorrow.add(Duration(hours: hour, minutes: minute));
  Booking sample({String status = 'approved'}) => Booking(
    id: 'booking',
    userId: 'user',
    roomId: room.id,
    roomName: room.name,
    building: room.building,
    start: at(14),
    end: at(15),
    purpose: 'Group revision',
    attendees: 4,
    status: status,
    qrToken: 'qr',
    createdAt: tomorrow,
  );
  Widget app(Widget screen) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<BookingRepository>.value(value: bookings),
      RepositoryProvider<RoomRepository>.value(value: rooms),
    ],
    child: MaterialApp(home: screen),
  );
  setUpAll(() {
    registerFallbackValue(campusDateTime(2000));
    registerFallbackValue(const RoomFilter());
  });
  setUp(() {
    bookings = MockBookings();
    rooms = MockRooms();
    when(() => bookings.getRules())
        .thenAnswer((_) async => const BookingRules(maxHours: 3, maxDaysAhead: 30, maxActive: 3));
    when(() => bookings.listMyBookings()).thenAnswer((_) async => []);
    when(() => rooms.getBusySlots(any(), any(), any())).thenAnswer((_) async => []);
  });

  testWidgets('one tap can continue and later taps replace the selected hour across classes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    when(() => rooms.getBusySlots(any(), any(), any()))
        .thenAnswer((_) async => [BusySlot(at(9), at(12), source: 'class')]);
    await tester.pumpWidget(app(RoomAvailabilityScreen(room: room, initialStart: at(8), initialEnd: at(9))));
    await tester.pumpAndSettle();
    Future<void> choose(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await choose('08:00–09:00');
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNotNull);
    await choose('12:00–13:00');
    expect(find.text('12:00–13:00 · 60 min'), findsOneWidget);
    expect(find.text('Choose a continuous range of available times.'), findsNothing);
    await choose('13:00–14:00');
    expect(find.text('13:00–14:00 · 60 min'), findsOneWidget);
    await choose('13:00–14:00');
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    final form = tester.widget<RoomBookingScreen>(find.byType(RoomBookingScreen));
    expect(form.selectedSlot, '13:00 - 14:00');
  });

  testWidgets('changing time keeps form values and submits the new time', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    when(
      () =>
          bookings.createBooking(roomId: room.id, start: at(14), end: at(15), purpose: 'Group revision', attendees: 4),
    ).thenAnswer((_) async => sample(status: 'pending'));
    await tester.pumpWidget(app(RoomBookingScreen(room: room, selectedDate: tomorrow, selectedSlot: '10:00 - 11:00')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Group revision');
    await tester.enterText(find.byType(TextFormField).at(1), '4');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change time'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('14:00–15:00'));
    await tester.tap(find.text('14:00–15:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this time'));
    await tester.pumpAndSettle();
    expect(find.text('Group revision'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.textContaining('14:00–15:00'), findsOneWidget);
    await tester.tap(find.text('Submit request'));
    await tester.pumpAndSettle();
    verify(
      () =>
          bookings.createBooking(roomId: room.id, start: at(14), end: at(15), purpose: 'Group revision', attendees: 4),
    ).called(1);
    expect(find.text('Request submitted'), findsOneWidget);
  });

  testWidgets('available-room search works with denied location and carries time to the form', (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    when(() => rooms.listRooms(any())).thenAnswer((_) async => [room]);
    when(() => rooms.getAvailableRoomIds(any(), any())).thenAnswer((_) async => {room.id});
    when(() => rooms.getRoom(room.id)).thenAnswer((_) async => room);
    await tester.pumpWidget(
      app(
        BlocProvider(
          create: (_) => LocationBloc(DeniedLocation(), const CampusPosition(0, 0)),
          child: BrowseRoomsScreen(
            initialAvailable: true,
            initialCriteria: RoomSearchCriteria(start: at(10), end: at(11, 30), attendees: 6),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final query = verify(() => rooms.getAvailableRoomIds(captureAny(), captureAny())).captured;
    final queriedStart = query.first as DateTime;
    final queriedEnd = query.last as DateTime;
    await tester.tap(find.text(room.name));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book this room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    final form = tester.widget<RoomBookingScreen>(find.byType(RoomBookingScreen));
    expect(form.selectedDate, DateUtils.dateOnly(queriedStart));
    expect(form.selectedSlot, '10:00 - 11:30');
    expect(queriedStart, at(10));
    expect(queriedEnd, at(11, 30));
    expect(form.initialAttendees, 6);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an inherited minute-level time is checked against exact conflicts', (tester) async {
    when(() => rooms.getBusySlots(any(), any(), any())).thenAnswer((_) async => [BusySlot(at(11, 15), at(11, 20))]);
    await tester.pumpWidget(app(RoomAvailabilityScreen(room: room, initialStart: at(10, 30), initialEnd: at(11, 30))));
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'));
    expect(button.onPressed, isNull);
    expect(find.text('This time cannot be booked. Choose another available time.'), findsOneWidget);
  });

  test('state guidance explains pending, early, open and ended check-in', () {
    final booking = sample();
    expect(sample(status: 'pending').actionGuidanceAt(at(12)), contains('does not yet confirm'));
    expect(booking.actionGuidanceAt(at(12)), contains('13:30'));
    expect(booking.actionGuidanceAt(at(13, 30)), contains('Check-in is open'));
    expect(booking.actionGuidanceAt(at(16)), contains('no longer available'));
  });
}
