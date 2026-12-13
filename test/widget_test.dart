import 'package:uts_room_booking/data/cache/app_cache.dart';
import 'package:uts_room_booking/data/cache/cache_context.dart';
import 'package:uts_room_booking/features/connectivity/connectivity_cubit.dart';
import 'package:uts_room_booking/features/rooms/screens/room_details_screen.dart';
import 'package:uts_room_booking/data/models/room_model.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/repositories/auth_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/notification_repository.dart';
import 'package:uts_room_booking/main.dart';
import 'package:uts_room_booking/features/location/location_service.dart';

class TestLocation implements LocationService {
  @override
  Future<LocationPermissionState> requestAccess() async => LocationPermissionState.denied;
  @override
  Future<CampusPosition> currentPosition() async => const CampusPosition(2.3, 111.8);
  @override
  Future<void> openSettings() async {}
}

class MockAppCache extends Mock implements AppCache {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockRoomRepository extends Mock implements RoomRepository {}

class MockBookingRepository extends Mock implements BookingRepository {}

class MockNotificationRepository extends Mock implements NotificationRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(const RoomFilter());
    registerFallbackValue(DateTime(2027));
  });
  const profile = UserProfile(
    id: 'user-1',
    email: 'student@example.com',
    fullName: 'Test Student',
    studentStaffId: 'S001',
    role: 'student',
    isActive: true,
  );

  testWidgets('logout from profile removes protected routes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // This checks authentication routing, not the legacy dashboard card layout.
    tester.platformDispatcher.textScaleFactorTestValue = 0.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = MockAuthRepository();
    UserProfile? current = profile;
    when(() => repository.authChanges).thenAnswer((_) => const Stream.empty());
    when(() => repository.loadProfile()).thenAnswer((_) async => current);
    when(() => repository.logout()).thenAnswer((_) async {
      current = null;
    });
    final bookingRepository = MockBookingRepository();
    final notificationRepository = MockNotificationRepository();
    final rooms = MockRoomRepository();
    when(() => rooms.listRooms(any())).thenAnswer((_) async => []);
    when(() => bookingRepository.listMyBookings()).thenAnswer((_) async => []);
    when(() => bookingRepository.watchMyBookings()).thenAnswer((_) => Stream.value([]));
    when(() => notificationRepository.watchMyNotifications()).thenAnswer((_) => Stream.value([]));
    await tester.pumpWidget(
      UtsSmartRoomApp(
        repository: repository,
        roomRepository: rooms,
        locationService: TestLocation(),
        bookingRepository: bookingRepository,
        notificationRepository: notificationRepository,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Test Student'), findsOneWidget);
    expect(find.text('Faculty / Department'), findsNothing);
    final logout = find.widgetWithText(TextButton, 'Log out');
    await tester.ensureVisible(logout);
    await tester.tap(logout);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out').last);
    await tester.pumpAndSettle();
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('My Profile'), findsNothing);
    verify(() => repository.logout()).called(1);
  });

  testWidgets('registration failure keeps form and displays friendly error', (tester) async {
    final repository = MockAuthRepository();
    when(() => repository.authChanges).thenAnswer((_) => const Stream.empty());
    when(() => repository.loadProfile()).thenAnswer((_) async => null);
    when(
      () => repository.register(
        email: 'student@example.com',
        password: 'password',
        fullName: 'Test Student',
        studentStaffId: 'S001',
        role: 'student',
      ),
    ).thenThrow(const AuthFailure('An account with this email already exists.'));
    await tester.pumpWidget(UtsSmartRoomApp(repository: repository, roomRepository: MockRoomRepository()));
    await tester.pumpAndSettle();
    await tester.tap(find.text("New here? Create an account"));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test Student');
    await tester.enterText(fields.at(1), 'S001');
    await tester.enterText(fields.at(2), 'student@example.com');
    await tester.enterText(fields.at(3), 'password');
    final register = find.widgetWithText(FilledButton, 'Create account');
    await tester.ensureVisible(register);
    await tester.tap(register);
    await tester.pumpAndSettle();
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('An account with this email already exists.'), findsOneWidget);
  });

  testWidgets('login disables submission during request', (tester) async {
    final repository = MockAuthRepository();
    final request = Completer<void>();
    when(() => repository.authChanges).thenAnswer((_) => const Stream.empty());
    when(() => repository.loadProfile()).thenAnswer((_) async => null);
    when(() => repository.login('student@example.com', 'password')).thenAnswer((_) => request.future);
    await tester.pumpWidget(UtsSmartRoomApp(repository: repository, roomRepository: MockRoomRepository()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'student@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(find.text('Logging in...'), findsOneWidget);
    request.completeError(const AuthFailure('Incorrect email or password.'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });
  testWidgets('missing configuration shows setup instructions', (tester) async {
    await tester.pumpWidget(const UtsSmartRoomApp());
    expect(find.text('UTS SmartRoom setup'), findsOneWidget);
    expect(find.textContaining('--dart-define-from-file=env.json'), findsOneWidget);
  });

  testWidgets('UTS SmartRoom login screen loads successfully', (WidgetTester tester) async {
    final repository = MockAuthRepository();
    when(() => repository.authChanges).thenAnswer((_) => const Stream.empty());
    when(() => repository.loadProfile()).thenAnswer((_) async => null);
    await tester.pumpWidget(UtsSmartRoomApp(repository: repository, roomRepository: MockRoomRepository()));
    await tester.pumpAndSettle();

    expect(find.text('UTS SmartRoom'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });
  testWidgets('offline banner follows restored auth and booking actions stay disabled', (tester) async {
    final auth = MockAuthRepository();
    final restored = Completer<UserProfile?>();
    when(() => auth.authChanges).thenAnswer((_) => const Stream.empty());
    when(() => auth.loadProfile()).thenAnswer((_) => restored.future);
    final rooms = MockRoomRepository();
    final bookings = MockBookingRepository();
    final notifications = MockNotificationRepository();
    when(() => rooms.listRooms(any())).thenAnswer((_) async => []);
    when(() => bookings.listMyBookings()).thenAnswer((_) async => []);
    when(() => bookings.watchMyBookings()).thenAnswer((_) => Stream.value([]));
    when(() => notifications.watchMyNotifications()).thenAnswer((_) => Stream.value([]));
    var reachable = false;
    final connectivity = ConnectivityCubit(probe: () async => reachable, changes: const Stream.empty());
    await connectivity.check();
    final cache = MockAppCache();
    when(() => cache.lastSynced(any())).thenAnswer((_) async => null);
    final cacheContext = CacheContext(cache, connectivity, () => profile.id);
    await tester.pumpWidget(
      UtsSmartRoomApp(
        repository: auth,
        roomRepository: rooms,
        bookingRepository: bookings,
        notificationRepository: notifications,
        locationService: TestLocation(),
        cacheContext: cacheContext,
      ),
    );
    await tester.pump();
    expect(find.text('You are offline. Showing saved data.'), findsNothing);
    restored.complete(profile);
    await tester.pumpAndSettle();
    expect(find.text('You are offline. Showing saved data.'), findsOneWidget);
    reachable = true;
    await connectivity.check();
    await tester.pumpAndSettle();
    expect(find.text('You are offline. Showing saved data.'), findsNothing);
    reachable = false;
    await connectivity.check();
    await tester.pumpAndSettle();
    const room = RoomModel(
      id: 'R1',
      name: 'Test room',
      buildingId: 'B1',
      building: 'Block A',
      type: 'Study',
      capacity: 4,
      facilities: [],
      isActive: true,
    );
    when(() => rooms.getRoom('R1')).thenAnswer((_) async => room);
    when(() => rooms.getBusySlots(any(), any(), any())).thenAnswer((_) async => []);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => const RoomDetailsScreen(room: room)));
    await tester.pumpAndSettle();
    expect(find.text('Booking needs an internet connection'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Book this room')).onPressed, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await cacheContext.close();
      await connectivity.close();
    });
  });
}
