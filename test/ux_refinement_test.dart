import 'package:uts_room_booking/core/campus_time.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/core/theme/app_theme.dart';
import 'package:uts_room_booking/core/widgets/next_booking_card.dart';
import 'package:uts_room_booking/core/widgets/participants_field.dart';
import 'package:uts_room_booking/core/widgets/time_slot_chip.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/booking/screens/booking_qr_screen.dart';
import 'package:uts_room_booking/features/booking/screens/room_availability_screen.dart';
import 'package:uts_room_booking/features/booking/screens/room_booking_screen.dart';
import 'package:uts_room_booking/features/location/location_bloc.dart';
import 'package:uts_room_booking/features/location/location_service.dart';
import 'package:uts_room_booking/features/rooms/screens/browse_rooms_screen.dart';

import 'booking_flow_test.dart' as fixture;

void main() {
  late fixture.MockBookings bookings;
  late fixture.MockRooms rooms;
  final tomorrow = campusDateTime(
    campusTime(DateTime.now()).year,
    campusTime(DateTime.now()).month,
    campusTime(DateTime.now()).day + 1,
  );
  DateTime at(int hour) => tomorrow.add(Duration(hours: hour));
  Booking reservation({bool checkedIn = false, bool checkedOut = false}) {
    final now = campusTime(DateTime.now());
    return Booking(
      id: 'booking',
      userId: 'user',
      roomId: fixture.room.id,
      roomName: fixture.room.name,
      building: fixture.room.building,
      start: now.add(const Duration(minutes: 15)),
      end: now.add(const Duration(minutes: 75)),
      purpose: 'Group revision',
      attendees: 4,
      status: 'approved',
      qrToken: 'qr',
      createdAt: now,
      checkedInAt: checkedIn ? now : null,
      checkedOutAt: checkedOut ? now : null,
    );
  }

  Widget host(Widget screen) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<BookingRepository>.value(value: bookings),
      RepositoryProvider<RoomRepository>.value(value: rooms),
    ],
    child: BlocProvider(
      create: (_) => LocationBloc(fixture.DeniedLocation(), const CampusPosition(0, 0)),
      child: MaterialApp(theme: AppTheme.lightTheme, home: screen),
    ),
  );
  setUpAll(() {
    registerFallbackValue(const RoomFilter());
    registerFallbackValue(campusDateTime(2000));
  });
  setUp(() {
    bookings = fixture.MockBookings();
    rooms = fixture.MockRooms();
    when(() => bookings.getRules())
        .thenAnswer((_) async => const BookingRules(maxHours: 3, maxDaysAhead: 30, maxActive: 3));
    when(() => bookings.listMyBookings()).thenAnswer((_) async => []);
    when(() => rooms.getBusySlots(any(), any(), any())).thenAnswer((_) async => []);
  });

  for (final checkOut in [false, true]) {
    testWidgets('home directly ${checkOut ? 'checks out' : 'checks in'} and prevents duplicate requests', (
      tester,
    ) async {
      final pending = Completer<Booking>();
      if (checkOut) {
        when(() => bookings.checkOut('booking')).thenAnswer((_) => pending.future);
      } else {
        when(() => bookings.checkIn('booking')).thenAnswer((_) => pending.future);
      }
      await tester.pumpWidget(
        host(
          Scaffold(
            body: ListView(
              children: [NextBookingCard(booking: reservation(checkedIn: checkOut))],
            ),
          ),
        ),
      );
      final button = find.widgetWithText(FilledButton, checkOut ? 'Check out' : 'Check in');
      await tester.tap(button);
      await tester.pump();
      expect(find.text('Updating…'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Updating…')).onPressed, isNull);
      expect(find.byType(BookingQrScreen), findsNothing);
      pending.complete(reservation(checkedIn: true, checkedOut: checkOut));
      await tester.pumpAndSettle();
      if (checkOut) {
        verify(() => bookings.checkOut('booking')).called(1);
      } else {
        verify(() => bookings.checkIn('booking')).called(1);
        expect(find.text('Check out'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('participant controls enforce lower and upper capacity limits', (tester) async {
    final controller = TextEditingController(text: '1');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      host(
        Scaffold(
          body: Form(child: ParticipantsField(controller: controller, capacity: 2, enabled: true)),
        ),
      ),
    );
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.remove)).onPressed, isNull);
    await tester.tap(find.byTooltip('Add participant'));
    await tester.pump();
    expect(controller.text, '2');
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.add)).onPressed, isNull);
    await tester.tap(find.byTooltip('Remove participant'));
    await tester.pump();
    expect(controller.text, '1');
  });

  testWidgets('unknown availability never advertises free time or permits continuation', (tester) async {
    when(() => rooms.getBusySlots(any(), any(), any()))
        .thenAnswer((_) async => [BusySlot(at(8), at(18), source: 'unknown')]);
    await tester.pumpWidget(host(RoomAvailabilityScreen(room: fixture.room, initialStart: at(10), initialEnd: at(11))));
    await tester.pumpAndSettle();
    expect(find.text('Free'), findsNothing);
    expect(find.textContaining('Availability unknown'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNull);
    for (final slot in tester.widgetList<TimeSlotChip>(find.byType(TimeSlotChip))) {
      expect(slot.state, SlotState.unknown);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing a room keeps purpose, participants and exact visit times', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const other = RoomModel(
      id: 'other',
      name: 'Other room',
      buildingId: 'main',
      building: 'Main',
      type: 'Study',
      capacity: 12,
      facilities: [],
      isActive: true,
    );
    when(() => rooms.listRooms(any())).thenAnswer((_) async => [other]);
    when(() => rooms.getAvailableRoomIds(any(), any())).thenAnswer((_) async => {'other'});
    await tester.pumpWidget(
      host(
        RoomBookingScreen(
          room: fixture.room,
          selectedDate: tomorrow,
          selectedSlot: '10:00 - 11:00',
          initialPurpose: 'Keep this purpose',
          initialAttendees: 4,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change room'));
    await tester.pumpAndSettle();
    expect(find.byType(BrowseRoomsScreen), findsOneWidget);
    await tester.tap(find.text('Other room'));
    await tester.pumpAndSettle();
    expect(find.text('Keep this purpose'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Other room'), findsOneWidget);
    expect(find.textContaining('10:00–11:00'), findsOneWidget);
    final queries = verify(() => rooms.getAvailableRoomIds(captureAny(), captureAny())).captured;
    expect(queries, isNotEmpty);
    for (var i = 0; i < queries.length; i += 2) {
      expect(queries.sublist(i, i + 2), [at(10), at(11)]);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed booking keeps entered values and exposes a recovery action', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    when(
      () => bookings.createBooking(
        roomId: fixture.room.id,
        start: at(10),
        end: at(11),
        purpose: 'Group revision',
        attendees: 4,
      ),
    ).thenThrow(Exception('This time was just booked.'));
    await tester.pumpWidget(
      host(
        RoomBookingScreen(
          room: fixture.room,
          selectedDate: tomorrow,
          selectedSlot: '10:00 - 11:00',
          initialPurpose: 'Group revision',
          initialAttendees: 4,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit request'));
    await tester.pumpAndSettle();
    expect(find.text('Group revision'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Choose another time'), findsOneWidget);
    expect(find.text('This time was just booked.'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('booking form keeps submit above the keyboard with enlarged text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      host(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 812),
            viewInsets: EdgeInsets.only(bottom: 300),
            textScaler: TextScaler.linear(1.6),
          ),
          child: RoomBookingScreen(room: fixture.room, selectedDate: tomorrow, selectedSlot: '10:00 - 11:00'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Submit request');
    expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(512));
    await tester.scrollUntilVisible(
      find.byType(ParticipantsField),
      220,
      scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
