import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A fixed image footprint keeps room cards stable while loading or offline.
class RoomImage extends StatelessWidget {
  const RoomImage({
    super.key,
    this.imageUrl,
    this.assetPath,
    this.height = 144,
    this.fallbackIcon = AppIcons.rooms,
    this.bottomScrim = false,
  });
  final String? imageUrl;
  final String? assetPath;
  final double height;
  final IconData fallbackIcon;
  final bool bottomScrim;
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      height: height,
      width: double.infinity,
      color: AppColors.tonal,
      alignment: Alignment.center,
      child: Icon(fallbackIcon, size: AppSpacing.xl, color: AppColors.primary),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      child: Stack(
        children: [
          imageUrl == null || imageUrl!.trim().isEmpty
              ? assetPath == null
                    ? fallback
                    : Image.asset(
                        assetPath!,
                        height: height,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                        errorBuilder: (context, error, stack) => fallback,
                      )
              : Image.network(
                  imageUrl!,
                  height: height,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  loadingBuilder: (context, child, progress) => AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppTheme.imageFadeDuration,
                    child: progress == null ? child : fallback,
                  ),
                  errorBuilder: (context, error, stack) => fallback,
                ),
          if (bottomScrim)
            Positioned.fill(
              child: DecoratedBox(decoration: BoxDecoration(gradient: AppColors.roomScrim)),
            ),
        ],
      ),
    );
  }
}
