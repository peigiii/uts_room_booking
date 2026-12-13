import '../../../data/models/booking.dart';
import '../../../core/campus_time.dart';

class RoomSearchCriteria {
  const RoomSearchCriteria({required this.start, required this.end, this.attendees = 1});
  final DateTime start, end;
  final int attendees;

  factory RoomSearchCriteria.initial({DateTime? now}) {
    final current = campusTime(now ?? DateTime.now());
    final start = current.hour < 8
        ? campusDateTime(current.year, current.month, current.day, 8)
        : current.hour >= 17
        ? campusDateTime(current.year, current.month, current.day + 1, 8)
        : campusDateTime(current.year, current.month, current.day, current.hour + 1);
    return RoomSearchCriteria(start: start, end: start.add(const Duration(hours: 1)));
  }

  String? validate(BookingRules rules, {DateTime? now}) {
    final current = now ?? DateTime.now();
    if (!start.isAfter(current)) return 'Choose a future start time.';
    if (!end.isAfter(start)) return 'End time must be after start time.';
    final localStart = campusTime(start), localEnd = campusTime(end);
    if (localStart.year != localEnd.year ||
        localStart.month != localEnd.month ||
        localStart.day != localEnd.day ||
        localStart.hour < 8 ||
        end.isAfter(campusDateTime(localStart.year, localStart.month, localStart.day, 18))) {
      return 'Choose a time between 08:00 and 18:00 on the same day.';
    }
    if (end.difference(start).inMinutes > rules.maxHours * 60) return 'Choose up to ${rules.maxHours} hours.';
    if (start.isAfter(current.add(Duration(days: rules.maxDaysAhead)))) {
      return 'Choose a date within ${rules.maxDaysAhead} days.';
    }
    if (attendees < 1) return 'Enter at least 1 person.';
    return null;
  }
}
