import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/core/campus_time.dart';
import 'package:uts_room_booking/core/navigation/app_navigation.dart';
import 'package:uts_room_booking/core/theme/app_theme.dart';
import 'package:uts_room_booking/core/widgets/campus_search_hero.dart';
import 'package:uts_room_booking/core/widgets/room_card.dart';
import 'package:uts_room_booking/core/widgets/room_today_card.dart';
import 'package:uts_room_booking/core/widgets/rooms_filter_sheet.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/repositories/auth_repository.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/notification_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/authentication/bloc/auth_bloc.dart';
import 'package:uts_room_booking/features/booking/screens/room_booking_screen.dart';
import 'package:uts_room_booking/features/connectivity/connectivity_cubit.dart';
import 'package:uts_room_booking/features/dashboard/screens/dashboard_screen.dart';
import 'package:uts_room_booking/features/location/campus_map_screen.dart';
import 'package:uts_room_booking/features/location/location_bloc.dart';
import 'package:uts_room_booking/features/location/location_service.dart';
import 'package:uts_room_booking/features/rooms/models/room_search_criteria.dart';
import 'package:uts_room_booking/features/rooms/screens/browse_rooms_screen.dart';
import 'package:uts_room_booking/features/rooms/screens/room_details_screen.dart';

import 'booking_flow_test.dart' as fixture;

class _Location extends Mock implements LocationService {}

class _Auth extends Mock implements AuthRepository {}

class _Notifications extends Mock implements NotificationRepository {}

const mappedRoom = RoomModel(
  id: 'mapped',
  name: 'Seminar Room',
  buildingId: 'main',
  building: 'Main',
  type: 'Seminar',
  capacity: 12,
  facilities: ['Wi-Fi', 'Whiteboard', 'Air conditioning', 'Projector', 'Computer'],
  isActive: true,
  latitude: 2.3412717964397154,
  longitude: 111.8436014379198,
);

class _VoyoCaptureBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}

