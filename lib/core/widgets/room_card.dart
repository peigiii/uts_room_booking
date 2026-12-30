import 'package:flutter/material.dart';

import '../../data/models/room_model.dart';
import '../theme/app_theme.dart';
import 'voyo_widgets.dart';
import 'room_image.dart';
import 'room_photo_gallery.dart';

class RoomCard extends StatelessWidget {
  const RoomCard({
    super.key,
    required this.room,
    required this.onTap,
    this.distance,
    this.availabilityLabel,
    this.requestedFacilities = const {},
    this.onBook,
    this.bookingDisabled = false,
  });
  final RoomModel room;
  final VoidCallback onTap;
  final Widget? distance;
  final String? availabilityLabel;
  final Set<String> requestedFacilities;
  final VoidCallback? onBook;
  final bool bookingDisabled;

  static IconData facilityIcon(String name) => AppIcons.facility(name);

  @override
  Widget build(BuildContext context) {
    final facilities = [
      ...room.facilities.where(requestedFacilities.contains),
      ...room.facilities.where((facility) => !requestedFacilities.contains(facility)),
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (availabilityLabel != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                  decoration: BoxDecoration(color: AppColors.successSurface, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ExcludeSemantics(child: Icon(AppIcons.check, size: 16, color: AppColors.success)),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          availabilityLabel!,
                          style: AppTextStyles.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 64,
                    child: Column(
                      children: [
                        RoomImage(
                          imageUrl: room.imageUrl,
                          assetPath: localRoomPhoto(room)?.asset ?? campusCourtyardAsset,
                          height: 72,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(room.name, style: AppTextStyles.roomTitle),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${room.building}${room.floor == null ? '' : ' · Level ${room.floor}'}',
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${room.name.toLowerCase().contains(room.type.toLowerCase()) ? '' : '${room.type} · '}Up to ${room.capacity} people',
                          style: AppTextStyles.decision,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (facilities.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final facility in facilities.take(3))
                      Text(facility, style: AppTextStyles.caption.copyWith(color: AppColors.heading)),
                    if (facilities.length > 3) Text('+${facilities.length - 3} more', style: AppTextStyles.caption),
                  ],
                ),
              ],
              if (distance != null) ...[const SizedBox(height: AppSpacing.sm), distance!],
              if (onBook != null) ...[
                const SizedBox(height: AppSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final buttons = [
                      OutlinedButton(onPressed: onTap, child: const Text('View details')),
                      VoyoAction(onPressed: bookingDisabled ? null : onBook, child: const Text('Book this time')),
                    ];
                    if (constraints.maxWidth < 360 && MediaQuery.textScalerOf(context).scale(1) > 1.2) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          buttons[0],
                          const SizedBox(height: AppSpacing.sm),
                          buttons[1],
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: buttons[0]),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: buttons[1]),
                      ],
                    );
                  },
                ),
                if (bookingDisabled) const Text('Booking needs an internet connection', style: AppTextStyles.caption),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
