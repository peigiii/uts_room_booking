import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.completedSurface,
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        child: Row(
          children: [
            const Icon(AppIcons.offline, size: AppSpacing.screenMargin, color: AppColors.completed),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(message, style: AppTextStyles.caption.copyWith(color: AppColors.completed)),
            ),
          ],
        ),
      ),
    ),
  );
}
