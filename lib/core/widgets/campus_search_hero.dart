import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'voyo_widgets.dart';

class CampusSearchHero extends StatelessWidget {
  const CampusSearchHero({super.key, required this.onSearch});
  final VoidCallback onSearch;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Find a room', style: AppTextStyles.section),
      const SizedBox(height: AppSpacing.xs),
      const Text('Choose your date, time and group size.', style: AppTextStyles.caption),
      const SizedBox(height: AppSpacing.lg),
      VoyoSurface(
        padding: const EdgeInsets.all(AppSpacing.xl),
        color: AppColors.primaryContainer,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('A space that fits your plans', style: AppTextStyles.heading),
            const SizedBox(height: AppSpacing.md),
            VoyoAction(onPressed: onSearch, child: const Text('Find available rooms')),
          ],
        ),
      ),
    ],
  );
}
