import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class DateChip extends StatelessWidget {
  const DateChip({
    super.key,
    required this.date,
    required this.selected,
    required this.isToday,
    required this.hasAvailability,
    this.onTap,
  });
  final DateTime date;
  final bool selected, isToday, hasAvailability;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    label: MaterialLocalizations.of(context).formatFullDate(date),
    selected: selected,
    button: true,
    child: SizedBox(
      width: AppSpacing.dateWidth,
      height: AppSpacing.dateHeight * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
      child: Material(
        color: selected ? AppColors.primaryContainer : AppColors.tonal,
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isToday ? 'Today' : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1],
                style: AppTextStyles.caption.copyWith(color: selected ? AppColors.onPrimaryContainer : AppColors.muted),
              ),
              Text(
                '${date.day}',
                style: AppTextStyles.title.copyWith(color: selected ? AppColors.onPrimaryContainer : AppColors.heading),
              ),
              if (hasAvailability) const Icon(AppIcons.dot, size: AppSpacing.xs),
            ],
          ),
        ),
      ),
    ),
  );
}
