import 'package:flutter_test/flutter_test.dart';
import 'package:uts_room_booking/features/reports/screens/report_room_problem_screen.dart';

void main() {
  test('description validation enforces 10 to 500 trimmed characters', () {
    expect(validateReportDescription(null), 'Please describe the problem');
    expect(validateReportDescription('  too short  '), 'Please enter at least 10 characters');
    expect(validateReportDescription('a' * 501), 'Please enter no more than 500 characters');
    expect(validateReportDescription('0123456789'), isNull);
    expect(validateReportDescription('a' * 500), isNull);
  });
}