void main() {
  if (const String.fromEnvironment('SMARTROOM_CAPTURE_DIR').isNotEmpty) _VoyoCaptureBinding();
  final today = campusTime(DateTime.now());
  final day = campusDateTime(today.year, today.month, today.day + 1);
  final criteria = RoomSearchCriteria(
    start: day.add(const Duration(hours: 10, minutes: 30)),
    end: day.add(const Duration(hours: 12)),
    attendees: 6,
  );
  late fixture.MockRooms rooms;
  late fixture.MockBookings bookings;
  late _Location location;
  late AppNavigationController navigation;
  late GlobalKey captureKey;

  Widget host(Widget page, {bool online = true, double textScale = 1}) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<RoomRepository>.value(value: rooms),
      RepositoryProvider<BookingRepository>.value(value: bookings),
      RepositoryProvider<AppNavigationController>.value(value: navigation),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LocationBloc(location, const CampusPosition(2.3, 111.8))),
        BlocProvider(
          create: (_) => ConnectivityCubit(probe: () async => online, changes: const Stream.empty()),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => RepaintBoundary(
          key: captureKey,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: true),
            child: child!,
          ),
        ),
        home: page,
      ),
    ),
  );

  Future<void> capture(WidgetTester tester, String name) async {
    const directory = String.fromEnvironment('SMARTROOM_CAPTURE_DIR');
    if (directory.isEmpty) return;
    await tester.runAsync(() async {
      final boundary = captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final rendered = await boundary.toImage(pixelRatio: 2);
      final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$directory/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      rendered.dispose();
    });
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      160,
      scrollable: find.descendant(of: find.byType(CustomScrollView).first, matching: find.byType(Scrollable)).first,
    );
    await tester.pumpAndSettle();
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerFallbackValue(const RoomFilter());
    registerFallbackValue(DateTime(2000));
    final cache = Directory('tmp/ux15-map-cache')..createSync(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => call.method == 'getApplicationCacheDirectory' ? cache.absolute.path : null,
    );
    const directory = String.fromEnvironment('SMARTROOM_CAPTURE_DIR');
    if (directory.isNotEmpty) {
      final fonts = FontLoader('PlusJakartaSans');
      for (final weight in [400, 500, 600]) {
        fonts.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
      }
      await fonts.load();
      await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
  });
  setUp(() {
    rooms = fixture.MockRooms();
    bookings = fixture.MockBookings();
    location = _Location();
    navigation = AppNavigationController();
    captureKey = GlobalKey();
    addTearDown(navigation.dispose);
    when(() => rooms.listRooms(any())).thenAnswer((_) async => [mappedRoom]);
    when(() => rooms.getAvailableRoomIds(any(), any())).thenAnswer((_) async => {mappedRoom.id});
    when(() => rooms.getBusySlots(any(), any(), any())).thenAnswer((_) async => []);
    when(() => rooms.getRoom(mappedRoom.id)).thenAnswer((_) async => mappedRoom);
    when(() => bookings.getRules())
        .thenAnswer((_) async => const BookingRules(maxHours: 3, maxDaysAhead: 30, maxActive: 3));
    when(() => bookings.listMyBookings()).thenAnswer((_) async => []);
    when(() => location.requestAccess()).thenAnswer((_) async => LocationPermissionState.denied);
  });

  testWidgets('first search waits for confirmation and reuses the confirmed visit', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host(const BrowseRoomsScreen(initialAvailable: true)));
    await tester.pumpAndSettle();
    expect(find.text('When do you need a room?'), findsOneWidget);
    verifyNever(() => rooms.getAvailableRoomIds(any(), any()));
    verifyNever(() => location.requestAccess());
    await capture(tester, 'confirm-visit');
    Navigator.of(tester.element(find.text('When do you need a room?'))).pop();
    await tester.pumpAndSettle();
    verifyNever(() => rooms.getAvailableRoomIds(any(), any()));
    await tester.tap(find.text('Set visit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '5');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Find matching rooms'));
    await tester.tap(find.text('Find matching rooms'));
    await tester.pumpAndSettle();
    expect(navigation.roomCriteria?.attendees, 5);
    final saved = navigation.roomCriteria!;
    verify(() => rooms.getAvailableRoomIds(saved.start, saved.end)).called(greaterThanOrEqualTo(1));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(host(const BrowseRoomsScreen(initialAvailable: true)));
    await tester.pumpAndSettle();
    expect(find.text('When do you need a room?'), findsNothing);
    expect(find.textContaining('5 people'), findsOneWidget);
    navigation.reset();
    expect(navigation.roomCriteria, isNull);
  });

  testWidgets('quick booking preserves exact criteria and keeps server conflict recovery', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    when(
      () => bookings.createBooking(
        roomId: mappedRoom.id,
        start: criteria.start,
        end: criteria.end,
        purpose: 'Team revision',
        attendees: 6,
      ),
    ).thenThrow(Exception('This time was just booked.'));
    await tester.pumpWidget(host(BrowseRoomsScreen(initialAvailable: true, initialCriteria: criteria)));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Book this time'));
    await tester.tap(find.text('Book this time'));
    await tester.pumpAndSettle();
    final form = tester.widget<RoomBookingScreen>(find.byType(RoomBookingScreen));
    expect(form.initialStart, criteria.start);
    expect(form.initialEnd, criteria.end);
    expect(form.initialAttendees, 6);
    expect(form.selectedSlot, '10:30 - 12:00');
    await capture(tester, 'quick-booking');
    await tester.ensureVisible(find.widgetWithText(TextFormField, 'Purpose (required)'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Purpose (required)'), 'Team revision');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit request'));
    await tester.pumpAndSettle();
    verify(
      () => bookings.createBooking(
        roomId: mappedRoom.id,
        start: criteria.start,
        end: criteria.end,
        purpose: 'Team revision',
        attendees: 6,
      ),
    ).called(1);
    expect(find.text('Team revision'), findsOneWidget);
    expect(find.text('Choose another time'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline and unverified results cannot use quick booking', (tester) async {
    await tester.pumpWidget(host(BrowseRoomsScreen(initialAvailable: true, initialCriteria: criteria), online: false));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Book this time'));
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Book this time')).onPressed, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(host(const BrowseRoomsScreen()));
    await tester.pumpAndSettle();
    await reveal(tester, find.text(mappedRoom.name));
    expect(find.text('Book this time'), findsNothing);
  });

  testWidgets('location is requested only after explanation and explicit selection', (tester) async {
    await tester.pumpWidget(host(BrowseRoomsScreen(initialAvailable: true, initialCriteria: criteria)));
    await tester.pumpAndSettle();
    verifyNever(() => location.requestAccess());
    await tester.tap(find.text('Sort by distance'));
    await tester.pumpAndSettle();
    verifyNever(() => location.requestAccess());
    await tester.tap(find.text('Keep current order'));
    await tester.pumpAndSettle();
    verifyNever(() => location.requestAccess());
    await tester.tap(find.text('Sort by distance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    verify(() => location.requestAccess()).called(1);
    await reveal(tester, find.text('Book this time'));
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Book this time')).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('targeted building filter changes only building and preserves the other criteria', (tester) async {
    ({RoomFilter filter, bool available})? result;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await showModalBottomSheet<({RoomFilter filter, bool available})>(
                context: context,
                isScrollControlled: true,
                builder: (_) => RoomsFilterSheet(
                  rooms: const [mappedRoom],
                  filter: const RoomFilter(type: 'Seminar', minCapacity: 6, facilities: ['Projector']),
                  available: true,
                  availableIds: const {'mapped'},
                  showCapacity: false,
                  section: RoomFilterSection.building,
                ),
              ),
              child: const Text('Choose building'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose building'));
    await tester.pumpAndSettle();
    expect(find.text('Room type'), findsNothing);
    expect(find.byType(SwitchListTile), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Main'));
    await tester.tap(find.text('Check available rooms'));
    await tester.pumpAndSettle();
    expect(result?.filter.building, 'Main');
    expect(result?.filter.type, 'Seminar');
    expect(result?.filter.facilities, ['Projector']);
    expect(result?.filter.minCapacity, 6);
    expect(result?.available, isTrue);
  });

  testWidgets('facility summary prioritizes requested equipment and exposes remaining items', (tester) async {
    await tester.pumpWidget(
      host(
        Scaffold(
          body: RoomCard(room: mappedRoom, onTap: () {}, requestedFacilities: const {'Computer'}),
        ),
      ),
    );
    expect(find.text('Computer'), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);
    expect(find.text('Whiteboard'), findsOneWidget);
    expect(find.text('Air conditioning'), findsNothing);
    expect(find.text('+2 more'), findsOneWidget);
  });

  testWidgets('room details query the selected day instead of today', (tester) async {
    await tester.pumpWidget(
      host(
        RoomDetailsScreen(
          room: mappedRoom,
          initialStart: criteria.start,
          initialEnd: criteria.end,
          initialAttendees: 6,
        ),
      ),
    );
    await tester.pumpAndSettle();
    verify(() => rooms.getBusySlots(mappedRoom.id, day, day.add(const Duration(days: 1)))).called(1);
    expect(find.text('Book this room'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(RoomTodayCard),
      180,
      scrollable: find.byWidgetPredicate(
        (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    expect(tester.widget<RoomTodayCard>(find.byType(RoomTodayCard)).date, criteria.start);
    expect(find.text('Today'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('map inherits the list search and exact visit and preserves list position on return', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host(BrowseRoomsScreen(initialAvailable: true, initialCriteria: criteria)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Seminar');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    final scroll = tester.state<ScrollableState>(
      find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first,
    );
    final offset = scroll.position.pixels;
    await tester.tap(find.byTooltip('Campus map'));
    await tester.pumpAndSettle();
    final map = tester.widget<CampusMapScreen>(find.byType(CampusMapScreen));
    expect(map.criteria, same(criteria));
    expect(map.filter.search, 'Seminar');
    expect(map.filter.minCapacity, 6);
    expect(map.availableOnly, isTrue);
    final filter = verify(() => rooms.listRooms(captureAny())).captured.last as RoomFilter;
    expect(filter.search, 'Seminar');
    verify(() => rooms.getAvailableRoomIds(criteria.start, criteria.end)).called(greaterThanOrEqualTo(2));
    verifyNever(() => location.requestAccess());
    Navigator.of(tester.element(find.byType(CampusMapScreen))).pop();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, 'Seminar');
    expect(scroll.position.pixels, offset);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filtered map keeps unknown availability separate from confirmed results and retries', (tester) async {
    var attempts = 0;
    when(() => rooms.getAvailableRoomIds(any(), any())).thenAnswer((_) async {
      if (attempts++ == 0) throw Exception('Offline');
      return {mappedRoom.id};
    });
    await tester.pumpWidget(host(CampusMapScreen(criteria: criteria, availableOnly: true)));
    await tester.pumpAndSettle();
    expect(find.text('Unable to check availability for your visit.'), findsOneWidget);
    expect(find.text(mappedRoom.name), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text(mappedRoom.name), findsOneWidget);
    verifyNever(() => location.requestAccess());
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(375, 812), const Size(844, 390)]) {
    testWidgets('map keeps filters and forwards the visit to details at $size with 1.6x text', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        host(
          CampusMapScreen(
            highlightRoom: mappedRoom,
            criteria: criteria,
            availableOnly: true,
            filter: const RoomFilter(type: 'Seminar', building: 'Main', minCapacity: 6, facilities: ['Computer']),
          ),
          textScale: 1.6,
        ),
      );
      await tester.pumpAndSettle();
      final filter = verify(() => rooms.listRooms(captureAny())).captured.single as RoomFilter;
      expect(filter.type, 'Seminar');
      expect(filter.building, 'Main');
      expect(filter.facilities, ['Computer']);
      expect(filter.minCapacity, 6);
      expect(find.byTooltip('Use my location').hitTestable(), findsOneWidget);
      await capture(tester, size.width < 500 ? 'map-visit-large-text' : 'map-visit-landscape');
      await tester.ensureVisible(find.text('View room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View room'));
      await tester.pumpAndSettle();
      final details = tester.widget<RoomDetailsScreen>(find.byType(RoomDetailsScreen));
      expect(details.initialStart, criteria.start);
      expect(details.initialEnd, criteria.end);
      expect(details.initialAttendees, 6);
      verify(() => rooms.getBusySlots(mappedRoom.id, day, day.add(const Duration(days: 1)))).called(1);
      verifyNever(() => location.requestAccess());
      expect(tester.takeException(), isNull);
    });

    testWidgets('booking results remain usable at $size with 1.6x text', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        host(BrowseRoomsScreen(initialAvailable: true, initialCriteria: criteria), textScale: 1.6),
      );
      await tester.pumpAndSettle();
      await capture(tester, size.width < 500 ? 'rooms-header-large-text' : 'rooms-landscape');
      await reveal(tester, find.text('Book this time'));
      await capture(tester, size.width < 500 ? 'rooms-results-large-text' : 'rooms-landscape-results');
      await tester.tap(find.text('Book this time'));
      await tester.pumpAndSettle();
      expect(find.byType(RoomBookingScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('home keeps current task above search as bookings arrive', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = _Auth(), notifications = _Notifications();
    final stream = StreamController<List<Booking>>();
    addTearDown(stream.close);
    when(() => auth.authChanges).thenAnswer((_) => const Stream.empty());
    when(() => auth.loadProfile()).thenAnswer(
      (_) async => const UserProfile(
        id: 'user',
        email: 'student@example.com',
        fullName: 'Student',
        studentStaffId: 'S1',
        role: 'student',
        isActive: true,
      ),
    );
    when(() => bookings.watchMyBookings()).thenAnswer((_) => stream.stream);
    when(() => notifications.watchMyNotifications()).thenAnswer((_) => Stream.value([]));
    await tester.pumpWidget(
      host(
        MultiRepositoryProvider(
          providers: [RepositoryProvider<NotificationRepository>.value(value: notifications)],
          child: BlocProvider(
            create: (_) => AuthBloc(auth)..add(const AuthCheckRequested()),
            child: const DashboardScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Your bookings')).dy,
      lessThan(tester.getTopLeft(find.byType(CampusSearchHero)).dy),
    );
    stream.add([]);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Your bookings')).dy,
      lessThan(tester.getTopLeft(find.byType(CampusSearchHero)).dy),
    );
    stream.add([
      Booking(
        id: 'next',
        userId: 'user',
        roomId: mappedRoom.id,
        roomName: mappedRoom.name,
        building: mappedRoom.building,
        start: criteria.start,
        end: criteria.end,
        purpose: 'Revision',
        attendees: 6,
        status: 'approved',
        qrToken: 'qr',
        createdAt: day,
      ),
    ]);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Your bookings')).dy,
      lessThan(tester.getTopLeft(find.byType(CampusSearchHero)).dy),
    );
    await capture(tester, 'home-current-task');
    expect(tester.takeException(), isNull);
  });
}
