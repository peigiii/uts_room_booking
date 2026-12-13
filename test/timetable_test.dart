import 'package:flutter_test/flutter_test.dart';
import 'package:uts_room_booking/data/models/room_model.dart';

void main() {
  final day = DateTime(2026, 12, 7, 9);
  test('half-open classes permit back-to-back intervals', () {
    final slot = BusySlot(day, day.add(const Duration(hours: 1)), source: 'class');
    expect(slot.overlaps(day.add(const Duration(hours: 1)), day.add(const Duration(hours: 2))), isFalse);
    expect(slot.overlaps(day.add(const Duration(minutes: 30)), day.add(const Duration(hours: 2))), isTrue);
  });
  test('class source and unknown markers survive cache JSON', () {
    for (final source in ['class', 'booking', 'block', 'unknown']) {
      final slot = BusySlot.fromJson({
        'start_time': day.toIso8601String(),
        'end_time': day.toIso8601String(),
        'source': source,
      });
      expect(slot.source, source);
      expect(slot.overlaps(day, day.add(const Duration(hours: 1))), isFalse);
    }
  });
}
