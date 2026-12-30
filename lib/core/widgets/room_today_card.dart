import 'package:flutter/material.dart';

import '../../data/models/room_model.dart';
import '../theme/app_theme.dart';
import '../campus_time.dart';
import 'booking_card.dart';

class RoomTodayCard extends StatelessWidget {
  const RoomTodayCard({super.key, required this.busy, this.date, this.selectedStart, this.selectedEnd, this.onRetry});
  final Future<List<BusySlot>> busy;
  final DateTime? date, selectedStart, selectedEnd;
  final VoidCallback? onRetry;

  List<({int start, int end, String label, bool selected})> _schedule(List<BusySlot> slots) {
    final local = campusTime(date ?? DateTime.now());
    final day = campusDateTime(local.year, local.month, local.day);
    int minute(DateTime value) => value.difference(day).inMinutes.clamp(480, 1080);
    final ranges = slots
        .map((slot) => (start: minute(slot.start), end: minute(slot.end)))
        .where((slot) => slot.end > slot.start)
        .toList();
    final from = selectedStart == null ? null : minute(selectedStart!);
    final to = selectedEnd == null ? null : minute(selectedEnd!);
    final boundaries = <int>{
      480,
      1080,
      for (final range in ranges) ...[range.start, range.end],
    };
    if (from != null && to != null && to > from) boundaries.addAll([from, to]);
    final points = boundaries.toList()..sort();
    final result = <({int start, int end, String label, bool selected})>[];
    for (var i = 0; i < points.length - 1; i++) {
      final start = points[i], end = points[i + 1];
      final occupied = ranges.any((range) => range.start < end && range.end > start);
      final selected = from != null && to != null && start < to && end > from;
      final label = occupied
          ? selected
                ? 'Your selection · Occupied'
                : 'Occupied'
          : selected
          ? 'Your selection'
          : 'Available';
      if (result.isNotEmpty && result.last.label == label && result.last.end == start) {
        final previous = result.removeLast();
        result.add((start: previous.start, end: end, label: label, selected: selected));
      } else {
        result.add((start: start, end: end, label: label, selected: selected));
      }
    }
    return result;
  }

  Widget _row(({int start, int end, String label, bool selected}) entry) {
    String clock(int minute) =>
        '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${clock(entry.start)}–${clock(entry.end)}', style: AppTextStyles.label),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              entry.label,
              style: AppTextStyles.caption.copyWith(
                color: entry.label.contains('Occupied')
                    ? AppColors.muted
                    : entry.selected
                    ? AppColors.onPrimaryContainer
                    : AppColors.success,
                fontWeight: entry.selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(date == null ? 'Today' : 'Schedule · ${bookingDate(date!)}', style: AppTextStyles.cardTitle),
        ),
        const Text('Calculated from the semester weekly timetable and current bookings.', style: AppTextStyles.caption),
        const SizedBox(height: AppSpacing.sm),
        FutureBuilder<List<BusySlot>>(
          future: busy,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Unable to load availability.', style: AppTextStyles.caption),
                  if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Refresh availability')),
                ],
              );
            }
            if (!snapshot.hasData) return const LinearProgressIndicator();
            if (snapshot.data!.any((slot) => slot.source == 'unknown')) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Availability unknown for this date.', style: AppTextStyles.caption),
                  if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Refresh availability')),
                ],
              );
            }
            final entries = _schedule(snapshot.data!);
            return Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                child: Column(
                  children: [
                    for (final entry in entries.take(4)) _row(entry),
                    if (entries.length > 4)
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text('Show full day', style: AppTextStyles.caption),
                        children: [for (final entry in entries.skip(4)) _row(entry)],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    ),
  );
}
