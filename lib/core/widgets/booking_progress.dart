import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class BookingProgress extends StatelessWidget {
  const BookingProgress({super.key, required this.step});
  final int step;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Booking step ${step + 1} of 3',
    child: Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Step ${step + 1} of 3 · ${['Choose room', 'Pick a time', 'Your details'][step]}',
              style: AppTextStyles.label.copyWith(color: AppColors.primary),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            width: 72,
            child: LinearProgressIndicator(
              value: (step + 1) / 3,
              minHeight: 4,
              backgroundColor: AppColors.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    ),
  );
}

class FormSectionHeading extends StatelessWidget {
  const FormSectionHeading({super.key, required this.title, this.subtitle, this.number});
  final String title;
  final String? number;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: AppTextStyles.editorialSection)),
        if (subtitle != null) ...[const SizedBox(height: AppSpacing.xs), Text(subtitle!, style: AppTextStyles.caption)],
      ],
    ),
  );
}
