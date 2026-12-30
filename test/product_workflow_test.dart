import 'package:uts_room_booking/core/widgets/booking_time_picker.dart';
import 'package:uts_room_booking/core/campus_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/core/widgets/next_booking_card.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/repositories/auth_repository.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/notification_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/booking/screens/booking_submitted_screen.dart';
import 'package:uts_room_booking/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:uts_room_booking/features/rooms/models/room_search_criteria.dart';
import 'package:uts_room_booking/features/rooms/widgets/room_search_sheet.dart';
import 'package:uts_room_booking/features/rooms/screens/browse_rooms_screen.dart';
import 'package:uts_room_booking/features/location/location_bloc.dart';
import 'package:uts_room_booking/features/location/location_service.dart';
import 'package:uts_room_booking/main.dart';

import 'booking_flow_test.dart' as fixture;

class MockAuth extends Mock implements AuthRepository {}

class MockNotifications extends Mock implements NotificationRepository {}

Booking booking(
  DateTime start, {
  String id = 'booking',
  String status = 'approved',
  DateTime? checkedIn,
  DateTime? checkedOut,
}) => Booking(
  id: id,
  userId: 'user',
  roomId: fixture.room.id,
  roomName: fixture.room.name,
  building: fixture.room.building,
  start: start,
  end: start.add(const Duration(hours: 1)),
  purpose: 'Revision',
  attendees: 6,
  status: status,
  qrToken: 'qr',
  createdAt: start,
  checkedInAt: checkedIn,
  checkedOutAt: checkedOut,
);

