import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/core/theme/app_theme.dart';
import 'package:uts_room_booking/core/widgets/rooms_filter_sheet.dart';
import 'package:uts_room_booking/core/widgets/time_slot_chip.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/repositories/auth_repository.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/authentication/bloc/auth_bloc.dart';
import 'package:uts_room_booking/features/booking/bloc/booking_bloc.dart';
import 'package:uts_room_booking/features/booking/screens/room_availability_screen.dart';
import 'package:uts_room_booking/features/booking/screens/room_booking_screen.dart';
import 'package:uts_room_booking/features/location/location_bloc.dart';
import 'package:uts_room_booking/features/location/location_service.dart';
import 'package:uts_room_booking/features/profile/screens/edit_profile_screen.dart';
import 'package:uts_room_booking/features/rooms/models/room_search_criteria.dart';
import 'package:uts_room_booking/features/rooms/screens/browse_rooms_screen.dart';

import 'booking_flow_test.dart' as fixture;

class _Auth extends Mock implements AuthRepository {}

void main() {
  final tomorrow = DateUtils.dateOnly(DateTime.now().add(const Duration(days: 1)));
  DateTime at(int hour) => tomorrow.add(Duration(hours: hour));
  const rules = BookingRules(maxHours: 3, maxDaysAhead: 30, maxActive: 3);
  late fixture.MockBookings bookings;
  late fixture.MockRooms rooms;
  late GlobalKey captureKey;
  Future<void> capture(WidgetTester tester, String name) async {
    const directory = String.fromEnvironment('SMARTROOM_CAPTURE_DIR');
    if (directory.isEmpty) return;
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpAndSettle();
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

  Booking saved() => Booking(
    id: 'saved',
    userId: 'user',
    roomId: fixture.room.id,
    roomName: fixture.room.name,
    building: fixture.room.building,
    start: at(10),
    end: at(11),
    purpose: 'Revision',
    attendees: 6,
    status: 'pending',
    qrToken: 'qr',
    createdAt: tomorrow,
  );
  BookingDocument document(String name) =>
      BookingDocument(id: name, bookingId: 'saved', filePath: name, fileName: name, size: 12);
  Future<void> create(BookingCubit cubit, {List<BookingFile> files = const []}) => cubit.create(
    roomId: fixture.room.id,
    start: at(10),
    end: at(11),
    purpose: 'Revision',
    attendees: 6,
    files: files,
  );
  Widget host(Widget screen, {double textScale = 1}) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<BookingRepository>.value(value: bookings),
      RepositoryProvider<RoomRepository>.value(value: rooms),
    ],
    child: BlocProvider(
      create: (_) => LocationBloc(fixture.DeniedLocation(), const CampusPosition(0, 0)),
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => RepaintBoundary(
          key: captureKey,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: true),
            child: child!,
          ),
        ),
        home: screen,
      ),
    ),
  );
  Widget launch(Widget screen) => Builder(
    builder: (context) => Scaffold(
      body: FilledButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
        child: const Text('Open form'),
      ),
    ),
  );
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const directory = String.fromEnvironment('SMARTROOM_CAPTURE_DIR');
    if (directory.isNotEmpty) {
      final fonts = FontLoader('PlusJakartaSans');
      for (final weight in [400, 500, 600]) {
        fonts.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
      }
      await fonts.load();
      await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
    registerFallbackValue(const RoomFilter());
    registerFallbackValue(DateTime(2000));
  });
  setUp(() {
    captureKey = GlobalKey();
    bookings = fixture.MockBookings();
    rooms = fixture.MockRooms();
    when(() => bookings.getRules()).thenAnswer((_) async => rules);
    when(() => bookings.listMyBookings()).thenAnswer((_) async => []);
    when(
      () => bookings.createBooking(
        roomId: fixture.room.id,
        start: at(10),
        end: at(11),
        purpose: 'Revision',
        attendees: 6,
      ),
    ).thenAnswer((_) async => saved());
    when(() => rooms.listRooms(any())).thenAnswer((_) async => [fixture.room]);
    when(() => rooms.getAvailableRoomIds(any(), any())).thenAnswer((_) async => {fixture.room.id});
    when(() => rooms.getBusySlots(any(), any(), any())).thenAnswer((_) async => []);
  });

  test('rapid repeated submission creates only one request', () async {
    final pending = Completer<Booking>();
    when(
      () => bookings.createBooking(
        roomId: fixture.room.id,
        start: at(10),
        end: at(11),
        purpose: 'Revision',
        attendees: 6,
      ),
    ).thenAnswer((_) => pending.future);
    final cubit = BookingCubit(bookings);
    addTearDown(cubit.close);
    await cubit.loadRules();
    final first = create(cubit);
    await create(cubit);
    pending.complete(saved());
    await first;
    await create(cubit);
    verify(
      () => bookings.createBooking(
        roomId: fixture.room.id,
        start: at(10),
        end: at(11),
        purpose: 'Revision',
        attendees: 6,
      ),
    ).called(1);
    expect(cubit.state.current?.id, 'saved');
    expect(cubit.state.phase, BookingPhase.ready);
  });

  test('partial upload retry skips successful documents and rejects simultaneous retries', () async {
    const first = BookingFile(path: 'first.pdf', name: 'first.pdf', size: 12);
    const second = BookingFile(path: 'second.pdf', name: 'second.pdf', size: 12);
    final reservation = saved();
    final retry = Completer<BookingDocument>();
    var secondAttempts = 0;
    when(() => bookings.getBooking('saved')).thenAnswer((_) async => reservation);
    when(() => bookings.uploadDocument(reservation, first)).thenAnswer((_) async => document(first.name));
    when(() => bookings.uploadDocument(reservation, second)).thenAnswer((_) {
      secondAttempts++;
      if (secondAttempts == 1) return Future.error(Exception('Network interrupted'));
      return retry.future;
    });
    final cubit = BookingCubit(bookings);
    addTearDown(cubit.close);
    await cubit.loadRules();
    await create(cubit, files: [first, second]);
    expect(cubit.state.phase, BookingPhase.uploadedWithErrors);
    expect(cubit.state.uploadedFileNames, {first.name});
    final uploading = cubit.uploadRemaining([first, second]);
    await cubit.uploadRemaining([first, second]);
    retry.complete(document(second.name));
    await uploading;
    expect(cubit.state.uploadedFileNames, {first.name, second.name});
    expect(cubit.state.phase, BookingPhase.ready);
    verify(() => bookings.uploadDocument(reservation, first)).called(1);
    verify(() => bookings.uploadDocument(reservation, second)).called(2);
  });

  test('metadata refresh failure never causes an uploaded file to be uploaded again', () async {
    const file = BookingFile(path: 'paper.pdf', name: 'paper.pdf', size: 12);
    final reservation = saved();
    when(() => bookings.uploadDocument(reservation, file)).thenAnswer((_) async => document(file.name));
    when(() => bookings.getBooking('saved')).thenThrow(Exception('Refresh failed'));
    final cubit = BookingCubit(bookings);
    addTearDown(cubit.close);
    await cubit.loadRules();
    await create(cubit, files: [file]);
    expect(cubit.state.phase, BookingPhase.uploadedWithErrors);
    await cubit.uploadRemaining([file]);
    expect(cubit.state.phase, BookingPhase.ready);
    verify(() => bookings.uploadDocument(reservation, file)).called(1);
  });

  testWidgets('back navigation can keep edits or discard the booking draft', (tester) async {
    await tester.pumpWidget(
      host(launch(RoomBookingScreen(room: fixture.room, selectedDate: tomorrow, selectedSlot: '10:00 - 11:00'))),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Keep my draft');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard request changes?'), findsOneWidget);
    await capture(tester, 'booking-draft-guard');
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Keep my draft'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard changes'));
    await tester.pumpAndSettle();
    expect(find.text('Open form'), findsOneWidget);
    expect(find.byType(RoomBookingScreen), findsNothing);
  });

  testWidgets('clearing room filters retains availability mode and group size', (tester) async {
    ({RoomFilter filter, bool available})? result;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                result = await showModalBottomSheet<({RoomFilter filter, bool available})>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => RoomsFilterSheet(
                    rooms: [fixture.room],
                    filter: const RoomFilter(type: 'Study', minCapacity: 6),
                    available: true,
                    availableIds: {fixture.room.id},
                    showCapacity: false,
                  ),
                );
              },
              child: const Text('Open filters'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);
    await capture(tester, 'filters-cleared');
    await tester.tap(find.text('Check available rooms'));
    await tester.pumpAndSettle();
    expect(result?.available, isTrue);
    expect(result?.filter.minCapacity, 6);
    expect(result?.filter.type, isNull);
  });

  testWidgets('search waits for a pause and clearing it preserves visit conditions', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      host(
        BrowseRoomsScreen(
          initialAvailable: true,
          initialCriteria: RoomSearchCriteria(start: at(10), end: at(11), attendees: 6),
        ),
      ),
    );
    await tester.pumpAndSettle();
    clearInteractions(rooms);
    await tester.enterText(find.byType(TextField), 'S');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'St');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'Study');
    await tester.pump(const Duration(milliseconds: 200));
    verifyNever(() => rooms.listRooms(any()));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();
    final searched = verify(() => rooms.listRooms(captureAny())).captured.single as RoomFilter;
    expect(searched.search, 'Study');
    await capture(tester, 'search-with-clear');
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    final cleared = verify(() => rooms.listRooms(captureAny())).captured.single as RoomFilter;
    expect(cleared.search, '');
    expect(cleared.minCapacity, 6);
    expect(find.text('1 available room'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
  });

  testWidgets('range can extend and shrink while over-limit taps preserve the valid selection', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host(RoomAvailabilityScreen(room: fixture.room, initialStart: at(10), initialEnd: at(11))));
    await tester.pumpAndSettle();
    Future<void> choose(String time) async {
      final tile = find.widgetWithText(TimeSlotChip, time);
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
    }

    await tester.ensureVisible(find.text('Select multiple hours'));
    await tester.tap(find.text('Select multiple hours'));
    await tester.pumpAndSettle();
    await choose('10:00–11:00');
    await choose('11:00–12:00');
    expect(find.text('10:00–12:00 · 120 min'), findsOneWidget);
    await choose('12:00–13:00');
    expect(find.text('10:00–13:00 · 180 min'), findsOneWidget);
    await choose('13:00–14:00');
    expect(find.textContaining('Your previous selection is kept'), findsOneWidget);
    expect(find.text('10:00–13:00 · 180 min'), findsOneWidget);
    await capture(tester, 'time-range-limit');
    await choose('11:00–12:00');
    expect(find.text('10:00–12:00 · 120 min'), findsOneWidget);
    expect(find.textContaining('Your previous selection is kept'), findsNothing);
  });

  for (final failFirst in [false, true]) {
    testWidgets(
      'profile ${failFirst ? 'failure keeps edits for retry' : 'saves once and exits without a discard prompt'}',
      (tester) async {
        const original = UserProfile(
          id: 'user',
          email: 'student@example.com',
          fullName: 'Student',
          studentStaffId: 'S1',
          role: 'student',
          isActive: true,
        );
        const updated = UserProfile(
          id: 'user',
          email: 'student@example.com',
          fullName: 'Updated student',
          studentStaffId: 'S1',
          role: 'student',
          isActive: true,
        );
        final repo = _Auth();
        var profile = original, attempts = 0;
        when(() => repo.authChanges).thenAnswer((_) => const Stream.empty());
        when(() => repo.loadProfile()).thenAnswer((_) async => profile);
        when(() => repo.updateProfile(fullName: 'Updated student', studentStaffId: 'S1')).thenAnswer((_) async {
          attempts++;
          if (failFirst && attempts == 1) throw const AuthFailure('Unable to save profile. Try again.');
          profile = updated;
        });
        final bloc = AuthBloc(repo);
        final ready = bloc.stream.firstWhere((state) => state.status == AuthStatus.authenticated);
        bloc.add(const AuthCheckRequested());
        await ready;
        addTearDown(bloc.close);
        await tester.pumpWidget(BlocProvider.value(value: bloc, child: host(launch(const EditProfileScreen()))));
        await tester.tap(find.text('Open form'));
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed, isNull);
        if (!failFirst) await capture(tester, 'profile-unchanged');
        await tester.enterText(find.byType(TextFormField).first, 'Updated student');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        if (failFirst) {
          expect(find.text('Unable to save profile. Try again.'), findsOneWidget);
          expect(find.text('Updated student'), findsOneWidget);
          await capture(tester, 'profile-save-retry');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
        }
        expect(find.byType(EditProfileScreen), findsNothing);
        expect(find.text('Discard changes?'), findsNothing);
        expect(attempts, failFirst ? 2 : 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final size in [const Size(375, 812), const Size(844, 390)]) {
    testWidgets('draft dialog and filter actions fit $size with 1.6x text', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        host(
          launch(RoomBookingScreen(room: fixture.room, selectedDate: tomorrow, selectedSlot: '10:00 - 11:00')),
          textScale: 1.6,
        ),
      );
      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(TextFormField).first);
      await tester.enterText(find.byType(TextFormField).first, 'A draft that should remain editable');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      final keep = find.widgetWithText(FilledButton, 'Keep editing');
      await tester.ensureVisible(keep);
      expect(tester.getTopLeft(keep).dy, greaterThanOrEqualTo(0));
      expect(tester.getBottomLeft(keep).dy, lessThanOrEqualTo(size.height));
      await tester.tap(keep);
      await tester.pumpAndSettle();
      expect(find.text('A draft that should remain editable'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => RoomsFilterSheet(
                    rooms: [fixture.room],
                    filter: const RoomFilter(minCapacity: 6),
                    available: true,
                    availableIds: {fixture.room.id},
                    showCapacity: false,
                  ),
                ),
                child: const Text('Filters'),
              ),
            ),
          ),
          textScale: 1.6,
        ),
      );
      await tester.tap(find.text('Filters'));
      await tester.pumpAndSettle();
      final apply = find.widgetWithText(FilledButton, 'Check available rooms');
      expect(tester.getTopLeft(apply).dy, greaterThanOrEqualTo(0));
      expect(tester.getBottomLeft(apply).dy, lessThanOrEqualTo(size.height));
      expect(tester.takeException(), isNull);
      await tester.tap(apply);
      await tester.pumpAndSettle();
    });
  }
}
