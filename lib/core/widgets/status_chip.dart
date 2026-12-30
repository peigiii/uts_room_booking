import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});
  final String status;
  static Color colorFor(String status) => switch (status.toLowerCase()) {
    'checked_in' => AppColors.primary,
    'pending' || 'open' => AppColors.pendingText,
    'approved' || 'resolved' => AppColors.success,
    'rejected' => AppColors.danger,
    'cancelled' => AppColors.cancelled,
    'completed' => AppColors.completed,
    'in_progress' => AppColors.completed,
    _ => AppColors.muted,
  };
  static IconData iconFor(String status) => switch (status.toLowerCase()) {
    'checked_in' => AppIcons.login,
    'pending' || 'open' => AppIcons.clock,
    'approved' || 'resolved' => AppIcons.checkCircle,
    'rejected' => AppIcons.close,
    'cancelled' => AppIcons.blocked,
    'completed' => AppIcons.doneAll,
    'in_progress' => AppIcons.maintenance,
    _ => AppIcons.info,
  };
  static Color backgroundFor(String status) => switch (status.toLowerCase()) {
    'checked_in' => AppColors.primaryContainer,
    'pending' || 'open' => AppColors.pendingSurface,
    'approved' || 'resolved' => AppColors.successSurface,
    'rejected' => AppColors.dangerSurface,
    'cancelled' => AppColors.cancelledSurface,
    'completed' || 'in_progress' => AppColors.completedSurface,
    _ => AppColors.tonal,
  };
  @override
  Widget build(BuildContext context) {
    final value = status.replaceAll('_', ' ');
    final label = status.toLowerCase() == 'pending'
        ? 'Pending approval'
        : value.isEmpty
        ? value
        : '${value[0].toUpperCase()}${value.substring(1)}';
    final color = colorFor(status);
    return Chip(
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
      labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      avatar: Icon(iconFor(status), size: 14, color: color),
      label: Text(label),
      labelStyle: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600),
      backgroundColor: backgroundFor(status),
    );
  }
}
