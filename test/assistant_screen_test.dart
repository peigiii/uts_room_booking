import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/core/theme/app_theme.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/repositories/assistant_repository.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/assistant/models/room_request.dart';
import 'package:uts_room_booking/features/assistant/screens/room_assistant_screen.dart';
import 'package:uts_room_booking/features/booking/screens/room_booking_screen.dart';
import 'package:uts_room_booking/core/widgets/booking_time_picker.dart';

class _Rooms extends Mock implements RoomRepository {}

class _Bookings extends Mock implements BookingRepository {}

class _Ai extends Mock implements AssistantRepository {}

const _room = RoomModel(
  id: 'R004',
  name: 'Study Room 1',
  buildingId: 'b1',
  building: 'Academic Resources Centre',
  type: 'Study Room',
  capacity: 8,
  facilities: ['Whiteboard', 'Wi-Fi'],
  isActive: true,
);

Future<void> preview(WidgetTester tester, GlobalKey key, String name) async {
  if (!const bool.fromEnvironment('ASSISTANT_PREVIEWS')) return;
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final directory = Directory('output/assistant');
    await directory.create(recursive: true);
    await File('${directory.path}/$name.png').writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

class _AssistantCaptureBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}

void main() {
  if (const bool.fromEnvironment('ASSISTANT_PREVIEWS')) _AssistantCaptureBinding();
  setUpAll(() async {
    registerFallbackValue(const RoomFilter());
    registerFallbackValue(const RoomRequest());
    registerFallbackValue(DateTime(2027));
    final fonts = FontLoader('PlusJakartaSans');
    for (final weight in [400, 500, 600]) {
      fonts.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
    }
    await fonts.load();
    final display = FontLoader('DMSerifDisplay')..addFont(rootBundle.load('assets/fonts/DMSerifDisplay-Regular.ttf'));
    await display.load();
    if (const bool.fromEnvironment('ASSISTANT_PREVIEWS')) {
      final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
      const cjkPath = String.fromEnvironment('ASSISTANT_CJK_FONT');
      if (cjkPath.isNotEmpty) {
        final bytes = await File(cjkPath).readAsBytes();
        final cjk = FontLoader('Microsoft YaHei')..addFont(Future.value(ByteData.sublistView(bytes)));
        await cjk.load();
      }
    }
  });

  late _Rooms rooms;
  late _Bookings bookings;
  late GlobalKey boundary;
  late RoomRequest request;

  setUp(() {
    rooms = _Rooms();
    bookings = _Bookings();
    boundary = GlobalKey();
    final tomorrow = malaysiaNow().add(const Duration(days: 1));
    request = RoomRequest(
      date: calendarDate(tomorrow),
      startMinute: 840,
      endMinute: 960,
      attendees: 8,
      facilities: const ['Whiteboard'],
      purpose: 'Group discussion',
    );
    when(() => rooms.listRooms(any())).thenAnswer((_) async => [_room]);
    when(() => rooms.getAvailableRoomIds(any(), any())).thenAnswer((_) async => {'R004'});
    when(() => bookings.getRules())
        .thenAnswer((_) async => const BookingRules(maxHours: 3, maxDaysAhead: 30, maxActive: 3));
    when(() => bookings.listMyBookings()).thenAnswer((_) async => []);
  });

  Future<void> mount(WidgetTester tester, {AssistantRepository? ai, Widget? page}) => tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AssistantRepository>.value(value: ai ?? const BasicAssistantRepository()),
        RepositoryProvider<RoomRepository>.value(value: rooms),
        RepositoryProvider<BookingRepository>.value(value: bookings),
      ],
      child: RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme.copyWith(
            textTheme: AppTheme.lightTheme.textTheme.apply(fontFamilyFallback: const ['Microsoft YaHei']),
          ),
          home: page ?? const RoomAssistantScreen(),
        ),
      ),
    ),
  );

  testWidgets('assistant fits a narrow phone with enlarged text and keyboard', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mount(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('Basic mode:'), findsOneWidget);
    expect(
      tester.widgetList<Text>(find.byType(Text)).any((text) => RegExp(r'[\u4e00-\u9fff]').hasMatch(text.data ?? '')),
      isFalse,
    );
    expect(tester.takeException(), isNull);
    await preview(tester, boundary, 'assistant-start');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('conversation finds rooms, pre-fills form, and only submits after confirmation', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final ai = _Ai();
    when(() => ai.interpret(any(), any(), recentMessages: any(named: 'recentMessages')))
        .thenAnswer((_) async => RequestInterpretation(request));
    when(
      () => bookings.createBooking(
        roomId: any(named: 'roomId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
        purpose: any(named: 'purpose'),
        attendees: any(named: 'attendees'),
      ),
    ).thenAnswer(
      (_) async => Booking(
        id: 'b1',
        userId: 'u1',
        roomId: _room.id,
        roomName: _room.name,
        building: _room.building,
        start: request.start!,
        end: request.end!,
        purpose: request.purpose!,
        attendees: 8,
        status: 'pending',
        qrToken: 'qr',
        createdAt: DateTime.now(),
      ),
    );
    await mount(tester, ai: ai);
    await tester.enterText(find.byType(TextField), 'Tomorrow 14:00-16:00, 8 people, whiteboard, group discussion');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.textContaining('AI mode'), findsOneWidget);
    expect(find.text('Study Room 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await preview(tester, boundary, 'assistant-results');
    verifyNever(
      () => bookings.createBooking(
        roomId: any(named: 'roomId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
        purpose: any(named: 'purpose'),
        attendees: any(named: 'attendees'),
      ),
    );
    await tester.ensureVisible(find.text('Select Study Room 1'));
    await tester.tap(find.text('Select Study Room 1'));
    await tester.pumpAndSettle();
    expect(find.byType(RoomBookingScreen), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Group discussion'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '8'), findsOneWidget);
    await tester.tap(find.text('Submit request'));
    await tester.pumpAndSettle();
    verify(
      () => bookings.createBooking(
        roomId: 'R004',
        start: request.start!,
        end: request.end!,
        purpose: 'Group discussion',
        attendees: 8,
      ),
    ).called(1);
    expect(find.textContaining('Pending'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing info asks a question and reset clears the conversation', (tester) async {
    await mount(tester);
    await tester.enterText(find.byType(TextField), '明天8个人');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.textContaining('What start and end time'), findsOneWidget);
    verifyNever(() => rooms.getAvailableRoomIds(any(), any()));
    await tester.tap(find.byTooltip('New conversation'));
    await tester.pumpAndSettle();
    expect(find.text('Try a request'), findsOneWidget);
    expect(find.textContaining('What start and end time'), findsNothing);
  });

  testWidgets('editable conditions validate and perform live lookup without an AI key', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await mount(tester);
    await tester.ensureVisible(find.text('Edit details'));
    await tester.tap(find.text('Edit details'));
    await tester.pumpAndSettle();
    await preview(tester, boundary, 'assistant-details');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), request.date!);
    await tester.enterText(fields.at(1), '14:00');
    await tester.enterText(fields.at(2), '16:00');
    await tester.enterText(fields.at(3), '8');
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Find rooms'));
    await tester.pumpAndSettle();
    expect(find.text('Study Room 1'), findsOneWidget);
    expect(find.textContaining('Basic mode:'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('assistant time picker applies exact minutes and cancellation keeps the draft', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await mount(tester);
    await tester.ensureVisible(find.text('Edit details'));
    await tester.tap(find.text('Edit details'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), '14:15');
    await tester.tap(find.byTooltip('Choose start time'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingTimePickerSheet), findsOneWidget);
    await tester.tap(find.byTooltip('Enter time'));
    await tester.pumpAndSettle();
    final timeFields = find.descendant(of: find.byType(BookingTimePickerSheet), matching: find.byType(TextFormField));
    await tester.enterText(timeFields.at(0), '15');
    await tester.enterText(timeFields.at(1), '37');
    await tester.ensureVisible(find.text('Use time'));
    await tester.tap(find.text('Use time'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(fields.at(1)).controller!.text, '15:37');
    await tester.ensureVisible(find.byTooltip('Choose start time'));
    await tester.tap(find.byTooltip('Choose start time'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(BookingTimePickerSheet))).pop();
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(fields.at(1)).controller!.text, '15:37');
    await tester.enterText(fields.at(2), '24:00');
    await tester.ensureVisible(find.byTooltip('Choose end time'));
    await tester.tap(find.byTooltip('Choose end time'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingTimePickerSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(BookingTimePickerSheet))).pop();
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(fields.at(2)).controller!.text, '24:00');
    expect(tester.takeException(), isNull);
  });

  testWidgets('assistant keeps composer usable with large text and a landscape keyboard', (tester) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.viewInsets = const FakeViewPadding(bottom: 160);
    addTearDown(tester.view.resetViewInsets);
    await mount(tester);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tomorrow, 8 people');
    await tester.pump();
    expect(find.byTooltip('Send').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.textContaining('What start and end time'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
