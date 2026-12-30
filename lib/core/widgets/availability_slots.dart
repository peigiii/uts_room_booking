import 'package:flutter/material.dart';

import '../../features/rooms/bloc/room_availability_bloc.dart';
import '../theme/app_theme.dart';
import '../campus_time.dart';
import 'page_sections.dart';
import 'time_slot_chip.dart';

class AvailabilitySlots extends StatelessWidget {
  const AvailabilitySlots({
    super.key,
    required this.state,
    required this.slots,
    required this.onRetry,
    required this.onSelect,
    required this.bookable,
    this.startIndex,
    this.endIndex,
    this.unavailableLabel,
    this.showPast = true,
  });
  final RoomAvailabilityState state;
  final List<String> slots;
  final VoidCallback onRetry;
  final ValueChanged<int> onSelect;
  final bool Function(String) bookable;
  final int? startIndex, endIndex;
  final String Function(String)? unavailableLabel;
  final bool showPast;
  bool _isClass(int index) => state.slots.any(
    (s) =>
        s.source == 'class' &&
        campusTime(s.start).hour * 60 + campusTime(s.start).minute < 480 + (index + 1) * 60 &&
        campusTime(s.end).hour * 60 + campusTime(s.end).minute > 480 + index * 60,
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Available times', style: AppTextStyles.cardTitle),
      const SizedBox(height: AppSpacing.sm),
      if (state.status == AvailabilityStatus.loading || state.status == AvailabilityStatus.initial)
        const LinearProgressIndicator()
      else if (state.status == AvailabilityStatus.error)
        TextButton(onPressed: onRetry, child: Text(state.message ?? 'Try again'))
      else ...[
        if (state.slots.any((s) => s.source == 'unknown')) ...[
          const ContextNote(message: 'Availability unknown. Refresh the schedule before booking.'),
          TextButton(onPressed: onRetry, child: const Text('Refresh availability')),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final grid =
                constraints.maxWidth >= 600 ||
                (constraints.maxWidth >= 320 && MediaQuery.textScalerOf(context).scale(14) <= 19);
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (var i = 0; i < slots.length; i++)
                  if (showPast || unavailableLabel?.call(slots[i]) != 'Past')
                    SizedBox(
                      width: grid ? (constraints.maxWidth - AppSpacing.sm) / 2 : constraints.maxWidth,
                      child: TimeSlotChip(
                        verticalJoin: !grid,
                        joinLeft: startIndex != null && i > startIndex! && i <= endIndex! && (!grid || i.isOdd),
                        joinRight: startIndex != null && i >= startIndex! && i < endIndex! && (!grid || i.isEven),
                        label: slots[i].replaceAll(' - ', '–'),
                        statusLabel: bookable(slots[i]) && startIndex != null && i >= startIndex! && i <= endIndex!
                            ? 'Selected'
                            : _isClass(i)
                            ? 'Class scheduled'
                            : state.slots.any((s) => s.source == 'unknown')
                            ? 'Unknown'
                            : bookable(slots[i])
                            ? 'Free'
                            : unavailableLabel?.call(slots[i]) ?? 'Booked',
                        state: state.slots.any((s) => s.source == 'unknown')
                            ? SlotState.unknown
                            : _isClass(i)
                            ? SlotState.scheduledClass
                            : !bookable(slots[i])
                            ? SlotState.busy
                            : startIndex != null && i >= startIndex! && i <= endIndex!
                            ? SlotState.selected
                            : SlotState.free,
                        onTap: () => onSelect(i),
                      ),
                    ),
              ],
            );
          },
        ),
      ],
    ],
  );
}
