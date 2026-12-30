import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../features/location/location_service.dart';
import '../theme/app_theme.dart';

class RoomMapPreview extends StatelessWidget {
  const RoomMapPreview({super.key, required this.point});
  final CampusPosition point;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppSpacing.roomSkeletonHeight,
    child: IgnorePointer(
      child: FlutterMap(
        options: MapOptions(
          initialCenter: LatLng(point.latitude, point.longitude),
          initialZoom: 16,
          interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'my.edu.uts.roombooking',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(point.latitude, point.longitude),
                child: const Icon(AppIcons.mapPin, color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
