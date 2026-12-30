import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, required this.onPressed, this.unread = 0});
  final VoidCallback onPressed;
  final int unread;

  @override
  Widget build(BuildContext context) => Semantics(
    label: unread > 0 ? '$unread unread notifications' : 'No unread notifications',
    child: IconButton(
      onPressed: onPressed,
      tooltip: 'Notifications',
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      icon: SizedBox(
        width: 28,
        height: 28,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Center(child: Icon(AppIcons.notifications, size: 24)),
            if (unread > 0)
              Positioned(
                right: 1,
                top: 1,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.navigationAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
