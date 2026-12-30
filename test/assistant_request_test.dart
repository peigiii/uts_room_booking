import 'package:flutter_test/flutter_test.dart';
import 'package:uts_room_booking/features/assistant/models/room_request.dart';
import 'package:uts_room_booking/features/assistant/services/local_request_parser.dart';

void main() {
  const parser = LocalRequestParser();
  final now = DateTime.utc(2026, 11, 30, 13);
  const empty = RoomRequest();
  const complete = RoomRequest(
    date: '2026-12-01',
    startMinute: 840,
    endMinute: 960,
    attendees: 8,
    facilities: ['Projector'],
  );

  for (final text in [
    '明天下午2点到4点，8个人，要投影仪',
    'Tomorrow 14:00-16:00, 8 people, projector',
    '明天下午两点到四点，八个人，要投影仪',
    'Tomorrow 2-4pm, 8 pax, projector',
  ]) {
    test('extracts complete request: $text', () {
      final result = parser.parse(text, empty, now, chinese: true);
      expect(result.question, isNull);
      expect(result.request, complete);
    });
  }

  test('Malaysia midnight rollover is independent of device timezone', () {
    final malaysia = malaysiaNow(DateTime.utc(2026, 11, 30, 18));
    expect(calendarDate(malaysia), '2026-12-01');
    expect(parser.parse('tomorrow 14:00-16:00, 8 people', empty, malaysia).request.date, '2026-12-02');
    expect(complete.start, DateTime.utc(2026, 12, 1, 6));
    expect(complete.end, DateTime.utc(2026, 12, 1, 8));
  });

  test('partial requests and follow-up keep existing fields', () {
    final partial = parser.parse('明天8个人，要projector', empty, now).request;
    expect(partial.startMinute, isNull);
    expect(partial.missingQuestion(true), contains('What start and end time'));
    final full = parser.parse('下午2点到4点', partial, now).request;
    expect(full, complete);
    final changed = parser.parse('改成10个人', full, now).request;
    expect(changed.attendees, 10);
    expect(changed.start, full.start);
  });

  test('unqualified twelve-hour time is clarified rather than guessed', () {
    final result = parser.parse('明天2点到4点，8个人', empty, now, chinese: true);
    expect(result.question, contains('AM/PM'));
    expect(result.request.complete, isFalse);
  });

  test('changing start without an end clears the obsolete end', () {
    final result = parser.parse('改成下午3点', complete, now);
    expect(result.request.startMinute, 900);
    expect(result.request.endMinute, isNull);
  });

  test('duration derives end and explicit noon/midnight are correct', () {
    expect(parser.parse('Tomorrow 2pm for 1.5 hours, 8 people', empty, now).request.endMinute, 930);
    expect(parser.parse('12am-2am', empty, now).request.startMinute, 0);
    expect(parser.parse('12pm-2pm', empty, now).request.startMinute, 720);
  });

  test('absolute dates are not mistaken for time ranges', () {
    for (final date in ['2026-12-05', '12月5号', '5/12/2026', '5 December 2026']) {
      final result = parser.parse('$date 14:00-16:00, 8 people', empty, now);
      expect(result.request.date, '2026-12-05');
      expect(result.request.startMinute, 840);
      expect(result.request.endMinute, 960);
    }
  });

  test('invalid and ambiguous dates need clarification', () {
    expect(parser.parse('2026-02-30 14:00-16:00', complete, now).question, isNotNull);
    expect(parser.parse('5号8个人', complete, now).question, isNotNull);
    expect(parser.parse('每天14:00-16:00', complete, now).question, isNotNull);
    expect(const RoomRequest(date: '2026-02-30').day, isNull);
  });

  test('next weekday means next Monday-start week', () {
    final friday = DateTime.utc(2026, 12, 4);
    expect(parser.parse('next Monday', empty, friday).request.date, '2026-12-07');
    expect(parser.parse('下星期五', empty, friday).request.date, '2026-12-11');
    expect(parser.parse('this Monday', empty, friday).request.date, '2026-11-30');
  });

  test('unsupported equipment is clarified instead of silently removed', () {
    expect(parser.parse('tomorrow 14:00-16:00, 8 people, with a camera', empty, now).question, isNotNull);
    expect(parser.parse('明天下午2点到4点8个人，要有projector', empty, now).question, isNull);
    expect(parser.parse('tomorrow 23:00-24:00, 8 people', empty, now).request.endMinute, 1440);
  });

  test('facility removals preserve other requirements', () {
    final withWifi = parser.parse('also wifi', complete, now).request;
    expect(withWifi.facilities, ['Projector', 'Wi-Fi']);
    expect(parser.parse('不要投影仪', withWifi, now).request.facilities, ['Wi-Fi']);
    expect(parser.parse('no equipment', withWifi, now).request.facilities, isEmpty);
    expect(parser.parse('building: Computing', complete, now).request.building, 'computing');
  });

  test('invalid times, people and ordering never pass validation', () {
    for (final text in [
      'tomorrow 25:00-26:00, 8 people',
      'tomorrow 14:70-16:00, 8 people',
      'tomorrow 16:00-14:00, 8 people',
      'tomorrow 14:00-16:00, 0 people',
      'tomorrow 14:00-16:00, -3 people',
      'tomorrow 14:00-16:00, 2.5 people',
    ]) {
      expect(parser.parse(text, empty, now).request.inputError(false), isNotNull, reason: text);
    }
  });

  test('provider request validation rejects invalid values and preserves round trip', () {
    expect(RoomRequest.fromJson(complete.toJson()), complete);
    for (final patch in [
      {'date': '2026-02-30'},
      {'start_minute': -1},
      {'end_minute': 1441},
      {'attendees': 2.5},
      {
        'facilities': [42],
      },
    ]) {
      expect(() => RoomRequest.fromJson({...complete.toJson(), ...patch}), throwsFormatException);
    }
  });
}
