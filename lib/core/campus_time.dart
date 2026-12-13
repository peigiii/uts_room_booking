import 'package:timezone/timezone.dart' as tz;

// Malaysia has used UTC+08:00 since 1982 and has no daylight saving time.
final campusZone = tz.Location('Asia/Kuching', [], [], [
  const tz.TimeZone(Duration(hours: 8), isDst: false, abbreviation: 'MYT'),
]);

DateTime campusTime(DateTime instant) => tz.TZDateTime.from(instant, campusZone);
DateTime campusDateTime(int year, [int month = 1, int day = 1, int hour = 0, int minute = 0]) =>
    tz.TZDateTime(campusZone, year, month, day, hour, minute);
