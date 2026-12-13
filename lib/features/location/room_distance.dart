import 'dart:math' as math;

import '../../data/models/room_model.dart';
import 'location_service.dart';

int walkMinutes(double meters) => math.max(1, (meters / 80).round());

CampusPosition? roomPosition(RoomModel room) {
  if (room.latitude != null && room.longitude != null) {
    return CampusPosition(room.latitude!, room.longitude!);
  }
  if (room.buildingLatitude != null && room.buildingLongitude != null) {
    return CampusPosition(room.buildingLatitude!, room.buildingLongitude!);
  }
  return null;
}

double haversineMeters(CampusPosition a, CampusPosition b) {
  const radius = 6371000.0;
  final dLat = (b.latitude - a.latitude) * math.pi / 180;
  final dLng = (b.longitude - a.longitude) * math.pi / 180;
  final lat1 = a.latitude * math.pi / 180;
  final lat2 = b.latitude * math.pi / 180;
  final value = math.pow(math.sin(dLat / 2), 2) + math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLng / 2), 2);
  return 2 * radius * math.asin(math.sqrt(value.clamp(0.0, 1.0)));
}

String formatDistance(double meters) =>
    meters < 1000 ? '${meters.round()} m' : '${(meters / 1000).toStringAsFixed(1)} km';

List<RoomModel> rankAvailableRooms(List<RoomModel> rooms, Set<String> availableIds, CampusPosition origin) {
  final ranked = rooms.where((r) => availableIds.contains(r.id) && roomPosition(r) != null).toList();
  ranked.sort((a, b) => haversineMeters(origin, roomPosition(a)!).compareTo(haversineMeters(origin, roomPosition(b)!)));
  return ranked;
}
