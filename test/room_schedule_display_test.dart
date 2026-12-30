import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uts_room_booking/core/campus_time.dart';
import 'package:uts_room_booking/core/theme/app_theme.dart';
import 'package:uts_room_booking/core/widgets/room_today_card.dart';
import 'package:uts_room_booking/data/models/room_model.dart';

void main() {
  final day = campusDateTime(2027, 1, 15);
  DateTime at(int hour, [int minute = 0]) => day.add(Duration(hours: hour, minutes: minute));
  Widget host(List<BusySlot> slots, {DateTime? start, DateTime? end, VoidCallback? retry}) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: ListView(
        children: [
          RoomTodayCard(busy: Future.value(slots), date: day, selectedStart: start, selectedEnd: end, onRetry: retry),
        ],
      ),
    ),
  );

  testWidgets('schedule merges overlapping occupancy and labels a partially blocked selection accurately', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        [BusySlot(at(8), at(9), source: 'class'), BusySlot(at(8, 30), at(10))],
        start: at(9, 30),
        end: at(10, 30),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Schedule · 15 Jan 2027'), findsOneWidget);
    expect(find.text('08:00–09:30'), findsOneWidget);
    expect(find.text('09:30–10:00'), findsOneWidget);
    expect(find.text('Your selection · Occupied'), findsOneWidget);
    expect(find.text('10:00–10:30'), findsOneWidget);
    expect(find.text('Your selection'), findsOneWidget);
    expect(find.text('10:30–18:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown data never becomes an available schedule and exposes retry', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      host(
        [BusySlot(at(8), at(18), source: 'unknown')],
        start: at(10),
        end: at(11),
        retry: () => retries++,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Availability unknown for this date.'), findsOneWidget);
    expect(find.text('Available'), findsNothing);
    expect(find.text('Your selection'), findsNothing);
    await tester.tap(find.text('Refresh availability'));
    expect(retries, 1);
  });

  testWidgets('the full day remains accessible when a busy schedule is collapsed', (tester) async {
    await tester.pumpWidget(host([for (var hour = 8; hour < 18; hour++) BusySlot(at(hour), at(hour, 30))]));
    await tester.pumpAndSettle();
    expect(find.text('17:30–18:00'), findsNothing);
    await tester.tap(find.text('Show full day'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('17:30–18:00'), 200);
    await tester.pumpAndSettle();
    expect(find.text('17:30–18:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
