import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'campus_illustration.dart';
import 'voyo_widgets.dart';

class LocationOffState extends StatelessWidget {
  const LocationOffState({super.key, required this.onOpenSettings, required this.onBrowse});
  final VoidCallback onOpenSettings, onBrowse;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppSpacing.screenMargin),
    child: Column(
      children: [
        const CampusIllustration(),
        const SizedBox(height: AppSpacing.xl),
        const Text('Location is off', style: AppTextStyles.editorialHeading),
        const Text(
          'Turn it on to see rooms near you and walking distance',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.xl),
        VoyoAction(onPressed: onOpenSettings, child: const Text('Open settings')),
        TextButton(onPressed: onBrowse, child: const Text('Browse without location')),
      ],
    ),
  );
}
