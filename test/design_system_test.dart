import 'dart:convert';

import 'package:uts_room_booking/core/campus_time.dart';
import 'package:uts_room_booking/core/widgets/next_booking_card.dart';
import 'package:flutter/services.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:uts_room_booking/data/models/app_notification.dart';
import 'package:uts_room_booking/data/models/room_report.dart';
import 'package:uts_room_booking/data/repositories/report_repository.dart';
import 'package:uts_room_booking/data/repositories/report_image_source.dart';
import 'package:uts_room_booking/features/notifications/screens/notifications_screen.dart';
import 'package:uts_room_booking/features/profile/screens/profile_screen.dart';
import 'package:uts_room_booking/features/profile/screens/edit_profile_screen.dart';
import 'package:uts_room_booking/features/booking/screens/booking_submitted_screen.dart';
import 'package:uts_room_booking/features/reports/screens/report_room_problem_screen.dart';
import 'package:uts_room_booking/features/location/campus_map_screen.dart';
import 'package:uts_room_booking/features/booking/screens/my_bookings_screen.dart';
import 'package:uts_room_booking/features/booking/screens/booking_qr_screen.dart';
import 'package:uts_room_booking/features/booking/screens/room_booking_screen.dart';
import 'package:uts_room_booking/features/booking/screens/room_availability_screen.dart';
import 'package:flutter/material.dart';
import 'package:uts_room_booking/core/widgets/room_photo_gallery.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/core/theme/app_theme.dart';
import 'package:uts_room_booking/core/widgets/status_chip.dart';
import 'package:uts_room_booking/core/widgets/time_slot_chip.dart';
import 'package:uts_room_booking/core/widgets/booking_card.dart';
import 'package:uts_room_booking/core/widgets/notification_text.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/repositories/auth_repository.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/notification_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/authentication/bloc/auth_bloc.dart';
import 'package:uts_room_booking/features/authentication/screens/login_screen.dart';
import 'package:uts_room_booking/features/authentication/screens/register_screen.dart';
import 'package:uts_room_booking/features/dashboard/screens/dashboard_screen.dart';
import 'package:uts_room_booking/features/location/location_bloc.dart';
import 'package:uts_room_booking/features/location/location_service.dart';
import 'package:uts_room_booking/features/rooms/screens/browse_rooms_screen.dart';
import 'package:uts_room_booking/features/rooms/screens/room_details_screen.dart';

class _Auth extends Mock implements AuthRepository {}

class _Bookings extends Mock implements BookingRepository {}

class _Notifications extends Mock implements NotificationRepository {}

class _Rooms extends Mock implements RoomRepository {}

class _Reports extends Mock implements ReportRepository {}

class _Images extends Mock implements ReportImageSource {}

class _Location extends Mock implements LocationService {}

const _room = RoomModel(
  id: 'R001',
  name: 'Collaborative Learning Room',
  buildingId: 'b1',
  building: 'University Academic Building',
  type: 'Seminar room',
  capacity: 24,
  facilities: ['Projector', 'Whiteboard', 'Wi-Fi'],
  isActive: true,
  latitude: 2.3,
  longitude: 111.8,
);

final _booking = Booking(
  id: 'booking-1',
  userId: 'user-1',
  roomId: 'R001',
  roomName: _room.name,
  building: _room.building,
  start: campusDateTime(2027, 1, 1, 9),
  end: campusDateTime(2027, 1, 1, 10),
  purpose: 'Group project discussion',
  attendees: 12,
  status: 'approved',
  qrToken: 'sample-qr-token',
  createdAt: campusDateTime(2026),
);

class _VoyoCaptureBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}

