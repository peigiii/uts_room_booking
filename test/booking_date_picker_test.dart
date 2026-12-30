import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uts_room_booking/core/campus_time.dart';
import 'package:uts_room_booking/core/theme/app_theme.dart';
import 'package:uts_room_booking/core/widgets/booking_date_picker.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/features/rooms/models/room_search_criteria.dart';
import 'package:uts_room_booking/features/rooms/widgets/room_search_sheet.dart';

class _CalendarTestBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}

void main() {
  _CalendarTestBinding();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final fonts = FontLoader('PlusJakartaSans');
    for (final weight in [400, 500, 600]) {
      fonts.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
    }
    await fonts.load();
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  final captureKey = GlobalKey();
  Future<void> open(
    WidgetTester tester, {
    DateTime? initial,
    DateTime? first,
    DateTime? last,
    ValueChanged<DateTime?>? result,
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => RepaintBoundary(
          key: captureKey,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final day = await showBookingDatePicker(
                  context: context,
                  initialDate: initial ?? DateTime(2028, 1, 31),
                  firstDate: first ?? DateTime(2028, 1, 31),
                  lastDate: last ?? DateTime(2028, 3, 2),
                  visitSummary: '10:30–12:00',
                );
                result?.call(day);
              },
              child: const Text('Open calendar'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open calendar'));
    await tester.pumpAndSettle();
  }

  Finder day(int year, int month, int date) => find.byKey(ValueKey('booking-day-$year-$month-$date'));

  testWidgets('date limits, leap-year navigation and confirmation return only the chosen day', (tester) async {
    DateTime? result;
    await open(tester, result: (value) => result = value);
    expect(tester.widget<TextButton>(day(2028, 1, 30)).onPressed, isNull);
    final labels = MaterialLocalizations.of(tester.element(find.byType(BookingDatePickerPage)));
    expect(
      tester
          .widgetList<IconButton>(find.byType(IconButton))
          .where((button) => button.tooltip == labels.previousMonthTooltip)
          .single
          .onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip(labels.nextMonthTooltip));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(day(2028, 2, 29), 120);
    await tester.pumpAndSettle();
    await tester.tap(day(2028, 2, 29));
    await tester.pumpAndSettle();
    expect(result, isNull);
    final semantics = tester.getSemantics(find.bySemanticsLabel(labels.formatFullDate(DateTime(2028, 2, 29))));
    expect(
      semantics,
      containsSemantics(
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.text('Confirm date'));
    await tester.pumpAndSettle();
    expect(result, DateTime(2028, 2, 29));
    expect(find.byType(BookingDatePickerPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('last month cannot advance past the limit and cancelling leaves the caller unchanged', (tester) async {
    DateTime? result = DateTime(2028, 1, 31);
    await open(tester, initial: DateTime(2028, 4, 1), result: (value) => result = value);
    final labels = MaterialLocalizations.of(tester.element(find.byType(BookingDatePickerPage)));
    expect(
      tester
          .widgetList<IconButton>(find.byType(IconButton))
          .where((button) => button.tooltip == labels.nextMonthTooltip)
          .single
          .onPressed,
      isNull,
    );
    expect(tester.widget<TextButton>(day(2028, 3, 3)).onPressed, isNull);
    await tester.tap(day(2028, 3, 1));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('manual date entry validates the same boundaries as the calendar', (tester) async {
    DateTime? result;
    await open(tester, result: (value) => result = value);
    await tester.tap(find.byTooltip('Enter date'));
    await tester.pumpAndSettle();
    final labels = MaterialLocalizations.of(tester.element(find.byType(BookingDatePickerPage)));
    await tester.enterText(find.byType(TextFormField), labels.formatCompactDate(DateTime(2028, 3, 3)));
    await tester.tap(find.text('Confirm date'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingDatePickerPage), findsOneWidget);
    expect(result, isNull);
    await tester.enterText(find.byType(TextFormField), labels.formatCompactDate(DateTime(2028, 2, 29)));
    await tester.tap(find.text('Confirm date'));
    await tester.pumpAndSettle();
    expect(result, DateTime(2028, 2, 29));
    expect(tester.takeException(), isNull);
  });

  for (final config in [
    (name: 'date-picker', size: const Size(390, 844), scale: 1.0),
    (name: 'date-picker-small', size: const Size(360, 800), scale: 1.3),
    (name: 'date-picker-large-text', size: const Size(375, 812), scale: 1.6),
    (name: 'date-picker-landscape', size: const Size(844, 390), scale: 1.6),
  ]) {
    testWidgets('calendar and fixed confirmation fit ${config.name}', (tester) async {
      tester.view.physicalSize = config.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(tester, initial: DateTime(2028, 2, 16), scale: config.scale);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(day(2028, 2, 29), 120);
      await tester.pumpAndSettle();
      await tester.tap(day(2028, 2, 29));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      const directory = String.fromEnvironment('SMARTROOM_CAPTURE_DIR');
      if (directory.isNotEmpty) {
        // Return to the page heading for the normal portrait preview.
        if (config.scale == 1) {
          await tester.drag(find.byType(ListView), const Offset(0, 1000));
          await tester.pumpAndSettle();
        }
        await tester.runAsync(() async {
          final boundary = captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final rendered = await boundary.toImage(pixelRatio: 2);
          final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
          final folder = Directory(directory)..createSync(recursive: true);
          File('${folder.path}/${config.name}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
          rendered.dispose();
        });
      }
      expect(find.text('Confirm date').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Confirm date'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingDatePickerPage), findsNothing);
    });
  }

  testWidgets('search date changes preserve exact visit times and group size', (tester) async {
    final now = campusTime(DateTime.now());
    final initial = RoomSearchCriteria(
      start: campusDateTime(now.year, now.month, now.day + 2, 10, 30),
      end: campusDateTime(now.year, now.month, now.day + 2, 12),
      attendees: 6,
    );
    RoomSearchCriteria? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showModalBottomSheet<RoomSearchCriteria>(
                context: context,
                isScrollControlled: true,
                builder: (_) => RoomSearchSheet(
                  criteria: initial,
                  rules: const BookingRules(maxHours: 4, maxDaysAhead: 14, maxActive: 3),
                ),
              ),
              child: const Text('Plan visit'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Plan visit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Date'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Tomorrow'),
      120,
      scrollable: find.descendant(of: find.byType(BookingDatePickerPage), matching: find.byType(Scrollable)).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm date'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Find matching rooms'));
    await tester.tap(find.text('Find matching rooms'));
    await tester.pumpAndSettle();
    expect(result?.start, campusDateTime(now.year, now.month, now.day + 1, 10, 30));
    expect(result?.end, campusDateTime(now.year, now.month, now.day + 1, 12));
    expect(result?.attendees, 6);
    expect(tester.takeException(), isNull);
  });
}
