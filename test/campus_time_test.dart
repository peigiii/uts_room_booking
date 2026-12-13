import 'package:flutter_test/flutter_test.dart';
import 'package:uts_room_booking/core/campus_time.dart';
import 'package:uts_room_booking/core/widgets/booking_card.dart';

void main() {
  test('campus wall time maps to the same instant regardless of device timezone', () {
    final start = campusDateTime(2026, 12, 7, 10, 30);
    expect(start.toUtc(), DateTime.utc(2026, 12, 7, 2, 30));
    expect(bookingTime(DateTime.utc(2026, 12, 7, 2, 30)), '10:30');
    expect(bookingDate(DateTime.utc(2026, 12, 6, 18)), '7 Dec 2026');
  });
}
