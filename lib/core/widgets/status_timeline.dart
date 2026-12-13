import 'package:flutter/material.dart';

import '../../data/models/booking.dart';
import '../theme/app_theme.dart';
import 'booking_card.dart';

class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key, required this.booking});
  final Booking booking;
  @override
  Widget build(BuildContext context) {
    final rejected = booking.status == 'rejected';
    final cancelled = booking.status == 'cancelled';
    final steps = [
      'Submitted',
      if (cancelled) 'Cancelled' else if (rejected) 'Rejected' else 'Approved',
      if (!rejected && !cancelled) ...['Checked in', 'Completed'],
    ];
    final current = rejected || cancelled
        ? 1
        : booking.checkedOutAt != null || booking.status == 'completed'
        ? 3
        : booking.checkedInAt != null
        ? 2
        : booking.status == 'approved'
        ? 1
        : 0;
    final stamps = [booking.createdAt, null, booking.checkedInAt, booking.checkedOutAt];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Request progress', style: AppTextStyles.cardTitle),
            const SizedBox(height: AppSpacing.lg),
            for (var i = 0; i < steps.length; i++)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Icon(
                        i < current
                            ? AppIcons.checkCircle
                            : i == current
                            ? AppIcons.selected
                            : AppIcons.dot,
                        size: AppSpacing.lg,
                        color: cancelled && i == current
                            ? AppColors.cancelled
                            : rejected && i == current
                            ? AppColors.danger
                            : i <= current
                            ? AppColors.primary
                            : AppColors.busy,
                      ),
                      if (i < steps.length - 1)
                        const SizedBox(
                          height: AppSpacing.xl,
                          child: VerticalDivider(color: AppColors.busy),
                        ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(steps[i], style: i == current ? AppTextStyles.label : AppTextStyles.bodyMuted),
                          if (stamps[i] case final stamp?)
                            Text('${bookingDate(stamp)} · ${bookingTime(stamp)}', style: AppTextStyles.caption),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