void main() {
  if (const String.fromEnvironment('SMARTROOM_CAPTURE_DIR').isNotEmpty) _VoyoCaptureBinding();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final mapCache = Directory('tmp/map-test-cache')..createSync(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => call.method == 'getApplicationCacheDirectory' ? mapCache.absolute.path : null,
    );
    final fonts = FontLoader('PlusJakartaSans');
    for (final weight in [400, 500, 600]) {
      fonts.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
    }
    await fonts.load();
    final display = FontLoader('DMSerifDisplay')..addFont(rootBundle.load('assets/fonts/DMSerifDisplay-Regular.ttf'));
    await display.load();
    final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    registerFallbackValue(const RoomFilter());
    registerFallbackValue(campusDateTime(2027));
  });
  test('bundled font manifest registers display and all body weights separately', () async {
    final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
    final display = manifest.where((entry) => entry['family'] == 'DMSerifDisplay').toList();
    final body = manifest.where((entry) => entry['family'] == 'PlusJakartaSans').toList();
    expect(display, hasLength(1));
    expect(body, hasLength(1));
    expect((display.single['fonts'] as List).single['asset'], 'assets/fonts/DMSerifDisplay-Regular.ttf');
    final fonts = body.single['fonts'] as List;
    expect(fonts.map((font) => font['weight']), [400, 500, 600]);
    for (final font in fonts) {
      expect((await rootBundle.load(font['asset'] as String)).lengthInBytes, greaterThan(0));
    }
  });

  for (final entry in <String, Widget>{
    'login': const LoginScreen(),
    'register': const RegisterScreen(),
    'dashboard': const DashboardScreen(),
    'browse rooms': const BrowseRoomsScreen(),
    'room details': const RoomDetailsScreen(room: _room),
    'my bookings': const MyBookingsScreen(),
    'past bookings': const MyBookingsScreen(initialPast: true),
    'booking QR': const BookingQrScreen(bookingId: 'booking-1'),
    'check in details': const BookingQrScreen(bookingId: 'booking-1'),
    'booking form': RoomBookingScreen(
      room: _room,
      selectedDate: campusDateTime(2027, 1, 1),
      selectedSlot: '09:00 - 10:00',
    ),
    'availability': const RoomAvailabilityScreen(room: _room),
    'notifications': const NotificationsScreen(),
    'profile': const ProfileScreen(),
    'edit profile': const EditProfileScreen(),
    'submitted': BookingSubmittedScreen(
      booking: Booking(
        id: _booking.id,
        userId: _booking.userId,
        roomId: _booking.roomId,
        roomName: _booking.roomName,
        building: _booking.building,
        start: _booking.start,
        end: _booking.end,
        purpose: _booking.purpose,
        attendees: _booking.attendees,
        status: 'pending',
        qrToken: _booking.qrToken,
        createdAt: _booking.createdAt,
      ),
    ),
    'reports': const ReportRoomProblemScreen(),
    'campus map': const CampusMapScreen(highlightRoom: _room),
  }.entries) {
    testWidgets('${entry.key} fits 360dp at 1.3x text scale', (tester) async {
      const captureDirectory = String.fromEnvironment('SMARTROOM_CAPTURE_DIR');
      final captureKey = GlobalKey();
      await tester.binding.setSurfaceSize(captureDirectory.isEmpty ? const Size(360, 800) : const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final auth = _Auth();
      when(() => auth.authChanges).thenAnswer((_) => const Stream.empty());
      when(() => auth.loadProfile()).thenAnswer(
        (_) async => const UserProfile(
          id: 'user-1',
          email: 'student@example.com',
          fullName: 'University Student',
          studentStaffId: 'S001',
          role: 'student',
          isActive: true,
        ),
      );
      final authBloc = AuthBloc(auth);
      final loaded = authBloc.stream.firstWhere((state) => state.status == AuthStatus.authenticated);
      authBloc.add(const AuthCheckRequested());
      await loaded;
      addTearDown(authBloc.close);
      final bookings = _Bookings();
      when(() => bookings.watchMyBookings()).thenAnswer((_) => Stream.value([_booking]));
      when(() => bookings.listMyBookings()).thenAnswer((_) async => [_booking]);
      when(() => bookings.history()).thenAnswer((_) async => [_booking]);
      when(() => bookings.getBooking(any())).thenAnswer((_) async => _booking);
      when(() => bookings.getRules())
          .thenAnswer((_) async => const BookingRules(maxHours: 3, maxDaysAhead: 30, maxActive: 3));
      final notifications = _Notifications();
      when(() => notifications.watchMyNotifications()).thenAnswer(
        (_) => Stream.value([
          AppNotification(
            id: 'n1',
            userId: 'user-1',
            title: 'Booking approved',
            body: 'Your room is ready for your group project discussion.',
            type: 'approved',
            createdAt: campusDateTime(2026),
            isRead: true,
          ),
        ]),
      );
      final reports = _Reports();
      when(() => reports.listMyReports()).thenAnswer(
        (_) async => [
          RoomReport(
            id: 'report-1',
            userId: 'user-1',
            roomId: 'R001',
            roomName: _room.name,
            description: 'The projector display needs attention.',
            status: 'in_progress',
            createdAt: campusDateTime(2026),
          ),
        ],
      );
      final rooms = _Rooms();
      when(() => rooms.listRooms(any())).thenAnswer((_) async => [_room]);
      when(() => rooms.getRoom(any())).thenAnswer((_) async => _room);
      when(() => rooms.getAvailableRoomIds(any(), any())).thenAnswer((_) async => {_room.id});
      when(() => rooms.getBusySlots(any(), any(), any())).thenAnswer((_) async => []);
      final location = _Location();
      when(() => location.requestAccess()).thenAnswer((_) async => LocationPermissionState.granted);
      when(() => location.currentPosition()).thenAnswer((_) async => const CampusPosition(2.3, 111.8));
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<BookingRepository>.value(value: bookings),
            RepositoryProvider<NotificationRepository>.value(value: notifications),
            RepositoryProvider<RoomRepository>.value(value: rooms),
            RepositoryProvider<ReportRepository>.value(value: reports),
            RepositoryProvider<ReportImageSource>.value(value: _Images()),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: authBloc),
              BlocProvider(create: (_) => LocationBloc(location, const CampusPosition(2.3, 111.8))),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, child) => RepaintBoundary(
                key: captureKey,
                child: MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(captureDirectory.isEmpty ? 1.3 : 1)),
                  child: child!,
                ),
              ),
              home: entry.value,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (captureDirectory.isNotEmpty &&
          {'room details', 'browse rooms', 'login', 'register', 'dashboard'}.contains(entry.key)) {
        final imageContext = tester.element(find.byType(Scaffold).first);
        await tester.runAsync(() async {
          for (final asset in [
            if ({'login', 'register', 'dashboard'}.contains(entry.key))
              'assets/logo.png'
            else ...[
              campusCourtyardAsset,
              if (localRoomPhoto(_room) != null) localRoomPhoto(_room)!.asset,
            ],
          ]) {
            await precacheImage(AssetImage(asset), imageContext);
          }
        });
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      if (captureDirectory.isNotEmpty &&
          {
            'login',
            'register',
            'dashboard',
            'browse rooms',
            'availability',
            'booking form',
            'room details',
            'my bookings',
            'past bookings',
            'booking QR',
            'notifications',
            'profile',
            'edit profile',
            'submitted',
            'reports',
          }.contains(entry.key)) {
        await tester.runAsync(() async {
          final boundary = captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final rendered = await boundary.toImage(pixelRatio: 2);
          final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
          final file = File('$captureDirectory/${entry.key.replaceAll(' ', '-')}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          rendered.dispose();
        });
      }
      if (entry.key == 'browse rooms') {
        await tester.tap(find.widgetWithText(ActionChip, 'Type'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.widgetWithText(ChoiceChip, 'Seminar room'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Show 1 room'));
        await tester.pumpAndSettle();
        expect(find.text(_room.name), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      if (entry.key == 'availability') {
        final continueButton = find.widgetWithText(FilledButton, 'Continue');
        expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);
        // Tomorrow avoids dependence on the hour at which the suite runs.
        await tester.tap(find.text('Change date'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text('Tomorrow'), 120);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tomorrow'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm date'));
        await tester.pumpAndSettle();
        final slot = find.widgetWithText(TimeSlotChip, '08:00\u201309:00');
        await Scrollable.ensureVisible(tester.element(slot), alignment: 0.3);
        await tester.pumpAndSettle();
        await tester.tap(slot);
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);
        await tester.tap(continueButton);
        await tester.pumpAndSettle();
        expect(find.text('Booking details'), findsOneWidget);
        expect(tester.takeException(), isNull);
        Navigator.of(tester.element(find.text('Booking details'))).pop();
        await tester.pumpAndSettle();
      }
      if (entry.key == 'my bookings') {
        expect(find.textContaining('Booking ID:'), findsNothing);
        expect(find.textContaining('12 participants'), findsOneWidget);
      }
      if (entry.key == 'reports') {
        await tester.tap(find.text('My reports'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      if (entry.key == 'my bookings') {
        await tester.tap(find.text(_room.name));
        await tester.pumpAndSettle();
        expect(find.text('Booking details'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      if (entry.key == 'reports') {
        await tester.tap(find.widgetWithText(TextButton, 'View details'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
      }
      for (final scrollable in find.byType(Scrollable).evaluate().toList()) {
        final state = (scrollable as StatefulElement).state as ScrollableState;
        if (state.position.maxScrollExtent > 0) {
          state.position.jumpTo(state.position.maxScrollExtent);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }
  test('booking schedule uses readable date and time', () {
    expect(
      bookingSchedule(campusDateTime(2026, 11, 26, 8), campusDateTime(2026, 11, 26, 9)),
      'Thu 26 Nov 2026 \u00b7 08:00\u201309:00',
    );
  });
  test('legacy notification text hides UUIDs', () {
    expect(
      notificationText('Booking 5adeffd4-1234-1234-1234-123456789abc for R003 is now approved.'),
      'Booking for R003 is now approved.',
    );
  });
  test('app bar title has explicit dark colour', () {
    expect(AppTheme.lightTheme.appBarTheme.titleTextStyle!.color, AppColors.heading);
  });
  testWidgets('dialog body text is readable on the dialog background', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const AlertDialog(title: Text('Title'), content: Text('Body')),
      ),
    );
    final style = tester.renderObject<RenderParagraph>(find.text('Body')).text.style!;
    expect(style.color, AppColors.heading);
    expect(style.fontFamily, 'PlusJakartaSans');
  });
  testWidgets('all status chips retain labels and distinct semantic icons', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Wrap(
            children: [
              for (final status in [
                'pending',
                'approved',
                'rejected',
                'cancelled',
                'completed',
                'open',
                'in_progress',
                'resolved',
              ])
                StatusChip(status: status),
            ],
          ),
        ),
      ),
    );
    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(StatusChip.colorFor('cancelled'), isNot(StatusChip.colorFor('rejected')));
    expect(tester.takeException(), isNull);
  });
  testWidgets('pending booking explains approval and offers request tracking', (tester) async {
    final start = campusTime(DateTime.now()).add(const Duration(days: 2));
    final booking = Booking(
      id: 'future',
      userId: 'user',
      roomId: _room.id,
      roomName: _room.name,
      building: _room.building,
      start: start,
      end: start.add(const Duration(hours: 1)),
      purpose: 'Study',
      attendees: 2,
      status: 'pending',
      qrToken: 'qr',
      createdAt: campusTime(DateTime.now()),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: NextBookingCard(booking: booking)),
      ),
    );
    expect(find.text('Pending approval'), findsOneWidget);
    expect(find.text('Track request'), findsOneWidget);
    expect(find.text('Check in'), findsNothing);
    expect(find.text('View QR'), findsNothing);
    expect(find.text(bookingSchedule(booking.start, booking.end)), findsOneWidget);
  });
}
