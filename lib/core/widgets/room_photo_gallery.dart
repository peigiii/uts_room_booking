import 'package:flutter/material.dart';

import '../../data/models/room_model.dart';
import '../theme/app_theme.dart';
import 'room_image.dart';

const campusCourtyardAsset = 'assets/campus/campus-courtyard.webp';

({String asset, String caption})? localRoomPhoto(RoomModel room) {
  final name = room.name.trim().toUpperCase();
  final type = room.type.trim().toUpperCase();
  if (name.replaceAll(' ', '') == 'HIBISCUSHALL') {
    return (asset: 'assets/rooms/hibiscushall.jpg', caption: 'Hibiscus Hall · Room photo');
  }
  if (name.contains('COMPUTER LAB') || type == 'COMP LAB' || type.contains('COMPUTER LAB')) {
    return (asset: 'assets/rooms/computerlab.png', caption: 'Computer lab · reference photo');
  }
  for (final code in ['LTA', 'LTB', 'LTC']) {
    if (name == code || name == 'LECTURE THEATRE ${code.substring(2)}') {
      return (asset: 'assets/rooms/$code.jpg', caption: '$code · Room photo');
    }
  }
  if (name.startsWith('DISCUSSION ROOM') && room.building.toUpperCase().contains('RESOURCE')) {
    return (asset: 'assets/rooms/discussionroomlibrary.jpg', caption: 'Library discussion room · reference photo');
  }
  if (name.startsWith('R') || type == 'CLASS' || type == 'CLASSROOM') {
    return (asset: 'assets/rooms/class.jpg', caption: 'Classroom · reference photo');
  }
  return null;
}

/// Displays the room's configured image or bundled room-type photo.
class RoomPhotoGallery extends StatelessWidget {
  const RoomPhotoGallery({super.key, required this.room});
  final RoomModel room;

  @override
  Widget build(BuildContext context) {
    final local = localRoomPhoto(room);
    if ((room.imageUrl?.trim().isEmpty ?? true) && local == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Semantics(
        image: true,
        label: '${room.name} photo',
        child: RoomImage(imageUrl: room.imageUrl, assetPath: local?.asset, height: 200),
      ),
    );
  }
}