void main() {
  const rules = BookingRules(maxHours: 3, maxDaysAhead: 14, maxActive: 3);
  setUpAll(() {
    registerFallbackValue(const RoomFilter());
    registerFallbackValue(campusDateTime(2000));
  });

  test('visit conditions enforce operating hours, duration, people and booking horizon', () {
    final now = campusDateTime(2026, 12, 3, 9);
    RoomSearchCriteria visit(DateTime start, DateTime end, {int people = 6}) =>
        RoomSearchCriteria(start: start, end: end, attendees: people);
    expect(
      visit(campusDateTime(2026, 12, 4, 10), campusDateTime(2026, 12, 4, 11, 30)).validate(rules, now: now),
      isNull,
    );
    expect(visit(now, now.add(const Duration(hours: 1))).validate(rules, now: now), contains('future'));
    expect(
      visit(campusDateTime(2026, 12, 4, 17), campusDateTime(2026, 12, 4, 18, 30)).validate(rules, now: now),
      contains('18:00'),
    );
    expect(
      visit(campusDateTime(2026, 12, 4, 10), campusDateTime(2026, 12, 4, 14)).validate(rules, now: now),
      contains('3.0 hours'),
    );
    expect(
      visit(campusDateTime(2026, 12, 18, 10), campusDateTime(2026, 12, 18, 11)).validate(rules, now: now),
      contains('14 days'),
    );
    expect(
      visit(campusDateTime(2026, 12, 4, 10), campusDateTime(2026, 12, 4, 11), people: 0).validate(rules, now: now),
      contains('1 person'),
    );
  });

  test('home prioritizes occupied room, then check-in, over pending requests', () {
    final now = campusDateTime(2026, 12, 3, 12);
    final pending = booking(now.add(const Duration(minutes: 5)), id: 'pending', status: 'pending');
    final ready = booking(now.add(const Duration(minutes: 20)), id: 'ready');
    final occupied = booking(
      now.subtract(const Duration(minutes: 30)),
      id: 'occupied',
      checkedIn: now.subtract(const Duration(minutes: 20)),
    );
    final completed = booking(now.add(const Duration(minutes: 10)), id: 'completed', checkedIn: now, checkedOut: now);
    expect(DashboardState(bookings: [pending, ready, occupied, completed]).nextActionAt(now)?.id, 'occupied');
    expect(DashboardState(bookings: [pending, ready, completed]).nextActionAt(now)?.id, 'ready');
    expect(DashboardState(bookings: [occupied]).activeAt(now), [occupied]);
    expect(occupied.isActiveAt(occupied.end.add(const Duration(minutes: 15))), isTrue);
    expect(occupied.isActiveAt(occupied.end.add(const Duration(minutes: 31))), isFalse);
  });

  testWidgets('changing search start preserves an already selected later end', (tester) async {
    final now = campusTime(DateTime.now());
    final day = campusDateTime(now.year, now.month, now.day + 1);
    RoomSearchCriteria? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<RoomSearchCriteria>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => RoomSearchSheet(
                    criteria: RoomSearchCriteria(
                      start: day.add(const Duration(hours: 10)),
                      end: day.add(const Duration(hours: 12)),
                    ),
                    rules: rules,
                  ),
                );
              },
              child: const Text('Edit'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start time'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Enter time'));
    await tester.pumpAndSettle();
    final fields = find.descendant(of: find.byType(BookingTimePickerSheet), matching: find.byType(TextFormField));
    await tester.enterText(fields.at(0), '11');
    await tester.enterText(fields.at(1), '00');
    await tester.tap(find.text('Use time'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Find matching rooms'));
    await tester.tap(find.text('Find matching rooms'));
    await tester.pumpAndSettle();
    expect(result?.start, day.add(const Duration(hours: 11)));
    expect(result?.end, day.add(const Duration(hours: 12)));
  });

  testWidgets('visit editor returns exact end time and people', (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final day = campusDateTime(
      campusTime(DateTime.now()).year,
      campusTime(DateTime.now()).month,
      campusTime(DateTime.now()).day + 1,
    );
    RoomSearchCriteria? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<RoomSearchCriteria>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => RoomSearchSheet(
                    criteria: RoomSearchCriteria(
                      start: day.add(const Duration(hours: 10)),
                      end: day.add(const Duration(hours: 11)),
                    ),
                    rules: rules,
                  ),
                );
              },
              child: const Text('Edit visit'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit visit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End time'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Enter time'));
    await tester.pumpAndSettle();
    final timeFields = find.descendant(of: find.byType(BookingTimePickerSheet), matching: find.byType(TextFormField));
    await tester.enterText(timeFields.at(0), '11');
    await tester.enterText(timeFields.at(1), '30');
    await tester.tap(find.text('Use time'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '6');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Find matching rooms'));
    await tester.tap(find.text('Find matching rooms'));
    await tester.pumpAndSettle();
    expect(result?.attendees, 6);
    expect(result?.end, day.add(const Duration(hours: 11, minutes: 30)));
    expect(result?.end.difference(result!.start).inMinutes, 90);
  });

  testWidgets('home navigation uses tabs and completion does not return to the booking form', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = MockAuth(), notifications = MockNotifications();
    final rooms = fixture.MockRooms(), bookings = fixture.MockBookings();
    when(() => auth.authChanges).thenAnswer((_) => const Stream.empty());
    when(() => auth.loadProfile()).thenAnswer(
      (_) async => const UserProfile(
        id: 'user',
        email: 'user@example.com',
        fullName: 'Student',
        studentStaffId: 'S1',
        role: 'student',
        isActive: true,
      ),
    );
    when(() => notifications.watchMyNotifications()).thenAnswer((_) => Stream.value([]));
    when(() => bookings.watchMyBookings()).thenAnswer((_) => Stream.value([]));
    when(() => bookings.listMyBookings()).thenAnswer((_) async => []);
    when(() => bookings.getRules()).thenAnswer((_) async => rules);
    when(() => rooms.listRooms(any())).thenAnswer((_) async => [fixture.room]);
    when(() => rooms.getAvailableRoomIds(any(), any())).thenAnswer((_) async => {fixture.room.id});
    await tester.pumpWidget(
      UtsSmartRoomApp(
        repository: auth,
        roomRepository: rooms,
        bookingRepository: bookings,
        notificationRepository: notifications,
        locationService: fixture.DeniedLocation(),
      ),
    );
    await tester.pumpAndSettle();
    verifyNever(() => rooms.listRooms(any()));
    await tester.ensureVisible(find.text('Find available rooms'));
    await tester.tap(find.text('Find available rooms'));
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);
    expect(find.text('When do you need a room?'), findsOneWidget);
    verifyNever(() => rooms.getAvailableRoomIds(any(), any()));
    await tester.ensureVisible(find.text('Find matching rooms'));
    await tester.tap(find.text('Find matching rooms'));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    expect(navigator.canPop(), isFalse);
    await tester.enterText(find.byType(TextField), 'Study');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rooms'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, 'Study');
    await tester.tap(find.widgetWithText(ActionChip, 'All filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show 1 room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Find available rooms'));
    await tester.tap(find.text('Find available rooms'));
    await tester.pumpAndSettle();
    expect(find.text('1 available room'), findsOneWidget);
    expect(navigator.canPop(), isFalse);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => BookingSubmittedScreen(
          booking: booking(campusTime(DateTime.now()).add(const Duration(days: 1)), status: 'pending'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Go to my bookings'));
    await tester.tap(find.text('Go to my bookings'));
    await tester.pumpAndSettle();
    expect(navigator.canPop(), isFalse);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 2);
    expect(find.text('Active'), findsOneWidget);
    final submitted = booking(campusTime(DateTime.now()).add(const Duration(days: 1)), status: 'pending');
    when(() => bookings.getBooking(submitted.id)).thenAnswer((_) async => submitted);
    navigator.push(MaterialPageRoute<void>(builder: (_) => BookingSubmittedScreen(booking: submitted)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View booking'));
    await tester.tap(find.text('View booking'));
    await tester.pumpAndSettle();
    expect(find.text('Booking details'), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(navigator.canPop(), isFalse);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Request submitted'), findsNothing);
  });

  for (final size in [const Size(375, 812), const Size(844, 390)]) {
    testWidgets('room search scrolls at $size and preserves visit after no matches', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final rooms = fixture.MockRooms(), bookings = fixture.MockBookings();
      final day = campusDateTime(
        campusTime(DateTime.now()).year,
        campusTime(DateTime.now()).month,
        campusTime(DateTime.now()).day + 1,
      );
      final visit = RoomSearchCriteria(
        start: day.add(const Duration(hours: 10)),
        end: day.add(const Duration(hours: 11, minutes: 30)),
        attendees: 6,
      );
      when(() => bookings.getRules()).thenAnswer((_) async => rules);
      when(
        () => rooms.listRooms(any()),
      ).thenAnswer((call) async => (call.positionalArguments.first as RoomFilter).search.isEmpty ? [fixture.room] : []);
      when(() => rooms.getAvailableRoomIds(any(), any())).thenAnswer((_) async => {fixture.room.id});
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<BookingRepository>.value(value: bookings),
            RepositoryProvider<RoomRepository>.value(value: rooms),
          ],
          child: BlocProvider(
            create: (_) => LocationBloc(fixture.DeniedLocation(), const CampusPosition(0, 0)),
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.6), disableAnimations: true),
                child: child!,
              ),
              home: BrowseRoomsScreen(initialAvailable: true, initialCriteria: visit),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField), 'no matches');
      await tester.pump(const Duration(milliseconds: 300));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Clear search and filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear search and filters'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 1500));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, '');
      final filters = verify(() => rooms.listRooms(captureAny())).captured.cast<RoomFilter>();
      expect(filters.last.minCapacity, 6);
      final times = verify(() => rooms.getAvailableRoomIds(captureAny(), captureAny())).captured;
      expect(times[times.length - 2], visit.start);
      expect(times.last, visit.end);
      expect(tester.takeException(), isNull);
    });

    testWidgets('in-progress booking remains readable at $size with enlarged text', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final now = campusTime(DateTime.now());
      await tester.pumpWidget(
        RepositoryProvider<BookingRepository>.value(
          value: fixture.MockBookings(),
          child: MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(size: size, textScaler: const TextScaler.linear(1.6), disableAnimations: true),
              child: Scaffold(
                body: ListView(
                  children: [
                    NextBookingCard(booking: booking(now.subtract(const Duration(minutes: 10)), checkedIn: now)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Ready to leave?'), findsOneWidget);
      await tester.ensureVisible(find.text('Check out'));
      expect(tester.takeException(), isNull);
    });
  }
}
