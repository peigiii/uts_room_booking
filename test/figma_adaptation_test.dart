import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/core/navigation/app_navigation.dart';
import 'package:uts_room_booking/core/theme/app_theme.dart';
import 'package:uts_room_booking/core/widgets/app_shell.dart';
import 'package:uts_room_booking/core/widgets/page_sections.dart';
import 'package:uts_room_booking/core/widgets/status_chip.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/repositories/auth_repository.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/notification_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/authentication/bloc/auth_bloc.dart';
import 'package:uts_room_booking/features/booking/screens/my_bookings_screen.dart';
import 'package:uts_room_booking/features/location/location_bloc.dart';
import 'package:uts_room_booking/features/location/location_service.dart';
import 'package:uts_room_booking/features/rooms/screens/browse_rooms_screen.dart';

import 'booking_flow_test.dart' as fixture;

class _Auth extends Mock implements AuthRepository {}

class _Notifications extends Mock implements NotificationRepository {}

void main() {
  late fixture.MockBookings bookings;
  late fixture.MockRooms rooms;
  late _Auth auth;
  late _Notifications notifications;

  Widget host(Widget page, {required double scale}) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<BookingRepository>.value(value: bookings),
      RepositoryProvider<RoomRepository>.value(value: rooms),
      RepositoryProvider<NotificationRepository>.value(value: notifications),
      RepositoryProvider(create: (_) => AppNavigationController(), dispose: (navigation) => navigation.dispose()),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LocationBloc(fixture.DeniedLocation(), const CampusPosition(0, 0))),
        BlocProvider(create: (_) => AuthBloc(auth)..add(const AuthCheckRequested())),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
          child: child!,
        ),
        home: page,
      ),
    ),
  );

  setUpAll(() => registerFallbackValue(const RoomFilter()));
  setUp(() {
    bookings = fixture.MockBookings();
    rooms = fixture.MockRooms();
    auth = _Auth();
    notifications = _Notifications();
    when(() => bookings.getRules())
        .thenAnswer((_) async => const BookingRules(maxHours: 3, maxDaysAhead: 30, maxActive: 3));
    when(() => bookings.listMyBookings()).thenAnswer((_) async => []);
    when(() => bookings.watchMyBookings()).thenAnswer((_) => Stream.value([]));
    when(() => rooms.listRooms(any())).thenAnswer((_) async => [fixture.room]);
    when(() => notifications.watchMyNotifications()).thenAnswer((_) => Stream.value([]));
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
  });

  test('adapted colours keep text and control boundaries readable', () {
    double contrast(Color a, Color b) {
      final first = a.computeLuminance(), second = b.computeLuminance();
      return first > second ? (first + .05) / (second + .05) : (second + .05) / (first + .05);
    }

    for (final pair in [
      (AppColors.surface, AppColors.primary),
      (AppColors.heading, AppColors.surface),
      (AppColors.muted, AppColors.surface),
      (AppColors.muted, AppColors.tonal),
      (AppColors.heading, AppColors.primaryContainer),
      (AppColors.navigationAccent, AppColors.surface),
      (AppColors.disabledText, AppColors.disabledSurface),
    ]) {
      expect(contrast(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
    }
    for (final status in [
      'pending',
      'approved',
      'rejected',
      'cancelled',
      'completed',
      'checked_in',
      'open',
      'in_progress',
    ]) {
      expect(
        contrast(StatusChip.colorFor(status), StatusChip.backgroundFor(status)),
        greaterThanOrEqualTo(4.5),
        reason: status,
      );
    }
    expect(contrast(AppColors.controlBorder, AppColors.surface), greaterThanOrEqualTo(3));
  });

  for (final scale in [1.6, 2.0]) {
    for (final entry in <String, Widget>{
      'rooms': const BrowseRoomsScreen(),
      'bookings': const MyBookingsScreen(),
    }.entries) {
      testWidgets('${entry.key} title stays inside the app bar at ${scale}x text', (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(host(entry.value, scale: scale));
        await tester.pumpAndSettle();
        final bar = tester.getRect(find.byType(AppBar));
        final titleTexts = find.descendant(of: find.byType(BrandPageTitle), matching: find.byType(Text));
        for (final element in titleTexts.evaluate()) {
          final text = tester.getRect(find.byWidget(element.widget));
          expect(text.top, greaterThanOrEqualTo(bar.top));
          expect(text.bottom, lessThanOrEqualTo(bar.bottom + .1));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('four destinations remain readable and switch pages at 2x text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host(const AppShell(), scale: 2));
    await tester.pumpAndSettle();
    final navigation = find.byType(NavigationBar);
    final bounds = tester.getRect(navigation);
    const labels = ['Home', 'Rooms', 'Bookings', 'Profile'];
    for (var index = 0; index < labels.length; index++) {
      final label = find.descendant(of: navigation, matching: find.text(labels[index]));
      final rect = tester.getRect(label);
      expect(rect.left, greaterThanOrEqualTo(bounds.left + index * bounds.width / 4 - 1));
      expect(rect.right, lessThanOrEqualTo(bounds.left + (index + 1) * bounds.width / 4 + 1));
      expect(rect.bottom, lessThanOrEqualTo(bounds.bottom));
    }
    await tester.tap(find.descendant(of: navigation, matching: find.text('Rooms')));
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationBar>(navigation).selectedIndex, 1);
    expect(find.byType(BrowseRoomsScreen), findsOneWidget);
    await tester.tap(find.descendant(of: navigation, matching: find.text('Home')));
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationBar>(navigation).selectedIndex, 0);
    expect(tester.takeException(), isNull);
  });
}
