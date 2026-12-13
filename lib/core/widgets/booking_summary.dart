import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'status_chip.dart';

class BookingSummary extends StatelessWidget {
  const BookingSummary({
    super.key,
    required this.roomName,
    required this.location,
    required this.schedule,
    this.imageUrl,
    this.onChange,
    this.onChangeRoom,
    this.status,
  });
  final String roomName, location, schedule;
  final String? imageUrl, status;
  final VoidCallback? onChange;
  final VoidCallback? onChangeRoom;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Card(
        color: AppColors.tonal,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radius)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(roomName, style: AppTextStyles.roomTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(location, style: AppTextStyles.caption),
              const SizedBox(height: AppSpacing.sm),
              Text(schedule, style: AppTextStyles.cardTitle),
              if (status != null) ...[const SizedBox(height: AppSpacing.sm), StatusChip(status: status!)],
            ],
          ),
        ),
      ),
      if (onChange != null || onChangeRoom != null) ...[
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final buttons = [
              if (onChangeRoom != null) OutlinedButton(onPressed: onChangeRoom, child: const Text('Change room')),
              if (onChange != null) OutlinedButton(onPressed: onChange, child: const Text('Change time')),
            ];
            if (constraints.maxWidth < 360 && MediaQuery.textScalerOf(context).scale(1) > 1.4) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < buttons.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.sm),
                    buttons[i],
                  ],
                ],
              );
            }
            return Row(
              children: [
                for (var i = 0; i < buttons.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(child: buttons[i]),
                ],
              ],
            );
          },
        ),
      ],
    ],
  );
}
